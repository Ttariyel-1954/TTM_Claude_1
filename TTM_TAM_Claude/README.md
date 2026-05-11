# TTM_TAM_Claude

> **Tam avtomatlaşdırılmış buxalteriya idarəetmə sistemi**
> ARTI / Təlim Texnologiyaları Mərkəzi · 2026

3 Excel faylı (Reyestr, Tabel, Əmək haqqı) verilir → hazır PostgreSQL bazası, gözəl dashboard, kvartal hesabatları çıxır.

---

## ✨ Əsas xüsusiyyətlər

- **🗄️ Tam avtomatlaşdırma** — 3 Excel faylı yüklənir, sistem qalanını edir
- **📅 Çoxaylı dəstək** — bir bazada bütün aylar saxlanır, kvartal hesabatları üçün
- **🎨 Editorial Finance dizayn** — Fraunces + DM Sans şriftləri, deep navy + warm gold
- **📊 Dashboard** — KPI-lar, qrafiklər, tarixçə, tarixi müqayisə
- **📥 Excel ixrac** — hər hesabat 1 klikdə Excel-ə çıxır
- **🔐 Audit log** — bütün dəyişikliklər avtomatik trigger ilə qeyd olunur
- **🌐 Tam stack** — PostgreSQL + Python ETL + Node.js API + React frontend + R analitika

---

## 📂 Quruluş

```
TTM_TAM_Claude/
├── data/                    # Excel input + intermediate files
│   ├── input/2026_04/       # Aylıq Excel fayllar (3 ədəd)
│   ├── clean/2026_04/       # Normalizasiya edilmiş CSV
│   └── exports/             # Excel/HTML hesabat çıxışları
│
├── sql/                     # 10 ardıcıllı SQL fayl (01-10)
├── pipeline/
│   ├── python/              # ETL (Excel→CSV→PostgreSQL)
│   └── R/                   # Analitik skriptlər (kvartal, vizual)
│
├── backend/                 # Node.js Express API (port 4000)
│   └── src/
│       ├── routes/          # /api/{periods, upload, pipeline, ...}
│       ├── config/          # database connection
│       └── server.js
│
├── frontend/                # React + Vite + Tailwind (port 5173)
│   └── src/
│       ├── pages/           # Home, Upload, Employees, Payroll, Quarterly, ...
│       ├── components/      # Layout, Dashboard, Upload, Reports
│       └── styles/index.css
│
├── scripts/                 # bash köməkçiləri
│   ├── setup.sh             # İlk dəfə qurma
│   ├── make_db.sh           # Aylıq pipeline
│   ├── start.sh             # Backend + Frontend birlikdə
│   ├── stop.sh
│   └── backup.sh            # PostgreSQL yedəklə
│
├── .claude/CLAUDE.md        # Claude Code üçün proyekt təlimatı
└── docs/                    # Architecture, deployment, user guide
```

---

## 🚀 Sürətli başlanğıc

### 1. İlk dəfə qurma (5-10 dəq)

```bash
cd ~/Desktop/TTM_TAM_Claude
./scripts/setup.sh
```

Bu skript:
- Python paketləri quraşdırır
- Node.js modulları quraşdırır (backend + frontend)
- `.env` faylını yaradır
- Sual verir: PostgreSQL bazasını qurmaq istəyirsən? (`y`)

### 2. Yeni ay üçün məlumat yüklə

**Variant A — Bash skripti ilə:**
```bash
# Excel faylları aprel 2026 üçün
mkdir -p data/input/2026_04
cp ~/Desktop/TTM_Claude_1/*.xlsx data/input/2026_04/

# Pipeline işə sal
./scripts/make_db.sh 2026 4
```

**Variant B — Web interfeysi ilə:**
```bash
./scripts/start.sh
# Brauzer açılır → http://localhost:5173
# "Məlumat yüklə" → ay seç → 3 fayl drop → "Bazanı yarat və yüklə"
```

### 3. Dashboard-a baxın

```bash
./scripts/start.sh
```

Avtomatik açılır: **http://localhost:5173**

---

## 🗄️ Verilənlər bazası dizaynı

```
TTM_TAM_Claude (PostgreSQL@18, UTF-8, Asia/Baku)
│
├── 📂 ref/         — Lüğətlər (vezife, is_mekani, status_kod, ...)
├── 📅 period/      — donem (il, ay, kvartal — ÇOXAYLI DƏSTƏK)
├── 👥 hr/          — iscci, reyestr, tabel_aylik
├── 💰 payroll/     — tabel_gunluk, emek_haqqi
├── 📋 audit/       — log (avtomatik trigger ilə)
├── 🔌 api/         — upload_log, pipeline_run
└── 📊 analytics/   — v_kvartal_hesabati, v_ayliq_emek_haqqi, v_aylar_muqayise
```

**Vacib:** Hər data cədvəli `donem_id` ilə `period.donem`-ə bağlanır. Bu çoxaylı dəstək üçündür.

---

## 🎨 Dizayn

