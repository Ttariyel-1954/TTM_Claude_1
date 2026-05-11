# INSTALL_WINDOWS.md
# TTM_TAM — Windows üçün addım-addım quraşdırma təlimatı

> **Bu sənəd kim üçündür?**
> Heç bir proqramlaşdırma təcrübəsi olmayan istifadəçilər üçün hazırlanıb. Hər addım izah olunub. Hər PowerShell əmri eyni ilə yazılıb. Sual yaranarsa, izahı yenidən oxuyun.

---

## Sənədin strukturu

- **Hissə 0:** Lazım olan proqramların quraşdırılması (Git, R, Node.js, PostgreSQL)
- **Hissə 1:** GitHub-dan layihəni endirmə
- **Hissə 2:** PostgreSQL bazasını qurma
- **Hissə 3:** `.env` fayllarını yaratmaq
- **Hissə 4:** R və Node.js paketlərini quraşdırma
- **Hissə 5:** Tətbiqlərə başlatma və brauzerdə test
- **Hissə 6:** Problem həlli (FAQ)

---

# HİSSƏ 0 — Lazım olan proqramların quraşdırılması

Sənin Windows kompüterində 4 proqram olmalıdır:

| # | Proqram | Versiya | Yükləmə linki |
|---|---|---|---|
| 1 | **Git** | 2.50+ | https://git-scm.com/download/win |
| 2 | **R** | 4.4+ | https://cran.r-project.org/bin/windows/base/ |
| 3 | **Node.js** | 20+ (LTS) | https://nodejs.org/ |
| 4 | **PostgreSQL** | 17 (Windows installer) | https://www.postgresql.org/download/windows/ |

## 0.1 — Git quraşdırma

1. **Brauzer aç** → https://git-scm.com/download/win
2. **"Click here to download"** düyməsinə bas (`Git-2.x.x-64-bit.exe` faylı endirilir)
3. Endirilmiş faylı **iki dəfə klik** edib aç
4. Quraşdırmada hər addımda **"Next"** düyməsinə bas (default parametrlər yaxşıdır)
5. **"Install"** düyməsi → gözlə → **"Finish"**
6. Yoxla (PowerShell aç → bu əmri yapışdır):
   ```powershell
   git --version
   ```
   Çıxış olmalıdır: `git version 2.50.0.windows.1` və ya yaxın bir versiya

## 0.2 — R quraşdırma

1. https://cran.r-project.org/bin/windows/base/
2. **"Download R-4.4.x for Windows"** klik
3. `R-4.4.x-win.exe` endirilir → iki dəfə klik
4. Quraşdırmada:
   - Dil: **English** (qarışıqlıq yaratmasın)
   - Hər addımda **"Next"**
   - **"Install"** → gözlə → **"Finish"**
5. Yoxla:
   ```powershell
   Rscript --version
   ```
   Çıxış olmalıdır: `Rscript (R) version 4.4.x (...)`

## 0.3 — Node.js quraşdırma

1. https://nodejs.org/
2. **"LTS"** (sol yaşıl) düyməsinə bas — `node-v20.x.x-x64.msi` endirilir
3. İki dəfə klik → quraşdırma:
   - **"Next"** → "I accept" → "Next"
   - Default qovluq → **"Next"**
   - **"Install"** (bu Administrator parolu istəyə bilər)
   - **"Finish"**
4. Yoxla (yeni PowerShell aç!):
   ```powershell
   node --version
   npm --version
   ```
   Çıxış olmalıdır: `v20.x.x` və `10.x.x`

## 0.4 — PostgreSQL quraşdırma

⚠️ **DİQQƏT:** Burada təyin etdiyin parol **çox vacibdir**. Yaddaşda saxla, yaza et.

1. https://www.postgresql.org/download/windows/ → **"Download the installer"**
2. EnterpriseDB səhifəsi açılır → **PostgreSQL 17.x** üçün Windows x86-64 endir
3. `postgresql-17.x-windows-x64.exe` endirilir → iki dəfə klik
4. Quraşdırma:
   - **"Next"** → default qovluq (`C:\Program Files\PostgreSQL\17`)
   - **Komponentlər:** hamısı seçili olsun (PostgreSQL Server, pgAdmin 4, Stack Builder, Command Line Tools) → **"Next"**
   - Data Directory: default → **"Next"**
   - 🔑 **Parol ekranı** — burada parolu daxil et:
     - Tövsiyə: **`TTM2026`** (bu sənədə uyğun)
     - Təkrar yaz → **"Next"**
   - Port: **5432** (default, dəyişmə) → **"Next"**
   - Locale: **Default locale** → **"Next"**
   - **"Next"** → **"Next"** → **"Install"** (bir neçə dəqiqə gözlə)
   - Sonda Stack Builder soruşacaq → **"Cancel"** (lazım deyil)
