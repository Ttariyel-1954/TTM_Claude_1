# 🎯 TTM_TAM_Claude — Schema Genişləndirilməsi və Offline Agent Yenilənməsi

> **Claude Code üçün tam tapşırıq sənədi**
> ARTI / Təlim Texnologiyaları Mərkəzi · 2026
> Müəllif: Tariyel Talıbov · Versiya 1.0

---

## 📋 İcra xülasəsi

Bu sənəd **iki əlaqəli mərhələdən** ibarət bir vəzifədir:

| Mərhələ | Məqsəd | Müddət |
|---------|--------|--------|
| **MƏRHƏLƏ 1** | `TTM_TAM_Claude` bazasını 18 yeni sütunla genişləndir + 4 ayı yenidən yüklə | ~30 dəq |
| **MƏRHƏLƏ 2** | Offline agenti yeni zəngin bazaya bağla, ay/kvartal seçici, 8 Az qanunvericilik sorğusu | ~60 dəq |

**Ümumi nəticə:** Tariyel müəllim brauzer açanda 4 ay üçün (Yan-Aprel 2026) bütün analitika + DSMF/Vergi/ƏM hesabatları interaktiv işləyəcək.

---

## 🔧 Mühit (Tariyels-MacBook-Pro)

```
İstifadəçi:        royatalibova
PostgreSQL:        17 (Homebrew, Apple Silicon)
                   /opt/homebrew/opt/postgresql@17/bin/psql
Python:            3.14
                   /opt/homebrew/opt/python@3.14/bin/python3.14
Shell:             bash (~/.bash_profile)
DB superuser:      royatalibova (parolsuz, peer auth)
DB adı (yeni):     TTM_TAM_Claude (4 aylıq tam baza)
DB adı (köhnə):    TTM_Claude (yalnız aprel — REFERENCE OLARAQ qalır)
```

### Layihə qovluqları

```
~/Desktop/TTM_Claude_1/
├── TTM_TAM_Claude/                      # Yeni stack (backend+frontend+pipeline)
│   ├── backend/                          # Node.js API (port 4000)
│   ├── frontend/                         # React (port 5173)
│   ├── pipeline/python/                  # ETL skriptləri
│   │   ├── 01_excel_to_csv.py            # ⚠ MƏRHƏLƏ 1-də DƏYİŞİR
│   │   ├── 02_create_database.py
│   │   ├── 03_load_to_postgres.py        # ⚠ MƏRHƏLƏ 1-də DƏYİŞİR
│   │   └── config.py
│   ├── sql/                              # ⚠ MƏRHƏLƏ 1-də DƏYİŞİR
│   │   ├── 06_payroll_tables.sql
│   │   ├── 05_hr_tables.sql
│   │   └── 08_triggers_functions.sql
│   ├── scripts/setup.sh, start.sh, make_db.sh
│   ├── data/input/2026_{01,02,03,04}/    # Excel inputlar (4 qovluq)
│   ├── data/clean/2026_{01,02,03,04}/    # CSV-lər
│   └── logs/                             # Pipeline log-ları

~/Desktop/TTM_claude/                    # KÖHNƏ — toxunma!
├── agents/offline/                       # ⚠ MƏRHƏLƏ 2-də YENİ QOVLUĞA KOPYALANIR
│   ├── app.R
│   ├── R/{db,queries,charts,server_helpers,theme,ui_helpers}.R
│   ├── start.sh
│   └── www/
└── agents/online_api/                    # Toxunma
```

### Yeni qovluq — MƏRHƏLƏ 2 üçün

```
~/Desktop/TTM_Claude_1/Offline_Agent/    # ✨ YENİ — köhnəni kopyala, yenilə
```

---

## 🗄️ Mövcud schema (genişləndirmədən əvvəl)

### `payroll.emek_haqqi` — 23 sütun

```
id, donem_id, fin, vezife_id, is_mekani_id, tam_adi, bank_kodu, hesab_nomresi,
tarif_emek_haqqi, is_gunu_sayi, isledigi_gun, saat_sayi,
brut_eh, musavi_eh, elave_eh, mukafat,
gelir_vergisi, isszedm, sosial_sigorta, tibbi_sigorta,
digər_tutulmalar, cemi_tutulmalar, net_eh, yaradilma
```

### `hr.tabel_aylik` — 13 sütun

```
id, donem_id, fin, vezife_id, is_mekani_id, is_yeri, tam_adi,
is_gunu_sayi, mezuniyet_gunu, xestelik_gunu, digər_gunler, cemi_saat, yaradilma
```

### Mövcud məlumat (4 ay)

| Period | reyestr | emek_haqqi | tabel_aylik |
|--------|---------|-----------|-------------|
| Yanvar | 3628 | 3277 | 3289 |
| Fevral | 3648 | 3302 | 3315 |
| Mart | (qoy mövcud) | (qoy mövcud) | (qoy mövcud) |
| Aprel | (qoy mövcud) | (qoy mövcud) | (qoy mövcud) |

---

## ═══════════════════════════════════════════════════════════════════
## MƏRHƏLƏ 1 — Schema genişləndirilməsi və yenidən yükləmə
## ═══════════════════════════════════════════════════════════════════

### 1.1. Yeni 18 sütun siyahısı

#### `payroll.emek_haqqi`-yə əlavə olunacaq 14 sütun:

| # | Sütun | Tip | Açıqlama |
|---|-------|-----|----------|
| 1 | `cemi_hesablanib` | NUMERIC(12,2) | Brut + əlavələr (köhnə nomenklatura, sinonim) |
| 2 | `mehkeme_tutulmasi` | NUMERIC(12,2) | Məhkəmə qərarı ilə tutulan |
| 3 | `mehkeme_icra` | NUMERIC(12,2) | İcra məbləği (cərimə, kreditor borcu) |
| 4 | `elave_is_icrasi` | NUMERIC(12,2) | Əlavə iş üçün ödəniş |
| 5 | `orta_eh_saxlanan` | NUMERIC(12,2) | Saxlanmış orta əmək haqqı (xəstəlik, məzuniyyət) |
| 6 | `mez_kompensasiya` | NUMERIC(12,2) | Məzuniyyət kompensasiyası (işdən çıxma) |
| 7 | `xestelik_3_gun` | NUMERIC(12,2) | İlk 3 gün xəstəlik müavinəti (şirkət) |
| 8 | `xestelik_14_gun` | NUMERIC(12,2) | 4-14 gün xəstəlik müavinəti (DSMF) |
| 9 | `kassa_meblegi` | NUMERIC(12,2) | Nağd ödənilən məbləğ |
| 10 | `bankla_odenen` | NUMERIC(12,2) | Bank köçürməsi məbləği |
| 11 | `qaliq_borc` | NUMERIC(12,2) | İşçinin şirkətə qalan borcu |
| 12 | `is_yeri` | VARCHAR(50) | Əsas/əlavə (eh-də ayrıca) |
| 13 | `struktur_bolme` | VARCHAR(200) | Şöbə/bölmə adı (eh-də ayrıca) |
| 14 | `budce_meblegi` | NUMERIC(12,2) | Büdcədən maliyyələşən hissə |