**Editorial Finance** — sofistike maliyyə nəşriyyatı estetikası:

| Element | Dəyər |
|---------|-------|
| Display font | Fraunces (serif, variable) |
| Body font | DM Sans (sans, variable) |
| Mono font | JetBrains Mono |
| Primary | navy-900 `#0A2540` |
| Accent | gold-600 `#B45309` |
| Background | cream-100 `#FAF7F2` |
| Base font size | **17px** (oxunaqlı) |
| Headings | 32-56px |

---

## 🛠️ Texnologiya stack

- **PostgreSQL@18** (Homebrew, Apple Silicon)
- **Python 3.14** — pandas, psycopg2, openpyxl, rich, sqlalchemy
- **Node.js 18+** — Express, pg, multer, exceljs, helmet
- **React 18 + Vite 5** — Tailwind, recharts, lucide-react, react-dropzone
- **R 4+** — ggplot2, openxlsx, htmltools, DBI/RPostgres

---

## 📋 API endpoint-ləri

```
GET  /health                            — Sağlamlıq yoxlaması
GET  /api/periods                       — Bütün dövrlər
POST /api/periods                       — Yeni dövr yarat
GET  /api/periods/list/quarters         — Kvartal xülasəsi

POST /api/upload                        — 3 Excel fayl yüklə
GET  /api/upload/log                    — Yükləmə tarixçəsi

POST /api/pipeline/run                  — Pipeline işə sal
GET  /api/pipeline/status/:run_uuid     — Real-time status
GET  /api/pipeline/history              — Tarixçə

GET  /api/employees                     — İşçilər (search + pagination)
GET  /api/employees/:fin                — İşçi detalı

GET  /api/payroll                       — Əmək haqqı (filtrlər)
GET  /api/payroll/by-period/:donem_id   — Dövr xülasəsi

GET  /api/reports/quarterly             — Kvartal hesabatları
GET  /api/reports/monthly-comparison    — Aylar arası müqayisə
GET  /api/reports/annual/:il            — İllik xülasə

GET  /api/stats/dashboard               — KPI-lar
GET  /api/stats/by-vezife               — Vəzifə üzrə

GET  /api/export/payroll/:donem_id      — Əmək haqqı Excel
GET  /api/export/quarterly/:il/:kvartal — Kvartal Excel
GET  /api/export/employees              — İşçilər Excel
```

---

## 🔧 İdarəetmə əmrləri

```bash
# Bazanı tam silib yenidən yarat
python3 pipeline/python/02_create_database.py --drop

# Bir aylıq pipeline (komandasız)
python3 pipeline/python/orchestrator.py --year 2026 --month 4

# Yedəklə
./scripts/backup.sh

# R analitika
Rscript pipeline/R/reports/kvartal_hesabati.R 2026 1

# Backend yalnız
cd backend && npm run dev

# Frontend yalnız
cd frontend && npm run dev
```

---

## 🆚 Köhnə TTM_Claude ilə fərq

| | Köhnə (TTM_Claude) | Yeni (TTM_TAM_Claude) |
|---|---|---|
| Baza | TTM_Claude | TTM_TAM_Claude |
| Aylıq dəstək | Bir ay | **Bütün aylar (period.donem)** |
| Kvartal hesabat | Yox | **Var (v_kvartal_hesabati)** |
| Frontend | R Shiny | **React + Vite** |
| Backend | R Shiny server | **Node.js Express** |
| ETL | Manual | **Avtomat orchestrator** |
| Dashboard | bslib | **Editorial Finance** |
| Audit | Yox | **JSONB trigger** |

> Köhnə sistem (`~/Desktop/TTM_claude/agents/offline/app.R`) toxunulmaz qalır.

---

## 📝 Mühit dəyişənləri (.env)

```env
DB_NAME=TTM_TAM_Claude
DB_HOST=localhost
DB_PORT=5432
DB_USER=royatalibova
DB_PASSWORD=

PORT=4000
NODE_ENV=development
FRONTEND_URL=http://localhost:5173
```

---

## 🎯 İstifadə nümunəsi

**Tariyel müəllim, hər ay başında:**

1. ARTİ-dən 3 Excel faylı alırsınız (Reyestr, Tabel, Əmək haqqı)
2. `./scripts/start.sh` → brauzer açılır
3. "Məlumat yüklə" → Aprel 2026 → 3 faylı drop edirsiniz
4. "Bazanı yarat və yüklə" düyməsi → 30-60 saniyə gözləyirsiniz
5. Dashboard hazırdır: KPI-lar, qrafiklər, kvartal müqayisə, ixrac
6. Hər kvartalın sonunda → "Kvartal hesabatları" → Excel ixrac → təqdim

---

## 📞 Dəstək

Layihə Tariyel Talıbov üçün hazırlandı (ARTI Deputy Director).
GitHub: [Ttariyel-1954](https://github.com/Ttariyel-1954) · ttariyel.tech

**Versiya:** 2.0 (TAM) · **Tarix:** May 2026