5. **PATH-a əlavə et** (vacibdir!):
   - PowerShell aç (Administrator olaraq) və bu əmri yapışdır:
     ```powershell
     [Environment]::SetEnvironmentVariable("Path", $env:Path + ";C:\Program Files\PostgreSQL\17\bin", [EnvironmentVariableTarget]::User)
     ```
   - **PowerShell-i bağla və yenidən aç** (PATH yenilənməsi üçün)
6. Yoxla:
   ```powershell
   psql --version
   ```
   Çıxış olmalıdır: `psql (PostgreSQL) 17.x`

---

# HİSSƏ 1 — GitHub-dan layihəni endirmə

Bu addımda **TTM_Claude_1** layihəsini Desktop-a klone edirik.

## 1.1 — Köhnə qovluğu sil (əgər varsa)

PowerShell-də (Administrator olaraq) yapışdır:

```powershell
# Yoxla: köhnə qovluq varmı?
Test-Path "C:\Users\$env:USERNAME\Desktop\TTM_Claude_1"
```

- Əgər **False** çıxırsa → 1.2-yə keç
- Əgər **True** çıxırsa → əvvəlcə sil:

```powershell
# Köhnə qovluğu sil
Remove-Item -Path "C:\Users\$env:USERNAME\Desktop\TTM_Claude_1" -Recurse -Force

# Yoxla — silindi?
Test-Path "C:\Users\$env:USERNAME\Desktop\TTM_Claude_1"
# False çıxmalıdır
```

## 1.2 — GitHub-dan klone et

```powershell
# Desktop-a get
cd C:\Users\$env:USERNAME\Desktop

# GitHub-dan klone et (bu 10-30 saniyə çəkir)
git clone https://github.com/Ttariyel-1954/TTM_Claude_1.git
```

Çıxışda görəcəksən:
```
Cloning into 'TTM_Claude_1'...
remote: Enumerating objects: 162, done.
remote: Counting objects: 100% (162/162), done.
...
Receiving objects: 100% (162/162), 1.09 MiB | 1.71 MiB/s, done.
```

## 1.3 — Yoxla

```powershell
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1
Get-ChildItem | Select-Object Name | Format-Table
```

Görmlisən bu papkalar (11 ədəd):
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

PowerShell-də yapışdır (parol soruşulanda **TTM2026** yaz):

```powershell
psql -U postgres -c "CREATE DATABASE \"TTM_TAM_Claude\" WITH ENCODING='UTF8';"
```

Çıxış: `CREATE DATABASE` — uğurlu yaranma.

⚠️ Əgər **already exists** xətası gəlirsə, baza onsuz da var. Növbəti addıma keç.

## 2.2 — Bazaya dump-dan veri import et

**A) Əgər sənin dump faylın var** (`TTM_TAM_Claude_dump.sql`):

1. Dump faylını Desktop-a köçür (USB və ya başqa mənbədən)
2. PowerShell-də:
   ```powershell
   psql -U postgres -d TTM_TAM_Claude -f "C:\Users\$env:USERNAME\Desktop\TTM_TAM_Claude_dump.sql"
   ```
3. Parol istəyəcək: `TTM2026`
4. Bir neçə dəqiqə gözlə — minlərlə sətir import olunur

**B) Əgər dump yoxdur** — sıfırdan sxema yarat (verisiz):

```powershell
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1\TTM_TAM_Claude\sql

# Sxemaları və cədvəlləri yarat
Get-ChildItem -Filter "*.sql" | Sort-Object Name | ForEach-Object {
    Write-Host "Icra olunur: $($_.Name)" -ForegroundColor Cyan
    psql -U postgres -d TTM_TAM_Claude -f $_.FullName
}
```

⚠️ Veri olmayacaq — bu yalnız sxema üçündür. Klient təqdimat üçün **B variantı uyğun deyil**.

## 2.3 — Bazanı yoxla

```powershell
psql -U postgres -d TTM_TAM_Claude -c "SELECT 'period.donem' AS jedvel, COUNT(*) FROM period.donem UNION ALL SELECT 'hr.iscci', COUNT(*) FROM hr.iscci UNION ALL SELECT 'payroll.emek_haqqi', COUNT(*) FROM payroll.emek_haqqi;"
```

