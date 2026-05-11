#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════
# scripts/setup.sh - İlk dəfə qurma skripti
# Mac (royatalibova, PostgreSQL@18, bash) üçün hazırlanıb
# ═══════════════════════════════════════════════════════════
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

# Editorial Finance rəngləri
NAVY='\033[38;5;24m'
GOLD='\033[38;5;208m'
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${NAVY}╔═══════════════════════════════════════════════════════╗${NC}"
echo -e "${NAVY}║${NC}  ${GOLD}TTM_TAM_Claude — İlk Qurma${NC}                          ${NAVY}║${NC}"
echo -e "${NAVY}║${NC}  ARTI / Təlim Texnologiyaları Mərkəzi                ${NAVY}║${NC}"
echo -e "${NAVY}╚═══════════════════════════════════════════════════════╝${NC}"
echo ""

# ─── 1. PostgreSQL yoxlaması ───
echo -e "${GOLD}▶ 1. PostgreSQL yoxlanılır...${NC}"
if ! command -v psql >/dev/null 2>&1; then
  echo -e "${RED}✗ psql tapılmadı.${NC}"
  echo "  brew install postgresql@18"
  exit 1
fi
echo -e "${GREEN}✓${NC} psql: $(psql --version)"

# ─── 2. Python yoxlaması ───
echo -e "\n${GOLD}▶ 2. Python yoxlanılır...${NC}"
if ! command -v python3 >/dev/null 2>&1; then
  echo -e "${RED}✗ Python3 tapılmadı${NC}"
  exit 1
fi
echo -e "${GREEN}✓${NC} Python: $(python3 --version)"

# Python paketləri
echo "  Python paketləri quraşdırılır..."
python3 -m pip install --break-system-packages -q -r pipeline/python/requirements.txt
echo -e "${GREEN}✓${NC} Python paketləri hazırdır"

# ─── 3. Node.js yoxlaması ───
echo -e "\n${GOLD}▶ 3. Node.js yoxlanılır...${NC}"
if ! command -v node >/dev/null 2>&1; then
  echo -e "${RED}✗ Node.js tapılmadı.${NC}"
  echo "  brew install node"
  exit 1
fi
NODE_VER=$(node -v | sed 's/v//;s/\..*//')
if [ "$NODE_VER" -lt 18 ]; then
  echo -e "${RED}✗ Node.js >= 18 lazımdır (cari: $(node -v))${NC}"
  exit 1
fi
echo -e "${GREEN}✓${NC} Node: $(node -v)"

# ─── 4. .env yarat ───
echo -e "\n${GOLD}▶ 4. .env faylı...${NC}"
if [ ! -f .env ]; then
  cp .env.example .env 2>/dev/null || cp backend/.env.example .env
  echo -e "${GREEN}✓${NC} .env yaradıldı"
else
  echo -e "${GREEN}✓${NC} .env mövcuddur"
fi

# ─── 5. Backend node_modules ───
echo -e "\n${GOLD}▶ 5. Backend paketləri...${NC}"
cd backend
[ -f .env ] || cp .env.example .env
npm install --silent
echo -e "${GREEN}✓${NC} Backend paketləri quruldu"

# ─── 6. Frontend node_modules ───
echo -e "\n${GOLD}▶ 6. Frontend paketləri...${NC}"
cd ../frontend
npm install --silent
echo -e "${GREEN}✓${NC} Frontend paketləri quruldu"

cd "$PROJECT_ROOT"

# ─── 7. Bazanı qur ───
echo -e "\n${GOLD}▶ 7. PostgreSQL bazasını qurmaq istəyirsiniz?${NC}"
read -p "  (y/N): " yn
if [[ "$yn" =~ ^[yY]$ ]]; then
  python3 pipeline/python/02_create_database.py --drop
  echo -e "${GREEN}✓${NC} Baza hazırdır"
fi

# ─── Yekun ───
echo ""
echo -e "${NAVY}═══════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ Qurulma uğurla tamamlandı!${NC}"
echo ""
echo -e "Növbəti addım:"
echo -e "  ${GOLD}./scripts/start.sh${NC}     — Backend + Frontend başlat"
echo -e "  ${GOLD}./scripts/make_db.sh${NC}   — Yeni ay üçün bazanı yenilə"
echo -e "${NAVY}═══════════════════════════════════════════════════════${NC}"
