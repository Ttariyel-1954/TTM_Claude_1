"""
═══════════════════════════════════════════════════════════
01_excel_to_csv.py
Excel fayllarını oxuyur, sütun adlarını normalize edir,
təmiz CSV fayllar yaradır.
═══════════════════════════════════════════════════════════
"""
import re
import sys
import argparse
from pathlib import Path
import pandas as pd
from unidecode import unidecode

from config import DATA_INPUT, DATA_CLEAN, FILE_PATTERNS, get_logger

log = get_logger("excel_to_csv")

# ═══════════════════════════════════════════════════════════
# Sütun ad lüğəti — Azərbaycan başlıqdan SQL adına
# ═══════════════════════════════════════════════════════════
COLUMN_MAP = {
    # Reyestr (Cədvəl 1)
    "Fayl":                             "_fayl_sil",
    "Müqavilənin növü":                 "muqavile_novu",
    "Sənədin nömrəsi":                  "sened_nomresi",
    "Sənədin tipi":                     "sened_tipi",
    "Müqavilənin statusu":              "muqavile_statusu",
    "İşçinin aylıq əmək haqqı":         "ayliq_emek_haqqi",
    "Vəzifənin adı":                    "vezife",
    "Əsas müqavilənin başlama tarixi":  "esas_muqavile_baslama_tarixi",
    "Müqavilənin bağlanma tarixi ":     "muqavile_baglanma_tarixi",
    "Müqavilənin bağlanma tarixi":      "muqavile_baglanma_tarixi",
    "İşçinin işə başlama tarixi":       "ise_baslama_tarixi",
    "Müqavilənin bitmə tarixi ":        "muqavile_bitme_tarixi",
    "Müqavilənin bitmə tarixi":         "muqavile_bitme_tarixi",
    "Müqavilə novu":                    "muqavile_novu",
    "Sənəd nömrəsi":                    "sened_nomresi",
    "Sənəd tipi":                       "sened_tipi",
    "Daxilolma tarixi":                 "daxilolma_tarixi",
    "Müqavilə statusu":                 "muqavile_statusu",
    "FİN":                              "fin",
    "FIN":                              "fin",
    "SSN":                              "ssn",
    "Doğum tarixi":                     "dogum_tarixi",
    "Tam adı":                          "tam_adi",
    "Aylıq əmək haqqı":                 "ayliq_emek_haqqi",
    "Ölçü":                             "olcu",
    "Vəzifə":                           "vezife",
    "Vəzifəsi":                         "vezife",
    "Əsas müqavilə başlama tarixi":     "esas_muqavile_baslama_tarixi",
    "Müqavilə bağlanma tarixi":         "muqavile_baglanma_tarixi",
    "İşə başlama tarixi":               "ise_baslama_tarixi",
    "Müqavilə bitmə tarixi":            "muqavile_bitme_tarixi",
    "Etibarlılıq statusu":              "etibarliliq_statusu",
    "Struktur bölmə":                   "struktur_bolme",
    "Müqavilə tipi":                    "muqavile_tipi",
    # Tabel (Cədvəl 2)
    "FİN KOD":                          "fin",
    "FIN KOD":                          "fin",
    "Sənədin nömrəsi və ya əvəzetmə":   "sened_nomresi",
    "Adı, soyadı, ata adı":             "tam_adi",
    "Struktur vahidinin adı":           "struktur_bolme",
    "Vəzifə və peşələrin adları":       "vezife",
    "İş məkanı":                        "is_mekani_adi",
    "Əsas/Əlavəiş":                     "is_yeri",
    "Əsas/Əlavə iş":                    "is_yeri",
    "işə başlama tarixi":               "ise_baslama_tarixi",
    "S/S":                              "_ss_sil",
    "İş yeri":                          "is_yeri",
    "İş günü sayı":                     "is_gunu_sayi",
    "Məzuniyyət günü":                  "mezuniyet_gunu",
    "Xəstəlik günü":                    "xestelik_gunu",
    "Cəmi saat":                        "cemi_saat",
    # Əmək haqqı (Cədvəl 3)
    "Kod":                              "kod",
    "№":                                "no",
    "  Adı, Soyadı, Ata adı":           "tam_adi",
    "Adı, Soyadı, Ata adı":             "tam_adi",
    "Şöbə":                             "struktur_bolme",
    "Vəzifəsi":                         "vezife",
    "Işə girmə tarixi":                 "ise_girme_tarixi",
    "İşə girmə tarixi":                 "ise_girme_tarixi",
    "İşdən çıxma tarixi":               "isden_cixma_tarixi",
    "Cinsi":                            "cinsi",
    "İş yeri (Əsas/Əlavə)":             "is_yeri",
    "İş yeri Əsas/Əlavə":               "is_yeri",
    "İş yeri (əsas, əlavə)":            "is_yeri",
    "İş yeri":                          "is_yeri",
    "Baza Ə/H":                         "tarif_emek_haqqi",
    "Əmək haqqı":                       "brut_eh",
    "Məhkəmə tutulması (%/AZN)":        "mehkeme_tutulmasi",
    "Fəhə - Qulluqçu (İ - M)":          "_fehe_qulluqcu_sil",
    "Bank kodu":                        "bank_kodu",
    "Hesab nömrəsi":                    "hesab_nomresi",
    "Tarif əmək haqqı":                 "tarif_emek_haqqi",
    "İşlədiyi gün":                     "isledigi_gun",
    "Saat sayı":                        "saat_sayi",
    "Brüt əmək haqqı":                  "brut_eh",
    "Brüt EH":                          "brut_eh",
    "Müsavi EH":                        "musavi_eh",
    "Əlavə EH":                         "elave_eh",
    "Mükafat":                          "mukafat",
    "Gəlir vergisi":                    "gelir_vergisi",
    "İşsizlikdən sığorta":              "isszedm",
    "Sosial sığorta":                   "sosial_sigorta",
    "Tibbi sığorta":                    "tibbi_sigorta",
    "Digər tutulmalar":                 "digər_tutulmalar",
    "Cəmi tutulmalar":                  "cemi_tutulmalar",
    "Net əmək haqqı":                   "net_eh",
    "Net EH":                           "net_eh",

    # Əmək haqqı (Cədvəl 3) — yeni sütunlar (Mərhələ 1)
    # — Excel-dəki dəqiq başlıqlar
    "Mükafat (Daimi olmayan)":              "mukafat",
    "Orta Ə/H saxlanan":                    "orta_eh_saxlanan",
    "Xəstəlik müavinəti -Şirkət tərəfindən":"xestelik_3_gun",
    "Xəstəlik müvinəti - DSMF tərəfindən":  "xestelik_14_gun",
    "Əlavə işinin icrasına görə":           "elave_is_icrasi",
    "Məzuniyyət kompensasiyası/Son Haqq Hesab": "mez_kompensasiya",
    "Cəmi hesablanıb":                      "cemi_hesablanib",
    "Məhkəmə (icra)":                       "mehkeme_icra",
    "Bankla ödənən məbləğ":                 "bankla_odenen",
    "Qalıq borc":                           "qaliq_borc",
    "Hesablanmış vergi (Cəm)":              "gelir_vergisi",
    "DSMF (%3)":                            "sosial_sigorta",
    "İşsizlikdən sığorta (0.5%)":           "isszedm",
    "Tibbi sığorta (2 %)":                  "tibbi_sigorta",
    "Net ə/h":                              "net_eh",
    "O cümlədən : \nDövlət büdcəsindən maliyyələşən GROSS ƏH": "budce_meblegi",
    # — Sinonimlər
    "Cəmi hesablanmışdır":                  "cemi_hesablanib",
    "Cəmi hesablanmış":                     "cemi_hesablanib",
    "Məhkəmə icrası":                       "mehkeme_icra",
    "İcra məbləği":                         "mehkeme_icra",
    "Əlavə iş icrası":                      "elave_is_icrasi",
    "Əlavə işin icrası":                    "elave_is_icrasi",
    "Orta əmək haqqı saxlanılan":           "orta_eh_saxlanan",
    "Orta ƏH (saxlanılan)":                 "orta_eh_saxlanan",
    "Orta ƏH saxlanılan":                   "orta_eh_saxlanan",
    "Məzuniyyət kompensasiyası":            "mez_kompensasiya",
    "Məzuniyyət kompensasiyası, son haqq-hesab": "mez_kompensasiya",
    "Xəstəlik müavinəti şirkət tərəfindən": "xestelik_3_gun",
    "Xəstəlik müavinəti DSMF tərəfindən":   "xestelik_14_gun",
    "Xəstəlik (3 gün)":                     "xestelik_3_gun",
    "Xəstəlik 3 gün":                       "xestelik_3_gun",
    "Xəstəlik (14 gün)":                    "xestelik_14_gun",
    "Xəstəlik 14 gün":                      "xestelik_14_gun",
    "Kassa məbləği":                        "kassa_meblegi",
    "Kassa":                                "kassa_meblegi",
    "Bankla ödənən":                        "bankla_odenen",
    "Banka köçürülən":                      "bankla_odenen",
    "Banka köçürülmüş":                     "bankla_odenen",
    "İşçi borcu":                           "qaliq_borc",
    "Büdcə məbləği":                        "budce_meblegi",
    "Büdcədən":                             "budce_meblegi",
    "Dövlət büdcəsindən maliyyələşən GROSS ƏH": "budce_meblegi",

    # Tabel (Cədvəl 2) — yeni sütunlar (Mərhələ 1)
    "Faktiki iş günü":                  "faktiki_gun",
    "Faktiki gün":                      "faktiki_gun",
    "Faktiki günü":                     "faktiki_gun",
    "Normativ iş günü":                 "normativ_gun",
    "Normativ gün":                     "normativ_gun",
    "Norma günü":                       "normativ_gun",
    "Faktiki saat":                     "faktiki_saat",
    "Faktiki iş saatı":                 "faktiki_saat",
    "Normativ saat":                    "normativ_saat",
    "Normativ iş saatı":                "normativ_saat",
    "Norma saatı":                      "normativ_saat",
    "Xəstəlik günləri":                 "xestelik_gunu",
    "Əmək məzuniyyəti":                 "mezuniyet_gunu",
}