Çıxış olmalıdır (təxminən):
```
       jedvel       |  say
--------------------+-------
 period.donem       |     5
 hr.iscci           |  3392
 payroll.emek_haqqi | 13219
```

Əgər boş sətirlər çıxırsa, dump tam import olunmayıb — 2.2-yə qayıt.

---

# HİSSƏ 3 — .env fayllarını yaratmaq

3 ədəd `.env` faylı lazımdır. **Hər birində PostgreSQL bağlantı parametrləri olmalıdır**, **Online_Agent** üçün isə əlavə olaraq **Anthropic API key**.

## 3.1 — Offline_Agent\.env

PowerShell-də yapışdır:

```powershell
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1

$envOffline = @'
# PostgreSQL bağlantı
DB_HOST=localhost
DB_PORT=5432
DB_NAME=TTM_TAM_Claude
DB_USER=postgres
DB_PASSWORD=TTM2026

# Anthropic Claude API (Offline_Agent-də istifadə olunmur)
ANTHROPIC_API_KEY=
ANTHROPIC_MODEL=claude-sonnet-4-5

# Tətbiq
APP_PORT=4570
APP_TIMEZONE=Asia/Baku
APP_LOG_LEVEL=info
'@

[System.IO.File]::WriteAllText("$pwd\Offline_Agent\.env", $envOffline, [System.Text.UTF8Encoding]::new($false))

Write-Host "OK: Offline_Agent\.env yaradildi" -ForegroundColor Green
```

⚠️ **`[System.IO.File]::WriteAllText` istifadə edirik** çünki PowerShell-in `Out-File -Encoding utf8` BOM (gizli simvol) əlavə edir, R bunu oxuya bilmir.

## 3.2 — Online_Agent\.env

```powershell
$envOnline = @'
# PostgreSQL bağlantı
DB_HOST=localhost
DB_PORT=5432
DB_NAME=TTM_TAM_Claude
DB_USER=postgres
DB_PASSWORD=TTM2026

# Anthropic Claude API — LAZIMDIR
ANTHROPIC_API_KEY=BURAYA_API_KEY_YAZ
ANTHROPIC_MODEL=claude-sonnet-4-5
ANTHROPIC_MAX_TOKENS=4096

# Tətbiq
APP_PORT=4571
APP_TIMEZONE=Asia/Baku
APP_LOG_LEVEL=info
'@

[System.IO.File]::WriteAllText("$pwd\Online_Agent\.env", $envOnline, [System.Text.UTF8Encoding]::new($false))

Write-Host "OK: Online_Agent\.env yaradildi" -ForegroundColor Yellow
Write-Host "DIQQET: API key elave etmek lazimdir!" -ForegroundColor Red
```

## 3.3 — Online_Agent üçün API key əlavə et

API key Anthropic Console-dan alınır: https://console.anthropic.com/settings/keys

PowerShell-də:

```powershell
# 1) API key-i bura yapisdir (qirmazi yerdeki ile)
$apiKey = "sk-ant-api03-XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX"

# 2) Asagidaki bloku yapisdir (deyisdirme)
$path = "C:\Users\$env:USERNAME\Desktop\TTM_Claude_1\Online_Agent\.env"

if ($apiKey -like "*XXXXX*" -or $apiKey.Length -lt 30) {
    Write-Host "XETA: API key duzgun yapisdirmadin" -ForegroundColor Red
} else {
    $content = Get-Content $path -Raw
    $content = $content -replace "BURAYA_API_KEY_YAZ", $apiKey
    [System.IO.File]::WriteAllText($path, $content, [System.Text.UTF8Encoding]::new($false))
    Write-Host "OK: API key elave olundu" -ForegroundColor Green
}
```

## 3.4 — TTM_TAM_Claude\backend\.env

```powershell
$envBackend = @'
DB_HOST=localhost
DB_PORT=5432
DB_NAME=TTM_TAM_Claude
DB_USER=postgres
DB_PASSWORD=TTM2026

PORT=3001
NODE_ENV=development
'@

[System.IO.File]::WriteAllText("$pwd\TTM_TAM_Claude\backend\.env", $envBackend, [System.Text.UTF8Encoding]::new($false))

Write-Host "OK: TTM_TAM_Claude\backend\.env yaradildi" -ForegroundColor Green
```

## 3.5 — Yoxlama (BOM olmamalıdır)

```powershell
@("Offline_Agent\.env", "Online_Agent\.env", "TTM_TAM_Claude\backend\.env") | ForEach-Object {
    $bytes = [System.IO.File]::ReadAllBytes("$pwd\$_")[0..2]
    $hex = ($bytes | ForEach-Object { "{0:X2}" -f $_ }) -join " "
    if ($hex -match "^EF BB BF") {
        Write-Host "XETA: $_ — BOM hele var" -ForegroundColor Red
    } else {
        Write-Host "OK: $_ — BOM yoxdur" -ForegroundColor Green
    }
}
```

