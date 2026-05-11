# 🔧 Pipeline yeniləmə — `cemi_tutulmalar` + `tabel_gunluk` populate

> **Claude Code üçün tam tapşırıq sənədi**
> ARTI / Təlim Texnologiyaları Mərkəzi (TTM) · 2026
> Versiya 1.0

---

## 🎯 Tapşırığın xülasəsi

`~/Desktop/TTM_Claude_1/TTM_TAM_Claude/pipeline/python/03_load_to_postgres.py` faylına **2 əlavə düzəliş**:

### Düzəliş 1: `cemi_tutulmalar` avtomatik hesablama
`emek_haqqi` import olunduqdan sonra avtomatik `UPDATE` çağrışı:
```sql
cemi_tutulmalar = gelir_vergisi + sosial_sigorta + isszedm + tibbi_sigorta + digər_tutulmalar
```

### Düzəliş 2: `tabel_gunluk` cədvəlini doldurma
Hazırda **boş** olan `payroll.tabel_gunluk` cədvəlini Tabel Excel-dəki günlük sütunlardan (`01_04_2026`, `02_04_2026`, ... `30_04_2026`) doldurmaq. Wide format → Long format unpivot.

---

## 🔧 Mühit

```
Layihə:        ~/Desktop/TTM_Claude_1/TTM_TAM_Claude/
Pipeline:      ~/Desktop/TTM_Claude_1/TTM_TAM_Claude/pipeline/python/
Hədəf fayl:    pipeline/python/03_load_to_postgres.py
DB:            TTM_TAM_Claude
Aprel period:  donem_id = 18
```

### Cari status

| Cədvəl | Aprel rekord | Problem |
|---|---|---|
| `payroll.emek_haqqi` | 3,328 | ⚠ `cemi_tutulmalar` 100% NULL |
| `payroll.tabel_gunluk` | **0** | ❌ Heç doldurulmur |

### Tabel Excel-də mövcud günlük sütunlar

```
fin, sened_nomresi, tam_adi, struktur_bolme, vezife, is_mekani_adi,
is_yeri, ise_baslama_tarixi,
01_04_2026, 02_04_2026, 03_04_2026, ... 30_04_2026,    ← 30 GÜN
normativ_gun, faktiki_gun, normativ_saat, faktiki_saat,
mezuniyet_gunu, xestelik_gunu, ...
```

### Status kodları (Tabel Excel-də)

- **İ** — İşdə (working)
- **M** — Məzuniyyət
- **X** — Xəstəlik
- **AM** — Analıq məzuniyyəti
- **B** — Bayram
- **GS** — Gəlmədi (səbəbsiz)
- **İG** — İstirahət
- (boş) — heç bir status

---

## 🛠️ ADDIM 1 — Mövcud koda düzəlişlər

Fayl: `~/Desktop/TTM_Claude_1/TTM_TAM_Claude/pipeline/python/03_load_to_postgres.py`

### 1.1 — `cemi_tutulmalar` UPDATE əlavə (sətir 207 ətrafında)

**TAP:** `load_emek_haqqi()` funksiyasında bu sətir:

```python
    log.info(f"   ✓ payroll.emek_haqqi: {count} sətir")
```

**ƏVƏZ ET:**

```python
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
```

⚠ **Diqqət:** `digər_tutulmalar` sütun adında ə hərfi var — quotes (`"`) lazımdır.
Əgər DB-də sütun adı `diger_tutulmalar` (ASCII) kimidirsə, quotes silin.

Yoxlamaq üçün:
```bash
psql -d TTM_TAM_Claude -c "\d payroll.emek_haqqi" | grep -i "tutulma"
```

### 1.2 — Yeni `load_tabel_gunluk()` funksiyası

**TAP:** `load_tabel()` funksiyasının sonu (sətir ~275-də `log.info(f"   ✓ hr.tabel_aylik: {count} sətir")`).

**ONUN ARDINDAN ƏLAVƏ ET (yeni funksiya):**

