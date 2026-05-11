#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# Yeni Mac-a köçürmək üçün backup yaradır
# Backup tərkibi:
#   • PostgreSQL dump (.sql)
#   • Excel_Fayllar/ (GitHub-a getmir)
#   • .env faylları (API açarları)
# İstifadə:  bash scripts/backup.sh [hədəf_qovluq]
# ════════════════════════════════════════════════════════════════════════
set -e

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

DB_NAME="TTM_TAM_Claude"
TS="$(date +%Y%m%d_%H%M%S)"
DEST="${1:-$HOME/Desktop/TTM_Backup_$TS}"

mkdir -p "$DEST"

section() { printf "\n\033[1;36m═══ %s ═══\033[0m\n" "$*"; }

section "1. PostgreSQL dump"
if psql -lqt 2>/dev/null | cut -d \| -f 1 | grep -qw "$DB_NAME"; then
  pg_dump -d "$DB_NAME" -F c -f "$DEST/${DB_NAME}.dump"
  pg_dump -d "$DB_NAME" -F p -f "$DEST/${DB_NAME}.sql"
  echo "  ✅ $DEST/${DB_NAME}.dump (binar)"
  echo "  ✅ $DEST/${DB_NAME}.sql  (mətn)"
else
  echo "  ⚠  Database \"$DB_NAME\" tapılmadı — atlanır"
fi

section "2. Excel_Fayllar/ arxivi"
if [[ -d Excel_Fayllar ]]; then
  tar -czf "$DEST/Excel_Fayllar.tar.gz" Excel_Fayllar
  echo "  ✅ $DEST/Excel_Fayllar.tar.gz"
else
  echo "  ⚠  Excel_Fayllar/ yoxdur"
fi

section "3. .env faylları"
mkdir -p "$DEST/env"
for f in \
  TTM_TAM_Claude/.env \
  TTM_TAM_Claude/backend/.env \
  Online_Agent/.env; do
  if [[ -f "$f" ]]; then
    target="$DEST/env/$(echo "$f" | tr '/' '_')"
    cp "$f" "$target"
    echo "  ✅ $target"
  fi
done

section "4. Hesabatlar/output (PDF/HTML)"
if [[ -d Hesabatlar/output ]] && [[ -n "$(ls -A Hesabatlar/output 2>/dev/null)" ]]; then
  tar -czf "$DEST/Hesabatlar_output.tar.gz" Hesabatlar/output
  echo "  ✅ $DEST/Hesabatlar_output.tar.gz"
fi

section "Yekun"
echo "📦 Backup hazırdır: $DEST"
du -sh "$DEST"/* 2>/dev/null
echo ""
echo "Yeni Mac-da bərpa:"
echo "  1. git clone <repo> ~/Desktop/TTM_Claude_1 && cd ~/Desktop/TTM_Claude_1"
echo "  2. bash scripts/bootstrap.sh"
echo "  3. tar -xzf $DEST/Excel_Fayllar.tar.gz"
echo "  4. cp $DEST/env/* müvafiq qovluqlara"
echo "  5. dropdb $DB_NAME 2>/dev/null; createdb $DB_NAME"
echo "  6. pg_restore -d $DB_NAME $DEST/${DB_NAME}.dump"
