"""
═══════════════════════════════════════════════════════════
03_load_to_postgres.py
CSV-dən staging cədvəllərinə yükləyir, sonra normalize edib
əsas hr/payroll cədvəllərinə köçürür.
ÇOXAYLI DƏSTƏK: --year və --month ilə dövr təyin olunur.
═══════════════════════════════════════════════════════════
"""
import sys
import argparse
import time
from pathlib import Path
import psycopg2
from psycopg2.extras import execute_values

from config import (DB_NAME, DB_HOST, DB_PORT, DB_USER, DB_PASSWORD,
                    DATA_CLEAN, get_logger)

log = get_logger("load_postgres")

def get_connection():
    return psycopg2.connect(dbname=DB_NAME, host=DB_HOST, port=DB_PORT,
                             user=DB_USER, password=DB_PASSWORD)

def get_or_create_donem(cur, year: int, month: int) -> int:
    """Dövrü tap və ya yarat."""
    cur.execute("SELECT period.donem_yarat_ve_ya_tap(%s, %s)", (year, month))
    return cur.fetchone()[0]

def populate_ref_from_csv(cur, csv_dir: Path):
    """Reference cədvəllərini CSV-lərdən doldur (vəzifə, iş məkanı)."""
    log.info("🔧 Reference cədvəllər doldurulur...")

    # Reyestr-dən vəzifələr
    reyestr_csv = csv_dir / "reyestr.csv"
    if reyestr_csv.exists():
        with open(reyestr_csv, "r", encoding="utf-8") as f:
            cur.execute("""
                CREATE TEMP TABLE tmp_reyestr (LIKE hr.reyestr INCLUDING ALL) ON COMMIT DROP
            """)
        # Sadə yanaşma: bütün CSV-ni staging-ə yüklə
        cur.execute("""
            DROP TABLE IF EXISTS staging_reyestr;
            CREATE TABLE staging_reyestr (
                muqavile_novu TEXT, sened_nomresi TEXT, sened_tipi TEXT,
                daxilolma_tarixi TIMESTAMPTZ, muqavile_statusu TEXT,
                fin TEXT, ssn TEXT, dogum_tarixi DATE, tam_adi TEXT,
                ayliq_emek_haqqi NUMERIC, olcu TEXT, vezife TEXT,
                esas_muqavile_baslama_tarixi DATE, muqavile_baglanma_tarixi DATE,
                ise_baslama_tarixi DATE, muqavile_bitme_tarixi DATE,
                etibarliliq_statusu TEXT, struktur_bolme TEXT
            )
        """)
        with open(reyestr_csv, "r", encoding="utf-8") as f:
            cur.copy_expert("COPY staging_reyestr FROM STDIN WITH (FORMAT CSV, HEADER, NULL '')", f)

        # Vəzifələri ref-ə əlavə et
        cur.execute("""
            INSERT INTO ref.vezife (ad)
            SELECT DISTINCT vezife FROM staging_reyestr
            WHERE vezife IS NOT NULL AND vezife <> ''
            ON CONFLICT (ad) DO NOTHING
        """)
        cur.execute("SELECT COUNT(*) FROM ref.vezife")
        log.info(f"   ✓ ref.vezife: {cur.fetchone()[0]} sətir")

        # İş məkanları
        cur.execute("""
            INSERT INTO ref.is_mekani (ad)
            SELECT DISTINCT struktur_bolme FROM staging_reyestr
            WHERE struktur_bolme IS NOT NULL AND struktur_bolme <> ''
            ON CONFLICT (ad) DO NOTHING
        """)
        cur.execute("SELECT COUNT(*) FROM ref.is_mekani")
        log.info(f"   ✓ ref.is_mekani: {cur.fetchone()[0]} sətir")