def normalize_column(name: str) -> str:
    """Sütun adını SQL formatına çevir."""
    name = str(name).strip()
    if name in COLUMN_MAP:
        return COLUMN_MAP[name]
    # Lüğətdə yoxdursa - avtomatik normalize
    n = unidecode(name).lower()
    n = re.sub(r"[^a-z0-9]+", "_", n).strip("_")
    return n

def detect_file_type(filename: str) -> str:
    """Fayl adına görə tipini müəyyən et."""
    fname = str(filename).lower()
    for ftype, patterns in FILE_PATTERNS.items():
        if any(p.lower() in fname for p in patterns):
            return ftype
    return "naməlum"

def excel_to_csv(input_path: Path, output_path: Path, file_type: str) -> dict:
    """Bir Excel faylını CSV-yə çevirir."""
    log.info(f"📄 {input_path.name} oxunur...")

    # Bütün sheet-ləri oxu
    xl = pd.ExcelFile(input_path)
    log.info(f"   Sheet-lər: {xl.sheet_names}")

    # Birinci sheet-i götür
    df = pd.read_excel(input_path, sheet_name=0, dtype=str)

    # Boş sətirləri sil
    df = df.dropna(how="all")

    # Sütun adlarını normalize et
    original_cols = list(df.columns)
    df.columns = [normalize_column(c) for c in df.columns]
    
    # Yararsız sütunları sil (unnamed_N və ya tam boş olanlar)
    # Mərhələ 1 — yeni tabel sütunları əksər ay tam boş olur (istisna gün uçotu);
    # bunları silməyib NaN olaraq saxlayırıq ki, DB-də sütun olsun
    KEEP_EVEN_IF_EMPTY = {"mezuniyet_gunu", "xestelik_gunu", "digər_gunler",
                          "kassa_meblegi", "qaliq_borc", "mukafat",
                          "elave_is_icrasi", "orta_eh_saxlanan",
                          "mez_kompensasiya", "xestelik_3_gun", "xestelik_14_gun"}
    drop_cols = [c for c in df.columns
                 if c.startswith("unnamed_")
                 or c in ("_fayl_sil", "_ss_sil", "_fehe_qulluqcu_sil")
                 or c.strip() == ""
                 or (df[c].isna().all() and c not in KEEP_EVEN_IF_EMPTY)]
    if drop_cols:
        log.info(f"   ⚠ Yararsız sütunlar silinir: {drop_cols}")
        df = df.drop(columns=drop_cols)
    
    log.info(f"   Sütunlar ({len(df.columns)}): {list(df.columns)[:5]}...")

    # Tarix sütunlarını parse et
    date_columns = [c for c in df.columns if "tarix" in c]
    for col in date_columns:
        df[col] = pd.to_datetime(df[col], errors="coerce", dayfirst=True)

    # Rəqəmsal sütunlar
    numeric_cols = [
        "ayliq_emek_haqqi", "tarif_emek_haqqi", "brut_eh", "net_eh",
        "musavi_eh", "elave_eh", "mukafat", "gelir_vergisi",
        "sosial_sigorta", "tibbi_sigorta", "isszedm", "digər_tutulmalar",
        "cemi_tutulmalar", "saat_sayi", "cemi_saat",
        "is_gunu_sayi", "isledigi_gun", "mezuniyet_gunu", "xestelik_gunu",
        # Mərhələ 1 — yeni sütunlar
        "cemi_hesablanib", "mehkeme_tutulmasi", "mehkeme_icra",
        "elave_is_icrasi", "orta_eh_saxlanan", "mez_kompensasiya",
        "xestelik_3_gun", "xestelik_14_gun",
        "kassa_meblegi", "bankla_odenen", "qaliq_borc", "budce_meblegi",
        "faktiki_gun", "normativ_gun", "faktiki_saat", "normativ_saat",
    ]
    for col in numeric_cols:
        if col in df.columns:
            # Vergül -> nöqtə, boşluqları sil
            df[col] = df[col].astype(str).str.replace(",", ".").str.replace(" ", "")
            df[col] = pd.to_numeric(df[col], errors="coerce")

    # CSV yaz (UTF-8 BOM ilə Excel-də düzgün açılır)
    df.to_csv(output_path, index=False, encoding="utf-8")

    return {
        "fayl": input_path.name,
        "tip": file_type,
        "sutun_sayi": len(df.columns),
        "satir_sayi": len(df),
        "csv_yolu": str(output_path),
    }