#### `hr.tabel_aylik`-ə əlavə olunacaq 4 sütun:

| # | Sütun | Tip | Açıqlama |
|---|-------|-----|----------|
| 15 | `faktiki_gun` | INTEGER | Faktiki işlədiyi gün sayı |
| 16 | `normativ_gun` | INTEGER | Norma günü (məs., 22) |
| 17 | `faktiki_saat` | NUMERIC(7,2) | Faktiki işlədiyi saat |
| 18 | `normativ_saat` | NUMERIC(7,2) | Norma saatı (məs., 168) |

---

### 1.2. ADDIM 1 — SQL migration (yeni sütunları əlavə et)

Yeni fayl yarat: `sql/11_schema_genislendirilmesi.sql`

```sql
-- ═══════════════════════════════════════════════════════════════
-- TTM_TAM_Claude — Schema genişləndirilməsi
-- Mərhələ 1: 18 yeni sütun (payroll.emek_haqqi + hr.tabel_aylik)
-- ═══════════════════════════════════════════════════════════════

-- payroll.emek_haqqi-yə 14 yeni sütun
ALTER TABLE payroll.emek_haqqi 
    ADD COLUMN IF NOT EXISTS cemi_hesablanib    NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS mehkeme_tutulmasi  NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS mehkeme_icra       NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS elave_is_icrasi    NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS orta_eh_saxlanan   NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS mez_kompensasiya   NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS xestelik_3_gun     NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS xestelik_14_gun    NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS kassa_meblegi      NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS bankla_odenen      NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS qaliq_borc         NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS is_yeri            VARCHAR(50),
    ADD COLUMN IF NOT EXISTS struktur_bolme     VARCHAR(200),
    ADD COLUMN IF NOT EXISTS budce_meblegi      NUMERIC(12,2);

-- hr.tabel_aylik-ə 4 yeni sütun
ALTER TABLE hr.tabel_aylik 
    ADD COLUMN IF NOT EXISTS faktiki_gun     INTEGER,
    ADD COLUMN IF NOT EXISTS normativ_gun    INTEGER,
    ADD COLUMN IF NOT EXISTS faktiki_saat    NUMERIC(7,2),
    ADD COLUMN IF NOT EXISTS normativ_saat   NUMERIC(7,2);

-- İndekslər (analitika sürəti üçün)
CREATE INDEX IF NOT EXISTS idx_emek_haqqi_mehkeme ON payroll.emek_haqqi(mehkeme_tutulmasi) WHERE mehkeme_tutulmasi > 0;
CREATE INDEX IF NOT EXISTS idx_emek_haqqi_borc    ON payroll.emek_haqqi(qaliq_borc) WHERE qaliq_borc > 0;
CREATE INDEX IF NOT EXISTS idx_emek_haqqi_kassa   ON payroll.emek_haqqi(kassa_meblegi) WHERE kassa_meblegi > 0;
CREATE INDEX IF NOT EXISTS idx_emek_haqqi_isyeri  ON payroll.emek_haqqi(is_yeri);
CREATE INDEX IF NOT EXISTS idx_emek_haqqi_struktur ON payroll.emek_haqqi(struktur_bolme);

-- Yoxlama
SELECT 
    table_schema || '.' || table_name AS cedvel,
    column_name,
    data_type,
    character_maximum_length AS max_uzunluq
FROM information_schema.columns
WHERE (table_schema = 'payroll' AND table_name = 'emek_haqqi')
   OR (table_schema = 'hr' AND table_name = 'tabel_aylik')
ORDER BY table_schema, table_name, ordinal_position;
```

**İcra:**

```bash
psql -d TTM_TAM_Claude -f ~/Desktop/TTM_Claude_1/TTM_TAM_Claude/sql/11_schema_genislendirilmesi.sql
```

**Gözlənilən nəticə:** `payroll.emek_haqqi` artıq 37 sütun (23+14), `hr.tabel_aylik` 17 sütun (13+4).

---

### 1.3. ADDIM 2 — `01_excel_to_csv.py` yenilə

Mövcud `COLUMN_MAP` lüğətinə **yeni mətni başlıqları** əlavə et və **drop_cols** logic-ini dəyişdir ki, bu sütunlar saxlanılsın:

#### Açılı: `pipeline/python/01_excel_to_csv.py`

`COLUMN_MAP` lüğətinə **Əmək haqqı (Cədvəl 3)** bölməsində bu girişləri əlavə et:

```python
    # Əmək haqqı (Cədvəl 3) - yeni sütunlar
    "Cəmi hesablanmışdır":              "cemi_hesablanib",
    "Cəmi hesablanıb":                  "cemi_hesablanib",
    "Məhkəmə tutulması (%/AZN)":        "mehkeme_tutulmasi",
    "Məhkəmə tutulması":                "mehkeme_tutulmasi",
    "Məhkəmə icrası":                   "mehkeme_icra",
    "İcra məbləği":                     "mehkeme_icra",
    "Əlavə iş icrası":                  "elave_is_icrasi",
    "Əlavə işin icrası":                "elave_is_icrasi",
    "Orta əmək haqqı saxlanılan":       "orta_eh_saxlanan",
    "Orta ƏH (saxlanılan)":             "orta_eh_saxlanan",
    "Məzuniyyət kompensasiyası":        "mez_kompensasiya",
    "Məzuniyyət kompensasiyası, son haqq-hesab": "mez_kompensasiya",
    "Xəstəlik (3 gün)":                 "xestelik_3_gun",
    "Xəstəlik 3 gün":                   "xestelik_3_gun",
    "Xəstəlik (14 gün)":                "xestelik_14_gun",
    "Xəstəlik 14 gün":                  "xestelik_14_gun",
    "Kassa məbləği":                    "kassa_meblegi",
    "Kassa":                            "kassa_meblegi",
    "Bankla ödənən":                    "bankla_odenen",
    "Banka köçürülən":                  "bankla_odenen",
    "Qalıq borc":                       "qaliq_borc",
    "İşçi borcu":                       "qaliq_borc",
    "Büdcə məbləği":                    "budce_meblegi",
    "Büdcədən":                         "budce_meblegi",
    
    # Tabel (Cədvəl 2) - yeni sütunlar
    "Faktiki iş günü":                  "faktiki_gun",
    "Faktiki gün":                      "faktiki_gun",
    "Normativ iş günü":                 "normativ_gun",
    "Normativ gün":                     "normativ_gun",
    "Faktiki saat":                     "faktiki_saat",
    "Faktiki iş saatı":                 "faktiki_saat",
    "Normativ saat":                    "normativ_saat",
    "Normativ iş saatı":                "normativ_saat",
```

