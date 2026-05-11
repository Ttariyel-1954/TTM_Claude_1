#!/usr/bin/env bash
# scripts/stop.sh - Bütün servisləri dayandır
set -euo pipefail

GOLD='\033[38;5;208m'
GREEN='\033[0;32m'
NC='\033[0m'

echo -e "${GOLD}▶ Servislər dayandırılır...${NC}"

# Backend (Node) port 4000
PID_BACKEND=$(lsof -ti :4000 2>/dev/null || true)
if [ -n "$PID_BACKEND" ]; then
  kill "$PID_BACKEND" 2>/dev/null && echo -e "${GREEN}✓${NC} Backend dayandı (PID: $PID_BACKEND)"
fi

# Frontend (Vite) port 5173
PID_FRONTEND=$(lsof -ti :5173 2>/dev/null || true)
if [ -n "$PID_FRONTEND" ]; then
  kill "$PID_FRONTEND" 2>/dev/null && echo -e "${GREEN}✓${NC} Frontend dayandı (PID: $PID_FRONTEND)"
fi

echo -e "${GREEN}✅ Tamam${NC}"
