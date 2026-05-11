# 🎛 TTM_TAM Mərkəzi İdarəetmə Paneli — v2.0

> **Claude Code üçün tam tapşırıq sənədi**
> ARTI / Təlim Texnologiyaları Mərkəzi (TTM) · 2026
> Versiya 2.0 — 6 kartlı tam funksional Launcher

---

## 🎯 Tapşırığın xülasəsi

Mövcud `~/Desktop/TTM_Claude_1/Launcher/app.R` faylını **tam əvəz et** və 6 kartlı Mərkəzi İdarəetmə Paneli yarat. Klient bir pəncərədən hər şeyi idarə edə bilməlidir:

| # | Kart | Funksiya |
|---|---|---|
| 1 | 🐘 PostgreSQL | Status, Start/Stop |
| 2 | 🌐 TTM_TAM Dashboard | port 5173 (frontend+backend) |
| 3 | 📊 Offline Agent | port 4570 (analitik) |
| 4 | 🤖 Online Agent | port 4571 (AI) |
| 5 | 📄 Hesabatlar | PDF/HTML generator |
| 6 | 📥 Yeni dövr import | Aprel/May/... Excel → DB |

### Əsas xüsusiyyətlər

- **Real-time status** — hər 5 saniyədə avtomatik yenilənir (4 sistem)
- **Tək kliklə start/stop** — hər tətbiq üçün düymələr
- **"Aç"** düyməsi — brauzeri avtomatik açır (port mövcuddursa)
- **Real-time log paneli** — bütün əməliyyatlar görünür
- **İmport sehrbazı** — Excel faylı seçilir, ay seçilir, avtomatik import

---

## 🔧 Mühit

```
Layihə:    ~/Desktop/TTM_Claude_1/
Launcher:  ~/Desktop/TTM_Claude_1/Launcher/
DB:        TTM_TAM_Claude
Portlar:   5173 (Dashboard), 4570 (Offline), 4571 (Online)
İstifadəçi: royatalibova
Shell:     bash
```

### Mövcud strukturlar

```
~/Desktop/TTM_Claude_1/
├── Launcher/                       ← BU YENİLƏNİR
│   ├── app.R                       (mövcud 429 sətir → yeni ~700 sətir)
│   └── start.command
├── TTM_TAM_Claude/                 (Dashboard backend+frontend)
│   ├── scripts/start.sh            (port 5173)
│   └── pipeline/python/
├── Offline_Agent/                  (R Shiny analitika)
│   └── start.sh                    (port 4570)
├── Online_Agent/                   (AI agent)
│   └── start.sh                    (port 4571)
├── Hesabatlar/                     (PDF/HTML)
│   ├── R/generate.R
│   └── output/
└── Excel_Fayllar/                  (Excel arxiv)
    ├── Yanvar/, Fevral/, Mart/, Aprel/
    └── Numuneler/
```

---

## 📐 Dizayn — 6 kartlı UI

```
┌──────────────────────────────────────────────────────────────────┐
│  TTM_TAM — Mərkəzi idarəetmə paneli                             │
│  ARTI · Təlim Texnologiyaları Mərkəzi · 2026                    │
├──────────────────────────────────────────────────────────────────┤
│                                                                   │
│  ✅ SİSTEMİN VƏZİYYƏTİ (real-time)                                │
│  ● PostgreSQL: Aktiv     ● Database: Hazır                       │
│  ● Dashboard: Söndü      ● Offline: Aktiv  ● Online: Söndü       │
│                                                                   │
│  ⚡ TƏTBİQLƏR                                                      │
│  ┌─────────────────────┬─────────────────────┬─────────────────┐│
│  │ 🌐 Dashboard        │ 📊 Offline Agent    │ 🤖 Online Agent ││
│  │ Port 5173           │ Port 4570           │ Port 4571        ││
│  │ ● aktiv / ○ söndü   │ ● aktiv / ○ söndü   │ ● aktiv / söndü ││
│  │ [▶ Başla] [🌐 Aç]   │ [▶ Başla] [🌐 Aç]   │ [▶ Başla] [Aç]  ││
│  └─────────────────────┴─────────────────────┴─────────────────┘│
│                                                                   │
│  ⚙️ İDARƏETMƏ                                                      │
│  ┌─────────────────────┬─────────────────────┬─────────────────┐│
│  │ 🐘 PostgreSQL       │ 📥 Yeni dövr import │ 📄 Hesabatlar    ││
│  │ ● aktiv / ○ söndü   │ Excel → DB          │ Bütün Aprel PDF  ││
│  │ [▶ Başla] [⏹ Dayı]  │ [📂 İmport et]      │ [📂 Aç]          ││
│  └─────────────────────┴─────────────────────┴─────────────────┘│
│                                                                   │
│  📜 LOG PANELİ                                                    │
│  [14:23:18] ✓ PostgreSQL aktivdir                                │
│  [14:23:19] ✓ Database TTM_TAM_Claude hazırdır                   │
│  [14:23:21] ▶ Offline Agent başladılır...                        │
│  [14:23:24] ✓ Offline Agent http://localhost:4570                │
│                                                                   │
└──────────────────────────────────────────────────────────────────┘
```

---

## 🛠️ ADDIM 1 — Yedək al

```bash
cp ~/Desktop/TTM_Claude_1/Launcher/app.R \
   ~/Desktop/TTM_Claude_1/Launcher/app.R.backup_$(date +%Y%m%d_%H%M)

ls -la ~/Desktop/TTM_Claude_1/Launcher/app.R*
```

