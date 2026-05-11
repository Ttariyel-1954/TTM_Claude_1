#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
#  TTM Hesabatları — bir kliklə hamısı
# ════════════════════════════════════════════════════════════════
set -e
cd "$(dirname "$0")"

clear
echo ""
echo "  ╔════════════════════════════════════════════════════════════╗"
echo "  ║     📄 TTM Hesabatları — Avtomatik generator              ║"
echo "  ║     6 hesabat × 4 ay + kvartallar                         ║"
echo "  ╚════════════════════════════════════════════════════════════╝"
echo ""

# Bütün hesabatları yarat
Rscript R/generate.R --hamisi

echo ""
echo "  ✅ Hazırdır! Finder-də output qovluğu açılır..."
echo ""

open output/

read -p "  Davam etmək üçün ENTER basın..."
