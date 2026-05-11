#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# Excel_Fayllar/ altındakı bütün ayları pipeline ilə import edir
# İstifadə:  bash scripts/import_all.sh           # bütün aylar
#            bash scripts/import_all.sh Mart May  # yalnız seçilmiş aylar
# ════════════════════════════════════════════════════════════════════════
set -e

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

EXCEL_DIR="Excel_Fayllar"
ORCH="TTM_TAM_Claude/pipeline/python/orchestrator.py"

if [[ ! -f "$ORCH" ]]; then
  echo "❌ Pipeline orchestrator tapılmadı: $ORCH" >&2
  exit 1
fi

if [[ $# -gt 0 ]]; then
  MONTHS=("$@")
else
  MONTHS=()
  for d in "$EXCEL_DIR"/*/; do
    name="$(basename "$d")"
    [[ "$name" == "Numuneler" ]] && continue
    MONTHS+=("$name")
  done
fi

if [[ ${#MONTHS[@]} -eq 0 ]]; then
  echo "⚠  Heç bir ay tapılmadı ($EXCEL_DIR/ boşdur?)"
  exit 0
fi

echo "📅 İmport ediləcək aylar: ${MONTHS[*]}"
echo ""

failed=()
for month in "${MONTHS[@]}"; do
  src="$EXCEL_DIR/$month"
  if [[ ! -d "$src" ]]; then
    echo "⚠  $src qovluğu yoxdur — atlanır"
    continue
  fi
  echo "▸ $month import edilir…"
  if python3 "$ORCH" --month "$month" --input "$src"; then
    echo "  ✅ $month"
  else
    echo "  ❌ $month uğursuz"
    failed+=("$month")
  fi
  echo ""
done

if [[ ${#failed[@]} -gt 0 ]]; then
  echo "❌ Uğursuz aylar: ${failed[*]}"
  exit 1
fi
echo "✅ Bütün aylar import edildi"
