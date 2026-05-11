# CLAUDE.md — TTM_Claude_1

Bu sənəd **Claude Code** üçün proyekt kontekstini izah edir.

---

## Proyekt nədir?

**TTM_Claude_1** — ARTI/Təlim Texnologiyaları Mərkəzi üçün buxalteriya idarəetmə monorepo-sudur. 5 əlaqəli komponenti birləşdirir:

| Komponent | Texnologiya | Port |
|-----------|-------------|------|
| `Launcher/` | R Shiny | — |
| `TTM_TAM_Claude/` (backend+frontend) | Node.js + React | 4000 / 5173 |
| `Offline_Agent/` | R Shiny | 4570 |
| `Online_Agent/` | R Shiny + Anthropic API | 4571 |
| `Hesabatlar/` | R | — |

**Daha ətraflı:** `TTM_TAM_Claude/.claude/CLAUDE.md` — backend/frontend konvensiyaları üçün.

---

## Mühit (Mac, royatalibova)

```
DB_NAME=TTM_TAM_Claude       (case-sensitive, double-quoted in SQL)
DB_USER=royatalibova         (Mac superuser, parol yoxdur)
DB_HOST=localhost
DB_PORT=5432
SHELL=/bin/bash
```

---

## Konvensiyalar

- **Dil:** Bütün UI mətnləri, log mesajları, comment-lər **Azərbaycan dilində**
- **SQL identifikatorlar:** Latın hərfləri (`daxilolma_tarixi`), diakritikasız
- **JS/Node:** ES modules, `camelCase`
- **Python:** PEP 8, `snake_case`
- **R:** snake_case funksiyalar
- **SQL fayllar:** Nömrələnmiş prefiks (`01_database.sql`, `02_schemas.sql`)

---

## Tipik tapşırıqlar

### Yeni ay üçün məlumat yüklə

```bash
mkdir -p Excel_Fayllar/May
cp ~/Downloads/{Reyestr,Tabel,Əmək}*.xlsx Excel_Fayllar/May/
bash scripts/import_all.sh May
```

### Sistemi başlat

```bash
./Launcher/start.command
```

### Backend dev mode

```bash
cd TTM_TAM_Claude/backend && npm run dev
```

### DB-ni sıfırla

```bash
dropdb TTM_TAM_Claude
bash scripts/bootstrap.sh
```

---

## Diqqət edilməli məqamlar

1. **`donem_id` məcburidir** — bütün data INSERT-lərində dövr bağlantısı olmalıdır
2. **Hər data cədvəli `period.donem`-ə bağlanır** (çoxaylı dəstək)
3. **FİN UNIQUE-dir** — `hr.iscci`-də PK
4. **Audit trigger** avtomatik işləyir (`audit.log`)
5. **`bagli_mi=TRUE`** dövrlərə yeni məlumat əlavə edilə bilməz — trigger qoruyur
6. **`.env` faylları GitHub-a getmir** — pre-commit hook bloklayır
7. **Excel fayllar GitHub-a getmir** — yalnız `Excel_Fayllar/Numuneler/` icazəlidir
8. **Köhnə `TTM_Claude` (port 4567) toxunulmazdır** — paralel mövcuddur

---

## Təhlükəsizlik infrastrukturu

**Repo `private`-dir.** İlk commit-də (214bd1d) 4 ay × 3 fayl real maaş məlumatı public repo-ya getmişdi.
e7b8b90-də `git filter-repo` + force-push ilə tarixdən təmizləndi və repo private edildi.
İncident detalları və bərpa proseduru: `Excel_Fayllar/README.md`.

İki qat müdafiə qurulub:

### 1. Pre-commit hook (`scripts/git-hooks/pre-commit`)

`bootstrap.sh` step 10 `git config core.hooksPath scripts/git-hooks` qurur.
Hər `git commit` zamanı staged fayllar yoxlanılır:

- **Excel guard:** `Excel_Fayllar/<Ay>/*.xlsx` (Numuneler/ xaric) → block
- **`.env` guard:** `*.env`, `.env.local`, `.env.production` (`.env.example` xaric) → block

Bypass: `git commit --no-verify` (təhlükəlidir, hook xəbərdarlıq verir).

### 2. `scripts/check.sh` audit

Tam yoxlama: `bash scripts/check.sh`
Yalnız git guard-lar (CI üçün): `bash scripts/check.sh --ci`

`--ci` rejimi yalnız iki bölmə işlədir (Excel + .env tracking) — exit 1 leak halında.

### Yeni ay əlavə edərkən

```bash
# DOĞRU
mkdir -p Excel_Fayllar/May
cp ~/Downloads/*.xlsx Excel_Fayllar/May/
# ↑ .gitignore avtomatik bloklayır; hook da əlavə qoruyucu

# YANLIŞ — heç vaxt etmə
git add -f Excel_Fayllar/May/*.xlsx   # hook bloklayacaq
git commit --no-verify                # bypass — şəxsi məlumat sızar
```

### Açar sızsa

1. Repo-nu dərhal private et (artıq belədir)
2. Sızmış API açarını **rotasiya et** (console.anthropic.com)
3. `git filter-repo --path <fayl> --invert-paths` ilə tarixdən sil
4. `git push --force` — başqa klonlar yenidən klonlanmalıdır

---

## Skriptlər (root)

| Skript | Nə edir |
|--------|---------|
| `scripts/bootstrap.sh` | Yeni Mac-da tək əmrli quraşdırma (+ hook qurur) |
| `scripts/import_all.sh` | Bütün ayları import |
| `scripts/update.sh` | git pull + npm install |
| `scripts/check.sh` | Sistem statusunu yoxlayır (`--ci` flag dəstəkləyir) |
| `scripts/backup.sh` | DB + Excel + .env backup |
| `scripts/git-hooks/pre-commit` | Excel/.env leak guard (commit zamanı) |

---

## Lokal alt-skriptlər

`TTM_TAM_Claude/scripts/` (köhnə struktur, hələ də işləyir):
- `setup.sh` — backend/frontend dependencies
- `make_db.sh <YYYY> <MM>` — bir ay üçün pipeline
- `start.sh` / `stop.sh` — dev serverlər
- `backup.sh` — DB-only backup
