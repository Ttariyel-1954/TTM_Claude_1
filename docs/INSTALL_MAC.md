# INSTALL_MAC.md
# TTM_TAM — macOS üçün addım-addım quraşdırma təlimatı

> **Bu sənəd kim üçündür?**
> Heç bir proqramlaşdırma təcrübəsi olmayan macOS istifadəçiləri üçün. Hər addım izah olunub. Hər Terminal əmri yapışdırıla bilər. Apple Silicon (M1/M2/M3/M4) və Intel Mac-lər üçün uyğundur.

---

## Sənədin strukturu

- **Hissə 0:** Lazım olan proqramların quraşdırılması (Homebrew, Git, R, Node.js, PostgreSQL)
- **Hissə 1:** GitHub-dan layihəni endirmə
- **Hissə 2:** PostgreSQL bazasını qurma
- **Hissə 3:** `.env` fayllarını yaratmaq
- **Hissə 4:** R və Node.js paketlərini quraşdırma
- **Hissə 5:** Tətbiqlərə başlatma və brauzerdə test
- **Hissə 6:** Problem həlli (FAQ)

---

# HİSSƏ 0 — Lazım olan proqramların quraşdırılması

## 0.1 — Homebrew (paket meneceri)

Homebrew Mac üçün universal paket menecerdir. Onunla digər proqramları asanlıqla yükləyəcəyik.

**Terminal aç:** Spotlight (Cmd+Space) → "Terminal" yaz → Enter

Bu əmri terminala yapışdır:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Quraşdırma 5-10 dəqiqə çəkə bilər. Sona qədər gözlə.

**Yoxla:**
```bash
brew --version
```

Çıxış: `Homebrew 4.x.x`

⚠️ **Apple Silicon (M1/M2/M3) üçün vacib:** Quraşdırma bitdikdən sonra terminal sənə **iki əmr** göstərəcək (PATH əlavə etmək üçün). Onları **mütləq icra et**, yoxsa `brew` tanınmayacaq.

## 0.2 — Git

```bash
brew install git
```

**Yoxla:**
```bash
git --version
```

Çıxış: `git version 2.50.x`

## 0.3 — R

```bash
brew install --cask r
```

`--cask` macOS GUI proqramları üçündür. R bir GUI tətbiqdir.

**Yoxla:**
```bash
Rscript --version
```

Çıxış: `Rscript (R) version 4.4.x`

## 0.4 — Node.js

```bash
brew install node
```

**Yoxla:**
```bash
node --version
npm --version
```

Çıxış: `v20.x.x` və `10.x.x`

## 0.5 — PostgreSQL

```bash
brew install postgresql@17
```

**Avtomatik başlatma üçün:**
```bash
brew services start postgresql@17
```

**PATH-a əlavə et** (Apple Silicon-da `/opt/homebrew`, Intel-də `/usr/local`):

Apple Silicon üçün:
```bash
echo 'export PATH="/opt/homebrew/opt/postgresql@17/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

Intel üçün:
```bash
echo 'export PATH="/usr/local/opt/postgresql@17/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

**Yoxla:**
```bash
psql --version
```

Çıxış: `psql (PostgreSQL) 17.x`

⚠️ **macOS PostgreSQL fərqi:** Mac-də Homebrew quraşdıranda `postgres` super-istifadəçi yox, **sənin Mac istifadəçi adın** super-istifadəçi olur (`royatalibova`, `user` və s.). Bu trust auth-dur (parol istəmir). Bu fərq Windows-dan vacib məqamdır — `.env`-də `DB_USER` sənin Mac adın olmalıdır, parol boş.

**İstifadəçi adını bilmək üçün:**
```bash
whoami
```

Çıxan ad (məsələn `royatalibova`) `.env`-də `DB_USER` olacaq.

---

# HİSSƏ 1 — GitHub-dan layihəni endirmə

## 1.1 — Köhnə qovluğu sil (əgər varsa)

```bash
# Yoxla: köhnə qovluq varmı?
ls ~/Desktop/TTM_Claude_1 2>/dev/null && echo "VAR — silinməlidir" || echo "Yoxdur"
```

Əgər **VAR** çıxırsa, sil:

```bash
rm -rf ~/Desktop/TTM_Claude_1
```

## 1.2 — GitHub-dan klone et

```bash
cd ~/Desktop
git clone https://github.com/Ttariyel-1954/TTM_Claude_1.git
```

Çıxış:
```
Cloning into 'TTM_Claude_1'...
remote: Enumerating objects: 162, done.
...
Receiving objects: 100% (162/162), 1.09 MiB | 1.71 MiB/s, done.
```

## 1.3 — Yoxla

```bash
cd ~/Desktop/TTM_Claude_1
ls
```

Görəcəksən bu papkalar:
- docs
- Excel_Fayllar
- Hesabatlar
- **Launcher**
- **Offline_Agent**
- **Online_Agent**
- scripts
- start
- templates
- **TTM_TAM_Claude**
- web