def process_folder(input_dir: Path, output_dir: Path) -> list:
    """Bir qovluqdakı bütün Excel fayllarını işlə."""
    input_dir = Path(input_dir)
    output_dir = Path(output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)

    excel_files = sorted([f for f in input_dir.glob("*.xlsx") if not f.name.startswith("~")])

    if not excel_files:
        log.error(f"❌ {input_dir} qovluğunda Excel fayl tapılmadı")
        return []

    log.info(f"📁 {input_dir.name}: {len(excel_files)} fayl tapıldı")
    results = []

    for excel_file in excel_files:
        ftype = detect_file_type(excel_file.name)
        if ftype == "naməlum":
            log.warning(f"   ⚠️  {excel_file.name} - tip tanınmadı, ötürülür")
            continue

        csv_path = output_dir / f"{ftype}.csv"
        res = excel_to_csv(excel_file, csv_path, ftype)
        results.append(res)
        log.info(f"   ✅ {ftype}: {res['satir_sayi']} sətir → {csv_path.name}")

    return results

def main():
    parser = argparse.ArgumentParser(description="Excel → CSV çeviricisi")
    parser.add_argument("--year",  type=int, required=True, help="İl (məs: 2026)")
    parser.add_argument("--month", type=int, required=True, help="Ay (1-12)")
    parser.add_argument("--input-dir",  type=str, help="Excel faylların qovluğu")
    parser.add_argument("--output-dir", type=str, help="CSV çıxış qovluğu")
    args = parser.parse_args()

    period = f"{args.year}_{args.month:02d}"
    input_dir  = Path(args.input_dir)  if args.input_dir  else DATA_INPUT  / period
    output_dir = Path(args.output_dir) if args.output_dir else DATA_CLEAN  / period

    log.info(f"🚀 Pipeline 01: Excel → CSV ({period})")
    log.info(f"   Giriş:  {input_dir}")
    log.info(f"   Çıxış:  {output_dir}")

    results = process_folder(input_dir, output_dir)

    if not results:
        log.error("❌ Heç bir fayl işlənmədi")
        sys.exit(1)

    log.info(f"\n✅ Tamamlandı: {len(results)} fayl işləndi")
    for r in results:
        log.info(f"   • {r['tip']:15} {r['satir_sayi']:>6} sətir, {r['sutun_sayi']:>3} sütun")

if __name__ == "__main__":
    main()
