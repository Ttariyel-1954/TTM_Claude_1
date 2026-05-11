# ════════════════════════════════════════════════════════════════
#  TTM_TAM_Claude — Bütün ayları import (Windows PowerShell)
#  
#  İstifadə:
#    powershell -ExecutionPolicy Bypass -File scripts\import_all-windows.ps1
#  YAXUD:
#    .\scripts\import_all-windows.ps1
# ════════════════════════════════════════════════════════════════

param(
    [int]$Year = 2026
)

$ErrorActionPreference = "Continue"

function Write-Ok($msg)   { Write-Host "✓ $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "⚠ $msg" -ForegroundColor Yellow }
function Write-Err($msg)  { Write-Host "✗ $msg" -ForegroundColor Red }
function Write-Log($msg)  { Write-Host "▶ $msg" -ForegroundColor Blue }

$ProjectDir  = Join-Path $HOME "Desktop\TTM_Claude_1"
$ExcelDir    = Join-Path $ProjectDir "Excel_Fayllar"
$InputDir    = Join-Path $ProjectDir "TTM_TAM_Claude\data\input"
$Pipeline    = Join-Path $ProjectDir "TTM_TAM_Claude\pipeline\python\orchestrator.py"

Write-Host ""
Write-Host "━━━ TTM_TAM_Claude · Tam İmport · $Year ━━━" -ForegroundColor Cyan
Write-Host ""

# ── Yoxlamalar ──
if (-not (Test-Path $ExcelDir)) {
    Write-Err "Excel qovluğu yoxdur: $ExcelDir"
    Read-Host "ENTER"
    exit 1
}

if (-not (Test-Path $Pipeline)) {
    Write-Err "Pipeline yoxdur: $Pipeline"
    Read-Host "ENTER"
    exit 1
}

# PostgreSQL servisi
$pgService = Get-Service | Where-Object { $_.Name -like "postgresql*" } | Select-Object -First 1
if (-not $pgService -or $pgService.Status -ne "Running") {
    Write-Err "PostgreSQL aktiv deyil"
    Read-Host "ENTER"
    exit 1
}

# ── Ay → say cədvəli ──
$AyMap = @{
    "Yanvar"   = 1
    "Fevral"   = 2
    "Mart"     = 3
    "Aprel"    = 4
    "May"      = 5
    "İyun"     = 6
    "İyul"     = 7
    "Avqust"   = 8
    "Sentyabr" = 9
    "Oktyabr"  = 10
    "Noyabr"   = 11
    "Dekabr"   = 12
}

$total = 0
$success = 0
$failed = 0

# ── Hər ay üçün ──
foreach ($ayName in @("Yanvar", "Fevral", "Mart", "Aprel", "May", "İyun", "İyul", "Avqust", "Sentyabr", "Oktyabr", "Noyabr", "Dekabr")) {
    $ayDir = Join-Path $ExcelDir $ayName
    if (-not (Test-Path $ayDir)) { continue }
    
    $xlsxFiles = Get-ChildItem -Path $ayDir -Filter "*.xlsx" -ErrorAction SilentlyContinue
    if ($xlsxFiles.Count -eq 0) {
        Write-Warn "$ayName boşdur, ötürülür"
        continue
    }
    
    $total++
    $m = $AyMap[$ayName]
    $m2 = "{0:D2}" -f $m
    $target = Join-Path $InputDir "${Year}_${m2}"
    
    Write-Host ""
    Write-Log "$ayName ($Year-$m2): $($xlsxFiles.Count) Excel fayl"
    
    # Hədəf qovluq
    if (-not (Test-Path $target)) {
        New-Item -ItemType Directory -Path $target -Force | Out-Null
    }
    
    # Köçür
    foreach ($f in $xlsxFiles) {
        Copy-Item $f.FullName $target -Force
    }
    Write-Ok "Fayllar köçürüldü: $target"
    
    # Pipeline icra
    Write-Log "Pipeline icra olunur..."
    Push-Location (Join-Path $ProjectDir "TTM_TAM_Claude")
    & python $Pipeline --year $Year --month $m 2>&1 | Select-Object -Last 5
    $exitCode = $LASTEXITCODE
    Pop-Location
    
    if ($exitCode -eq 0) {
        Write-Ok "$ayName import bitdi"
        $success++
    } else {
        Write-Err "$ayName import xətası"
        $failed++
    }
}

# ── Yekun ──
Write-Host ""
Write-Host "━━━ Nəticə ━━━" -ForegroundColor Cyan
Write-Host "  Cəmi:    $total ay"
Write-Host "  Uğurlu:  $success" -ForegroundColor Green
if ($failed -gt 0) {
    Write-Host "  Xəta:    $failed" -ForegroundColor Red
}

# Database yoxla
if ($success -gt 0) {
    Write-Log "Database yoxlaması..."
    $env:PGPASSWORD = "postgres"
    & psql -U postgres -d "TTM_TAM_Claude" -c @"
SELECT 
  d.ay_adi AS ay,
  COUNT(DISTINCT eh.fin) AS isci,
  ROUND(SUM(eh.brut_eh)::numeric, 2) AS brut
FROM payroll.emek_haqqi eh
JOIN period.donem d ON d.id = eh.donem_id
WHERE d.il = $Year
GROUP BY d.ay, d.ay_adi
ORDER BY d.ay;
"@
}

Write-Host ""
Write-Ok "Tam import tamamlandı"
Read-Host "ENTER"