```python
def load_tabel_gunluk(cur, csv_dir: Path, donem_id: int, year: int, month: int):
    """
    Tabel CSV-dən günlük status sütunlarını (01_MM_YYYY ... 30_MM_YYYY) oxuyur,
    unpivot edir və payroll.tabel_gunluk cədvəlini doldurur.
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
        # 01_04_2026, 02_04_2026, ... formatına uyğun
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
    
    # iscci-yə uyğun fin-ləri saxla (FK)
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
    
    for _, row in df.iterrows():
        fin = row.get("fin")
        if pd.isna(fin) or fin not in valid_fins:
            skipped += 1
            continue
        
        is_mekani_ad = row.get("is_mekani_adi") or row.get("is_yeri")
        
        for col_name, day in day_cols:
            status = row.get(col_name)
            
            # NaN/empty → skip
            if pd.isna(status) or str(status).strip() == "":
                continue
            
            status_str = str(status).strip()
            tarix = date(year, month, day)
            
            try:
                cur.execute("""
                    INSERT INTO payroll.tabel_gunluk
                        (donem_id, fin, is_mekani_id, tarix, status_kod)
                    VALUES (%s, %s,
                            (SELECT id FROM ref.is_mekani WHERE ad = %s),
                            %s, %s)
                    ON CONFLICT (donem_id, fin, tarix) DO UPDATE SET
                        status_kod = EXCLUDED.status_kod
                """, (donem_id, fin, is_mekani_ad, tarix, status_str))
                count += 1
            except Exception as e:
                log.warning(f"   ⚠️  Günlük sətir atıldı (FİN={fin}, gün={day}): {e}")
                skipped += 1
    
    log.info(f"   ✓ payroll.tabel_gunluk: {count} sətir əlavə (skip: {skipped})")
```

### 1.3 — `main()` funksiyasında çağırış

**TAP:** `main()` funksiyasında, mövcud `load_*` çağırışlarından **sonra**:

```python
    log.info(f"   ✓ hr.tabel_aylik: ...")  # bu sonuncu çağırışdır
```

ya da bənzər `load_tabel(cur, csv_dir, donem_id)` çağırışından sonra:

```python
    load_tabel_gunluk(cur, csv_dir, donem_id, args.year, args.month)
```

**Tap edə bilməsən** — main() funksiyasını oxu və `load_tabel(cur, csv_dir, donem_id)` çağırışından sonra `load_tabel_gunluk` çağırışı əlavə et.

**Avtomatik ssenari** (Python script):

```bash
python3 <<'PYEOF'
fp = '/Users/royatalibova/Desktop/TTM_Claude_1/TTM_TAM_Claude/pipeline/python/03_load_to_postgres.py'
with open(fp, 'r') as f:
    content = f.read()

# 1. cemi_tutulmalar UPDATE əlavə (yalnız bir dəfə)
old1 = '            log.warning(f"   ⚠️  Sətir atıldı (FİN={row.get(\'fin\')}): {e}")\n    log.info(f"   ✓ payroll.emek_haqqi: {count} sətir")'

new1 = '''            log.warning(f"   ⚠️  Sətir atıldı (FİN={row.get('fin')}): {e}")
    
    # cemi_tutulmalar avtomatik hesabla
    cur.execute("""
        UPDATE payroll.emek_haqqi
        SET cemi_tutulmalar = COALESCE(gelir_vergisi, 0)
                            + COALESCE(sosial_sigorta, 0)
                            + COALESCE(isszedm, 0)
                            + COALESCE(tibbi_sigorta, 0)
                            + COALESCE(\"digər_tutulmalar\", 0)
        WHERE donem_id = %s
    """, (donem_id,))
    log.info(f"   ✓ cemi_tutulmalar hesablandı (donem_id={donem_id})")
    log.info(f"   ✓ payroll.emek_haqqi: {count} sətir")'''

if 'cemi_tutulmalar avtomatik hesabla' in content:
    print("✓ cemi_tutulmalar artıq əlavə edilib")
elif old1 in content:
    content = content.replace(old1, new1)
    print("✓ cemi_tutulmalar UPDATE əlavə edildi")
else:
    print("⚠ cemi_tutulmalar pattern tapılmadı, manual əlavə lazım")

# 2. load_tabel_gunluk funksiyası əlavə et
new_func = '''

def load_tabel_gunluk(cur, csv_dir, donem_id, year, month):
    """
    Tabel CSV-dən günlük status sütunlarını (01_MM_YYYY ... 30_MM_YYYY) oxuyur,
    unpivot edir və payroll.tabel_gunluk cədvəlini doldurur.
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
        log.warning(f"   ⚠️  Günlük sütunlar tapılmadı")
        return
    
    log.info(f"   📅 Günlük sütunlar tapıldı: {len(day_cols)} gün")
    
    cur.execute("SELECT fin FROM hr.iscci")
    valid_fins = {r[0] for r in cur.fetchall()}
    
    cur.execute(
        "DELETE FROM payroll.tabel_gunluk WHERE donem_id = %s",
        (donem_id,)
    )
    log.info(f"   🗑  payroll.tabel_gunluk köhnə rekordlar silindi")
    
    count = 0
    skipped = 0
    
    for _, row in df.iterrows():
        fin = row.get("fin")
        if pd.isna(fin) or fin not in valid_fins:
            skipped += 1
            continue
        
        is_mekani_ad = row.get("is_mekani_adi") or row.get("is_yeri")
        
        for col_name, day in day_cols:
            status = row.get(col_name)
            
            if pd.isna(status) or str(status).strip() == "":
                continue
            
            status_str = str(status).strip()
            tarix = date(year, month, day)
            
            try:
                cur.execute("""
                    INSERT INTO payroll.tabel_gunluk
                        (donem_id, fin, is_mekani_id, tarix, status_kod)
                    VALUES (%s, %s,
                            (SELECT id FROM ref.is_mekani WHERE ad = %s),
                            %s, %s)
                    ON CONFLICT (donem_id, fin, tarix) DO UPDATE SET
                        status_kod = EXCLUDED.status_kod
                """, (donem_id, fin, is_mekani_ad, tarix, status_str))
                count += 1
            except Exception as e:
                log.warning(f"   ⚠️  Günlük sətir atıldı (FİN={fin}, gün={day}): {e}")
                skipped += 1
    
    log.info(f"   ✓ payroll.tabel_gunluk: {count} sətir əlavə (skip: {skipped})")


'''

if 'def load_tabel_gunluk(' in content:
    print("✓ load_tabel_gunluk artıq mövcuddur")
else:
    # def main() funksiyasından əvvəl əlavə et
    main_pos = content.find('def main():')
    if main_pos > 0:
        content = content[:main_pos] + new_func + content[main_pos:]
        print("✓ load_tabel_gunluk funksiyası əlavə edildi")

# 3. main() funksiyasında çağırış əlavə et
# load_tabel(cur, csv_dir, donem_id) çağırışından sonra
import re
pattern = r'(load_tabel\(cur, csv_dir, donem_id\))'
replacement = r'\1\n        load_tabel_gunluk(cur, csv_dir, donem_id, args.year, args.month)'

if 'load_tabel_gunluk(cur, csv_dir, donem_id' in content:
    print("✓ load_tabel_gunluk çağırışı artıq əlavə edilib")
else:
    new_content = re.sub(pattern, replacement, content, count=1)
    if new_content != content:
        content = new_content
        print("✓ load_tabel_gunluk çağırışı main()-də əlavə edildi")
    else:
        print("⚠ load_tabel(cur, csv_dir, donem_id) pattern tapılmadı")

# Faylı yaz
with open(fp, 'w') as f:
    f.write(content)

print("\n✅ 03_load_to_postgres.py yeniləndi")
PYEOF
```

