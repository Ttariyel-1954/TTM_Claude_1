#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════
# scripts/start.sh - Backend + Frontend birlikdə işə sal
# ═══════════════════════════════════════════════════════════
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

NAVY='\033[38;5;24m'
GOLD='\033[38;5;208m'
GREEN='\033[0;32m'
NC='\033[0m'

echo -e "${NAVY}╔═══════════════════════════════════════════════════════╗${NC}"
echo -e "${NAVY}║${NC}  ${GOLD}TTM_TAM_Claude — Backend + Frontend${NC}                  ${NAVY}║${NC}"
echo -e "${NAVY}╚═══════════════════════════════════════════════════════╝${NC}"
echo ""

LOG_DIR="$PROJECT_ROOT/logs"
mkdir -p "$LOG_DIR"

# Pid-ləri saxla ki, bağlamaq olsun
PIDS=()
cleanup() {
  echo -e "\n${GOLD}Servislər dayandırılır...${NC}"
  for pid in "${PIDS[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
  echo -e "${GREEN}✓ Bağlandı${NC}"
  exit 0
}
trap cleanup INT TERM

# ─── Backend ───
echo -e "${GOLD}▶ Backend başladılır (port 4000)...${NC}"
cd backend
node src/server.js > "$LOG_DIR/backend.log" 2>&1 &
PIDS+=($!)
cd ..
sleep 2

if curl -s http://localhost:4000/health >/dev/null 2>&1; then
  echo -e "${GREEN}✓${NC} Backend hazırdır: http://localhost:4000"
else
  echo "  ⚠ Backend hələ açılır, log: $LOG_DIR/backend.log"
fi

# ─── Frontend ───
echo -e "${GOLD}▶ Frontend başladılır (port 5173)...${NC}"
cd frontend
npm run dev > "$LOG_DIR/frontend.log" 2>&1 &
PIDS+=($!)
cd ..
sleep 4

echo ""
echo -e "${NAVY}═══════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ Hər şey hazırdır!${NC}"
echo ""
echo -e "  ${GOLD}🌐 Frontend:${NC}  http://localhost:5173"
echo -e "  ${GOLD}🔌 Backend:${NC}   http://localhost:4000"
echo -e "  ${GOLD}📋 Loglar:${NC}    $LOG_DIR/"
echo ""
echo -e "  Brauzer açılır..."
sleep 2
open http://localhost:5173 2>/dev/null || xdg-open http://localhost:5173 2>/dev/null || true

echo ""
echo -e "${GOLD}Dayandırmaq üçün Ctrl+C basın${NC}"
echo -e "${NAVY}═══════════════════════════════════════════════════════${NC}"

# Wait for any subprocess to finish
wait
