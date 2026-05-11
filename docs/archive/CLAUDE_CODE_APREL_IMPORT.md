# 🚀 Launcher köçürmə + Aprel 2026 yenidən import

> **Claude Code üçün tam tapşırıq sənədi**
> ARTI / Təlim Texnologiyaları Mərkəzi (TTM) · 2026

---

## 🎯 Tapşırığın xülasəsi

İki ardıcıl iş:

| # | İş | Status |
|---|---|---|
| 1 | `~/Desktop/TTM_Launcher/` qovluğunu `~/Desktop/TTM_Claude_1/Launcher/` daxilinə köçürmək | yeni |
| 2 | Aprel 2026 məlumatlarını silib 3 Excel faylını yenidən import etmək | yenilənmə |

Cari problem: bazada Aprel rekordları **natamamdır**:
- `payroll.emek_haqqi` (donem_id=18): 1260 sətir
- `hr.reyestr` (donem_id=18): 1438 sətir
- `hr.tabel_aylik` (donem_id=18): 1270 sətir
- `payroll.tabel_gunluk` (donem_id=18): **0 sətir** ← heç işlənməyib

---

## 🔧 Mühit (Tariyels-MacBook-Pro)

```
İstifadəçi:      royatalibova
PostgreSQL:      17 (Apple Silicon, Homebrew)
Python:          3.14
DB:              TTM_TAM_Claude
Layihə:          ~/Desktop/TTM_Claude_1/TTM_TAM_Claude/
Pipeline:        ~/Desktop/TTM_Claude_1/TTM_TAM_Claude/pipeline/python/
Aprel period_id: 18
```

### Mövcud Aprel faylları (köçürülməli)

```
~/Desktop/TTM_Claude_1/Reyestr Aprel.xlsx                       → reyestr cədvəli
~/Desktop/TTM_Claude_1/Əmək haqqı hesablanması aprel.xlsx       → emek_haqqi cədvəli
~/Desktop/TTM_Claude_1/Tabel Aprel.xlsx                         → tabel_aylik + tabel_gunluk
```

### Hədəf qovluq
```
~/Desktop/TTM_Claude_1/TTM_TAM_Claude/data/input/2026_04/
```

---

## 🛠️ HİSSƏ 1 — Launcher köçürmə

### ADDIM 1.1 — Qovluğu köçür

```bash
# Mövcud TTM_Launcher-i TTM_Claude_1 daxilinə köçür
mv ~/Desktop/TTM_Launcher ~/Desktop/TTM_Claude_1/Launcher

# Yoxla
ls -la ~/Desktop/TTM_Claude_1/Launcher/
```

Gözlənilən nəticə:
```
app.R
start.command
```

### ADDIM 1.2 — `start.command`-i yoxla

```bash
cat ~/Desktop/TTM_Claude_1/Launcher/start.command
```

Əgər orada hardcoded `~/Desktop/TTM_Launcher` yolu varsa, yenilə:

```bash
# Avtomatik path düzəlişi
sed -i.bak 's|~/Desktop/TTM_Launcher|~/Desktop/TTM_Claude_1/Launcher|g' \
  ~/Desktop/TTM_Claude_1/Launcher/start.command

# Yoxla
grep -n "Launcher\|TTM_" ~/Desktop/TTM_Claude_1/Launcher/start.command
```

### ADDIM 1.3 — `app.R`-də path-ları yoxla

```bash
# PROJECT_ROOT artıq düzgündür: "~/Desktop/TTM_Claude_1/TTM_TAM_Claude"
# Lakin yoxlayaq
grep -n "PROJECT_ROOT\|TTM_Launcher" ~/Desktop/TTM_Claude_1/Launcher/app.R
```

Əgər `TTM_Launcher` referansı varsa, yenilə:
```bash
sed -i.bak 's|~/Desktop/TTM_Launcher|~/Desktop/TTM_Claude_1/Launcher|g' \
  ~/Desktop/TTM_Claude_1/Launcher/app.R
```

### ADDIM 1.4 — İcazələr

```bash
chmod +x ~/Desktop/TTM_Claude_1/Launcher/start.command
chmod +x ~/Desktop/TTM_Claude_1/Launcher/app.R
```

---

## 🛠️ HİSSƏ 2 — Aprel 2026 yenidən import

### ADDIM 2.1 — Excel fayllarını input qovluğuna kopyala

`data/input/2026_04/` qovluğu artıq mövcuddur, lakin köhnə fayllar ola bilər.