---

# HİSSƏ 2 — PostgreSQL bazasını qurma

## 2.1 — Bazanı yarat

```bash
createdb TTM_TAM_Claude
```

Bu sənin Mac istifadəçinin adı altında bazanı yaradır.

**Yoxla:**
```bash
psql -l
```

`TTM_TAM_Claude` siyahıda olmalıdır.

## 2.2 — Bazaya dump-dan veri import et

**A) Əgər sənin dump faylın var** (`TTM_TAM_Claude_dump.sql`):

```bash
psql -d TTM_TAM_Claude -f ~/Desktop/TTM_TAM_Claude_dump.sql
```

Bir neçə dəqiqə gözlə. Sonda 0 xəta olmalıdır.

**B) Əgər dump yoxdur** — sxema yarat (verisiz):

```bash
cd ~/Desktop/TTM_Claude_1/TTM_TAM_Claude/sql
for f in *.sql; do
    echo "Icra olunur: $f"
    psql -d TTM_TAM_Claude -f "$f"
done
```

⚠️ Verisi olmayacaq — klient təqdimat üçün uyğun deyil.

## 2.3 — Bazanı yoxla

```bash
psql -d TTM_TAM_Claude -c "SELECT 'period.donem' AS jedvel, COUNT(*) FROM period.donem UNION ALL SELECT 'hr.iscci', COUNT(*) FROM hr.iscci UNION ALL SELECT 'payroll.emek_haqqi', COUNT(*) FROM payroll.emek_haqqi;"
```

Çıxış olmalıdır (təxminən):
```
       jedvel       |  say
--------------------+-------
 period.donem       |     5
 hr.iscci           |  3392
 payroll.emek_haqqi | 13219
```

---

# HİSSƏ 3 — .env fayllarını yaratmaq

Mac-də 3 ədəd `.env` faylı lazımdır. **DB_USER sənin Mac istifadəçi adın olmalıdır** (Windows-dan fərqli olaraq).

İstifadəçi adını al:
```bash
MY_USER=$(whoami)
echo "Sənin Mac istifadəçi adın: $MY_USER"
```

## 3.1 — Offline_Agent/.env

```bash
cd ~/Desktop/TTM_Claude_1

cat > Offline_Agent/.env << EOF
# PostgreSQL bağlantı (Mac — trust auth, parol boş)
DB_HOST=localhost
DB_PORT=5432
DB_NAME=TTM_TAM_Claude
DB_USER=$(whoami)
DB_PASSWORD=

# Anthropic Claude API (Offline_Agent-də istifadə olunmur)
ANTHROPIC_API_KEY=
ANTHROPIC_MODEL=claude-sonnet-4-5

# Tətbiq
APP_PORT=4570
APP_TIMEZONE=Asia/Baku
APP_LOG_LEVEL=info
EOF

echo "✓ Offline_Agent/.env yaradıldı"
cat Offline_Agent/.env
```

## 3.2 — Online_Agent/.env (API key lazımdır!)

```bash
cat > Online_Agent/.env << EOF
# PostgreSQL bağlantı
DB_HOST=localhost
DB_PORT=5432
DB_NAME=TTM_TAM_Claude
DB_USER=$(whoami)
DB_PASSWORD=

# Anthropic Claude API — LAZIMDIR
ANTHROPIC_API_KEY=BURAYA_API_KEY_YAZ
ANTHROPIC_MODEL=claude-sonnet-4-5
ANTHROPIC_MAX_TOKENS=4096

# Tətbiq
APP_PORT=4571
APP_TIMEZONE=Asia/Baku
APP_LOG_LEVEL=info
EOF

echo "✓ Online_Agent/.env yaradıldı"
echo "⚠ API key əlavə etmək lazımdır!"
```

## 3.3 — API key əlavə et

API key Anthropic Console-dan alınır: https://console.anthropic.com/settings/keys

```bash
# nano ilə aç
nano Online_Agent/.env
```

- `BURAYA_API_KEY_YAZ` yazısını tap (Ctrl+W ilə axtar)
- Onun yerinə həqiqi API key-i yapışdır
- **Ctrl+O** → Enter (yaddaşa)
- **Ctrl+X** (çıx)

## 3.4 — TTM_TAM_Claude/backend/.env

```bash
cat > TTM_TAM_Claude/backend/.env << EOF
DB_HOST=localhost
DB_PORT=5432
DB_NAME=TTM_TAM_Claude
DB_USER=$(whoami)
DB_PASSWORD=

PORT=3001
NODE_ENV=development
EOF

echo "✓ TTM_TAM_Claude/backend/.env yaradıldı"
```

---

# HİSSƏ 4 — R və Node.js paketlərini quraşdırma

## 4.1 — R paketləri (10-15 dəqiqə)