**`drop_cols` logic-də heç nə dəyişdirmə** — `unnamed_*`, `_fayl_sil`, `_ss_sil`, `_fehe_qulluqcu_sil` qalır. Yeni sütunlar normal başlıqlardır, drop edilmir.

`numeric_cols` siyahısına da əlavə et:

```python
    numeric_cols = [
        # ... mövcudlar
        "cemi_hesablanib", "mehkeme_tutulmasi", "mehkeme_icra",
        "elave_is_icrasi", "orta_eh_saxlanan", "mez_kompensasiya",
        "xestelik_3_gun", "xestelik_14_gun",
        "kassa_meblegi", "bankla_odenen", "qaliq_borc", "budce_meblegi",
        "faktiki_gun", "normativ_gun", "faktiki_saat", "normativ_saat",
    ]
```

---

### 1.4. ADDIM 3 — `03_load_to_postgres.py` yenilə

`load_emek_haqqi()` funksiyasında `available` siyahısına yeni sütunları əlavə et:

#### Mövcud kod (~146-152 sətir):

```python
    available = [c for c in df.columns if c in [
        "fin","tam_adi","bank_kodu","hesab_nomresi",
        "tarif_emek_haqqi","is_gunu_sayi","isledigi_gun","saat_sayi",
        "brut_eh","musavi_eh","elave_eh","mukafat","gelir_vergisi","isszedm",
        "sosial_sigorta","tibbi_sigorta","digər_tutulmalar","cemi_tutulmalar","net_eh"
    ]]
```

#### Yenilənmiş kod:

```python
    available = [c for c in df.columns if c in [
        "fin","tam_adi","bank_kodu","hesab_nomresi",
        "tarif_emek_haqqi","is_gunu_sayi","isledigi_gun","saat_sayi",
        "brut_eh","musavi_eh","elave_eh","mukafat",
        "gelir_vergisi","isszedm","sosial_sigorta","tibbi_sigorta",
        "digər_tutulmalar","cemi_tutulmalar","net_eh",
        # ✨ Yeni sütunlar
        "cemi_hesablanib","mehkeme_tutulmasi","mehkeme_icra",
        "elave_is_icrasi","orta_eh_saxlanan","mez_kompensasiya",
        "xestelik_3_gun","xestelik_14_gun",
        "kassa_meblegi","bankla_odenen","qaliq_borc",
        "is_yeri","struktur_bolme","budce_meblegi"
    ]]
```

`load_tabel()` funksiyasında `available` siyahısına da:

```python
    available = [c for c in df.columns if c in [
        "fin","tam_adi","is_yeri",
        "is_gunu_sayi","mezuniyet_gunu","xestelik_gunu","cemi_saat",
        # ✨ Yeni sütunlar
        "faktiki_gun","normativ_gun","faktiki_saat","normativ_saat",
    ]]
```

---

### 1.5. ADDIM 4 — 4 ayı yenidən yüklə

```bash
cd ~/Desktop/TTM_Claude_1/TTM_TAM_Claude

# Hər 4 ay üçün CSV-ni yeni mapping ilə yenidən yarat
for month in 01 02 03 04; do
    /opt/homebrew/opt/python@3.14/bin/python3.14 pipeline/python/01_excel_to_csv.py \
        --input-dir data/input/2026_${month} \
        --year 2026 --month ${month#0}
done

# Köhnə dövr məlumatlarını sil və yenidən yüklə
psql -d TTM_TAM_Claude <<SQL
DELETE FROM hr.reyestr;
DELETE FROM payroll.emek_haqqi;
DELETE FROM hr.tabel_aylik;
DELETE FROM payroll.tabel_gunluk;
DELETE FROM api.pipeline_run;
DELETE FROM api.upload_log;
DELETE FROM period.donem;
SQL

# 4 ayı yenidən yüklə
for month in 1 2 3 4; do
    /opt/homebrew/opt/python@3.14/bin/python3.14 pipeline/python/03_load_to_postgres.py \
        --year 2026 --month ${month}
done

# Yoxlama
psql -d TTM_TAM_Claude <<SQL
SELECT d.id, d.ay_adi,
       (SELECT COUNT(*) FROM hr.reyestr WHERE donem_id=d.id) AS reyestr,
       (SELECT COUNT(*) FROM payroll.emek_haqqi WHERE donem_id=d.id) AS eh,
       (SELECT COUNT(*) FROM hr.tabel_aylik WHERE donem_id=d.id) AS tabel,
       -- Yeni sütunların məlumatı varmı?
       (SELECT COUNT(*) FROM payroll.emek_haqqi WHERE donem_id=d.id AND mukafat > 0) AS mukafat_alanlar,
       (SELECT COUNT(*) FROM payroll.emek_haqqi WHERE donem_id=d.id AND kassa_meblegi > 0) AS kassa_alanlar,
       (SELECT COUNT(*) FROM payroll.emek_haqqi WHERE donem_id=d.id AND mehkeme_tutulmasi > 0) AS mehkeme_var
FROM period.donem d ORDER BY d.il, d.ay;
SQL
```

**Gözlənilən nəticə:** 4 ayın hər biri ~3300 emek_haqqi sətri ilə, və yeni sütunlarda dəyərlər var.

---

### 1.6. ⚠️ MƏRHƏLƏ 1 yoxlama meyarları