def load_iscci(cur):
    """Staging-dən unikal işçiləri yarat."""
    cur.execute("""
        INSERT INTO hr.iscci (fin, ssn, tam_adi, dogum_tarixi)
        SELECT DISTINCT ON (fin)
            fin, ssn, tam_adi, dogum_tarixi
        FROM staging_reyestr
        WHERE fin IS NOT NULL AND LENGTH(fin) BETWEEN 5 AND 7
        ORDER BY fin, daxilolma_tarixi DESC NULLS LAST
        ON CONFLICT (fin) DO UPDATE SET
            tam_adi      = EXCLUDED.tam_adi,
            yenilenme    = NOW()
    """)
    log.info(f"   ✓ hr.iscci: {cur.rowcount} sətir əlavə/yeniləndi")

def load_reyestr(cur, donem_id: int):
    """Staging-dən reyestr-i doldur. Idempotent: əvvəl bu dövrün rekordlarını silir."""
    cur.execute("DELETE FROM hr.reyestr WHERE donem_id = %s", (donem_id,))
    if cur.rowcount > 0:
        log.info(f"   🗑  hr.reyestr köhnə rekordlar silindi: {cur.rowcount}")
    cur.execute("""
        INSERT INTO hr.reyestr (
            donem_id, fin, vezife_id, is_mekani_id,
            muqavile_novu, sened_nomresi, daxilolma_tarixi, muqavile_statusu,
            ayliq_emek_haqqi, olcu,
            esas_muqavile_baslama_tarixi, muqavile_baglanma_tarixi,
            ise_baslama_tarixi, muqavile_bitme_tarixi,
            etibarliliq_statusu
        )
        SELECT
            %s,
            s.fin,
            v.id, im.id,
            s.muqavile_novu, s.sened_nomresi, s.daxilolma_tarixi, s.muqavile_statusu,
            s.ayliq_emek_haqqi, s.olcu,
            s.esas_muqavile_baslama_tarixi, s.muqavile_baglanma_tarixi,
            s.ise_baslama_tarixi, s.muqavile_bitme_tarixi,
            s.etibarliliq_statusu
        FROM staging_reyestr s
        LEFT JOIN ref.vezife    v  ON v.ad = s.vezife
        LEFT JOIN ref.is_mekani im ON im.ad = s.struktur_bolme
        WHERE s.fin IS NOT NULL AND LENGTH(s.fin) BETWEEN 5 AND 7
    """, (donem_id,))
    log.info(f"   ✓ hr.reyestr: {cur.rowcount} sətir")

