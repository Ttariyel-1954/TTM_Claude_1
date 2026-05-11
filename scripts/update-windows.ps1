# ════════════════════════════════════════════════════════════════
#  TTM_TAM_Claude — Yeniləmə (Windows PowerShell)
#  GitHub-dan ən son versiyanı çəkir və paketləri yeniləyir
# ════════════════════════════════════════════════════════════════

function Write-Ok($msg)   { Write-Host "✓ $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "⚠ $msg" -ForegroundColor Yellow }
function Write-Log($msg)  { Write-Host "▶ $msg" -ForegroundColor Blue }

$ProjectDir = Join-Path $HOME "Desktop\TTM_Claude_1"
Set-Location $ProjectDir

Write-Host ""
Write-Host "━━━ TTM_TAM_Claude · Yeniləmə ━━━" -ForegroundColor Cyan
Write-Host ""

# Git pull
Write-Log "GitHub-dan yenilənmələr çəkilir..."
git pull --rebase 2>&1 | Out-Null
Write-Ok "Git yeniləndi"

# Backend npm
if (Test-Path "TTM_TAM_Claude\backend\package.json") {
    Write-Log "Backend paketləri yenilənir..."
    Push-Location "TTM_TAM_Claude\backend"
    npm install --silent 2>&1 | Out-Null
    Pop-Location
    Write-Ok "Backend yeniləndi"
}

# Frontend npm
if (Test-Path "TTM_TAM_Claude\frontend\package.json") {
    Write-Log "Frontend paketləri yenilənir..."
    Push-Location "TTM_TAM_Claude\frontend"
    npm install --silent 2>&1 | Out-Null
    Pop-Location
    Write-Ok "Frontend yeniləndi"
}

# R paketləri
Write-Log "R paketləri yoxlanılır..."
$rScript = @"
pkgs <- c('shiny', 'bslib', 'DT', 'plotly', 'RPostgres', 'httr2',
          'future', 'promises', 'ipc', 'later')
new <- pkgs[!pkgs %in% installed.packages()[,'Package']]
if (length(new) > 0) {
  install.packages(new, repos='https://cloud.r-project.org', quiet=TRUE)
}
cat('R hazırdır\n')
"@
$rScript | Out-File "$env:TEMP\rupdate.R" -Encoding UTF8
& Rscript "$env:TEMP\rupdate.R" 2>&1 | Select-Object -Last 2
Remove-Item "$env:TEMP\rupdate.R" -ErrorAction SilentlyContinue

Write-Ok "Yeniləmə tamamlandı"
Write-Host ""
Read-Host "ENTER"
