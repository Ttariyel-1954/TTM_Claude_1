# ════════════════════════════════════════════════════════════════
#  TTM_TAM_Claude — Sistem statusu (Windows PowerShell)
# ════════════════════════════════════════════════════════════════

function Write-Ok($msg)   { Write-Host "✓ $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "⚠ $msg" -ForegroundColor Yellow }
function Write-Err($msg)  { Write-Host "✗ $msg" -ForegroundColor Red }

function Test-Cmd($cmd) {
    $null = Get-Command $cmd -ErrorAction SilentlyContinue
    return $?
}

Write-Host ""
Write-Host "━━━ TTM_TAM_Claude — Sistem Statusu ━━━" -ForegroundColor Cyan
Write-Host ""

# ── Sistem proqramları ──
Write-Host "Sistem proqramları:" -ForegroundColor White
if (Test-Cmd "choco")    { Write-Ok "Chocolatey: $(choco --version)" }       else { Write-Err "Chocolatey yoxdur" }
if (Test-Cmd "git")      { Write-Ok "Git: $(git --version)" }                 else { Write-Err "Git yoxdur" }
if (Test-Cmd "node")     { Write-Ok "Node: $(node --version)" }               else { Write-Err "Node yoxdur" }
if (Test-Cmd "python")   { Write-Ok "Python: $(python --version 2>&1)" }      else { Write-Err "Python yoxdur" }
if (Test-Cmd "Rscript")  { Write-Ok "R: $(Rscript --version 2>&1 | Select-Object -First 1)" } else { Write-Err "R yoxdur" }
if (Test-Cmd "psql")     { Write-Ok "PostgreSQL: $(psql --version)" }         else { Write-Err "PostgreSQL yoxdur" }

# ── Servislər ──
Write-Host ""
Write-Host "Servislər:" -ForegroundColor White
$pgService = Get-Service | Where-Object { $_.Name -like "postgresql*" } | Select-Object -First 1
if ($pgService) {
    if ($pgService.Status -eq "Running") {
        Write-Ok "PostgreSQL aktiv: $($pgService.Name)"
    } else {
        Write-Err "PostgreSQL söndü: $($pgService.Name) — Start-Service $($pgService.Name)"
    }
} else {
    Write-Err "PostgreSQL servisi tapılmadı"
}

# ── Database ──
$DbName = "TTM_TAM_Claude"
$env:PGPASSWORD = "postgres"
$dbExists = & psql -U postgres -tAc "SELECT 1 FROM pg_database WHERE datname='$DbName'" 2>$null
if ($dbExists -eq "1") {
    Write-Ok "Database '$DbName' mövcuddur"
    
    Write-Host ""
    Write-Host "Database məzmunu:" -ForegroundColor White
    & psql -U postgres -d $DbName -t -c @"
SELECT 'iscci'              AS cedvel, COUNT(*)::text FROM hr.iscci
UNION ALL SELECT 'reyestr',     COUNT(*)::text FROM hr.reyestr
UNION ALL SELECT 'emek_haqqi',  COUNT(*)::text FROM payroll.emek_haqqi
UNION ALL SELECT 'tabel_aylik', COUNT(*)::text FROM hr.tabel_aylik
UNION ALL SELECT 'tabel_gunluk',COUNT(*)::text FROM payroll.tabel_gunluk;
"@ 2>$null | ForEach-Object { Write-Host "  $_" }
} else {
    Write-Err "Database '$DbName' yoxdur"
}

# ── Portlar ──
Write-Host ""
Write-Host "Tətbiq portları:" -ForegroundColor White
@(3838, 4000, 4570, 4571, 5173) | ForEach-Object {
    $p = $_
    $netstat = netstat -ano | Select-String ":$p "
    if ($netstat) {
        Write-Ok "Port ${p}: aktivdir"
    } else {
        Write-Warn "Port ${p}: söndü"
    }
}

# ── .env fayllar ──
$ProjectDir = Join-Path $HOME "Desktop\TTM_Claude_1"
Write-Host ""
Write-Host ".env fayllar:" -ForegroundColor White
if (Test-Path "$ProjectDir\Online_Agent\.env")           { Write-Ok "Online_Agent\.env" }        else { Write-Warn "Online_Agent\.env yoxdur" }
if (Test-Path "$ProjectDir\TTM_TAM_Claude\.env")          { Write-Ok "TTM_TAM_Claude\.env" }      else { Write-Warn "TTM_TAM_Claude\.env yoxdur" }
if (Test-Path "$ProjectDir\TTM_TAM_Claude\backend\.env")  { Write-Ok "backend\.env" }             else { Write-Warn "backend\.env yoxdur" }

# ── node_modules ──
Write-Host ""
Write-Host "Node paketləri:" -ForegroundColor White
if (Test-Path "$ProjectDir\TTM_TAM_Claude\backend\node_modules")  { Write-Ok "backend\node_modules" }  else { Write-Warn "backend\node_modules yoxdur" }
if (Test-Path "$ProjectDir\TTM_TAM_Claude\frontend\node_modules") { Write-Ok "frontend\node_modules" } else { Write-Warn "frontend\node_modules yoxdur" }

# ── R paketləri ──
Write-Host ""
Write-Host "R paketləri:" -ForegroundColor White
$rCheck = @"
pkgs <- c('shiny', 'bslib', 'DT', 'plotly', 'RPostgres', 'httr2', 'future')
missing <- pkgs[!pkgs %in% installed.packages()[,'Package']]
if (length(missing) == 0) {
  cat('Bütün R paketləri quraşdırılıb\n')
} else {
  cat('Çatmayan paketlər:', paste(missing, collapse=', '), '\n')
}
"@
$rCheck | Out-File "$env:TEMP\rcheck.R" -Encoding UTF8
$result = & Rscript "$env:TEMP\rcheck.R" 2>&1
Remove-Item "$env:TEMP\rcheck.R" -ErrorAction SilentlyContinue
if ($result -match "Bütün") {
    Write-Ok $result
} else {
    Write-Warn $result
}

Write-Host ""
Read-Host "ENTER ilə çıx"