def load_emek_haqqi(cur, csv_dir: Path, donem_id: int):
    """Əmək haqqı CSV-ni yüklə."""
    csv_path = csv_dir / "emek_haqqi.csv"
    if not csv_path.exists():
        log.warning(f"   ⚠️  emek_haqqi.csv tapılmadı")
        return

    cur.execute("""
        DROP TABLE IF EXISTS staging_emek_haqqi;
        CREATE TABLE staging_emek_haqqi (
            fin TEXT, tam_adi TEXT, vezife TEXT, struktur_bolme TEXT, cinsi TEXT,
            bank_kodu TEXT, hesab_nomresi TEXT,
            tarif_emek_haqqi NUMERIC, is_gunu_sayi INTEGER, isledigi_gun INTEGER,
            saat_sayi NUMERIC,
            brut_eh NUMERIC, musavi_eh NUMERIC, elave_eh NUMERIC, mukafat NUMERIC,
            gelir_vergisi NUMERIC, isszedm NUMERIC,
            sosial_sigorta NUMERIC, tibbi_sigorta NUMERIC,
            digər_tutulmalar NUMERIC, cemi_tutulmalar NUMERIC, net_eh NUMERIC,
            cemi_hesablanib NUMERIC, mehkeme_tutulmasi NUMERIC, mehkeme_icra NUMERIC,
            elave_is_icrasi NUMERIC, orta_eh_saxlanan NUMERIC, mez_kompensasiya NUMERIC,
            xestelik_3_gun NUMERIC, xestelik_14_gun NUMERIC,
            kassa_meblegi NUMERIC, bankla_odenen NUMERIC, qaliq_borc NUMERIC,
            is_yeri TEXT, budce_meblegi NUMERIC
        )
    """)

    # CSV başlıqlarını bilmədiyimiz üçün - dynamic yükləmə
    import pandas as pd
    df = pd.read_csv(csv_path)

    # Yalnız mövcud sütunları götür
    available = [c for c in df.columns if c in [
        "fin","tam_adi","bank_kodu","hesab_nomresi",
        "tarif_emek_haqqi","is_gunu_sayi","isledigi_gun","saat_sayi",
        "brut_eh","musavi_eh","elave_eh","mukafat","gelir_vergisi","isszedm",
        "sosial_sigorta","tibbi_sigorta","digər_tutulmalar","cemi_tutulmalar","net_eh",
        # Mərhələ 1 — yeni sütunlar
        "cemi_hesablanib","mehkeme_tutulmasi","mehkeme_icra",
        "elave_is_icrasi","orta_eh_saxlanan","mez_kompensasiya",
        "xestelik_3_gun","xestelik_14_gun",
        "kassa_meblegi","bankla_odenen","qaliq_borc",
        "is_yeri","budce_meblegi",
    ]]
    # Köməkçi sütunlar (lookup və iscci.cinsi yenilənməsi üçün — INSERT siyahısında dublikat olmasın)
    helper_cols = [c for c in ["vezife", "struktur_bolme", "cinsi"] if c in df.columns and c not in available]
    df_subset = df[available + helper_cols].copy()

    # iscci.cinsi-ni emek_haqqi CSV-dən yenilə
    if "cinsi" in df_subset.columns:
        cinsi_df = df_subset[["fin", "cinsi"]].dropna()
        cinsi_df = cinsi_df[cinsi_df["cinsi"].isin(["kişi", "qadın"])]
        cinsi_df = cinsi_df.drop_duplicates("fin")
        if len(cinsi_df) > 0:
            from psycopg2.extras import execute_values
            execute_values(cur,
                "UPDATE hr.iscci SET cinsi = data.cinsi "
                "FROM (VALUES %s) AS data(fin, cinsi) "
                "WHERE hr.iscci.fin = data.fin AND hr.iscci.cinsi IS DISTINCT FROM data.cinsi",
                list(cinsi_df.itertuples(index=False, name=None)))
            log.info(f"   ✓ hr.iscci.cinsi: {cur.rowcount} sətir yeniləndi")

    # Yalnız mövcud FİN-ləri saxla (FK qorunur)
    cur.execute("SELECT fin FROM hr.iscci")
    valid_fins = {r[0] for r in cur.fetchall()}
    df_subset = df_subset[df_subset["fin"].isin(valid_fins)]

    # Yalnız INSERT-ə gedən sütunlar
    cols = available
    sql = f"""
        INSERT INTO payroll.emek_haqqi (donem_id, vezife_id, is_mekani_id, {','.join(cols)})
        SELECT %s,
               (SELECT id FROM ref.vezife    WHERE ad = %s),
               (SELECT id FROM ref.is_mekani WHERE ad = %s),
               {','.join(['%s'] * len(cols))}
        ON CONFLICT (donem_id, fin, is_mekani_id) DO UPDATE SET
            brut_eh = EXCLUDED.brut_eh,
            net_eh  = EXCLUDED.net_eh
    """
    count = 0
    for _, row in df_subset.iterrows():
        params = [donem_id, row.get("vezife"), row.get("struktur_bolme")] + \
                 [row.get(c) if pd.notna(row.get(c)) else None for c in cols]
        try:
            cur.execute(sql, params)
            count += 1
        except Exception as e:
            log.warning(f"   ⚠️  Sətir atıldı (FİN={row.get('fin')}): {e}")

    # cemi_tutulmalar avtomatik hesabla
    cur.execute("""
        UPDATE payroll.emek_haqqi
        SET cemi_tutulmalar = COALESCE(gelir_vergisi, 0)
                            + COALESCE(sosial_sigorta, 0)
                            + COALESCE(isszedm, 0)
                            + COALESCE(tibbi_sigorta, 0)
                            + COALESCE("digər_tutulmalar", 0)
        WHERE donem_id = %s
    """, (donem_id,))
    log.info(f"   ✓ cemi_tutulmalar hesablandı (donem_id={donem_id})")
    log.info(f"   ✓ payroll.emek_haqqi: {count} sətir")

