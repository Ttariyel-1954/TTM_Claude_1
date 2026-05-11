@echo off
REM ════════════════════════════════════════════════════════════════
REM   TTM_TAM Offline Agent — Windows başladıcı
REM   Analitik dashboard (port 4570)
REM ════════════════════════════════════════════════════════════════

setlocal enabledelayedexpansion

set "SCRIPT_DIR=%~dp0"
set "APP_DIR=%SCRIPT_DIR%..\Offline_Agent"
pushd "%APP_DIR%"
set "APP_DIR=%CD%"
popd

set "PORT=4570"

REM ── Köhnə proses öldür ──
for /f "tokens=5" %%a in ('netstat -ano ^| findstr ":%PORT% "') do (
    taskkill /F /PID %%a >nul 2>&1
)

cls
echo.
echo   ╔════════════════════════════════════════════════════════════╗
echo   ║   📊 TTM_TAM — Offline Analitik Agent                     ║
echo   ║   48+ hazır sorğu                                          ║
echo   ╚════════════════════════════════════════════════════════════╝
echo.
echo   📂 Qovluq:        %APP_DIR%
echo   🌐 Brauzer:       http://localhost:%PORT%
echo.

cd /d "%APP_DIR%"
Rscript -e "shiny::runApp(appDir='%APP_DIR:\=/%', port=%PORT%, host='127.0.0.1', launch.browser=TRUE)"

pause
