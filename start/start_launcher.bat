@echo off
REM ════════════════════════════════════════════════════════════════
REM   TTM_TAM Launcher v2.0 — Windows başladıcı
REM   Mərkəzi idarəetmə paneli (port 3838)
REM ════════════════════════════════════════════════════════════════

setlocal enabledelayedexpansion

REM ── Mövcud icra qovluğu ──
set "SCRIPT_DIR=%~dp0"
set "APP_DIR=%SCRIPT_DIR%..\Launcher"
pushd "%APP_DIR%"
set "APP_DIR=%CD%"
popd

set "PORT=3838"

REM ── Köhnə proses öldür ──
for /f "tokens=5" %%a in ('netstat -ano ^| findstr ":%PORT% "') do (
    taskkill /F /PID %%a >nul 2>&1
)

cls
echo.
echo   ╔════════════════════════════════════════════════════════════╗
echo   ║     🎛  TTM_TAM Launcher v2.0                              ║
echo   ║     Mərkəzi idarəetmə paneli                               ║
echo   ╚════════════════════════════════════════════════════════════╝
echo.
echo   📂 Qovluq:        %APP_DIR%
echo   🌐 Brauzer:       http://localhost:%PORT%
echo.

REM ── Lazımi paketlər (sürətli yoxlama) ──
Rscript -e "pkgs <- c('shiny','bslib','htmltools','later'); new <- pkgs[!pkgs %%in%% installed.packages()[,'Package']]; if (length(new)>0) install.packages(new, repos='https://cloud.r-project.org', quiet=TRUE); cat('OK\n')"

REM ── Shiny app işə sal ──
cd /d "%APP_DIR%"
Rscript -e "shiny::runApp(appDir='%APP_DIR:\=/%', port=%PORT%, host='127.0.0.1', launch.browser=TRUE)"

pause