---

## 🛠️ ADDIM 2 — Yeni `app.R` yarat

`~/Desktop/TTM_Claude_1/Launcher/app.R` faylını **tam əvəz et**:

```r
# ══════════════════════════════════════════════════════════════════════════════
#  TTM_TAM Launcher v2.0 — Mərkəzi idarəetmə paneli
#  ARTI · Təlim Texnologiyaları Mərkəzi
#
#  6 kartlı dashboard:
#  - PostgreSQL idarəetməsi
#  - TTM_TAM Dashboard (port 5173)
#  - Offline Agent (port 4570)
#  - Online Agent (port 4571)
#  - Hesabatlar (PDF/HTML)
#  - Yeni dövr import (Excel → DB)
# ══════════════════════════════════════════════════════════════════════════════

Sys.setenv(TZ = "Asia/Baku")
options(encoding = "UTF-8", scipen = 999)

suppressPackageStartupMessages({
  library(shiny)
  library(bslib)
  library(htmltools)
})

# ── Konfiqurasiya ──────────────────────────────────────────────────────

ROOT_DIR        <- path.expand("~/Desktop/TTM_Claude_1")
DASHBOARD_DIR   <- file.path(ROOT_DIR, "TTM_TAM_Claude")
OFFLINE_DIR     <- file.path(ROOT_DIR, "Offline_Agent")
ONLINE_DIR      <- file.path(ROOT_DIR, "Online_Agent")
HESABATLAR_DIR  <- file.path(ROOT_DIR, "Hesabatlar")
EXCEL_DIR       <- file.path(ROOT_DIR, "Excel_Fayllar")
PIPELINE_DIR    <- file.path(DASHBOARD_DIR, "pipeline", "python")
INPUT_DIR       <- file.path(DASHBOARD_DIR, "data", "input")

DASHBOARD_URL   <- "http://localhost:5173"
DASHBOARD_HEALTH<- "http://localhost:4000/health"
OFFLINE_URL     <- "http://localhost:4570"
ONLINE_URL      <- "http://localhost:4571"

DB_NAME         <- "TTM_TAM_Claude"
DB_USER         <- Sys.info()[["user"]]

# ── Status yoxlama funksiyaları ────────────────────────────────────────

check_postgres <- function() {
  res <- suppressWarnings(system("pg_isready -q", intern = FALSE, ignore.stderr = TRUE))
  res == 0
}

check_database <- function() {
  if (!check_postgres()) return(FALSE)
  cmd <- sprintf("psql -lqt -U %s 2>/dev/null | cut -d \\| -f 1 | grep -qw %s",
                 DB_USER, DB_NAME)
  system(cmd, ignore.stdout = TRUE, ignore.stderr = TRUE) == 0
}

check_port <- function(port) {
  cmd <- sprintf("lsof -ti:%d 2>/dev/null | head -1", port)
  res <- suppressWarnings(system(cmd, intern = TRUE))
  length(res) > 0 && nzchar(res[1])
}

check_dashboard <- function() check_port(5173)
check_offline   <- function() check_port(4570)
check_online    <- function() check_port(4571)

# ── Start/Stop funksiyaları ────────────────────────────────────────────

start_postgres <- function() {
  system("brew services start postgresql@17",
         ignore.stdout = TRUE, ignore.stderr = TRUE)
  Sys.sleep(2)
  check_postgres()
}

stop_postgres <- function() {
  system("brew services stop postgresql@17",
         ignore.stdout = TRUE, ignore.stderr = TRUE)
  Sys.sleep(1)
  !check_postgres()
}

start_app <- function(app_dir, log_name) {
  start_script <- file.path(app_dir, "start.sh")
  if (!file.exists(start_script)) {
    return(list(ok = FALSE, msg = sprintf("start.sh tapılmadı: %s", app_dir)))
  }
  log_path <- sprintf("/tmp/ttm_%s.log", log_name)
  cmd <- sprintf("nohup bash %s > %s 2>&1 &",
                 shQuote(start_script), log_path)
  system(cmd, wait = FALSE)
  Sys.sleep(3)
  list(ok = TRUE, log = log_path)
}

stop_port <- function(port) {
  cmd <- sprintf("lsof -ti:%d | xargs kill -9 2>/dev/null", port)
  system(cmd, ignore.stdout = TRUE, ignore.stderr = TRUE)
  Sys.sleep(1)
  !check_port(port)
}

open_browser <- function(url) {
  system(sprintf("open %s", shQuote(url)), wait = FALSE)
}

# ── Dövr siyahısı (import üçün) ────────────────────────────────────────

list_excel_periods <- function() {
  if (!dir.exists(EXCEL_DIR)) return(character(0))
  dirs <- list.dirs(EXCEL_DIR, recursive = FALSE, full.names = FALSE)
  # Numuneler kimi tapışdırma adlarını çıxar
  dirs <- dirs[!dirs %in% c("Numuneler", "Test")]
  dirs
}

# Ay adından say (Yanvar = 1, ...)
month_to_num <- function(ay_adi) {
  aylar <- c("Yanvar"=1, "Fevral"=2, "Mart"=3, "Aprel"=4, "May"=5, "İyun"=6,
             "İyul"=7, "Avqust"=8, "Sentyabr"=9, "Oktyabr"=10, "Noyabr"=11, "Dekabr"=12)
  unname(aylar[ay_adi])
}

# Excel-dən target qovluğa kopyala
import_period_files <- function(ay_adi, year = 2026) {
  src_dir <- file.path(EXCEL_DIR, ay_adi)
  if (!dir.exists(src_dir)) {
    return(list(ok = FALSE, msg = sprintf("Excel qovluğu yoxdur: %s", src_dir)))
  }
  
  m <- month_to_num(ay_adi)
  if (is.na(m)) {
    return(list(ok = FALSE, msg = sprintf("Tanınmayan ay: %s", ay_adi)))
  }
  
  target_dir <- file.path(INPUT_DIR, sprintf("%d_%02d", year, m))
  dir.create(target_dir, recursive = TRUE, showWarnings = FALSE)
  
  files <- list.files(src_dir, pattern = "\\.xlsx$", full.names = TRUE)
  if (length(files) == 0) {
    return(list(ok = FALSE, msg = sprintf("%s qovluğunda Excel yox", ay_adi)))
  }
  
  copied <- 0
  for (f in files) {
    ok <- file.copy(f, target_dir, overwrite = TRUE)
    if (ok) copied <- copied + 1
  }
  
  list(ok = copied > 0, copied = copied, target = target_dir, year = year, month = m)
}

# Pipeline işə sal (background)
run_pipeline <- function(year, month) {
  log_path <- sprintf("/tmp/ttm_import_%d_%02d.log", year, month)
  cmd <- sprintf(
    "cd %s && nohup python3 pipeline/python/orchestrator.py --year %d --month %d > %s 2>&1 &",
    shQuote(DASHBOARD_DIR), year, month, log_path
  )
  system(cmd, wait = FALSE)
  list(ok = TRUE, log = log_path)
}

# ── Tema və CSS ────────────────────────────────────────────────────────

ttm_theme <- bs_theme(
  version = 5,
  bg = "#FAF6EF", fg = "#1F2330",
  primary = "#C04A22",
  base_font = font_google("Newsreader"),
  heading_font = font_google("Fraunces"),
  code_font = font_google("JetBrains Mono")
)
```
```r
custom_css <- HTML("
:root {
  --navy: #1A2238; --gold: #C04A22; --cream: #FAF6EF;
  --paper: #FFFFFF; --ink: #1F2330; --soft: #5A6175;
  --rule: #D9CFB9; --green: #2D7A3F; --red: #9B2C3D; --blue: #355789;
  --shadow: 0 1px 0 rgba(31,35,48,0.04), 0 6px 16px rgba(31,35,48,0.06);
}

body { background: var(--cream); }

/* ── Cover ── */
.cover {
  background: linear-gradient(180deg, var(--cream) 0%, #F2EBDD 100%);
  padding: 2.4rem 2.5rem 2rem;
  border-bottom: 1px solid var(--rule);
  position: relative; overflow: hidden;
}
.cover::before {
  content: ''; position: absolute; inset: 0;
  background-image: repeating-linear-gradient(45deg, transparent, transparent 60px, rgba(192,74,34,0.03) 60px, rgba(192,74,34,0.03) 61px);
  pointer-events: none;
}
.eyebrow {
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.78rem; font-weight: 600;
  letter-spacing: 0.18em; text-transform: uppercase;
  color: var(--gold); margin-bottom: 0.8rem; position: relative;
}
.cover h1 {
  font-family: 'Fraunces', serif;
  font-size: 2.4rem; font-weight: 350;
  font-style: italic; line-height: 1.1;
  margin: 0 0 0.5rem; color: var(--ink); position: relative;
}
.cover h1 em { color: var(--gold); font-weight: 400; }
.cover .lede {
  font-size: 1.05rem; color: var(--soft);
  font-style: italic; max-width: 680px;
  margin-bottom: 0; position: relative;
}

.section {
  padding: 1.8rem 2.5rem;
  max-width: 1280px; margin: 0 auto;
}

h2 {
  font-family: 'Fraunces', serif;
  font-size: 1.5rem; font-weight: 400;
  color: var(--ink); margin: 1.6rem 0 1.2rem;
  border-top: 2px solid var(--ink); padding-top: 1.2rem;
  display: flex; align-items: center; gap: 0.6rem;
}

/* ── Status panel ── */
.status-panel {
  display: grid;
  grid-template-columns: repeat(5, 1fr);
  gap: 0.8rem;
  background: var(--paper);
  border: 1px solid var(--rule);
  border-radius: 10px;
  padding: 1rem 1.2rem;
  box-shadow: var(--shadow);
  margin-bottom: 1.6rem;
}
@media (max-width: 900px) {
  .status-panel { grid-template-columns: repeat(2, 1fr); }
}

.status-cell {
  display: flex; align-items: center; gap: 0.5rem;
  padding: 0.4rem 0.6rem;
  border-radius: 6px;
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.82rem;
}
.status-cell.ok { background: rgba(45,122,63,0.08); color: var(--green); }
.status-cell.bad { background: rgba(155,44,61,0.08); color: var(--red); }
.status-dot {
  display: inline-block;
  width: 9px; height: 9px;
  border-radius: 50%;
}
.status-cell.ok .status-dot { background: var(--green); animation: pulse-ok 2s infinite; }
.status-cell.bad .status-dot { background: var(--red); }
@keyframes pulse-ok {
  0%, 100% { opacity: 1; }
  50% { opacity: 0.4; }
}

.status-label { font-weight: 600; }

/* ── Action cards ── */
.cards-grid {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 1.2rem;
  margin: 1rem 0;
}
@media (max-width: 1000px) { .cards-grid { grid-template-columns: repeat(2, 1fr); } }
@media (max-width: 700px)  { .cards-grid { grid-template-columns: 1fr; } }

.action-card {
  background: var(--paper);
  border: 1px solid var(--rule);
  border-radius: 10px;
  padding: 1.4rem 1.4rem 1.2rem;
  box-shadow: var(--shadow);
  display: flex; flex-direction: column;
  position: relative;
  transition: transform 0.18s, box-shadow 0.18s;
}
.action-card:hover {
  transform: translateY(-2px);
  box-shadow: 0 1px 0 rgba(31,35,48,0.04), 0 14px 32px rgba(31,35,48,0.10);
}

.action-card .card-status {
  position: absolute; top: 1rem; right: 1.2rem;
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.72rem; font-weight: 600;
  letter-spacing: 0.05em;
  display: flex; align-items: center; gap: 0.35rem;
}
.card-status.ok { color: var(--green); }
.card-status.bad { color: var(--soft); }

.action-card .icon {
  font-size: 2.2rem; margin-bottom: 0.4rem; line-height: 1;
}

.action-card h3 {
  font-family: 'Fraunces', serif;
  font-size: 1.25rem; font-weight: 500;
  margin: 0 0 0.4rem; color: var(--ink);
}

.action-card .sub {
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.74rem; color: var(--soft);
  letter-spacing: 0.04em; margin-bottom: 0.6rem;
}

.action-card p {
  color: var(--soft); line-height: 1.55;
  margin: 0 0 1rem; flex-grow: 1; font-size: 0.92rem;
}

.action-card .btn-group {
  display: flex; gap: 0.5rem; flex-wrap: wrap;
}

.action-card .btn {
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.82rem; font-weight: 600;
  letter-spacing: 0.04em;
  padding: 0.5rem 1rem; border-radius: 5px;
  border: 1px solid var(--rule);
  background: var(--paper); color: var(--ink);
  cursor: pointer; transition: all 0.15s;
}
.action-card .btn:hover {
  background: var(--ink); color: white; border-color: var(--ink);
}
.action-card .btn-primary {
  background: var(--gold); color: white; border-color: var(--gold);
}
.action-card .btn-primary:hover {
  background: #A03E1B; border-color: #A03E1B;
}
.action-card .btn-success {
  background: var(--green); color: white; border-color: var(--green);
}
.action-card .btn-danger {
  background: var(--red); color: white; border-color: var(--red);
}
.action-card .btn-blue {
  background: var(--blue); color: white; border-color: var(--blue);
}
.action-card .btn-blue:hover {
  background: #2A4670;
}

/* ── Log paneli ── */
.log-panel {
  background: #1E2128;
  color: #E8E5DC;
  border-radius: 8px;
  padding: 1rem 1.2rem;
  margin-top: 1.5rem;
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.82rem;
  line-height: 1.6;
  max-height: 280px;
  overflow-y: auto;
  box-shadow: var(--shadow);
}
.log-panel::-webkit-scrollbar { width: 6px; }
.log-panel::-webkit-scrollbar-thumb { background: rgba(255,255,255,0.2); border-radius: 3px; }
.log-panel .log-time { color: #6B7280; }
.log-panel .log-info { color: #60A5FA; }
.log-panel .log-ok { color: #10B981; }
.log-panel .log-warn { color: #F59E0B; }
.log-panel .log-err { color: #EF4444; }

/* ── Modal (import dialog) ── */
.import-modal .modal-body {
  padding: 1.5rem 1.8rem;
}
.import-modal h3 {
  font-family: 'Fraunces', serif;
  font-style: italic;
  margin-bottom: 1rem;
}

/* ── Footer ── */
.footer {
  text-align: center; color: var(--soft);
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.78rem; padding: 1.5rem;
  letter-spacing: 0.04em; border-top: 1px solid var(--rule);
  margin-top: 2rem;
}
")

# ── UI ─────────────────────────────────────────────────────────────────

ui <- page_fluid(
  theme = ttm_theme,
  
  tags$head(
    tags$meta(charset = "UTF-8"),
    tags$title("TTM_TAM · Mərkəzi idarəetmə paneli"),
    tags$style(custom_css)
  ),
  
  div(class = "cover",
    div(class = "eyebrow", "ARTI · Təlim Texnologiyaları Mərkəzi · 2026"),
    h1(HTML("Mərkəzi <em>idarəetmə paneli</em>")),
    p(class = "lede",
      "PostgreSQL bazası, dashboard-lar, AI agent və hesabatlar — hamısı bir pəncərədən idarə olunur.")
  ),
  
  div(class = "section",
    
    # ── Status panel ──
    h2("✅ Sistemin vəziyyəti"),
    uiOutput("status_panel_ui"),
    
    # ── 3 Tətbiq kartı ──
    h2("⚡ Tətbiqlər"),
    div(class = "cards-grid",
      
      # Kart 1: TTM_TAM Dashboard (port 5173)
      div(class = "action-card",
        uiOutput("status_dashboard"),
        div(class = "icon", "🌐"),
        h3("TTM_TAM Dashboard"),
        div(class = "sub", "Port 5173 · React + Node.js"),
        p("Əsas baza idarəetmə paneli — işçi, müqavilə, əmək haqqı, audit log."),
        div(class = "btn-group",
          actionButton("start_dashboard", "▶ Başla", class = "btn btn-primary"),
          actionButton("open_dashboard",  "🌐 Aç",   class = "btn"),
          actionButton("stop_dashboard",  "⏹",       class = "btn btn-danger")
        )
      ),
      
      # Kart 2: Offline Agent (port 4570)
      div(class = "action-card",
        uiOutput("status_offline"),
        div(class = "icon", "📊"),
        h3("Offline Agent"),
        div(class = "sub", "Port 4570 · R Shiny analitika"),
        p("48 hazır sorğu, kvartal müqayisələri, qrafiklər, hüquqi hesabatlar."),
        div(class = "btn-group",
          actionButton("start_offline", "▶ Başla", class = "btn btn-primary"),
          actionButton("open_offline",  "🌐 Aç",   class = "btn"),
          actionButton("stop_offline",  "⏹",       class = "btn btn-danger")
        )
      ),
      
      # Kart 3: Online Agent (port 4571)
      div(class = "action-card",
        uiOutput("status_online"),
        div(class = "icon", "🤖"),
        h3("Online AI Agent"),
        div(class = "sub", "Port 4571 · Claude API"),
        p("Süni intellektli analitik agent — təbii dildə sual, geniş AI cavab."),
        div(class = "btn-group",
          actionButton("start_online", "▶ Başla", class = "btn btn-primary"),
          actionButton("open_online",  "🌐 Aç",   class = "btn"),
          actionButton("stop_online",  "⏹",       class = "btn btn-danger")
        )
      )
    ),
    
    # ── 3 İdarəetmə kartı ──
    h2("⚙️ İdarəetmə"),
    div(class = "cards-grid",
      
      # Kart 4: PostgreSQL
      div(class = "action-card",
        uiOutput("status_pg"),
        div(class = "icon", "🐘"),
        h3("PostgreSQL"),
        div(class = "sub", "TTM_TAM_Claude · brew services"),
        p("Verilənlər bazası servisi. Bu səhvən söndürülə bilər — buradan yenidən başlat."),
        div(class = "btn-group",
          actionButton("start_pg", "▶ Başla", class = "btn btn-primary"),
          actionButton("stop_pg",  "⏹ Dayan", class = "btn btn-danger")
        )
      ),
      
      # Kart 5: Yeni dövr import
      div(class = "action-card",
        div(class = "icon", "📥"),
        h3("Yeni dövr import"),
        div(class = "sub", "Excel → PostgreSQL"),
        p("Yeni ay üçün 3 Excel faylını seçin və bir kliklə bazaya köçürün."),
        div(class = "btn-group",
          actionButton("open_import", "📂 İmport et", class = "btn btn-blue")
        )
      ),
      
      # Kart 6: Hesabatlar
      div(class = "action-card",
        div(class = "icon", "📄"),
        h3("Hesabatlar"),
        div(class = "sub", "PDF/HTML generator"),
        p("DSMF, Vergi Forma 102, ƏM 70, DSK, Kvartal və Yekun hesabatlar."),
        div(class = "btn-group",
          actionButton("generate_reports", "🔧 Yarat",  class = "btn btn-blue"),
          actionButton("open_reports",     "📂 Aç",     class = "btn")
        )
      )
    ),
    
    # ── Log paneli ──
    h2("📜 Log paneli"),
    uiOutput("log_panel_ui")
  ),
  
  div(class = "footer",
    "TTM_TAM Buxalteriya · Launcher v2.0 · 2026 · ARTI"
  )
)
```
```r
# ── Server ─────────────────────────────────────────────────────────────

server <- function(input, output, session) {
  
  # ── Status reactive (hər 5 saniyədə) ──
  status <- reactivePoll(5000, session,
    checkFunc = function() Sys.time(),
    valueFunc = function() {
      list(
        pg        = check_postgres(),
        db        = check_database(),
        dashboard = check_dashboard(),
        offline   = check_offline(),
        online    = check_online()
      )
    }
  )
  
  # ── Log buffer ──
  log_lines <- reactiveVal(c())
  
  add_log <- function(msg, level = "info") {
    ts <- format(Sys.time(), "%H:%M:%S")
    cls <- switch(level,
      "ok" = "log-ok",
      "warn" = "log-warn",
      "err" = "log-err",
      "log-info"
    )
    line <- sprintf('<span class="log-time">[%s]</span> <span class="%s">%s</span>',
                    ts, cls, msg)
    current <- log_lines()
    log_lines(c(line, current[1:min(length(current), 50)]))
  }
  
  # İlk log mesajı
  observe({
    if (length(log_lines()) == 0) {
      add_log("🚀 Launcher hazırdır", "ok")
    }
  })
  
  # ── Status panel ──
  output$status_panel_ui <- renderUI({
    s <- status()
    
    cell <- function(ok, label, name) {
      div(class = sprintf("status-cell %s", if (ok) "ok" else "bad"),
        span(class = "status-dot"),
        span(class = "status-label", name),
        span(if (ok) "aktiv" else "söndü")
      )
    }
    
    div(class = "status-panel",
      cell(s$pg,        "PostgreSQL", "PostgreSQL"),
      cell(s$db,        "Database",   "Database"),
      cell(s$dashboard, "Dashboard",  "Dashboard"),
      cell(s$offline,   "Offline",    "Offline"),
      cell(s$online,    "Online",     "Online")
    )
  })
  
  # ── Hər kartın status göstəricisi ──
  card_status <- function(is_ok) {
    div(class = sprintf("card-status %s", if (is_ok) "ok" else "bad"),
      span(class = "status-dot"),
      span(if (is_ok) "AKTIV" else "SÖNDÜ")
    )
  }
  
  output$status_pg        <- renderUI(card_status(status()$pg))
  output$status_dashboard <- renderUI(card_status(status()$dashboard))
  output$status_offline   <- renderUI(card_status(status()$offline))
  output$status_online    <- renderUI(card_status(status()$online))
  
  # ── Log paneli ──
  output$log_panel_ui <- renderUI({
    lines <- log_lines()
    if (length(lines) == 0) {
      return(div(class = "log-panel", em("Log boşdur...")))
    }
    div(class = "log-panel",
      HTML(paste(lines, collapse = "<br>"))
    )
  })
  
  # ═══════════════════════════════════════════════════════════════════════
  #  PostgreSQL idarəetməsi
  # ═══════════════════════════════════════════════════════════════════════
  
  observeEvent(input$start_pg, {
    add_log("⚙️ PostgreSQL başladılır...", "info")
    if (start_postgres()) {
      add_log("✓ PostgreSQL aktivdir", "ok")
    } else {
      add_log("✗ PostgreSQL başladıla bilmədi", "err")
    }
  })
  
  observeEvent(input$stop_pg, {
    add_log("⚙️ PostgreSQL dayandırılır...", "warn")
    if (stop_postgres()) {
      add_log("✓ PostgreSQL söndü", "ok")
    } else {
      add_log("⚠ PostgreSQL hələ də işləyir", "warn")
    }
  })
  
  # ═══════════════════════════════════════════════════════════════════════
  #  TTM_TAM Dashboard (port 5173)
  # ═══════════════════════════════════════════════════════════════════════
  
  observeEvent(input$start_dashboard, {
    if (check_dashboard()) {
      add_log("ℹ️ Dashboard artıq aktivdir", "info")
      open_browser(DASHBOARD_URL)
      return()
    }
    add_log("▶ Dashboard başladılır (5 saniyə gözləyin)...", "info")
    
    script <- file.path(DASHBOARD_DIR, "scripts", "start.sh")
    if (!file.exists(script)) {
      add_log("✗ scripts/start.sh tapılmadı", "err")
      return()
    }
    
    cmd <- sprintf("nohup bash %s > /tmp/ttm_dashboard.log 2>&1 &",
                   shQuote(script))
    system(cmd, wait = FALSE)
    Sys.sleep(5)
    
    if (check_dashboard()) {
      add_log(sprintf("✓ Dashboard hazırdır: %s", DASHBOARD_URL), "ok")
      open_browser(DASHBOARD_URL)
    } else {
      add_log("⚠ Dashboard başladı, lakin port hələ açılmayıb. Brauzeri əl ilə yenilə.", "warn")
    }
  })
  
  observeEvent(input$open_dashboard, {
    if (check_dashboard()) {
      add_log(sprintf("🌐 Dashboard açılır: %s", DASHBOARD_URL), "info")
      open_browser(DASHBOARD_URL)
    } else {
      add_log("⚠ Dashboard söndüdür. Əvvəlcə Başla düyməsini basın.", "warn")
    }
  })
  
  observeEvent(input$stop_dashboard, {
    add_log("⏹ Dashboard dayandırılır...", "warn")
    stop_port(5173)
    stop_port(4000)  # Backend portu da
    add_log("✓ Dashboard söndü", "ok")
  })
  
  # ═══════════════════════════════════════════════════════════════════════
  #  Offline Agent (port 4570)
  # ═══════════════════════════════════════════════════════════════════════
  
  observeEvent(input$start_offline, {
    if (check_offline()) {
      add_log("ℹ️ Offline Agent artıq aktivdir", "info")
      open_browser(OFFLINE_URL)
      return()
    }
    add_log("▶ Offline Agent başladılır...", "info")
    res <- start_app(OFFLINE_DIR, "offline")
    if (!res$ok) {
      add_log(paste("✗", res$msg), "err")
      return()
    }
    Sys.sleep(2)
    if (check_offline()) {
      add_log(sprintf("✓ Offline Agent: %s", OFFLINE_URL), "ok")
      open_browser(OFFLINE_URL)
    } else {
      add_log("⚠ Offline Agent başladı, port açılmasını gözləyin (10-15s).", "warn")
    }
  })
  
  observeEvent(input$open_offline, {
    if (check_offline()) {
      add_log(sprintf("🌐 Offline Agent açılır: %s", OFFLINE_URL), "info")
      open_browser(OFFLINE_URL)
    } else {
      add_log("⚠ Offline Agent söndüdür. Başla düyməsini basın.", "warn")
    }
  })
  
  observeEvent(input$stop_offline, {
    add_log("⏹ Offline Agent dayandırılır...", "warn")
    stop_port(4570)
    add_log("✓ Offline Agent söndü", "ok")
  })
  
  # ═══════════════════════════════════════════════════════════════════════
  #  Online Agent (port 4571)
  # ═══════════════════════════════════════════════════════════════════════
  
  observeEvent(input$start_online, {
    if (check_online()) {
      add_log("ℹ️ Online Agent artıq aktivdir", "info")
      open_browser(ONLINE_URL)
      return()
    }
    add_log("▶ Online Agent başladılır...", "info")
    res <- start_app(ONLINE_DIR, "online")
    if (!res$ok) {
      add_log(paste("✗", res$msg), "err")
      return()
    }
    Sys.sleep(2)
    if (check_online()) {
      add_log(sprintf("✓ Online Agent: %s", ONLINE_URL), "ok")
      open_browser(ONLINE_URL)
    } else {
      add_log("⚠ Online Agent başladı, port açılmasını gözləyin.", "warn")
    }
  })
  
  observeEvent(input$open_online, {
    if (check_online()) {
      add_log(sprintf("🌐 Online Agent açılır: %s", ONLINE_URL), "info")
      open_browser(ONLINE_URL)
    } else {
      add_log("⚠ Online Agent söndüdür. Başla düyməsini basın.", "warn")
    }
  })
  
  observeEvent(input$stop_online, {
    add_log("⏹ Online Agent dayandırılır...", "warn")
    stop_port(4571)
    add_log("✓ Online Agent söndü", "ok")
  })
  
  # ═══════════════════════════════════════════════════════════════════════
  #  Yeni dövr import (modal dialog)
  # ═══════════════════════════════════════════════════════════════════════
  
  observeEvent(input$open_import, {
    periods <- list_excel_periods()
    if (length(periods) == 0) {
      add_log("⚠ Excel_Fayllar/ qovluğunda heç bir ay yoxdur", "warn")
      showNotification("Excel_Fayllar/ boşdur", type = "warning")
      return()
    }
    
    showModal(modalDialog(
      title = "📥 Yeni dövr import",
      class = "import-modal",
      size = "m",
      
      div(
        p("Excel_Fayllar/ qovluğundan ayı seçin. Sistem 3 faylı (Reyestr, Tabel, Əmək haqqı) avtomatik tapacaq, köhnə rekordları siləcək və yenidən import edəcək."),
        
        selectInput("import_period", "Ay seçin:",
                    choices = periods,
                    selected = periods[length(periods)]),
        
        numericInput("import_year", "İl:", value = 2026, min = 2025, max = 2030),
        
        div(class = "alert alert-warning",
          style = "background: #FFF8E1; border: 1px solid #F59E0B; padding: 0.8rem 1rem; border-radius: 6px; margin-top: 1rem; font-size: 0.88rem;",
          tags$strong("⚠ Diqqət: "),
          "Bu əməliyyat seçilmiş ay üçün bazada mövcud bütün rekordları siləcək və yenidən import edəcək. ",
          "Pipeline ON CONFLICT ilə işləyir, duplikat olmayacaq."
        )
      ),
      
      footer = tagList(
        modalButton("Ləğv"),
        actionButton("confirm_import", "▶ İmport başlat",
                     class = "btn btn-primary",
                     icon = icon("play"))
      )
    ))
  })
  
  observeEvent(input$confirm_import, {
    removeModal()
    period <- input$import_period
    year <- input$import_year
    
    add_log(sprintf("📥 İmport başladı: %s %d", period, year), "info")
    
    # 1. Excel-i input qovluğuna kopyala
    res <- import_period_files(period, year)
    if (!res$ok) {
      add_log(paste("✗", res$msg), "err")
      return()
    }
    add_log(sprintf("✓ %d Excel faylı %s qovluğuna kopyalandı", res$copied, basename(res$target)), "ok")
    
    # 2. PostgreSQL aktiv?
    if (!check_postgres()) {
      add_log("⚙️ PostgreSQL başladılır...", "info")
      start_postgres()
    }
    
    # 3. Pipeline işə sal (background)
    add_log(sprintf("⚡ Pipeline başladılır: --year %d --month %d", res$year, res$month), "info")
    pipeline_res <- run_pipeline(res$year, res$month)
    
    add_log(sprintf("📜 Log: %s", pipeline_res$log), "info")
    add_log("⏳ Pipeline arxa planda işləyir (3-10 saniyə). Növbəti yeniləmədə nəticə görünəcək.", "info")
    
    # 5 saniyə sonra log faylından oxu
    invalidateLater(8000, session)
    later::later(function() {
      log_path <- pipeline_res$log
      if (file.exists(log_path)) {
        last_lines <- tail(readLines(log_path), 5)
        ok_line <- grep("PIPELINE TAMAMLANDI|✅", last_lines, value = TRUE)
        if (length(ok_line) > 0) {
          add_log(sprintf("✓ İmport bitdi: %s %d", period, year), "ok")
        } else {
          add_log("⚠ Pipeline log-u yoxlayın", "warn")
        }
      }
    }, delay = 8)
  })
  
  # ═══════════════════════════════════════════════════════════════════════
  #  Hesabatlar
  # ═══════════════════════════════════════════════════════════════════════
  
  observeEvent(input$generate_reports, {
    add_log("📄 Hesabatlar yaradılır (background)...", "info")
    
    if (!dir.exists(HESABATLAR_DIR)) {
      add_log("✗ Hesabatlar/ qovluğu tapılmadı", "err")
      return()
    }
    
    cmd <- sprintf(
      "cd %s && nohup Rscript R/generate.R --hamisi > /tmp/ttm_reports.log 2>&1 &",
      shQuote(HESABATLAR_DIR)
    )
    system(cmd, wait = FALSE)
    add_log("⏳ Hesabatlar arxa planda yaradılır (10-30 saniyə)", "info")
  })
  
  observeEvent(input$open_reports, {
    output_dir <- file.path(HESABATLAR_DIR, "output")
    if (dir.exists(output_dir)) {
      system(sprintf("open %s", shQuote(output_dir)), wait = FALSE)
      add_log("📂 Hesabatlar qovluğu Finder-də açıldı", "info")
    } else {
      add_log("⚠ Hesabatlar/output qovluğu yoxdur. Əvvəlcə yaradın.", "warn")
    }
  })
  
  # ═══════════════════════════════════════════════════════════════════════
  #  Avtomatik PostgreSQL (login zamanı)
  # ═══════════════════════════════════════════════════════════════════════
  
  observe({
    isolate({
      if (!check_postgres()) {
        add_log("⚙️ PostgreSQL avtomatik başladılır...", "info")
        if (start_postgres()) {
          add_log("✓ PostgreSQL hazırdır", "ok")
        }
      }
    })
  })
}

# ── İşə sal ────────────────────────────────────────────────────────────

shinyApp(ui, server)
```

