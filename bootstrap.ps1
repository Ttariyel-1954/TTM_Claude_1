$ErrorActionPreference = "Stop"
Write-Host "═══ TTM_Claude_1 — Windows qurulumu ═══" -ForegroundColor Cyan

Write-Host "`n🔍 1/4 Sistem..." -ForegroundColor Yellow
foreach ($cmd in @("node","npm","git")) {
    if (Get-Command $cmd -ErrorAction SilentlyContinue) {
        Write-Host "    ✓ $cmd" -ForegroundColor Green
    } else {
        Write-Host "    ✗ $cmd YOXDUR" -ForegroundColor Red
        exit 1
    }
}

Write-Host "`n🔐 2/4 .env..." -ForegroundColor Yellow
if (-not (Test-Path ".env")) { Copy-Item ".env.example" ".env"; Write-Host "    ✓ .env yaradıldı" }

Write-Host "`n📦 3/4 Frontend..." -ForegroundColor Yellow
if (Test-Path "TTM_TAM_Claude\frontend\package.json") {
    Push-Location "TTM_TAM_Claude\frontend"; npm install --no-audit --no-fund; Pop-Location
}

Write-Host "`n📦 4/4 Backend..." -ForegroundColor Yellow
if (Test-Path "TTM_TAM_Claude\backend\package.json") {
    Push-Location "TTM_TAM_Claude\backend"; npm install --no-audit --no-fund; Pop-Location
}

Write-Host "`n✅ Hazırdır!" -ForegroundColor Green
