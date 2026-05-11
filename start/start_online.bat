@echo off
REM ════════════════════════════════════════════════════════════════
REM   TTM_TAM Online AI Agent — Windows başladıcı
REM   Claude API (port 4571)
REM ════════════════════════════════════════════════════════════════

setlocal enabledelayedexpansion

set "SCRIPT_DIR=%~dp0"
set "APP_DIR=%SCRIPT_DIR%..\Online_Agent"
pushd "%APP_DIR%"
set "APP_DIR=%CD%"
popd

set "PORT=4571"

REM ── Köhnə proses öldür ──
for /f "tokens=5" %%a in ('netstat -ano ^| findstr ":%PORT% "') do (
    taskkill /F /PID %%a >nul 2>&1
)

cls
echo.
echo   ╔════════════════════════════════════════════════════════════╗
echo   ║   🤖 TTM_TAM — Online AI Analitik Agent                  ║
echo   ║   Claude API · 4 ay (Yan-Apr 2026)                        ║
echo   ╚════════════════════════════════════════════════════════════╝
echo.
echo   📂 Qovluq:        %APP_DIR%
echo   🌐 Brauzer:       http://localhost:%PORT%
echo.

REM ── .env yoxla ──
if not exist "%APP_DIR%\.env" (
    echo   ⚠ DİQQƏT: .env faylı tapılmadı!
    echo   .env.example-i kopyalayın və ANTHROPIC_API_KEY əlavə edin:
    echo   copy .env.example .env
    echo.
)

cd /d "%APP_DIR%"
Rscript -e "shiny::runApp(appDir='%APP_DIR:\=/%', port=%PORT%, host='127.0.0.1', launch.browser=TRUE)"

pause
