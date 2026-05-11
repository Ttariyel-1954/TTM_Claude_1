# ⚡ Quick Start

> Bir səhifəlik istinad. Bütün addımlar [`SETUP.md`](SETUP.md)-də.

## Yeni Mac

```bash
git clone https://github.com/Ttariyel-1954/TTM_Claude_1.git ~/Desktop/TTM_Claude_1
cd ~/Desktop/TTM_Claude_1
bash scripts/bootstrap.sh
# → API açarını Online_Agent/.env-ə əlavə et
./Launcher/start.command
```

## Gündəlik istifadə

```bash
./Launcher/start.command          # mərkəzi panel
bash scripts/check.sh             # status
bash scripts/update.sh            # GitHub-dan yenilə
bash scripts/import_all.sh May    # yeni ay import
bash scripts/backup.sh            # backup
```

## Portlar

| Servis | URL |
|--------|-----|
| Frontend | http://localhost:5173 |
| Backend API | http://localhost:4000 |
| Offline Agent | http://localhost:4570 |
| Online Agent | http://localhost:4571 |

## Tez-tez istifadə olunan əmrlər

| Əməliyyat | Əmr |
|-----------|-----|
| DB-yə qoşul | `psql TTM_TAM_Claude` |
| DB statusu | `brew services list \| grep postgresql` |
| Pipeline işə sal | `bash scripts/import_all.sh <Ay>` |
| Backend-i restart | `cd TTM_TAM_Claude/backend && npm run dev` |
| GitHub yeniləmə | `git pull && bash scripts/update.sh` |
| Yeni Mac-a köçür | `bash scripts/backup.sh` |

## Fayl yerləri

| Fayl | Yer |
|------|-----|
| Database sxema | `TTM_TAM_Claude/sql/*.sql` |
| Backend kod | `TTM_TAM_Claude/backend/src/` |
| Frontend kod | `TTM_TAM_Claude/frontend/src/` |
| Python pipeline | `TTM_TAM_Claude/pipeline/python/` |
| Online Agent | `Online_Agent/app.R` |
| Offline Agent | `Offline_Agent/app.R` |
| Launcher | `Launcher/app.R` |
| Aylıq Excel | `Excel_Fayllar/<Ay>/` |
| Hesabatlar PDF | `Hesabatlar/output/` |