---

## 🛠️ ADDIM 3 — `start.command` faylını yenilə

`~/Desktop/TTM_Claude_1/Launcher/start.command`-i tam əvəz et:

```bash
#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
#  TTM_TAM Launcher v2.0 — başladıcı
# ════════════════════════════════════════════════════════════════
set -e
APP_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$APP_DIR"

PORT="${TTM_LAUNCHER_PORT:-3838}"

# Köhnə proses öldür
lsof -ti:$PORT 2>/dev/null | xargs kill -9 2>/dev/null || true

clear
echo ""
echo "  ╔════════════════════════════════════════════════════════════╗"
echo "  ║     🎛  TTM_TAM Launcher v2.0                              ║"
echo "  ║     Mərkəzi idarəetmə paneli                               ║"
echo "  ╚════════════════════════════════════════════════════════════╝"
echo ""
echo "  📂 Qovluq:        $APP_DIR"
echo "  🌐 Brauzer:       http://localhost:$PORT"
echo ""

# Lazımi paketlər
Rscript -e '
pkgs <- c("shiny", "bslib", "htmltools", "later")
new <- pkgs[!pkgs %in% installed.packages()[,"Package"]]
if (length(new) > 0) {
  install.packages(new, repos="https://cloud.r-project.org", quiet=TRUE)
}
cat("✓ Paketlər hazırdır\n")
'

exec Rscript -e "
options(shiny.host = '127.0.0.1', shiny.port = $PORT, shiny.launch.browser = TRUE)
setwd('$APP_DIR')
source('$APP_DIR/app.R', chdir = TRUE)
"
```

