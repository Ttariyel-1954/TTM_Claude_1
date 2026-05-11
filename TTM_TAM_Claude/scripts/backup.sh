#!/usr/bin/env bash
# scripts/backup.sh - PostgreSQL bazasını yedəklə
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

source .env 2>/dev/null || source backend/.env 2>/dev/null || true
DB_NAME="${DB_NAME:-TTM_TAM_Claude}"
DB_USER="${DB_USER:-royatalibova}"

BACKUP_DIR="data/archive"
mkdir -p "$BACKUP_DIR"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="$BACKUP_DIR/TTM_TAM_Claude_${TIMESTAMP}.sql"

echo "▶ $DB_NAME bazası yedəklənir..."
pg_dump -U "$DB_USER" -d "$DB_NAME" --clean --if-exists > "$BACKUP_FILE"

# Sıxışdır
gzip "$BACKUP_FILE"
echo "✓ Yedək: ${BACKUP_FILE}.gz"
echo "  Ölçü: $(du -h "${BACKUP_FILE}.gz" | cut -f1)"
