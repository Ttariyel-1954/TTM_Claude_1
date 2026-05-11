# Ətraflı quraşdırma bələdçisi

Bu sənəd **TTM_Claude_1** sistemini yeni Mac-da addım-addım quraşdırmağı izah edir.

> ⚡ Tələsmirsiniz? `bash scripts/bootstrap.sh` hər şeyi bir əmrlə edir.
> Bu sənəd yalnız manual quraşdırma və ya problemləri həll etmək üçündür.

---

## İçindəkilər

1. [Sistem tələbləri](#1-sistem-tələbləri)
2. [Repozitoriyanı klonlama](#2-repozitoriyanı-klonlama)
3. [Avtomatik bootstrap](#3-avtomatik-bootstrap)
4. [Manual quraşdırma](#4-manual-quraşdırma)
5. [.env konfiqurasiya](#5-env-konfiqurasiya)
6. [Excel fayllarının köçürülməsi](#6-excel-fayllarının-köçürülməsi)
7. [İlk işə salma](#7-ilk-işə-salma)
8. [Problem həlli](#8-problem-həlli)

---

## 1. Sistem tələbləri

| Komponent | Versiya | Quraşdırma |
|-----------|---------|------------|
| macOS | 12+ | — |
| Homebrew | son | `bootstrap.sh` quraşdırır |
| PostgreSQL | 17+ | `brew install postgresql@17` |
| Node.js | 18+ | `brew install node` |
| R | 4.3+ | `brew install r` |
| Python | 3.10+ | `brew install python@3.12` |
| Git | son | macOS daxilində |

---

## 2. Repozitoriyanı klonlama

```bash
cd ~/Desktop
git clone https://github.com/Ttariyel-1954/TTM_Claude_1.git
cd TTM_Claude_1
```

---

## 3. Avtomatik bootstrap

```bash
bash scripts/bootstrap.sh
```

Bu skript aşağıdakıları edir:

1. ✅ Homebrew (yoxdursa quraşdırır)
2. ✅ `postgresql@17`, `node`, `r`, `python@3.12`
3. ✅ PostgreSQL servisini başladır
4. ✅ `TTM_TAM_Claude` bazasını yaradır və sxemanı tətbiq edir
5. ✅ `backend/` və `frontend/` üçün `npm install`
6. ✅ Python paketlərini quraşdırır
7. ✅ R paketlərini quraşdırır (shiny, DBI, RPostgres, və s.)
8. ✅ `.env.example` fayllarını `.env`-ə kopyalayır
9. ✅ Skriptlər üçün icra icazəsi verir

---

## 4. Manual quraşdırma

Bootstrap işləməsə və ya manual nəzarət istəyirsinizsə:

### 4.1. Sistem paketləri

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
brew install postgresql@17 node r python@3.12
brew services start postgresql@17
```

### 4.2. Database

```bash
cd ~/Desktop/TTM_Claude_1
for sql in TTM_TAM_Claude/sql/*.sql; do
  psql -d postgres -f "$sql"
done
```

### 4.3. Node.js dependencies

```bash
cd TTM_TAM_Claude/backend  && npm install
cd ../frontend             && npm install
```

### 4.4. Python paketləri

```bash
cd ~/Desktop/TTM_Claude_1
python3 -m pip install -r TTM_TAM_Claude/pipeline/python/requirements.txt
```

### 4.5. R paketləri

```r
install.packages(c(
  "shiny","bslib","DT","DBI","RPostgres","jsonlite","htmltools",
  "plotly","httr2","promises","future","ipc","commonmark",
  "readxl","openxlsx","dplyr","tidyr","lubridate"
))
```

---

## 5. .env konfiqurasiya

Üç `.env` faylı yaratmaq lazımdır:

```bash
cp templates/backend.env.example     TTM_TAM_Claude/.env
cp templates/backend.env.example     TTM_TAM_Claude/backend/.env
cp templates/Online_Agent.env.example Online_Agent/.env
```

`Online_Agent/.env` içində **ANTHROPIC_API_KEY** dəyərini doldurun:

```env
ANTHROPIC_API_KEY=sk-ant-api03-XXXX...
```

Açar üçün: https://console.anthropic.com/settings/keys

---

## 6. Excel fayllarının köçürülməsi

Excel fayllar `Excel_Fayllar/<Ay>/` qovluqlarına manual qoyulmalıdır:

```
Excel_Fayllar/
├── Yanvar/   ← Reyestr_Yanvar.xlsx, Tabel_Yanvar.xlsx, Əmək_h_yanvar.xlsx
├── Fevral/
├── Mart/
├── Aprel/
└── May/
```

Sonra import:

```bash
bash scripts/import_all.sh                # bütün aylar
bash scripts/import_all.sh Mart Aprel May # yalnız seçilmişlər
```

---

## 7. İlk işə salma

### Mərkəzi panel (tövsiyə olunur)

```bash
./Launcher/start.command
```

### Komponentləri ayrılıqda

```bash
./Offline_Agent/start.sh   # http://localhost:4570
./Online_Agent/start.sh    # http://localhost:4571
cd TTM_TAM_Claude && ./scripts/start.sh   # http://localhost:5173
```

---

## 8. Problem həlli

### `psql: command not found`

```bash
echo 'export PATH="/opt/homebrew/opt/postgresql@17/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

### Database mövcuddur, sxemanı yenidən tətbiq etmək lazımdır

```bash
dropdb TTM_TAM_Claude
bash scripts/bootstrap.sh
```

### Status yoxla

```bash
bash scripts/check.sh
```

### Logs

```bash
ls -la Online_Agent/logs/
ls -la Offline_Agent/logs/
ls -la TTM_TAM_Claude/logs/
```

---

📖 Daha qısa istinad: [`QUICK_START.md`](QUICK_START.md)
