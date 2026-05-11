#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
#  TTM_TAM Online Agent — başladıcı (DÜZƏLİŞLİ)
# ════════════════════════════════════════════════════════════════
set -e
APP_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$APP_DIR"

PORT="${TTM_PORT:-4571}"

lsof -ti:$PORT 2>/dev/null | xargs kill -9 2>/dev/null || true

clear
echo ""
echo "  ╔════════════════════════════════════════════════════════════╗"
echo "  ║   🤖 TTM_TAM — Online AI Analitik Agent                  ║"
echo "  ║   Claude API · 4 ay (Yan-Apr 2026)                        ║"
echo "  ╚════════════════════════════════════════════════════════════╝"
echo ""
echo "  📂 Qovluq:        $APP_DIR"
echo "  🌐 Brauzer:       http://localhost:$PORT"
echo "  🔑 .env:          $([ -f .env ] && echo '✓' || echo '✗ EKSIK')"
echo ""

# DOĞRU YANAŞMA: shiny::runApp() istifadə et
exec Rscript -e "
setwd('$APP_DIR')
shiny::runApp(
  appDir = '$APP_DIR',
  port = $PORT,
  host = '127.0.0.1',
  launch.browser = TRUE
)
"