İcazə:

```bash
chmod +x ~/Desktop/TTM_Claude_1/Launcher/start.command
```

---

## 🛠️ ADDIM 4 — Test

### 1. Launcher işə sal

```bash
~/Desktop/TTM_Claude_1/Launcher/start.command
```

Brauzer **http://localhost:3838** açılmalıdır.

### 2. Yoxlama meyarları

| Meyar | Test |
|---|---|
| ✅ 5 status göstərici | PostgreSQL, Database, Dashboard, Offline, Online |
| ✅ 6 kart | 3 Tətbiq + 3 İdarəetmə |
| ✅ Hər kartda card-status (AKTIV/SÖNDÜ) | Sağ yuxarı |
| ✅ Düymələr işləyir | Başla, Aç, Dayan |
| ✅ Log paneli yenilənir | Hər əməliyyat görünür |
| ✅ İmport modal açılır | Excel_Fayllar/ aylar göstərilir |
| ✅ Hər 5 saniyədə status yenilənir | Real-time |

### 3. Sınaq ssenarisi

```
1. Launcher açıl
2. PostgreSQL söndür → status qırmızı olur
3. PostgreSQL Başla → 2-3 saniyəyə yaşıl olur
4. Offline Agent Başla → status yaşıl, brauzer açılır
5. Offline Agent Aç (artıq açıqdır) → eyni səhifə
6. Offline Agent Dayan → status qırmızı, port boşalır
7. Online Agent Başla → eyni axın
8. İmport et → modal açılır → Aprel seçilir → İmport başlat → log-da pipeline görünür
9. Hesabatlar Aç → Finder qovluq açılır
```

