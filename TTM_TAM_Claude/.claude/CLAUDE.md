# TTM_TAM_Claude — Claude Code Təlimatı

Bu sənəd Claude Code üçün proyekt kontekstini və konvensiyalarını izah edir.

## Proyekt haqqında

**TTM_TAM_Claude** — ARTI/Təlim Texnologiyaları Mərkəzinin tam avtomatlaşdırılmış buxalteriya bazasıdır. 3 Excel faylı (Reyestr, Tabel, Əmək haqqı) ilə hər ay üçün bazanı yeniləyir, kvartal hesabatları üçün çoxaylı dəstək təmin edir.

**Versiya:** 2.0 (TAM)
**Köhnə versiya:** TTM_Claude (`~/Desktop/TTM_claude/agents/offline/app.R`) — toxunulmaz qalır.

## Texnologiya stack

| Layer        | Texnologiya                    |
|--------------|--------------------------------|
| Database     | PostgreSQL@18 (Homebrew)       |
| ETL Pipeline | Python 3.14 (pandas, psycopg2) |
| Backend API  | Node.js 18+ (Express)          |
| Frontend     | React 18 + Vite + Tailwind     |
| Analytics    | R (ggplot2, openxlsx, htmltools) |

## Mühit (Mac, royatalibova)

```bash
DB_NAME=TTM_TAM_Claude
DB_HOST=localhost
DB_PORT=5432
DB_USER=royatalibova       # superuser, parol boş
SHELL=/bin/bash             # ~/.bash_profile
PSQL=/opt/homebrew/opt/postgresql@18/bin/psql
PYTHON=/opt/homebrew/bin/python3
```

## Qovluq strukturu

```
TTM_TAM_Claude/
├── data/                  # Excel input + CSV intermediate
│   ├── input/{YYYY}_{MM}/   # Aylıq Excel fayllar
│   ├── clean/{YYYY}_{MM}/   # Normalizasiya edilmiş CSV-lər
│   └── exports/             # PDF/Excel hesabat çıxışları
├── pipeline/
│   ├── python/            # ETL skriptləri (CƏMİ İNGİLİS rəqəmi prefiksi: 01_, 02_, 03_)
│   └── R/                 # Analitik skriptlər (lib/, reports/, visualizations/)
├── sql/                   # 01-10 nömrələnmiş SQL fayllar (ardıcıllığla icra)
├── backend/src/           # Node.js Express
│   ├── routes/            # /api/{periods,upload,pipeline,...}
│   ├── config/database.js
│   └── server.js
├── frontend/src/          # React + Vite
│   ├── pages/             # Routerin əsas səhifələri
│   ├── components/        # Yenidən istifadə olunan komponentlər
│   └── styles/index.css   # Tailwind + custom
└── scripts/               # bash orchestration (setup/start/make_db/backup)
```

## Verilənlər bazası dizaynı

7 schema:
- `ref` — Lüğətlər (vezife, is_mekani, status_kod, sened_tipi, muqavile_tipi)
- `period` — **Çoxaylı dəstək** (donem cədvəli, hər ay üçün bir sətir)
- `hr` — iscci (PK=fin), reyestr, tabel_aylik
- `payroll` — tabel_gunluk, emek_haqqi
- `audit` — log (trigger ilə avtomatik dəyişiklik tarixçəsi)
- `api` — upload_log, pipeline_run
- `analytics` — view-lar (kvartal, aylar müqayisə, vəzifə statistika)

**Vacib:** Hər data cədvəli `donem_id` ilə `period.donem`-ə bağlanır. Bu çoxaylı dəstək üçündür.

## Konvensiyalar

### Dil
- Bütün UI mətnləri, log mesajları, comment-lər **Azərbaycan dilində**
- SQL sütun adları **latın hərfləri ilə** (məs: `daxilolma_tarixi`, `etibarliliq_statusu`) — Azərbaycan diakritikası SQL identifikatorlarda yox

### Kod stili
- **Python**: PEP 8, type hints arzu olunur, `snake_case`
- **JavaScript**: ES modules (`type: "module"`), `camelCase` funksiyalar, `kebab-case` fayl adları
- **React**: Functional components, hooks, `PascalCase.jsx` komponentlər
- **SQL**: SCHEMA.cədvəl_adı (məs: `hr.iscci`), UPPERCASE açar sözlər

### Dizayn sistemi (Editorial Finance)
- Şriftlər: **Fraunces** (display, serif), **DM Sans** (body), **JetBrains Mono** (rəqəmlər)
- Rənglər: **navy-900** `#0A2540`, **gold-600** `#B45309`, **cream-100** `#FAF7F2`
- Base font: **17px** — istifadəçinin əsas tələbi: KİÇİK ETMƏYİN
- Border radius: 14px (soft), 20px (card)

## Tipik tapşırıqlar

### Yeni ay üçün məlumat yüklə
```bash
# 1. Excel-ləri data/input/2026_05/ qovluğuna kopyala
mkdir -p data/input/2026_05
cp ~/Downloads/Reyestr*.xlsx data/input/2026_05/
cp ~/Downloads/Tabel*.xlsx   data/input/2026_05/
cp ~/Downloads/Əmək*.xlsx    data/input/2026_05/

# 2. Pipeline işə sal
./scripts/make_db.sh 2026 5
```

### Web interfeysi başlat
```bash
./scripts/start.sh
# → http://localhost:5173 (frontend)
# → http://localhost:4000 (backend)
```

### Yalnız bazanı yenidən yarat
```bash
python3 pipeline/python/02_create_database.py --drop
```

### Yedəklə
```bash
./scripts/backup.sh
# → data/archive/TTM_TAM_Claude_YYYYMMDD_HHMMSS.sql.gz
```

## Köhnə system ilə əlaqə

Köhnə `TTM_Claude` bazası **toxunulmazdır** — `~/Desktop/TTM_claude/agents/offline/app.R` hələ də onunla işləyir. Yeni `TTM_TAM_Claude` bazası paralel mövcuddur.

Hər iki baza eyni anda işləyə bilər. Köhnə R Shiny app port 4567-də, yeni sistem port 4000+5173-də işləyir.

## Diqqət edilməli məqamlar

1. **`donem_id` məcburidir** — bütün data INSERT-lərində dövr bağlantısı olmalıdır
2. **`bagli_mi=TRUE`** dövrlərə yeni məlumat əlavə edilə bilməz — trigger qoruyur
3. **FİN UNIQUE-dir** — hr.iscci-də PK olaraq istifadə olunur, kasaaba pozulmasın
4. **Audit trigger** avtomatik işləyir — bütün INSERT/UPDATE/DELETE qeyd olunur
5. **CSV fayllarda** `\copy` istifadə olunur, NULL '' parametri vacibdir