```bash
cd ~/Desktop/TTM_Claude_1

Rscript -e '
pkgs <- c(
  "shiny", "bslib", "htmltools", "later",
  "DBI", "RPostgres",
  "plotly", "DT",
  "dplyr", "tidyr", "magrittr",
  "jsonlite", "httr", "httr2",
  "openxlsx",
  "ipc", "future", "promises", "callr", "uuid",
  "tibble", "purrr", "stringr", "rlang", "glue", "lubridate"
)
installed <- installed.packages()[, "Package"]
missing <- pkgs[!pkgs %in% installed]
if (length(missing) > 0) {
  cat("Quraşdırılacaq:", length(missing), "paket\n")
  install.packages(missing, repos = "https://cloud.r-project.org")
} else {
  cat("Bütün paketlər artıq quraşdırılıb\n")
}
'
```

⏳ 10-15 dəq çəkə bilər.

## 4.2 — Node.js paketləri

```bash
# Backend
cd ~/Desktop/TTM_Claude_1/TTM_TAM_Claude/backend
npm install --no-audit --no-fund

# Frontend
cd ~/Desktop/TTM_Claude_1/TTM_TAM_Claude/frontend
npm install --no-audit --no-fund
```

---

# HİSSƏ 5 — Tətbiqlərə başlatma

## 5.1 — Offline_Agent (Port 4570)

**Yeni Terminal pəncərəsi aç** (Cmd+T):

```bash
cd ~/Desktop/TTM_Claude_1/Offline_Agent
Rscript -e "shiny::runApp(appDir = getwd(), port = 4570, host = '127.0.0.1', launch.browser = TRUE)"
```

Brauzer avtomatik açılacaq: **http://127.0.0.1:4570**

⚠️ Terminal pəncərəsini bağlama — Shiny server orada işləyir.

## 5.2 — Online_Agent (Port 4571)

**Yeni Terminal pəncərəsi** (Cmd+T):

```bash
cd ~/Desktop/TTM_Claude_1/Online_Agent
Rscript -e "shiny::runApp(appDir = getwd(), port = 4571, host = '127.0.0.1', launch.browser = TRUE)"
```

Brauzer: **http://127.0.0.1:4571**

## 5.3 — Launcher (Port 3838) — istəyə görə

```bash
cd ~/Desktop/TTM_Claude_1/Launcher
Rscript -e "shiny::runApp(appDir = getwd(), port = 3838, host = '127.0.0.1', launch.browser = TRUE)"
```

Brauzer: **http://127.0.0.1:3838**

---

# HİSSƏ 6 — Problem həlli (FAQ)

## Q1: `psql` əmri tanınmır

**Səbəb:** PostgreSQL PATH-a əlavə olunmayıb.

**Həll:**
```bash
echo 'export PATH="/opt/homebrew/opt/postgresql@17/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

Apple Silicon üçün `/opt/homebrew/...`, Intel üçün `/usr/local/...`.

## Q2: "permission denied" PostgreSQL-də

**Səbəb:** Bazanı `postgres` istifadəçi adı altında axtarırsan, amma Mac-də o yoxdur.

**Həll:** `.env`-də `DB_USER=postgres` deyil, sənin Mac adın olmalıdır:
```bash
whoami  # Bunun çıxışını DB_USER kimi yaz
```

## Q3: "no package called 'ipc'"

**Həll:**
```bash
Rscript -e "install.packages('ipc', repos='https://cloud.r-project.org')"
```

## Q4: KPI kartları boşdur

**Səbəb:** PostgreSQL xidməti dayanıb.

**Həll:**
```bash
brew services restart postgresql@17
```

## Q5: "Connection refused" portda

**Həll:**
```bash
# Portu kim tutur?
lsof -i :4570

# Prosesi öldür
kill -9 <PID>
```

## Q6: Excel (.xlsx) açılmır

**Səbəb:** openxlsx köhnə versiya.

**Həll:**
```bash
Rscript -e "install.packages('openxlsx', repos='https://cloud.r-project.org')"
```

---

# Əlavə: Hər gün başlatma

**Variant 1 — Terminal komandalarla:**

Yeni Terminal pəncərəsi:
```bash
cd ~/Desktop/TTM_Claude_1/Offline_Agent
Rscript -e "shiny::runApp(appDir = getwd(), port = 4570, host = '127.0.0.1', launch.browser = TRUE)"
```

İkinci pəncərə:
```bash
cd ~/Desktop/TTM_Claude_1/Online_Agent
Rscript -e "shiny::runApp(appDir = getwd(), port = 4571, host = '127.0.0.1', launch.browser = TRUE)"
```

**Variant 2 — Start scriptlər:**

```bash
~/Desktop/TTM_Claude_1/Offline_Agent/start.sh
```

---

# Texniki dəstək

GitHub: https://github.com/Ttariyel-1954/TTM_Claude_1

---

**Sənəd versiyası:** 1.0
**Tarix:** 11 May 2026
**Müəllif:** Tariyel Talibov (ARTI)
**Stack:** R Shiny + PostgreSQL + Node.js + Claude API