---

## ✅ Yekun struktur

```
~/Desktop/TTM_Claude_1/Launcher/
├── app.R                  ← YENİ (~700 sətir)
├── app.R.backup_*         ← köhnə yedək
└── start.command          ← yenilənmiş
```

---

## 🆘 Mümkün problemlər

| Problem | Həll |
|---------|------|
| `later not found` | `install.packages("later")` |
| Status hərdənbir gec yenilənir | `reactivePoll`-un 5000ms-i daha qısa et: 3000 |
| `start.sh` tapılmadı | Hər tətbiqdə `start.sh` mövcudluğunu yoxla |
| Aprel import xətası | `pipeline/python/orchestrator.py` argumentlərini yoxla (`--year --month`) |
| Hesabatlar boş | `Hesabatlar/R/generate.R --hamisi` argumentini yoxla |
| Modal açılmır | bslib versiya köhnədir, `update.packages("bslib")` |
| 5 saniyə ərzində status dəyişmir | `Sys.sleep` ilə manualca gözləməyin, `reactivePoll` özü idarə edir |

---

## 📊 Niyə bu yanaşma?

| Üstünlük | İzah |
|---|---|
| **Bir pəncərə** | Klient terminal işlətmir, 5 fərqli URL yadda saxlamır |
| **Real-time status** | Hər anda hər şeyin vəziyyəti görünür |
| **Asinxron icra** | Hər tətbiq fonda işə salınır, Launcher donmur |
| **Audit log** | Bütün əməliyyatlar log panelində qalır |
| **Avtomatik PostgreSQL** | Launcher açılanda PostgreSQL avtomatik aktivləşir |
| **İmport sehrbazı** | Excel faylları manual kopyalama yoxdur |

---

**Hazırlandı:** 2026 · ARTI · Təlim Texnologiyaları Mərkəzi (TTM)
**Versiya:** 2.0 — 6 kartlı tam funksional Launcher
