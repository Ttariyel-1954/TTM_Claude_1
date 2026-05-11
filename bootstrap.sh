#!/bin/bash
set -e
echo "═══ TTM_Claude_1 — Yeni Mac/Linux qurulumu ═══"
echo ""
echo "🔍 1/4 Sistem yoxlanılır..."
for cmd in node npm git; do
    if command -v $cmd >/dev/null 2>&1; then
        echo "    ✓ $cmd"
    else
        echo "    ✗ $cmd YOXDUR — quraşdır: brew install $cmd"
        exit 1
    fi
done
command -v psql >/dev/null && echo "    ✓ psql" || echo "    ⚠ psql yoxdur"

echo ""
echo "🔐 2/4 .env yoxlanılır..."
[ -f .env ] || { cp .env.example .env && echo "    ✓ .env yaradıldı (açarları doldur!)"; }

echo ""
echo "📦 3/4 Frontend npm install..."
[ -f TTM_TAM_Claude/frontend/package.json ] && (cd TTM_TAM_Claude/frontend && npm install --no-audit --no-fund)

echo ""
echo "📦 4/4 Backend npm install..."
[ -f TTM_TAM_Claude/backend/package.json ] && (cd TTM_TAM_Claude/backend && npm install --no-audit --no-fund)

find . -maxdepth 3 -name "*.sh" -exec chmod +x {} \; 2>/dev/null
echo ""
echo "✅ Hazırdır! .env-i aç, açarları doldur, sonra start/ skriptini işə sal."