✅ `\d payroll.emek_haqqi` 37 sütun göstərir
✅ `\d hr.tabel_aylik` 17 sütun göstərir
✅ 4 ay üçün məlumat var (period.donem 4 sətir)
✅ Yeni sütunlarda 0-dan fərqli dəyərlər var (məs., `mukafat`, `kassa_meblegi`)
✅ Heç bir Python xəta yoxdur, log temiz

**Mərhələ 1 başa çatdıqda davam et.**

---

## ═══════════════════════════════════════════════════════════════════
## MƏRHƏLƏ 2 — Offline Agent yenilənməsi
## ═══════════════════════════════════════════════════════════════════

### 2.0. Strateji baxış

Köhnə offline agent (`~/Desktop/TTM_claude/agents/offline/`) **yalnız aprel** ayı üçün hazırlanmışdır. İndi onu **çoxaylı + kvartal + Az qanunvericilik** funksiyaları ilə yeniləyirik.

**Yeni qovluq:** `~/Desktop/TTM_Claude_1/Offline_Agent/`

```bash
# Köhnəni yeni qovluğa kopyala (köhnə qalır - reference)
cp -r ~/Desktop/TTM_claude/agents/offline ~/Desktop/TTM_Claude_1/Offline_Agent
cd ~/Desktop/TTM_Claude_1/Offline_Agent
```

---

### 2.1. Dəyişikliklərin xülasəsi

| Fayl | Dəyişiklik | Sətir təxmini |
|------|------------|---------------|
| `R/db.R` | DB_CONFIG → TTM_TAM_Claude, ttm_donemler() funksiyası | +30 |
| `R/queries.R` | 40 sorğunun donem_id filter ilə yenilənməsi + 8 yeni Az qanunvericilik sorğusu | +200 |
| `R/ui_helpers.R` | Sidebar-a ay/kvartal seçicisi | +40 |
| `app.R` | `selected_donem` reactive, ay/kvartal toggle | +50 |
| `R/server_helpers.R` | execute_query()-də donem parametri | +20 |
| `R/charts.R` | Çoxaylı müqayisə chart-ları | +60 |
| `R/theme.R` | (toxunma) | 0 |
| `start.sh` | Port 4570 (köhnə 4567 ilə qarışmasın) | 1 sətir |
| `CLAUDE.md` | ✨ YENİ FAYL — layihə təlimatları | +120 |

---

### 2.2. ADDIM 1 — `R/db.R` yenilə

#### Tam yeni `R/db.R`:

```r
#  ─────────────────────────────────────────────────────────────────
#  TTM_TAM_Claude — DB qoşulma katmanı
#  Çoxaylı baza üçün yenilənmiş versiya
#  ─────────────────────────────────────────────────────────────────

DB_CONFIG <- list(
  dbname = "TTM_TAM_Claude",     # ← YENİ baza adı
  host   = "localhost",
  port   = 5432,
  user   = "royatalibova"
)

#  Yeni qoşulma yarat
ttm_connect <- function() {
  DBI::dbConnect(
    RPostgres::Postgres(),
    dbname = DB_CONFIG$dbname,
    host   = DB_CONFIG$host,
    port   = DB_CONFIG$port,
    user   = DB_CONFIG$user,
    bigint = "numeric"
  )
}

#  Təhlükəsiz bağlama
ttm_disconnect <- function(con) {
  if (!is.null(con) && DBI::dbIsValid(con)) {
    try(DBI::dbDisconnect(con), silent = TRUE)
  }
}

#  Mövcud dövrlərin siyahısı (sidebar üçün)
ttm_donemler <- function(con) {
  tryCatch({
    DBI::dbGetQuery(con, "
      SELECT id, il, ay, ay_adi, kvartal,
             ay_adi || ' ' || il AS gosterici
      FROM period.donem
      ORDER BY il DESC, ay DESC
    ")
  }, error = function(e) data.frame())
}

#  Mövcud kvartalların siyahısı
ttm_kvartallar <- function(con) {
  tryCatch({
    DBI::dbGetQuery(con, "
      SELECT DISTINCT il, kvartal,
             'Q' || kvartal || ' ' || il AS gosterici
      FROM period.donem
      ORDER BY il DESC, kvartal DESC
    ")
  }, error = function(e) data.frame())
}

#  Qısa baza statistikası — header üçün
ttm_db_summary <- function(con) {
  tryCatch({
    iscci    <- DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM hr.iscci")$n
    reyestr  <- DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM hr.reyestr")$n
    eh       <- DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM payroll.emek_haqqi")$n
    tabel    <- DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM payroll.tabel_gunluk")$n
    donem    <- DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM period.donem")$n
    list(
      iscci   = as.integer(iscci),
      reyestr = as.integer(reyestr),
      eh      = as.integer(eh),
      tabel   = as.integer(tabel),
      donem   = as.integer(donem),
      online  = TRUE
    )
  }, error = function(e) {
    list(iscci = NA, reyestr = NA, eh = NA, tabel = NA, donem = NA,
         online = FALSE, error = conditionMessage(e))
  })
}
```

---

### 2.3. ADDIM 2 — `R/queries.R` yenilə

Bu **ən böyük dəyişiklikdir**. 40 mövcud sorğunu **donem_id filter ilə** yenidən yaz + **8 yeni Az qanunvericilik sorğusu** əlavə et.

**Strateji:** Hər sorğuya `WHERE eh.donem_id = {donem_id}` əlavə et. R-də `glue::glue()` istifadə et ki, `selected_donem()` reactive-dan dövr götürülsün.

#### Yeni `R/queries.R` strukturu:

```r
#  ─────────────────────────────────────────────────────────────────
#  TTM_TAM_Claude — 48 sorğu (40 köhnə + 8 yeni Az qanunvericilik)
#  Çoxaylı versiya — donem_id filter ilə
#  ─────────────────────────────────────────────────────────────────

#  Sorğu kataloqu — list of lists
TTM_QUERIES <- list(
  
  # ╔════════════════════════════════════════════════════════════╗
  # ║  HİSSƏ A — Maliyyə (Q01-Q20)                              ║
  # ╚════════════════════════════════════════════════════════════╝
  
  list(
    id    = "q01_umumi_eh_stat",
    label = "Q01 · Ümumi əmək haqqı statistikası",
    cat   = "Maliyyə",
    sql   = "SELECT 
        COUNT(*)                                AS isci_sayi,
        ROUND(SUM(brut_eh)::numeric, 2)         AS cemi_brut,
        ROUND(SUM(cemi_hesablanib)::numeric, 2) AS cemi_hesablanib,
        ROUND(SUM(cemi_tutulmalar)::numeric, 2) AS cemi_tutulma,
        ROUND(SUM(net_eh)::numeric, 2)          AS cemi_net,
        ROUND(AVG(net_eh)::numeric, 2)          AS orta_net,
        ROUND((SUM(cemi_tutulmalar)/NULLIF(SUM(brut_eh),0)*100)::numeric, 2) AS yuk_faiz
    FROM payroll.emek_haqqi
    WHERE donem_id = {donem_id};"
  ),
  
  list(
    id    = "q02_orta_eh_vezife",
    label = "Q02 · Vəzifəyə görə orta əmək haqqı",
    cat   = "Maliyyə",
    sql   = "SELECT v.ad AS vezife,
        COUNT(*)                          AS isci_sayi,
        ROUND(AVG(e.net_eh)::numeric, 2)  AS orta_net,
        ROUND(MIN(e.net_eh)::numeric, 2)  AS min_net,
        ROUND(MAX(e.net_eh)::numeric, 2)  AS max_net
    FROM payroll.emek_haqqi e
    JOIN ref.vezife v ON v.id = e.vezife_id
    WHERE e.donem_id = {donem_id}
    GROUP BY v.ad
    HAVING COUNT(*) >= 3
    ORDER BY orta_net DESC;"
  ),
  
  # ... Q03-Q40 (köhnəni dəqiq köçür, yalnız donem_id əlavə et) ...
  
  # ╔════════════════════════════════════════════════════════════╗
  # ║  HİSSƏ B — Yeni Az qanunvericilik sorğuları (8)            ║
  # ╚════════════════════════════════════════════════════════════╝
  
  list(
    id    = "q41_dsmf_forma_1",
    label = "Q41 · DSMF Forma 1 (aylıq)",
    cat   = "Az qanunvericilik",
    sql   = "SELECT 
        d.ay_adi || ' ' || d.il                         AS dovr,
        COUNT(DISTINCT eh.fin)                          AS isci_sayi,
        ROUND(SUM(eh.brut_eh)::numeric, 2)              AS cemi_brut,
        ROUND(SUM(eh.sosial_sigorta)::numeric, 2)       AS cemi_dsmf,
        ROUND((SUM(eh.brut_eh) * 0.03)::numeric, 2)     AS gozlenilen_3_faiz,
        ROUND((SUM(eh.sosial_sigorta) - SUM(eh.brut_eh) * 0.03)::numeric, 2) AS fork
    FROM payroll.emek_haqqi eh
    JOIN period.donem d ON d.id = eh.donem_id
    WHERE eh.donem_id = {donem_id}
    GROUP BY d.ay_adi, d.il, d.ay;"
  ),
  
  list(
    id    = "q42_dsmf_kisi_qadin",
    label = "Q42 · DSMF kişi/qadın bölgüsü",
    cat   = "Az qanunvericilik",
    sql   = "SELECT 
        COALESCE(i.cinsi, 'göstərilməyib')           AS cinsi,
        COUNT(DISTINCT eh.fin)                       AS isci_sayi,
        ROUND(SUM(eh.brut_eh)::numeric, 2)           AS cemi_brut,
        ROUND(SUM(eh.sosial_sigorta)::numeric, 2)    AS cemi_dsmf,
        ROUND(AVG(eh.brut_eh)::numeric, 2)           AS orta_brut
    FROM payroll.emek_haqqi eh
    JOIN hr.iscci i ON i.fin = eh.fin
    WHERE eh.donem_id = {donem_id}
    GROUP BY i.cinsi
    ORDER BY isci_sayi DESC;"
  ),
  
  list(
    id    = "q43_vergi_forma_102",
    label = "Q43 · Vergi Forma 102 (aylıq)",
    cat   = "Az qanunvericilik",
    sql   = "WITH vergi_qruplari AS (
      SELECT eh.fin, eh.brut_eh, eh.gelir_vergisi,
        CASE 
          WHEN eh.brut_eh < 200    THEN '1. 0% qrup (< 200 AZN)'
          WHEN eh.brut_eh <= 2500  THEN '2. 14% qrup (200-2500)'
          ELSE                          '3. 14% qrup (2500+)'
        END AS qrup
      FROM payroll.emek_haqqi eh
      WHERE eh.donem_id = {donem_id} AND eh.brut_eh > 0
    )
    SELECT qrup, COUNT(*) AS isci_sayi,
        ROUND(SUM(brut_eh)::numeric, 2)       AS cemi_brut,
        ROUND(SUM(gelir_vergisi)::numeric, 2) AS cemi_vergi,
        ROUND(AVG(gelir_vergisi)::numeric, 2) AS orta_vergi
    FROM vergi_qruplari
    GROUP BY qrup ORDER BY qrup;"
  ),
  
  list(
    id    = "q44_em_70_xeberdarliq",
    label = "Q44 · ƏM 70 — 30 gün xəbərdarlıq",
    cat   = "Az qanunvericilik",
    sql   = "SELECT r.fin, i.tam_adi, v.ad AS vezife,
        r.muqavile_bitme_tarixi,
        (r.muqavile_bitme_tarixi - CURRENT_DATE) AS qalan_gun,
        (r.muqavile_bitme_tarixi - INTERVAL '30 days')::date AS xeberdarliq_son_tarixi
    FROM hr.reyestr r
    JOIN hr.iscci i ON i.fin = r.fin
    LEFT JOIN ref.vezife v ON v.id = r.vezife_id
    WHERE r.donem_id = {donem_id}
      AND r.muqavile_bitme_tarixi BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '60 days'
    ORDER BY r.muqavile_bitme_tarixi ASC;"
  ),
  
  list(
    id    = "q45_xestelik_3_14",
    label = "Q45 · Xəstəlik müavinəti (3 gün şirkət, 14 gün DSMF)",
    cat   = "Az qanunvericilik",
    sql   = "SELECT eh.fin, i.tam_adi, v.ad AS vezife,
        ROUND(eh.xestelik_3_gun::numeric, 2)  AS xestelik_3_gun_sirket,
        ROUND(eh.xestelik_14_gun::numeric, 2) AS xestelik_14_gun_dsmf,
        ROUND((eh.xestelik_3_gun + eh.xestelik_14_gun)::numeric, 2) AS umumi_xestelik
    FROM payroll.emek_haqqi eh
    JOIN hr.iscci i ON i.fin = eh.fin
    LEFT JOIN ref.vezife v ON v.id = eh.vezife_id
    WHERE eh.donem_id = {donem_id}
      AND (COALESCE(eh.xestelik_3_gun, 0) + COALESCE(eh.xestelik_14_gun, 0)) > 0
    ORDER BY umumi_xestelik DESC;"
  ),
  
  list(
    id    = "q46_dsk_forma_1e",
    label = "Q46 · DSK Forma 1-Ə (aylıq əmək haqqı)",
    cat   = "Az qanunvericilik",
    sql   = "SELECT 
        d.ay_adi || ' ' || d.il                       AS hesabat_dovru,
        COUNT(DISTINCT eh.fin)                        AS orta_isci_sayi,
        ROUND(SUM(eh.brut_eh)::numeric, 2)            AS emek_haqqi_fondu,
        ROUND(AVG(eh.brut_eh)::numeric, 2)            AS orta_ayliq_brut,
        ROUND(AVG(eh.net_eh)::numeric, 2)             AS orta_ayliq_net,
        COUNT(*) FILTER (WHERE i.cinsi = 'qadın')     AS qadin,
        COUNT(*) FILTER (WHERE i.cinsi = 'kişi')      AS kisi
    FROM payroll.emek_haqqi eh
    JOIN hr.iscci i ON i.fin = eh.fin
    JOIN period.donem d ON d.id = eh.donem_id
    WHERE eh.donem_id = {donem_id}
    GROUP BY d.ay_adi, d.il, d.ay;"
  ),
  
  list(
    id    = "q47_kvartal_hesabat",
    label = "Q47 · Kvartal hesabatı (3 ay birlikdə)",
    cat   = "Az qanunvericilik",
    # NOT: bu sorğu donem_id deyil, kvartal nömrəsi qəbul edir
    sql   = "SELECT d.ay_adi, d.kvartal,
        COUNT(DISTINCT eh.fin)                       AS isci_sayi,
        ROUND(SUM(eh.brut_eh)::numeric, 2)           AS cemi_brut,
        ROUND(SUM(eh.gelir_vergisi)::numeric, 2)     AS cemi_vergi,
        ROUND(SUM(eh.sosial_sigorta)::numeric, 2)    AS cemi_dsmf,
        ROUND(SUM(eh.net_eh)::numeric, 2)            AS cemi_net
    FROM payroll.emek_haqqi eh
    JOIN period.donem d ON d.id = eh.donem_id
    WHERE d.il = {il} AND d.kvartal = {kvartal}
    GROUP BY d.ay_adi, d.kvartal, d.ay
    ORDER BY d.ay;"
  ),
  
  list(
    id    = "q48_yekun_aylik_cem",
    label = "Q48 · Yekun aylıq cəm (direktor imzası üçün)",
    cat   = "Az qanunvericilik",
    sql   = "SELECT 
        d.ay_adi || ' ' || d.il                          AS hesabat_dovru,
        COUNT(DISTINCT eh.fin)                           AS umumi_isci,
        ROUND(SUM(eh.brut_eh)::numeric, 2)               AS brut_cemi,
        ROUND(SUM(eh.tarif_emek_haqqi)::numeric, 2)      AS tarif_cemi,
        ROUND(SUM(eh.mukafat)::numeric, 2)               AS mukafat_cemi,
        ROUND(SUM(eh.gelir_vergisi)::numeric, 2)         AS gelir_vergisi,
        ROUND(SUM(eh.sosial_sigorta)::numeric, 2)        AS dsmf_3,
        ROUND(SUM(eh.isszedm)::numeric, 2)               AS issizlik_05,
        ROUND(SUM(eh.tibbi_sigorta)::numeric, 2)         AS tibbi_2,
        ROUND(SUM(eh.cemi_tutulmalar)::numeric, 2)       AS cemi_tutulma,
        ROUND(SUM(eh.net_eh)::numeric, 2)                AS net_odenis
    FROM payroll.emek_haqqi eh
    JOIN period.donem d ON d.id = eh.donem_id
    WHERE eh.donem_id = {donem_id}
    GROUP BY d.ay_adi, d.il, d.ay;"
  )
)
```