def load_tabel(cur, csv_dir: Path, donem_id: int):
    """Tabel CSV-ni yüklə (aylıq xülasə)."""
    csv_path = csv_dir / "tabel.csv"
    if not csv_path.exists():
        log.warning(f"   ⚠️  tabel.csv tapılmadı")
        return

    import pandas as pd
    df = pd.read_csv(csv_path)
    available = [c for c in df.columns if c in [
        "fin","tam_adi","vezife","is_yeri","struktur_bolme",
        "is_gunu_sayi","mezuniyet_gunu","xestelik_gunu","cemi_saat",
        # Mərhələ 1 — yeni sütunlar
        "faktiki_gun","normativ_gun","faktiki_saat","normativ_saat",
    ]]
    df_subset = df[available].copy()

    cur.execute("SELECT fin FROM hr.iscci")
    valid_fins = {r[0] for r in cur.fetchall()}
    df_subset = df_subset[df_subset["fin"].isin(valid_fins)]

    def _int(v):
        return int(v) if pd.notna(v) else None

    def _flt(v):
        return float(v) if pd.notna(v) else None

    count = 0
    for _, row in df_subset.iterrows():
        try:
            cur.execute("""
                INSERT INTO hr.tabel_aylik
                    (donem_id, fin, vezife_id, is_mekani_id, is_yeri, tam_adi,
                     is_gunu_sayi, mezuniyet_gunu, xestelik_gunu, cemi_saat,
                     faktiki_gun, normativ_gun, faktiki_saat, normativ_saat)
                VALUES (%s, %s,
                        (SELECT id FROM ref.vezife WHERE ad = %s),
                        (SELECT id FROM ref.is_mekani WHERE ad = %s),
                        %s, %s, %s, %s, %s, %s,
                        %s, %s, %s, %s)
                ON CONFLICT (donem_id, fin, is_mekani_id) DO UPDATE SET
                    is_gunu_sayi    = EXCLUDED.is_gunu_sayi,
                    mezuniyet_gunu  = EXCLUDED.mezuniyet_gunu,
                    xestelik_gunu   = EXCLUDED.xestelik_gunu,
                    cemi_saat       = EXCLUDED.cemi_saat,
                    faktiki_gun     = EXCLUDED.faktiki_gun,
                    normativ_gun    = EXCLUDED.normativ_gun,
                    faktiki_saat    = EXCLUDED.faktiki_saat,
                    normativ_saat   = EXCLUDED.normativ_saat
            """, (
                donem_id, row.get("fin"),
                row.get("vezife"), row.get("struktur_bolme") or row.get("is_yeri"),
                row.get("is_yeri"), row.get("tam_adi"),
                _int(row.get("is_gunu_sayi")),
                _int(row.get("mezuniyet_gunu")),
                _int(row.get("xestelik_gunu")),
                _flt(row.get("cemi_saat")),
                _int(row.get("faktiki_gun")),
                _int(row.get("normativ_gun")),
                _flt(row.get("faktiki_saat")),
                _flt(row.get("normativ_saat")),
            ))
            count += 1
        except Exception as e:
            log.warning(f"   ⚠️  Tabel sətir atıldı (FİN={row.get('fin')}): {e}")
    log.info(f"   ✓ hr.tabel_aylik: {count} sətir")

