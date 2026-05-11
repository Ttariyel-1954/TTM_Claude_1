#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# GitHub-dan ən son versiyanı çək və lokal mühiti yenilə
# İstifadə:  bash scripts/update.sh
# ════════════════════════════════════════════════════════════════════════
set -e

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

section() { printf "\n\033[1;36m═══ %s ═══\033[0m\n" "$*"; }

section "1. git pull"
if [[ -n "$(git status --porcelain)" ]]; then
  echo "⚠  Lokal dəyişikliklər var — əvvəlcə commit edin və ya stash:"
  git status --short
  exit 1
fi
git pull --ff-only

section "2. Backend npm install (dəyişiklik varsa)"
if [[ -f TTM_TAM_Claude/backend/package.json ]]; then
  (cd TTM_TAM_Claude/backend && npm install --silent)
fi

section "3. Frontend npm install (dəyişiklik varsa)"
if [[ -f TTM_TAM_Claude/frontend/package.json ]]; then
  (cd TTM_TAM_Claude/frontend && npm install --silent)
fi

section "4. Python paketləri"
if [[ -f TTM_TAM_Claude/pipeline/python/requirements.txt ]]; then
  python3 -m pip install --quiet -r TTM_TAM_Claude/pipeline/python/requirements.txt
fi

section "5. Yeni SQL miqrasiyaları"
echo "ℹ  Sxema dəyişikliyi varsa, manual yoxlayın:"
echo "   git log --oneline -- TTM_TAM_Claude/sql/"
echo "   Yeni faylları tətbiq etmək üçün:"
echo "   psql -d TTM_TAM_Claude -f TTM_TAM_Claude/sql/<yeni_fayl>.sql"

echo ""
echo "✅ Yeniləmə tamamlandı"
echo "   Statusu yoxla: bash scripts/check.sh"