#### Q40 (profil drill-down) yenilə:

```r
#  Q40 — bir işçinin tam profili (xüsusi: parametr fin alır)
ttm_query_q40_profil <- function(con, fin, donem_id) {
  list(
    iscci   = DBI::dbGetQuery(con, sprintf("
      SELECT i.fin, i.tam_adi, i.cinsi, i.dogum_tarixi,
             EXTRACT(YEAR FROM AGE(i.dogum_tarixi)) AS yas,
             i.telefon, i.email
      FROM hr.iscci i WHERE i.fin = '%s'", fin)),
    
    reyestr = DBI::dbGetQuery(con, sprintf("
      SELECT d.ay_adi, r.muqavile_novu, r.sened_nomresi,
             v.ad AS vezife, im.ad AS is_mekani,
             r.daxilolma_tarixi, r.ise_baslama_tarixi,
             r.muqavile_bitme_tarixi, r.muqavile_statusu, r.ayliq_emek_haqqi
      FROM hr.reyestr r
      JOIN period.donem d ON d.id = r.donem_id
      LEFT JOIN ref.vezife v ON v.id = r.vezife_id
      LEFT JOIN ref.is_mekani im ON im.id = r.is_mekani_id
      WHERE r.fin = '%s' ORDER BY d.il DESC, d.ay DESC", fin)),
    
    eh      = DBI::dbGetQuery(con, sprintf("
      SELECT d.ay_adi,
             ROUND(eh.brut_eh::numeric, 2) AS brut,
             ROUND(eh.gelir_vergisi::numeric, 2) AS vergi,
             ROUND(eh.sosial_sigorta::numeric, 2) AS dsmf,
             ROUND(eh.cemi_tutulmalar::numeric, 2) AS tutulma,
             ROUND(eh.net_eh::numeric, 2) AS net,
             eh.bank_kodu
      FROM payroll.emek_haqqi eh
      JOIN period.donem d ON d.id = eh.donem_id
      WHERE eh.fin = '%s' ORDER BY d.il DESC, d.ay DESC", fin))
  )
}
```

---

### 2.4. ADDIM 3 — `R/ui_helpers.R` — sidebar yenilə