def load_tabel_gunluk(cur, csv_dir: Path, donem_id: int, year: int, month: int):
    """
    Tabel CSV-dən günlük status sütunlarını (01_MM_YYYY ... 30_MM_YYYY) oxuyur,
    unpivot edir və payroll.tabel_gunluk cədvəlini doldurur.
    Status kodlarını normalizasiya edir; ədədi dəyərlər (saat sayı) "İ" kimi
    qəbul olunur və saat_sayi sütununa yazılır.
    """
    csv_path = csv_dir / "tabel.csv"
    if not csv_path.exists():
        log.warning(f"   ⚠️  tabel.csv tapılmadı (tabel_gunluk skip)")
        return

    import pandas as pd
    from datetime import date

    df = pd.read_csv(csv_path)

    # Günlük status sütunlarını tap (01_MM_YYYY formatlı)
    day_cols = []
    for col in df.columns:
        parts = col.split("_")
        if len(parts) == 3 and all(p.isdigit() for p in parts):
            try:
                day = int(parts[0])
                col_month = int(parts[1])
                col_year = int(parts[2])
                if 1 <= day <= 31 and col_month == month and col_year == year:
                    day_cols.append((col, day))
            except (ValueError, IndexError):
                continue

    if not day_cols:
        log.warning(f"   ⚠️  Günlük sütunlar tapılmadı (məs. 01_{month:02d}_{year})")
        return

    log.info(f"   📅 Günlük sütunlar tapıldı: {len(day_cols)} gün")

    # Etibarlı status kodları (FK qorunması)
    cur.execute("SELECT kod FROM ref.status_kod")
    valid_status = {r[0] for r in cur.fetchall()}

    # Status normalizasiya xəritəsi (Azərbaycan diakritikası dəstəyi)
    NORMALIZE = {
        "i": "İ", "İ": "İ", "I": "İ",
        "m": "M", "M": "M",
        "x": "X", "X": "X",
        "öm": "ƏZ", "ÖM": "ƏZ", "om": "ƏZ", "OM": "ƏZ",   # ödənişsiz məzuniyyət
        "am": "AM", "AM": "AM",
        "b": "B", "B": "B",
        "gs": "GS", "GS": "GS",
        "ig": "İG", "İG": "İG", "IG": "İG",
        "it": "İT", "İT": "İT", "IT": "İT",
        "ib": "İB", "İB": "İB", "IB": "İB",
        "yb": "YB", "YB": "YB",
        "əz": "ƏZ", "ƏZ": "ƏZ", "ez": "ƏZ", "EZ": "ƏZ",
        "xitam": "Xitam", "Xitam": "Xitam", "XİTAM": "Xitam", "XITAM": "Xitam",
        "tm": "TM", "TM": "TM",
        "e": "E", "E": "E",
        "k": "K", "K": "K",
        "xq": "XQ", "XQ": "XQ",
    }

    def normalize_status(s: str):
        """Status kodunu və saatı qaytarır. (status_kod, saat) → ikisindən biri None ola bilər."""
        s = s.strip()
        if not s:
            return (None, None)
        # Ədəd? — saat sayı, status "İ"
        try:
            saat = float(s.replace(",", "."))
            if 0 < saat <= 24:
                return ("İ", saat)
        except ValueError:
            pass
        # Birbaşa uyğunluq cədvəli
        if s in NORMALIZE:
            return (NORMALIZE[s], None)
        # Birbaşa ref-dədir?
        if s in valid_status:
            return (s, None)
        # Tapılmadı
        return (None, None)

    # FK qorunması üçün etibarlı FİN-lər
    cur.execute("SELECT fin FROM hr.iscci")
    valid_fins = {r[0] for r in cur.fetchall()}

    # Köhnə tabel_gunluk rekordlarını sil (yenidən import üçün)
    cur.execute(
        "DELETE FROM payroll.tabel_gunluk WHERE donem_id = %s",
        (donem_id,)
    )
    log.info(f"   🗑  payroll.tabel_gunluk köhnə rekordlar silindi")

    count = 0
    skipped = 0
    unknown_statuses = {}

    for _, row in df.iterrows():
        fin = row.get("fin")
        if pd.isna(fin) or fin not in valid_fins:
            skipped += 1
            continue

        is_mekani_ad = None
        for key in ("is_mekani_adi", "is_yeri", "struktur_bolme"):
            v = row.get(key)
            if pd.notna(v) and str(v).strip():
                is_mekani_ad = str(v).strip()
                break

        for col_name, day in day_cols:
            status = row.get(col_name)

            if pd.isna(status) or str(status).strip() == "":
                continue

            status_raw = str(status).strip()
            kod, saat = normalize_status(status_raw)

            if kod is None:
                unknown_statuses[status_raw] = unknown_statuses.get(status_raw, 0) + 1
                skipped += 1
                continue

            tarix = date(year, month, day)

            cur.execute("SAVEPOINT sp_gunluk")
            try:
                cur.execute("""
                    INSERT INTO payroll.tabel_gunluk
                        (donem_id, fin, is_mekani_id, tarix, status_kod, saat_sayi)
                    VALUES (%s, %s,
                            (SELECT id FROM ref.is_mekani WHERE ad = %s),
                            %s, %s, %s)
                    ON CONFLICT (donem_id, fin, tarix, is_mekani_id) DO UPDATE SET
                        status_kod = EXCLUDED.status_kod,
                        saat_sayi  = EXCLUDED.saat_sayi
                """, (donem_id, fin, is_mekani_ad, tarix, kod, saat))
                cur.execute("RELEASE SAVEPOINT sp_gunluk")
                count += 1
            except Exception as e:
                cur.execute("ROLLBACK TO SAVEPOINT sp_gunluk")
                log.warning(f"   ⚠️  Günlük sətir atıldı (FİN={fin}, gün={day}, status='{status_raw}'): {e}")
                skipped += 1

    if unknown_statuses:
        top = sorted(unknown_statuses.items(), key=lambda x: -x[1])[:10]
        log.warning(f"   ⚠️  Tanınmayan statuslar: {top}")
    log.info(f"   ✓ payroll.tabel_gunluk: {count} sətir əlavə (skip: {skipped})")