---

## 🛠️ ADDIM 2 — Cari Aprel-i yenidən import et

İndi yenilənmiş pipeline-ı işə sal:

```bash
cd ~/Desktop/TTM_Claude_1/TTM_TAM_Claude

# Yeni pipeline ilə Aprel yenidən
python3 pipeline/python/orchestrator.py --year 2026 --month 4 2>&1 | tee /tmp/import_apr_v2.log
```

Bu, **mövcud Aprel rekordlarını yeniləyəcək** (ON CONFLICT DO UPDATE) və `tabel_gunluk`-u doldurmuş olacaq.

---

## 🛠️ ADDIM 3 — Yoxlama

```bash
psql -d TTM_TAM_Claude <<'EOSQL'
\echo '════════════════════════════════════════════════════'
\echo '  APREL 2026 — TAM YOXLAMA'
\echo '════════════════════════════════════════════════════'

\echo ''
\echo '── 1. Cədvəl rekordları ──'
SELECT 'tabel_gunluk' AS cedvel, COUNT(*) FROM payroll.tabel_gunluk WHERE donem_id=18
UNION ALL SELECT 'tabel_aylik', COUNT(*) FROM hr.tabel_aylik WHERE donem_id=18
UNION ALL SELECT 'emek_haqqi', COUNT(*) FROM payroll.emek_haqqi WHERE donem_id=18
UNION ALL SELECT 'reyestr', COUNT(*) FROM hr.reyestr WHERE donem_id=18
ORDER BY cedvel;

\echo ''
\echo '── 2. cemi_tutulmalar doldurulmuşdur? ──'
SELECT 
  COUNT(*) AS umumi,
  COUNT(cemi_tutulmalar) AS dolu,
  COUNT(*) - COUNT(cemi_tutulmalar) AS NULL_say
FROM payroll.emek_haqqi WHERE donem_id = 18;

\echo ''
\echo '── 3. Aprel KPI-ləri (yenidən) ──'
SELECT 
  COUNT(DISTINCT fin) AS isci_sayi,
  ROUND(SUM(brut_eh)::numeric, 2) AS cemi_brut,
  ROUND(SUM(cemi_tutulmalar)::numeric, 2) AS cemi_tutulma,
  ROUND(SUM(net_eh)::numeric, 2) AS cemi_net,
  ROUND((SUM(cemi_tutulmalar)/NULLIF(SUM(brut_eh),0)*100)::numeric, 2) AS yuk_faiz
FROM payroll.emek_haqqi WHERE donem_id = 18;

\echo ''
\echo '── 4. tabel_gunluk paylanması ──'
SELECT 
  status_kod,
  COUNT(*) AS gun_sayi
FROM payroll.tabel_gunluk
WHERE donem_id = 18
GROUP BY status_kod
ORDER BY gun_sayi DESC;

\echo ''
\echo '── 5. tabel_gunluk: işçi-gün cəmi ──'
SELECT 
  COUNT(*) AS umumi_qeyd,
  COUNT(DISTINCT fin) AS isci_sayi,
  COUNT(DISTINCT tarix) AS gun_sayi,
  MIN(tarix) AS ilk_gun,
  MAX(tarix) AS son_gun
FROM payroll.tabel_gunluk
WHERE donem_id = 18;
EOSQL
```