`sidebar_query_picker()` funksiyasına **dövr seçicisi** əlavə et:

```r
sidebar_query_picker <- function() {
  div(
    # ── DÖVR SEÇİCİSİ (yeni) ──
    div(class = "sidebar-section",
      h6("📅 Hesabat dövrü", class = "sidebar-title"),
      
      # Rejim seçimi: Aylıq vs Kvartallıq
      radioButtons("dovr_rejim", NULL,
                   choices = c("Aylıq" = "ay", "Kvartal" = "kvartal"),
                   selected = "ay", inline = TRUE),
      
      # Aylıq seçim
      conditionalPanel(
        condition = "input.dovr_rejim == 'ay'",
        selectInput("selected_donem_id", "Ayı seç:",
                    choices = NULL,  # server tərəfindən doldurulur
                    width = "100%")
      ),
      
      # Kvartal seçim
      conditionalPanel(
        condition = "input.dovr_rejim == 'kvartal'",
        selectInput("selected_kvartal", "Kvartal seç:",
                    choices = NULL,  # server tərəfindən doldurulur
                    width = "100%")
      )
    ),
    
    hr(),
    
    # ── SORĞU SEÇİCİSİ (mövcud, kateqoriya əlavəsi) ──
    div(class = "sidebar-section",
      h6("📊 Kateqoriya", class = "sidebar-title"),
      selectInput("query_cat", NULL,
                  choices = c("Hamısı" = "all",
                              "Maliyyə" = "Maliyyə",
                              "İnsan resursları" = "HR",
                              "Tabel" = "Tabel",
                              "Az qanunvericilik" = "Az qanunvericilik"),
                  selected = "all",
                  width = "100%"),
      
      h6("🔍 Sorğu seç", class = "sidebar-title"),
      selectInput("query_hr", NULL, choices = NULL,  # server-də filterlənir
                  width = "100%")
    )
  )
}
```

---

### 2.5. ADDIM 4 — `app.R` — server tərəfini yenilə

Mövcud `server` funksiyasına bu reactive-ları əlavə et:

```r
server <- function(input, output, session) {
  
  # ── Database qoşulma ──
  con <- ttm_connect()
  onSessionEnded(function() ttm_disconnect(con))
  
  # ── Dövr seçicisini doldur ──
  observe({
    donemler <- ttm_donemler(con)
    if (nrow(donemler) > 0) {
      choices <- setNames(donemler$id, donemler$gosterici)
      updateSelectInput(session, "selected_donem_id", choices = choices,
                        selected = donemler$id[1])  # ən son ay default
    }
  })
  
  observe({
    kvartallar <- ttm_kvartallar(con)
    if (nrow(kvartallar) > 0) {
      choices <- setNames(
        paste0(kvartallar$il, "_", kvartallar$kvartal),
        kvartallar$gosterici
      )
      updateSelectInput(session, "selected_kvartal", choices = choices,
                        selected = choices[1])
    }
  })
  
  # ── Kateqoriya filteri ──
  observe({
    cat <- input$query_cat
    queries <- if (cat == "all") TTM_QUERIES
               else TTM_QUERIES[sapply(TTM_QUERIES, function(q) q$cat == cat)]
    
    choices <- setNames(
      sapply(queries, function(q) q$id),
      sapply(queries, function(q) q$label)
    )
    updateSelectInput(session, "query_hr", choices = choices)
  })
  
  # ── Cari sorğu ──
  current_query <- reactive({
    qid <- input$query_hr
    if (is.null(qid) || qid == "") return(NULL)
    Filter(function(q) q$id == qid, TTM_QUERIES)[[1]]
  })
  
  # ── Sorğu icrası ──
  result_data <- reactive({
    q <- current_query()
    if (is.null(q)) return(NULL)
    
    sql <- q$sql
    
    # Donem_id parametr əvəzləməsi
    if (input$dovr_rejim == "ay") {
      donem_id <- as.integer(input$selected_donem_id)
      sql <- gsub("\\{donem_id\\}", as.character(donem_id), sql)
    } else {
      # Kvartal rejimi
      parts <- strsplit(input$selected_kvartal, "_")[[1]]
      sql <- gsub("\\{il\\}", parts[1], sql)
      sql <- gsub("\\{kvartal\\}", parts[2], sql)
    }
    
    tryCatch(
      DBI::dbGetQuery(con, sql),
      error = function(e) {
        showNotification(paste("Xəta:", conditionMessage(e)), type = "error")
        NULL
      }
    )
  })
  
  # ── Cədvəl ──
  output$result_table <- DT::renderDT({
    df <- result_data()
    if (is.null(df) || nrow(df) == 0) return(NULL)
    DT::datatable(df, options = list(pageLength = 25, dom = 'frtip'),
                  rownames = FALSE, filter = "top")
  })
  
  # ── Excel ixrac düyməsi ──
  output$download_excel <- downloadHandler(
    filename = function() {
      paste0("TTM_TAM_", input$query_hr, "_", Sys.Date(), ".xlsx")
    },
    content = function(file) {
      df <- result_data()
      if (!is.null(df)) {
        openxlsx::write.xlsx(df, file, asTable = TRUE)
      }
    }
  )
}
```

---

### 2.6. ADDIM 5 — `start.sh` yenilə

Port-u 4570-ə dəyiş (köhnə 4567 ilə qarışmasın):

```bash
#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"
PORT="${TTM_PORT:-4570}"   # ← 4567 → 4570

echo ""
echo "  ╔════════════════════════════════════════════════════════════╗"
echo "  ║   TTM_TAM_Claude — Çoxaylı Analitik Agent                ║"
echo "  ║   PostgreSQL · 48 sorğu (40 + 8 Az qanunvericilik)        ║"
echo "  ║   Yan-Aprel 2026 · 4 ay tam baza                          ║"
echo "  ╚════════════════════════════════════════════════════════════╝"
echo ""
echo "  Brauzerdə açılır  →  http://localhost:${PORT}"
echo "  Dayandırmaq üçün  →  Ctrl+C"
echo ""

exec Rscript -e "shiny::runApp('app.R', port = ${PORT}, host = '127.0.0.1', launch.browser = TRUE)"
```

---

### 2.7. ADDIM 6 — `CLAUDE.md` yarat

Yeni qovluqda `~/Desktop/TTM_Claude_1/Offline_Agent/CLAUDE.md` yarat:

```markdown
# TTM_TAM_Claude · Offline Agent

R Shiny analytical dashboard for ARTI accounting data.

## Mühit
- **DB**: TTM_TAM_Claude (PostgreSQL 17, port 5432, user royatalibova)
- **Port**: 4570
- **R**: 4.x

## Strukturlar
- `app.R` — Shiny UI/server
- `R/db.R` — Database qoşulma + helper funksiyalar
- `R/queries.R` — 48 SQL sorğusu kataloqu (40 əsas + 8 Az qanunvericilik)
- `R/ui_helpers.R` — Sidebar (ay/kvartal seçici)
- `R/server_helpers.R` — Sorğu icra logic
- `R/charts.R` — Plotly grafiklər
- `R/theme.R` — bslib custom tema
- `start.sh` — başladıcı

## Əsas xüsusiyyətlər
1. **Çoxaylı dəstək** — 4 ay (Yan-Apr 2026) arasında keçid
2. **Kvartal hesabat** — Q1 üçün 3 ay birlikdə
3. **Kateqoriya filteri** — Maliyyə / HR / Tabel / Az qanunvericilik
4. **Az qanunvericilik bölməsi** — DSMF Forma 1, Vergi Forma 102, ƏM 70, DSK 1-Ə, kvartal hesabat, yekun cəm
5. **Excel ixrac** — hər sorğunun nəticəsi 1 klikdə Excel-ə
6. **Q40 profil drill-down** — bir işçinin tam tarixçəsi

## İşə salmaq
```bash
./start.sh
```

## Sorğuda parametrlər
- `{donem_id}` — Aylıq rejimdə dövr ID
- `{il}` və `{kvartal}` — Kvartal rejimində
```

---

### 2.8. ⚠️ MƏRHƏLƏ 2 yoxlama meyarları

Qoşulduqdan sonra brauzerdə yoxla (http://localhost:4570):

✅ Sidebar-da **Aylıq/Kvartal** radio düymələri görünür
✅ Aylıq rejimdə **dropdown** 4 ay göstərir (Yanvar, Fevral, Mart, Aprel 2026)
✅ Kvartal rejimdə **Q1 2026** seçimi var
✅ Kateqoriya filterində **Maliyyə**, **HR**, **Tabel**, **Az qanunvericilik** seçimləri var
✅ Q01 (Ümumi əmək haqqı statistikası) işləyir, müxtəlif aylar seçildikdə fərqli rəqəmlər
✅ Q41 (DSMF Forma 1) işləyir
✅ Q47 (Kvartal hesabatı) Q1 seçildikdə 3 ay göstərir
✅ Q40 (profil) — bir işçinin FİN-i daxil edib drill-down işləyir
✅ Excel ixrac düyməsi işləyir

---

## ✅ Yekun yoxlama (hər iki mərhələ tamamlandıqdan sonra)

```bash
# Bazada məlumat var
psql -d TTM_TAM_Claude -c "
SELECT d.ay_adi,
       (SELECT COUNT(*) FROM hr.reyestr WHERE donem_id=d.id) AS reyestr,
       (SELECT COUNT(*) FROM payroll.emek_haqqi WHERE donem_id=d.id) AS eh,
       (SELECT COUNT(*) FROM payroll.emek_haqqi WHERE donem_id=d.id AND mukafat>0) AS mukafat_alanlar
FROM period.donem d ORDER BY d.il, d.ay;"

# Schema 37+17 sütunlu
psql -d TTM_TAM_Claude -c "\d payroll.emek_haqqi" | wc -l   # ~50+ sətir
psql -d TTM_TAM_Claude -c "\d hr.tabel_aylik" | wc -l        # ~25+ sətir

# Offline agent işə salınır
cd ~/Desktop/TTM_Claude_1/Offline_Agent && ./start.sh
# Brauzerdə http://localhost:4570 açılmalıdır
```

---

## 🔧 Problem həlli

| Problem | Səbəb | Həll |
|---------|-------|------|
| `column eh.cemi_hesablanib does not exist` | Schema migration tətbiq olunmayıb | `psql -d TTM_TAM_Claude -f sql/11_schema_genislendirilmesi.sql` |
| Yeni sütunlar boşdur | 01-də COLUMN_MAP-də başlıq səhvdir | Excel-də həqiqi başlıqları yoxla, map-ə əlavə et |
| `port 4570 already in use` | Köhnə R prosesi qalıb | `lsof -ti:4570 \| xargs kill -9` |
| Aylıq dropdown boşdur | DB qoşulmayıb | `pg_isready -q` yoxla, `brew services restart postgresql@17` |
| Q47 kvartal işləmir | `period.donem`-də kvartal sütunu generated | Bu generated column avtomat hesablanır, problem yoxdur |

---

## 📦 İcra ardıcıllığı (Claude Code üçün)

```bash
# 1. Mərhələ 1
cd ~/Desktop/TTM_Claude_1/TTM_TAM_Claude
psql -d TTM_TAM_Claude -f sql/11_schema_genislendirilmesi.sql
# 01_excel_to_csv.py yenilə (COLUMN_MAP, numeric_cols)
# 03_load_to_postgres.py yenilə (available siyahıları)
# 4 ayı yenidən yüklə
for m in 1 2 3 4; do
  python3 pipeline/python/01_excel_to_csv.py --input-dir data/input/2026_$(printf '%02d' $m) --year 2026 --month $m
done
psql -d TTM_TAM_Claude -c "DELETE FROM hr.reyestr; DELETE FROM payroll.emek_haqqi; DELETE FROM hr.tabel_aylik; DELETE FROM period.donem;"
for m in 1 2 3 4; do
  python3 pipeline/python/03_load_to_postgres.py --year 2026 --month $m
done

# 2. Mərhələ 2
cp -r ~/Desktop/TTM_claude/agents/offline ~/Desktop/TTM_Claude_1/Offline_Agent
cd ~/Desktop/TTM_Claude_1/Offline_Agent
# R/db.R, R/queries.R, R/ui_helpers.R, app.R, start.sh, CLAUDE.md yenilə
chmod +x start.sh
./start.sh

# Brauzerdə yoxla: http://localhost:4570
```

---

**Bu sənəd Claude Code üçün hazırlanıb. Sual olduqda Tariyel müəllim ilə birlikdə qərar verin.**

ARTI · Təlim Texnologiyaları Mərkəzi · 2026