```bash
# Köhnə faylları yedəklə
APR_DIR="$HOME/Desktop/TTM_Claude_1/TTM_TAM_Claude/data/input/2026_04"
BACKUP_DIR="$HOME/Desktop/TTM_Claude_1/TTM_TAM_Claude/data/input/2026_04_eski_$(date +%Y%m%d_%H%M)"

if [ -d "$APR_DIR" ]; then
  cp -r "$APR_DIR" "$BACKUP_DIR"
  echo "✓ Köhnə fayllar yedəkləndi: $BACKUP_DIR"
fi

# Yeni Aprel fayllarını köçür
mkdir -p "$APR_DIR"
cp "$HOME/Desktop/TTM_Claude_1/Reyestr Aprel.xlsx"                     "$APR_DIR/"
cp "$HOME/Desktop/TTM_Claude_1/Əmək haqqı hesablanması aprel.xlsx"     "$APR_DIR/"
cp "$HOME/Desktop/TTM_Claude_1/Tabel Aprel.xlsx"                       "$APR_DIR/"

# Yoxla
ls -la "$APR_DIR/"
```

Gözlənilən:
```
Reyestr Aprel.xlsx
Əmək haqqı hesablanması aprel.xlsx
Tabel Aprel.xlsx
```

### ADDIM 2.2 — Bazada Aprel məlumatlarını sil

**ATOMİK silmə** — hər şey transaction içində, problem olarsa, ROLLBACK.

`config.py`-da DB ayarlarını yoxla:

```bash
grep -E "DB_NAME|DB_USER|DB_HOST|DB_PORT" \
  ~/Desktop/TTM_Claude_1/TTM_TAM_Claude/pipeline/python/config.py
```

Sonra silmə skriptini hazırla və icra et:

```bash
psql -d TTM_TAM_Claude -U royatalibova <<'EOSQL'
\echo '════════════════════════════════════════════════'
\echo '  APREL 2026 (donem_id=18) MƏLUMATLARI SİLİNİR'
\echo '════════════════════════════════════════════════'

BEGIN;

-- Əvvəlcə statistik xülasə
\echo '── Silməzdən əvvəl rekord sayı ──'
SELECT 'tabel_gunluk'  AS cedvel, COUNT(*) FROM payroll.tabel_gunluk WHERE donem_id = 18
UNION ALL SELECT 'tabel_aylik',  COUNT(*) FROM hr.tabel_aylik         WHERE donem_id = 18
UNION ALL SELECT 'emek_haqqi',   COUNT(*) FROM payroll.emek_haqqi     WHERE donem_id = 18
UNION ALL SELECT 'reyestr',      COUNT(*) FROM hr.reyestr             WHERE donem_id = 18;

-- Foreign key asılılığına görə doğru sırayla silmə:
-- 1. tabel_gunluk (ən aşağı səviyyə)
-- 2. tabel_aylik
-- 3. emek_haqqi
-- 4. reyestr

DELETE FROM payroll.tabel_gunluk WHERE donem_id = 18;
DELETE FROM hr.tabel_aylik       WHERE donem_id = 18;
DELETE FROM payroll.emek_haqqi   WHERE donem_id = 18;
DELETE FROM hr.reyestr           WHERE donem_id = 18;

\echo '── Silmədən sonra rekord sayı (hamısı 0 olmalıdır) ──'
SELECT 'tabel_gunluk'  AS cedvel, COUNT(*) FROM payroll.tabel_gunluk WHERE donem_id = 18
UNION ALL SELECT 'tabel_aylik',  COUNT(*) FROM hr.tabel_aylik         WHERE donem_id = 18
UNION ALL SELECT 'emek_haqqi',   COUNT(*) FROM payroll.emek_haqqi     WHERE donem_id = 18
UNION ALL SELECT 'reyestr',      COUNT(*) FROM hr.reyestr             WHERE donem_id = 18;

COMMIT;

\echo ''
\echo '✓ APREL 2026 MƏLUMATLARI TƏMİZLƏNDİ'
EOSQL
```

⚠ **Diqqət:** Əgər foreign key constraint xətası verərsə (məs. `audit.log` referans edirsə), **CASCADE** yox, ardıcıllığı dəyişmək lazımdır. Nəticəni gör.

### ADDIM 2.3 — Aprel pipeline icra et

`orchestrator.py` strukturunu yoxla — period parameter-i necə qəbul edir:

```bash
# Help mesajını oxu
cd ~/Desktop/TTM_Claude_1/TTM_TAM_Claude
python3 pipeline/python/orchestrator.py --help 2>&1 | head -30

# Yaxud arqumentlərə bax
grep -n "argparse\|add_argument\|--" pipeline/python/orchestrator.py | head -20
```

Gözlənilən: `--period 2026_04` yaxud `--periods 2026_04` flagı var.

İcra et:

```bash
cd ~/Desktop/TTM_Claude_1/TTM_TAM_Claude

# Variant 1 — orchestrator
python3 pipeline/python/orchestrator.py --period 2026_04 2>&1 | tee /tmp/import_apr.log

# YAXUD Variant 2 — fərdi addımlar (orchestrator işləməsə)
# python3 pipeline/python/01_excel_to_csv.py --period 2026_04
# python3 pipeline/python/03_load_to_postgres.py --period 2026_04
```

### ADDIM 2.4 — Yoxla

```bash
psql -d TTM_TAM_Claude -U royatalibova <<'EOSQL'
\echo ''
\echo '════════════════════════════════════════════════'
\echo '  APREL 2026 — IMPORT YOXLAMA'
\echo '════════════════════════════════════════════════'

-- Cədvəl rekordları
SELECT 'tabel_gunluk'  AS cedvel, COUNT(*) FROM payroll.tabel_gunluk WHERE donem_id = 18
UNION ALL SELECT 'tabel_aylik',  COUNT(*) FROM hr.tabel_aylik         WHERE donem_id = 18
UNION ALL SELECT 'emek_haqqi',   COUNT(*) FROM payroll.emek_haqqi     WHERE donem_id = 18
UNION ALL SELECT 'reyestr',      COUNT(*) FROM hr.reyestr             WHERE donem_id = 18
ORDER BY cedvel;

\echo ''
\echo '── Aprel KPI-ləri ──'
SELECT 
  COUNT(DISTINCT eh.fin)                        AS isci_sayi,
  ROUND(SUM(eh.brut_eh)::numeric, 2)            AS cemi_brut,
  ROUND(SUM(eh.gelir_vergisi)::numeric, 2)      AS cemi_vergi,
  ROUND(SUM(eh.sosial_sigorta)::numeric, 2)     AS cemi_dsmf,
  ROUND(SUM(eh.net_eh)::numeric, 2)             AS cemi_net,
  ROUND((SUM(eh.cemi_tutulmalar)/NULLIF(SUM(eh.brut_eh),0)*100)::numeric, 2) AS yuk_faiz
FROM payroll.emek_haqqi eh
WHERE eh.donem_id = 18;

\echo ''
\echo '── Tabel günlük (ay üzrə günlər) ──'
SELECT 
  COUNT(*) AS umumi_gun,
  COUNT(DISTINCT fin) AS isci_sayi,
  COUNT(DISTINCT tarix) AS unikal_tarix,
  MIN(tarix) AS ilk_gun,
  MAX(tarix) AS son_gun
FROM payroll.tabel_gunluk
WHERE donem_id = 18;
EOSQL
```

Gözlənilən nəticələr:
- **emek_haqqi**: ~1260+ sətir (yeniləndikdən sonra daha çox da ola bilər)
- **reyestr**: ~1438+ sətir
- **tabel_aylik**: ~1270+ sətir
- **tabel_gunluk**: **0-dan çox** — bu indi əhəmiyyətli olacaq (təxminən 30 × isci_sayi)

---

## 🛠️ HİSSƏ 3 — Launcher-ə "İmport" düyməsi əlavə et (Opsional)

Launcher-də artıq Dashboard, Offline_Agent kimi kartlar var. Eyni şablonda **"📥 Aprel İmport"** kartı əlavə edə bilərik.

`~/Desktop/TTM_Claude_1/Launcher/app.R`-də UI bölməsində kart əlavə et:

```r
# Tap: action-cards bloku
# Onun daxilində yeni kart əlavə et:

div(class = "action-card",
  div(class = "icon", "📥"),
  h3("Yeni dövr import"),
  tags$p("Yeni ay üçün Excel fayllarını bazaya yüklə."),
  actionButton("import_period", "İmport et",
               class = "btn btn-outline-primary")
)
```

