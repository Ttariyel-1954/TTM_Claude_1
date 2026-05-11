#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════
# scripts/make_db.sh - Bir ay üçün bazanı yarat / yenilə
# ═══════════════════════════════════════════════════════════
# İstifadə:
#   ./make_db.sh                      # interaktiv (cari ay)
#   ./make_db.sh 2026 4               # konkret il/ay
#   ./make_db.sh 2026 4 --reset-db    # tam yenidən qur
# ═══════════════════════════════════════════════════════════
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

NAVY='\033[38;5;24m'
GOLD='\033[38;5;208m'
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${NAVY}╔═══════════════════════════════════════════════════════╗${NC}"
echo -e "${NAVY}║${NC}  ${GOLD}TTM_TAM_Claude — Aylıq Pipeline${NC}                     ${NAVY}║${NC}"
echo -e "${NAVY}╚═══════════════════════════════════════════════════════╝${NC}"

# Parametrlər
YEAR="${1:-$(date +%Y)}"
MONTH="${2:-$(date +%m)}"
RESET=""

# Reset flag
for arg in "$@"; do
  if [[ "$arg" == "--reset-db" ]]; then
    RESET="--reset-db"
  fi
done

# 0 ilə başlayan ayı düzəlt
MONTH=$((10#$MONTH))

PERIOD="${YEAR}_$(printf '%02d' $MONTH)"
INPUT_DIR="data/input/$PERIOD"

echo -e "${GOLD}Dövr:${NC} $YEAR-$(printf '%02d' $MONTH)"
echo -e "${GOLD}Giriş qovluğu:${NC} $INPUT_DIR"
echo -e "${GOLD}Reset DB:${NC} ${RESET:-yox}"
echo ""

# Faylları yoxla
if [ ! -d "$INPUT_DIR" ]; then
  echo -e "${RED}✗ Qovluq yoxdur: $INPUT_DIR${NC}"
  echo "  Excel faylları əvvəlcə bu qovluğa yerləşdirin:"
  echo "    Reyestr_Cədvəl_1.xlsx"
  echo "    Tabel_Cədvəl_2.xlsx"
  echo "    Əmək_haqqı_hesablanması_Cədvəl_3.xlsx"
  exit 1
fi

XLSX_COUNT=$(find "$INPUT_DIR" -maxdepth 1 -name "*.xlsx" | wc -l | tr -d ' ')
if [ "$XLSX_COUNT" -lt 3 ]; then
  echo -e "${RED}⚠ $INPUT_DIR-də 3 Excel fayl olmalıdır (hazırda: $XLSX_COUNT)${NC}"
  read -p "  Yenə də davam edək? (y/N): " yn
  [[ ! "$yn" =~ ^[yY]$ ]] && exit 1
fi

# Pipeline işə sal
python3 pipeline/python/orchestrator.py --year "$YEAR" --month "$MONTH" $RESET

echo ""
echo -e "${GREEN}✅ Tamamlandı!${NC}"
echo -e "Məlumatları görmək üçün: ${GOLD}./scripts/start.sh${NC}"