def main():
    parser = argparse.ArgumentParser(description="CSV → PostgreSQL yükləyici")
    parser.add_argument("--year",  type=int, required=True)
    parser.add_argument("--month", type=int, required=True)
    parser.add_argument("--csv-dir", type=str, help="CSV qovluğu")
    args = parser.parse_args()

    period = f"{args.year}_{args.month:02d}"
    csv_dir = Path(args.csv_dir) if args.csv_dir else DATA_CLEAN / period

    if not csv_dir.exists():
        log.error(f"❌ CSV qovluğu yoxdur: {csv_dir}")
        sys.exit(1)

    log.info(f"🚀 Pipeline 03: CSV → PostgreSQL ({period})")
    t0 = time.time()

    conn = get_connection()
    try:
        with conn:
            with conn.cursor() as cur:
                # 1. Dövr yarat
                donem_id = get_or_create_donem(cur, args.year, args.month)
                log.info(f"📅 donem_id = {donem_id} ({args.year}-{args.month:02d})")

                # 2. Reference cədvəllər
                populate_ref_from_csv(cur, csv_dir)

                # 3. İşçilər
                load_iscci(cur)

                # 4. Reyestr
                load_reyestr(cur, donem_id)

                # 5. Əmək haqqı
                load_emek_haqqi(cur, csv_dir, donem_id)

                # 6. Tabel
                load_tabel(cur, csv_dir, donem_id)

                # 7. Tabel günlük (unpivot)
                load_tabel_gunluk(cur, csv_dir, donem_id, args.year, args.month)

        log.info(f"\n✅ Tamamlandı ({time.time()-t0:.1f}s)")
    finally:
        conn.close()

if __name__ == "__main__":
    main()