Hər üç fayl üçün **OK** çıxmalıdır.

---

# HİSSƏ 4 — R və Node.js paketlərini quraşdırma

## 4.1 — R paketləri (10-15 dəqiqə)

```powershell
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1

$pkgInstall = @'
pkgs <- c(
  # Core Shiny
  "shiny", "bslib", "htmltools", "later",
  # Database
  "DBI", "RPostgres",
  # Visualization
  "plotly", "DT",
  # Data manipulation
  "dplyr", "tidyr", "magrittr",
  # JSON/HTTP
  "jsonlite", "httr", "httr2",
  # Excel
  "openxlsx",
  # Async (Online_Agent üçün)
  "ipc", "future", "promises", "callr", "uuid",
  # Utilities
  "tibble", "purrr", "stringr", "rlang", "glue", "lubridate"
)

installed <- installed.packages()[, "Package"]
missing <- pkgs[!pkgs %in% installed]

if (length(missing) > 0) {
  cat("Qurasdirilacaq:", length(missing), "paket\n")
  cat("Siyahi:", paste(missing, collapse=", "), "\n")
  install.packages(missing, repos = "https://cloud.r-project.org")
} else {
  cat("Butun paketler artiq qurasdirilib\n")
}
'@

[System.IO.File]::WriteAllText("$pwd\install_r_pkgs.R", $pkgInstall, [System.Text.UTF8Encoding]::new($false))

Rscript install_r_pkgs.R
```

⏳ Bu **10-15 dəq** çəkə bilər. Səbrli ol.

## 4.2 — Node.js paketləri

### Backend:

```powershell
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1\TTM_TAM_Claude\backend
npm install --no-audit --no-fund
```

Çıxış: `added 295 packages in Xs`

### Frontend:

```powershell
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1\TTM_TAM_Claude\frontend
npm install --no-audit --no-fund
```

Çıxış: `added 200 packages in Xs`

⚠️ `npm warn deprecated ...` xəbərdarlıqları **normaldır**. Onları nəzərə alma.

---

# HİSSƏ 5 — Tətbiqlərə başlatma

## 5.1 — Offline_Agent (Port 4570)

PowerShell-də (yeni pəncərə):

```powershell
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1\Offline_Agent
Rscript -e "shiny::runApp(appDir = getwd(), port = 4570, host = '127.0.0.1', launch.browser = TRUE)"
```

Brauzer avtomatik açılacaq: **http://127.0.0.1:4570**

⚠️ **PowerShell pəncərəsini bağlama** — Shiny server orada işləyir.

### Yoxlama (Offline_Agent):

1. ✅ Başlıqda **TTM_TAM analitik göstəricilər** görünür
2. ✅ KPI kartları: İŞÇİ 3,392 / MÜQAVİLƏ 14,605 / ƏH QEYDİ 13,219 / TABEL QEYDİ 13,264 / DÖVR 5
3. ✅ Yan paneldə 5 kateqoriya (Maliyyə 20, HR 10, Tabel 10, Az qanunvericilik 8, Klient sualları 10)
4. ✅ Default dövr **Aprel 2026** seçilməlidir
5. ✅ Hər hansı sorğunu seç → Cədvəl, Qrafik, SQL tabları görünür
6. ✅ Excel (.xlsx) düyməsi işləyir — fayl yüklənir və Excel-də açılır

## 5.2 — Online_Agent (Port 4571)

**Yeni PowerShell pəncərəsi aç** (1-cini bağlama!):

```powershell
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1\Online_Agent
Rscript -e "shiny::runApp(appDir = getwd(), port = 4571, host = '127.0.0.1', launch.browser = TRUE)"
```

Brauzer avtomatik açılacaq: **http://127.0.0.1:4571**

### Yoxlama (Online_Agent):

1. ✅ Soru sahəsi görünür
2. ✅ Hazır sorğulardan birini seç ("Ümumi əmək haqqı statistikası")
3. ✅ Sorğu işə düşür → SQL yaradılır → Cavab gəlir
4. ✅ Aşağıda **cost** (xərc, USD) göstərilir

## 5.3 — TTM_TAM_Claude (Backend + Frontend — istəyə görə)

### Backend (Port 3001):

**Yeni PowerShell pəncərəsi:**

```powershell
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1\TTM_TAM_Claude\backend
npm start
```