Server-də:
```r
observeEvent(input$import_period, {
  showModal(modalDialog(
    title = "Yeni dövr import",
    selectInput("period_to_import", "Hansı dövr?",
                choices = c("2026_04", "2026_05", "2026_06"),
                selected = "2026_04"),
    footer = tagList(
      modalButton("Ləğv et"),
      actionButton("confirm_import", "İmport başlat", class = "btn-primary")
    )
  ))
})

observeEvent(input$confirm_import, {
  removeModal()
  period <- input$period_to_import
  
  # Background-da pipeline icra
  cmd <- sprintf(
    "cd %s && python3 pipeline/python/orchestrator.py --period %s > /tmp/import_%s.log 2>&1 &",
    path.expand(PROJECT_ROOT), period, period
  )
  system(cmd, wait = FALSE)
  
  showNotification(paste("📥", period, "import başladı..."),
                   duration = 5)
})
```

Bu opsional addımdır — istifadəçi istəyirsə əlavə olunur.

---

## ✅ İcra ardıcıllığı (qısa xülasə)

```bash
# 1. Launcher köçürmə
mv ~/Desktop/TTM_Launcher ~/Desktop/TTM_Claude_1/Launcher

# 2. Aprel fayllarını input qovluğuna köçür
APR_DIR="$HOME/Desktop/TTM_Claude_1/TTM_TAM_Claude/data/input/2026_04"
mkdir -p "$APR_DIR"
cp ~/Desktop/TTM_Claude_1/Reyestr\ Aprel.xlsx "$APR_DIR/"
cp ~/Desktop/TTM_Claude_1/Əmək\ haqqı\ hesablanması\ aprel.xlsx "$APR_DIR/"
cp ~/Desktop/TTM_Claude_1/Tabel\ Aprel.xlsx "$APR_DIR/"

# 3. Aprel SİL
psql -d TTM_TAM_Claude -c "
BEGIN;
DELETE FROM payroll.tabel_gunluk WHERE donem_id = 18;
DELETE FROM hr.tabel_aylik       WHERE donem_id = 18;
DELETE FROM payroll.emek_haqqi   WHERE donem_id = 18;
DELETE FROM hr.reyestr           WHERE donem_id = 18;
COMMIT;
"

# 4. Pipeline icra
cd ~/Desktop/TTM_Claude_1/TTM_TAM_Claude
python3 pipeline/python/orchestrator.py --period 2026_04

# 5. Yoxla
psql -d TTM_TAM_Claude -c "
SELECT 'tabel_gunluk' AS cedvel, COUNT(*) FROM payroll.tabel_gunluk WHERE donem_id=18
UNION ALL SELECT 'tabel_aylik', COUNT(*) FROM hr.tabel_aylik WHERE donem_id=18
UNION ALL SELECT 'emek_haqqi', COUNT(*) FROM payroll.emek_haqqi WHERE donem_id=18
UNION ALL SELECT 'reyestr', COUNT(*) FROM hr.reyestr WHERE donem_id=18;
"
```

---

## 🆘 Mümkün problemlər və həllər

| Problem | Səbəb | Həll |
|---------|-------|------|
| `Foreign key constraint` xətası DELETE-də | audit cədvəli FK saxlayır | DELETE sırasını yoxla, `audit.event_log`-u da silmək lazım ola bilər |
| `orchestrator.py: --period unknown argument` | Skriptdə fərqli flag adı | `--periods 2026_04` və ya `--month 4 --year 2026` sınaq |
| `pandas read_excel error` | Excel fayl bağlıdır | Excel-də faylı bağla, yenidən cəhd et |
| `tabel_gunluk` yenə 0 qalır | 03_load skriptində bu cədvəl skip olunur | `03_load_to_postgres.py`-da `tabel_gunluk` bölməsini yoxla |
| Sütun adı tapılmır | Excel başlığı `COLUMN_MAP`-da yoxdur | `01_excel_to_csv.py`-da yeni mapping əlavə et |

---

## 📊 Niyə bu yanaşma təhlükəsizdir?

1. **Yedəkləmə:** Köhnə input qovluğu ayrı saxlanılır
2. **Atomik silmə:** BEGIN/COMMIT — problem olarsa ROLLBACK
3. **Doğru sıra:** FK asılılığına görə (tabel_gunluk → tabel_aylik → emek_haqqi → reyestr)
4. **Verify:** Hər addımdan sonra COUNT(*) yoxlaması

---

**Hazırlandı:** 2026 · ARTI · Təlim Texnologiyaları Mərkəzi (TTM)