---

## ✅ Gözlənilən nəticələr

| Yoxlama | Gözlənilir |
|---|---|
| 1. Cədvəl rekordları | tabel_gunluk: ~70,000-100,000 (3328 işçi × 30 gün) |
| 2. cemi_tutulmalar dolu | NULL_say = 0 |
| 3. KPI yuk_faiz | 13-16% arası dəyər |
| 4. Status paylanması | İ ən çox, sonra İG (istirahət), M, X |
| 5. Tarix aralığı | 2026-04-01 → 2026-04-30 |

---

## 🆘 Mümkün problemlər və həllər

### Problem 1: `tabel_gunluk` cədvəli mövcud deyil

Yoxla:
```bash
psql -d TTM_TAM_Claude -c "\d payroll.tabel_gunluk"
```

Tapılmasa, `06_payroll_tables.sql`-i icra et:
```bash
psql -d TTM_TAM_Claude -f ~/Desktop/TTM_Claude_1/TTM_TAM_Claude/sql/06_payroll_tables.sql
```

### Problem 2: UNIQUE constraint xətası `tabel_gunluk`-də

Cədvəldə `(donem_id, fin, tarix)` üçün UNIQUE indeks yoxdursa, ON CONFLICT işləməyəcək.

Yoxla:
```bash
psql -d TTM_TAM_Claude -c "
SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'payroll' AND tablename = 'tabel_gunluk';
"
```

Yoxdursa, əlavə et:
```bash
psql -d TTM_TAM_Claude -c "
CREATE UNIQUE INDEX IF NOT EXISTS uq_tabel_gunluk_donem_fin_tarix
ON payroll.tabel_gunluk (donem_id, fin, tarix);
"
```

### Problem 3: `digər_tutulmalar` sütun adı

Əgər DB-də `diger_tutulmalar` (ASCII) olarsa:
```python
# Quotes silin:
COALESCE(diger_tutulmalar, 0)
```

### Problem 4: Status_kod çox uzun

Əgər `status_kod` sütunu VARCHAR(2) idisə, lakin Excel-də uzun status varsa (məs. "İG_5"), constraint xətası olar.

Yoxla:
```bash
psql -d TTM_TAM_Claude -c "
SELECT character_maximum_length 
FROM information_schema.columns
WHERE table_schema='payroll' AND table_name='tabel_gunluk' AND column_name='status_kod';
"
```

Lazımdırsa genişləndir:
```sql
ALTER TABLE payroll.tabel_gunluk ALTER COLUMN status_kod TYPE VARCHAR(10);
```

---

## 📊 Niyə bu yanaşma faydalıdır

| Üstünlük | İzah |
|---|---|
| **Avtomatik** | Hər import-da `cemi_tutulmalar` və `tabel_gunluk` doldurulur |
| **Idempotent** | ON CONFLICT DO UPDATE — çoxsaylı icra problemi yaratmır |
| **Geriyə uyğun** | Mövcud kod strukturunu pozmur, yalnız əlavə edir |
| **Hesabatlar üçün** | `tabel_gunluk` sayəsində günlük statistika, DSMF müavinət hesabatları, məhkəmə tutulmaları üçün lazım olan səviyyədə data var |

---

**Hazırlandı:** 2026 · ARTI · Təlim Texnologiyaları Mərkəzi (TTM)
**Versiya:** 1.0 — `cemi_tutulmalar` + `tabel_gunluk` populate
