# ════════════════════════════════════════════════════════════════════════════════
#  TTM_TAM_Claude — Windows Bootstrap (PowerShell)
#  ARTI · Təlim Texnologiyaları Mərkəzi · 2026
#
#  TƏK ƏMRLƏ TAM SİSTEM QURMA:
#    PowerShell-i Administrator olaraq açın və icra edin:
#      Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force
#      .\scripts\bootstrap-windows.ps1
#
#  YAXUD:
#      cd $HOME\Desktop\TTM_Claude_1
#      powershell -ExecutionPolicy Bypass -File scripts\bootstrap-windows.ps1
# ════════════════════════════════════════════════════════════════════════════════

#Requires -Version 5.0

$ErrorActionPreference = "Continue"
$ProgressPreference = "SilentlyContinue"

# ── Rənglər və helper-lər ─────────────────────────────────────────────────────
function Write-Section($msg) {
    Write-Host ""
    Write-Host "━━━ $msg ━━━" -ForegroundColor Cyan
    Write-Host ""
}
function Write-Ok($msg)   { Write-Host "✓ $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "⚠ $msg" -ForegroundColor Yellow }
function Write-Err($msg)  { Write-Host "✗ $msg" -ForegroundColor Red }
function Write-Log($msg)  { Write-Host "▶ $msg" -ForegroundColor Blue }

function Test-Cmd($cmd) {
    $null = Get-Command $cmd -ErrorAction SilentlyContinue
    return $?
}

function Test-Admin {
    $current = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($current)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Refresh-Path {
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
                [System.Environment]::GetEnvironmentVariable("Path", "User")
}

# ── Banner ────────────────────────────────────────────────────────────────────
Clear-Host
Write-Host @"

  ╔══════════════════════════════════════════════════════════════════╗
  ║                                                                  ║
  ║     🎛  TTM_TAM_Claude — Windows Bootstrap                       ║
  ║     ARTI · Təlim Texnologiyaları Mərkəzi · 2026                  ║
  ║                                                                  ║
  ║     Bu skript Windows-da tam sistemi avtomatik qurur:            ║
  ║       1. Chocolatey paket meneceri                               ║
  ║       2. Git, R, Node.js, Python, PostgreSQL                     ║
  ║       3. Database yaratma                                        ║
  ║       4. SQL sxema icra                                          ║
  ║       5. R / Node / Python paketləri                             ║
  ║       6. .env şablonları                                         ║
  ║       7. start.bat fayllar üçün icazələr                         ║
  ║                                                                  ║
  ╚══════════════════════════════════════════════════════════════════╝

"@ -ForegroundColor Cyan

# ── Administrator yoxla ──────────────────────────────────────────────────────
if (-not (Test-Admin)) {
    Write-Err "Bu skript ADMINISTRATOR icazəsi ilə işə salınmalıdır!"
    Write-Host ""
    Write-Host "Düzgün icra:"
    Write-Host "  1. Start menyusunda 'PowerShell' axtarın"
    Write-Host "  2. Sağ kliklə 'Run as Administrator' seçin"
    Write-Host "  3. Bu əmri icra edin:"
    Write-Host "     cd `$HOME\Desktop\TTM_Claude_1" -ForegroundColor Yellow
    Write-Host "     .\scripts\bootstrap-windows.ps1" -ForegroundColor Yellow
    Write-Host ""
    Read-Host "Davam etmək üçün ENTER basın və yenidən başladın"
    exit 1
}

Write-Ok "Administrator olaraq işə salınıb"

# ── Mühit ────────────────────────────────────────────────────────────────────
$ProjectDir = Join-Path $HOME "Desktop\TTM_Claude_1"
$RepoUrl    = "https://github.com/Ttariyel-1954/TTM_Claude_1.git"
$DbName     = "TTM_TAM_Claude"

Write-Section "Mühit yoxlaması"
Write-Host "  Layihə qovluğu: $ProjectDir"
Write-Host "  GitHub repo:    $RepoUrl"
Write-Host "  Database:       $DbName"

# ── ADDIM 1: Chocolatey ──────────────────────────────────────────────────────
Write-Section "ADDIM 1/9 · Chocolatey paket meneceri"

if (Test-Cmd "choco") {
    Write-Ok "Chocolatey artıq quraşdırılıb: $(choco --version)"
} else {
    Write-Log "Chocolatey quraşdırılır..."
    Set-ExecutionPolicy Bypass -Scope Process -Force
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
    iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
    Refresh-Path
    if (Test-Cmd "choco") {
        Write-Ok "Chocolatey quraşdırıldı"
    } else {
        Write-Err "Chocolatey quraşdırılmadı. Manual quraşdırın: https://chocolatey.org/install"
        Read-Host "ENTER ilə dayan"
        exit 1
    }
}

# ── ADDIM 2: Sistem paketləri ────────────────────────────────────────────────
Write-Section "ADDIM 2/9 · Sistem paketləri"

$packages = @(
    @{ name = "git";        choco = "git";        cmd = "git" },
    @{ name = "Node.js 20"; choco = "nodejs-lts"; cmd = "node" },
    @{ name = "Python 3.13";choco = "python";     cmd = "python" },
    @{ name = "R 4.5";      choco = "r.project";  cmd = "Rscript" },
    @{ name = "PostgreSQL 17"; choco = "postgresql17 --params '/Password:postgres'"; cmd = "psql" }
)

foreach ($pkg in $packages) {
    if (Test-Cmd $pkg.cmd) {
        Write-Ok "$($pkg.name) artıq quraşdırılıb"
    } else {
        Write-Log "$($pkg.name) quraşdırılır (3-5 dəq)..."
        $cmd = "choco install $($pkg.choco) -y --no-progress"
        Invoke-Expression $cmd | Out-Null
        Refresh-Path
        if (Test-Cmd $pkg.cmd) {
            Write-Ok "$($pkg.name) quraşdırıldı"
        } else {
            Write-Warn "$($pkg.name) quraşdırılmadı, manual yoxla: https://chocolatey.org/packages/$($pkg.choco)"
        }
    }
}

# PATH yenilə
Refresh-Path

# RTools (R üçün C++ kompilyator)
if (-not (Test-Path "C:\rtools45") -and -not (Test-Path "C:\rtools44")) {
    Write-Log "RTools quraşdırılır (R paketləri kompilyasiya üçün)..."
    choco install rtools -y --no-progress | Out-Null
    Refresh-Path
}

# ── ADDIM 3: PostgreSQL servisi ──────────────────────────────────────────────
Write-Section "ADDIM 3/9 · PostgreSQL servisi"

# PostgreSQL servisinin adını tap (postgresql-x64-17 və ya bənzər)
$pgService = Get-Service | Where-Object { $_.Name -like "postgresql*" } | Select-Object -First 1

if ($pgService) {
    if ($pgService.Status -ne "Running") {
        Write-Log "PostgreSQL servisi başladılır..."
        Start-Service $pgService.Name
        Start-Sleep -Seconds 3
    }
    Write-Ok "PostgreSQL aktiv: $($pgService.Name)"
} else {
    Write-Err "PostgreSQL servisi tapılmadı"
}

# psql PATH-da varmı?
$pgBin = "C:\Program Files\PostgreSQL\17\bin"
if (Test-Path $pgBin) {
    if ($env:Path -notlike "*$pgBin*") {
        $env:Path += ";$pgBin"
        [Environment]::SetEnvironmentVariable("Path", $env:Path, "Machine")
        Write-Ok "PostgreSQL bin qovluğu PATH-a əlavə edildi"
    }
}

# Database yarat
$pgPassword = "postgres"
$env:PGPASSWORD = $pgPassword

$dbExists = & psql -U postgres -tAc "SELECT 1 FROM pg_database WHERE datname='$DbName'" 2>$null
if ($dbExists -eq "1") {
    Write-Ok "Database '$DbName' artıq mövcuddur"
} else {
    Write-Log "Database '$DbName' yaradılır..."
    & createdb -U postgres $DbName 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-Ok "Database yaradıldı"
    } else {
        Write-Warn "Database yaradılmadı, manual yarat: createdb -U postgres $DbName"
    }
}

# ── ADDIM 4: Layihə klonu ────────────────────────────────────────────────────
Write-Section "ADDIM 4/9 · Layihə"

if (Test-Path "$ProjectDir\.git") {
    Write-Ok "Layihə artıq mövcuddur: $ProjectDir"
    Push-Location $ProjectDir
    Write-Log "GitHub-dan yenilənmələr çəkilir..."
    git pull --rebase 2>&1 | Out-Null
    Pop-Location
} elseif (Test-Path $ProjectDir) {
    Write-Warn "$ProjectDir mövcuddur, lakin git deyil. Mövcud qovluq saxlanılır."
} else {
    Write-Log "Layihə klonlanır..."
    git clone $RepoUrl $ProjectDir 2>&1 | Out-Null
    if (Test-Path "$ProjectDir\.git") {
        Write-Ok "Klonlanma tamamlandı"
    } else {
        Write-Err "Klonlama uğursuz oldu"
        Read-Host "ENTER"
        exit 1
    }
}

# ── ADDIM 5: SQL sxema ───────────────────────────────────────────────────────
Write-Section "ADDIM 5/9 · Verilənlər bazası strukturu"

$sqlDir = Join-Path $ProjectDir "TTM_TAM_Claude\sql"
if (Test-Path $sqlDir) {
    $sqlFiles = @(
        "01_database.sql", "02_schemas.sql", "03_period.sql",
        "04_ref_tables.sql", "05_hr_tables.sql", "06_payroll_tables.sql",
        "07_audit_api.sql", "08_triggers_functions.sql", "09_views.sql",
        "10_seeds.sql", "11_schema_genislendirilmesi.sql"
    )
    foreach ($f in $sqlFiles) {
        $fp = Join-Path $sqlDir $f
        if (Test-Path $fp) {
            Write-Log "İcra: $f"
            & psql -U postgres -d $DbName -f $fp 2>&1 | Out-Null
        }
    }
    Write-Ok "Sxema yaradıldı"
} else {
    Write-Warn "SQL qovluğu tapılmadı"
}

# ── ADDIM 6: Node.js paketləri ───────────────────────────────────────────────
Write-Section "ADDIM 6/9 · Node.js paketləri"

$backendDir = Join-Path $ProjectDir "TTM_TAM_Claude\backend"
$frontendDir = Join-Path $ProjectDir "TTM_TAM_Claude\frontend"

if (Test-Path "$backendDir\package.json") {
    if (-not (Test-Path "$backendDir\node_modules")) {
        Write-Log "Backend npm install (1-3 dəq)..."
        Push-Location $backendDir
        npm install --silent 2>&1 | Out-Null
        Pop-Location
        Write-Ok "Backend hazırdır"
    } else {
        Write-Ok "Backend node_modules artıq quraşdırılıb"
    }
}

if (Test-Path "$frontendDir\package.json") {
    if (-not (Test-Path "$frontendDir\node_modules")) {
        Write-Log "Frontend npm install (2-5 dəq)..."
        Push-Location $frontendDir
        npm install --silent 2>&1 | Out-Null
        Pop-Location
        Write-Ok "Frontend hazırdır"
    } else {
        Write-Ok "Frontend node_modules artıq quraşdırılıb"
    }
}

# ── ADDIM 7: R paketləri ─────────────────────────────────────────────────────
Write-Section "ADDIM 7/9 · R paketləri (5-15 dəq, ilk dəfə)"

$rScript = @"
pkgs <- c('shiny', 'bslib', 'DT', 'plotly', 'DBI', 'RPostgres',
          'httr2', 'jsonlite', 'htmltools', 'commonmark',
          'future', 'promises', 'ipc', 'later',
          'ggplot2', 'dplyr', 'tidyr', 'lubridate')
new <- pkgs[!pkgs %in% installed.packages()[,'Package']]
if (length(new) > 0) {
  cat('Quraşdırılır:', length(new), 'paket\n')
  install.packages(new, repos='https://cloud.r-project.org', quiet=TRUE)
  cat('R paketləri hazırdır\n')
} else {
  cat('Bütün R paketləri artıq hazırdır\n')
}
"@

$rScript | Out-File -FilePath "$env:TEMP\install_r_packages.R" -Encoding UTF8
& Rscript "$env:TEMP\install_r_packages.R" 2>&1 | Select-Object -Last 5
Remove-Item "$env:TEMP\install_r_packages.R" -ErrorAction SilentlyContinue
Write-Ok "R paketləri yoxlanıldı"

# ── ADDIM 8: Python paketləri ────────────────────────────────────────────────
Write-Section "ADDIM 8/9 · Python paketləri"

$reqFile = Join-Path $ProjectDir "TTM_TAM_Claude\pipeline\python\requirements.txt"
if (Test-Path $reqFile) {
    Write-Log "pip install..."
    & python -m pip install --upgrade pip --quiet 2>&1 | Out-Null
    & python -m pip install -r $reqFile --quiet 2>&1 | Out-Null
    Write-Ok "Python paketləri hazırdır"
} else {
    Write-Log "Standart paketlər quraşdırılır..."
    & python -m pip install --quiet pandas openpyxl psycopg2-binary unidecode rich python-dotenv 2>&1 | Out-Null
}

# ── ADDIM 9: .env şablonları ─────────────────────────────────────────────────
Write-Section "ADDIM 9/9 · .env fayllar"

# Online Agent
$onlineEnv = Join-Path $ProjectDir "Online_Agent\.env"
$onlineEnvExample = Join-Path $ProjectDir "Online_Agent\.env.example"
if (-not (Test-Path $onlineEnv) -and (Test-Path $onlineEnvExample)) {
    Copy-Item $onlineEnvExample $onlineEnv
    Write-Warn "Online_Agent\.env yaradıldı (ANTHROPIC_API_KEY əlavə etməlisiniz)"
}

# TTM_TAM_Claude
$mainEnv = Join-Path $ProjectDir "TTM_TAM_Claude\.env"
$mainEnvExample = Join-Path $ProjectDir "TTM_TAM_Claude\.env.example"
if (-not (Test-Path $mainEnv) -and (Test-Path $mainEnvExample)) {
    Copy-Item $mainEnvExample $mainEnv
    Write-Ok "TTM_TAM_Claude\.env yaradıldı"
}

# Backend
$backendEnv = Join-Path $ProjectDir "TTM_TAM_Claude\backend\.env"
if (-not (Test-Path $backendEnv) -and (Test-Path $mainEnvExample)) {
    Copy-Item $mainEnvExample $backendEnv
    Write-Ok "backend\.env yaradıldı"
}

# Excel_Fayllar qovluqlarını yarat
$excelDir = Join-Path $ProjectDir "Excel_Fayllar"
@("Yanvar", "Fevral", "Mart", "Aprel", "May", "İyun") | ForEach-Object {
    $sub = Join-Path $excelDir $_
    if (-not (Test-Path $sub)) {
        New-Item -ItemType Directory -Path $sub -Force | Out-Null
    }
}
Write-Ok "Excel_Fayllar qovluqları hazırlandı"

# ── Yekun ────────────────────────────────────────────────────────────────────
Write-Section "✅ Quraşdırma tamamlandı!"

Write-Host @"

  🎉 SİSTEM HAZIRDIR!

  📋 SONRAKI ADDIMLAR:

  1. Anthropic API açarınızı .env fayllarına yazın:
     notepad $ProjectDir\Online_Agent\.env
     # ANTHROPIC_API_KEY=sk-ant-api03-...

  2. Excel fayllarınızı kopyalayın:
     $ProjectDir\Excel_Fayllar\
       ├── Yanvar\   (3 .xlsx fayl)
       ├── Fevral\   (3 .xlsx fayl)
       ├── Mart\     (3 .xlsx fayl)
       └── Aprel\    (3 .xlsx fayl)

  3. Məlumatları bazaya import edin:
     cd $ProjectDir
     .\scripts\import_all-windows.ps1

  4. Mərkəzi paneli açın:
     $ProjectDir\start\start_launcher.bat
     YAXUD double-click: start\start_launcher.bat

  📊 BRAUZER URL-LƏR:
     • Launcher:  http://localhost:3838
     • Offline:   http://localhost:4570
     • Online:    http://localhost:4571
     • Dashboard: http://localhost:5173

  📚 SƏNƏDLƏR:
     • README.md            — layihə xülasəsi
     • SETUP_WINDOWS.md     — ətraflı təlimat
     • QUICK_START.md       — sürətli istifadə

"@ -ForegroundColor Green

Read-Host "Davam etmək üçün ENTER basın"