Çıxış: `Server running on http://localhost:3001`

### Frontend (Port 5173):

**Yeni PowerShell pəncərəsi:**

```powershell
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1\TTM_TAM_Claude\frontend
npm run dev
```

Brauzerdə aç: **http://localhost:5173**

---

# HİSSƏ 6 — Problem həlli (FAQ)

## Q1: `psql` əmri tanınmır

**Səbəb:** PostgreSQL PATH-a əlavə olunmayıb.

**Həll:**
```powershell
[Environment]::SetEnvironmentVariable("Path", $env:Path + ";C:\Program Files\PostgreSQL\17\bin", [EnvironmentVariableTarget]::User)
```
Sonra PowerShell-i **bağla və yenidən aç**.

## Q2: `Rscript` əmri tanınmır

**Səbəb:** R PATH-a əlavə olunmayıb.

**Həll:**
```powershell
[Environment]::SetEnvironmentVariable("Path", $env:Path + ";C:\Program Files\R\R-4.4.3\bin", [EnvironmentVariableTarget]::User)
```
Sonra PowerShell-i **bağla və yenidən aç**.

## Q3: "fe_sendauth: no password supplied" xətası

**Səbəb:** `.env` faylı düzgün oxunmur, ya da BOM-lu yaradılıb.

**Həll:** Hissə 3.5-də BOM yoxlamasını işlət. Əgər BOM var, hissə 3-ü yenidən et (`[System.IO.File]::WriteAllText` ilə).

## Q4: "no package called 'ipc'"

**Səbəb:** R paketləri tam quraşdırılmayıb.

**Həll:**
```powershell
Rscript -e "install.packages('ipc', repos='https://cloud.r-project.org')"
```

## Q5: Tətbiq açıldı amma KPI kartları boşdur (0 göstərir)

**Səbəb:** DB bağlantısı pozulub.

**Həll:**
```powershell
# PostgreSQL xidməti işləyir mi?
Get-Service -Name "postgresql*"

# Status: Running olmalıdır. Əgər Stopped-dirsə:
Start-Service -Name "postgresql-x64-17"
```

## Q6: Tətbiq açılır amma "Connection refused"

**Səbəb:** Port artıq başqa proses tərəfindən tutulub.

**Həll:**
```powershell
# Hansı proses portu tutur?
netstat -ano | findstr "4570"
netstat -ano | findstr "4571"

# Prosesi öldür (PID-i yuxarıdan al):
Stop-Process -Id <PID> -Force
```

## Q7: Excel (.xlsx) düyməsindən yüklənən fayl açılmır

**Səbəb:** `openxlsx` paketi köhnə versiyadır.

**Həll:**
```powershell
Rscript -e "install.packages('openxlsx', repos='https://cloud.r-project.org')"
```

## Q8: Brauzerdə "Cannot connect to localhost:4570"

**Səbəb 1:** Tətbiq başlanmadı və ya çökdü.
**Səbəb 2:** Firewall blokladı.

**Həll:**
- PowerShell pəncərəsinə bax — xəta görünür mü?
- Brauzeri yenilə (Ctrl+Shift+R)
- Firewall müvəqqəti söndür və yenidən cəhd et

---

# Əlavə: Hər gün başlatma

Hər səhər kompüter açıldıqdan sonra tətbiqi başlatmaq üçün **3 PowerShell pəncərəsi** açırsan:

**Pəncərə 1 (Offline_Agent):**
```powershell
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1\Offline_Agent
Rscript -e "shiny::runApp(appDir = getwd(), port = 4570, host = '127.0.0.1', launch.browser = TRUE)"
```

**Pəncərə 2 (Online_Agent):**
```powershell
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1\Online_Agent
Rscript -e "shiny::runApp(appDir = getwd(), port = 4571, host = '127.0.0.1', launch.browser = TRUE)"
```

**Brauzerdə açıq saxla:**
- http://127.0.0.1:4570 (Offline)
- http://127.0.0.1:4571 (Online)

**Bağlamaq:** PowerShell pəncərələrində **Ctrl+C** bas və ya pəncərələri bağla.

---

# Texniki dəstək

Hər hansı problemlə üzləşsən, terminalın son 30 sətrini saxlayaraq dəstəyə müraciət et.

GitHub repo: https://github.com/Ttariyel-1954/TTM_Claude_1

---

**Sənəd versiyası:** 1.0
**Tarix:** 11 May 2026
**Müəllif:** Tariyel Talibov (ARTI)
**Stack:** R Shiny + PostgreSQL + Node.js + Claude API
