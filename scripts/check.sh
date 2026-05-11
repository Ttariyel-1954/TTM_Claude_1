#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# Sistem statusu — bütün asılılıqları, DB-ni və .env-ləri yoxlayır
# İstifadə:
#   bash scripts/check.sh         # tam yoxlama (lokal mühit)
#   bash scripts/check.sh --ci    # yalnız git təhlükəsizlik guard-ları
# ════════════════════════════════════════════════════════════════════════

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

DB_NAME="TTM_TAM_Claude"

CI_MODE=false
if [[ "${1:-}" == "--ci" ]]; then
  CI_MODE=true
fi

ok()    { printf "  ✅ %-28s %s\n" "$1" "$2"; }
warn()  { printf "  ⚠  %-28s %s\n" "$1" "$2"; }
fail()  { printf "  ❌ %-28s %s\n" "$1" "$2"; }
section() { printf "\n\033[1;36m═══ %s ═══\033[0m\n" "$*"; }

problems=0

# CI rejimində yalnız git təhlükəsizlik bölmələri çalışır.
# Lokal-only bölmələri (brew, DB, .env, node_modules, ...) atlanır.
if $CI_MODE; then
  section "CI mode"
  echo "  ▸  yalnız git təhlükəsizlik guard-ları çalışır"
fi

if ! $CI_MODE; then

section "Sistem alətləri"
for cmd in brew git node npm python3 R Rscript psql; do
  if command -v "$cmd" >/dev/null 2>&1; then
    case "$cmd" in
      brew)    ok "$cmd" "$(brew --version | head -1)" ;;
      git)     ok "$cmd" "$(git --version)" ;;
      node)    ok "$cmd" "$(node --version)" ;;
      npm)     ok "$cmd" "v$(npm --version)" ;;
      python3) ok "$cmd" "$(python3 --version)" ;;
      R)       ok "$cmd" "$(R --version | head -1)" ;;
      Rscript) ok "$cmd" "$(Rscript --version 2>&1 | head -1)" ;;
      psql)    ok "$cmd" "$(psql --version)" ;;
    esac
  else
    fail "$cmd" "tapılmadı"
    problems=$((problems+1))
  fi
done

section "PostgreSQL servisi"
if command -v brew >/dev/null && brew services list 2>/dev/null | grep -E '^postgresql' | grep -q started; then
  ok "postgresql" "işləyir"
else
  fail "postgresql" "işləmir (brew services start postgresql@17)"
  problems=$((problems+1))
fi

section "Database"
if psql -lqt 2>/dev/null | cut -d \| -f 1 | grep -qw "$DB_NAME"; then
  ok "$DB_NAME" "mövcuddur"
  TBL_COUNT=$(psql -d "$DB_NAME" -tAc "SELECT count(*) FROM information_schema.tables WHERE table_schema NOT IN ('pg_catalog','information_schema');" 2>/dev/null || echo "?")
  ok "cədvəl sayı" "$TBL_COUNT"
else
  fail "$DB_NAME" "tapılmadı (bash scripts/bootstrap.sh)"
  problems=$((problems+1))
fi

section ".env faylları"
for f in TTM_TAM_Claude/.env TTM_TAM_Claude/backend/.env Online_Agent/.env; do
  if [[ -f "$f" ]]; then
    ok "$f" "mövcuddur"
  else
    warn "$f" "yoxdur (cp .env.example .env)"
  fi
done

section "ANTHROPIC_API_KEY"
if [[ -f Online_Agent/.env ]] && grep -qE '^ANTHROPIC_API_KEY=sk-' Online_Agent/.env 2>/dev/null; then
  ok "Online_Agent/.env" "API açar dolduruldu"
else
  warn "Online_Agent/.env" "ANTHROPIC_API_KEY boşdur"
fi

section "node_modules"
for d in TTM_TAM_Claude/backend TTM_TAM_Claude/frontend; do
  if [[ -d "$d/node_modules" ]]; then
    ok "$d/node_modules" "mövcuddur"
  else
    warn "$d/node_modules" "yoxdur (npm install)"
  fi
done

section "Excel fayllar (lokal)"
for m in Yanvar Fevral Mart Aprel May; do
  d="Excel_Fayllar/$m"
  if [[ -d "$d" ]] && [[ -n "$(ls -A "$d" 2>/dev/null)" ]]; then
    n=$(find "$d" -maxdepth 1 -type f -name '*.xlsx' | wc -l | tr -d ' ')
    ok "$m" "$n xlsx fayl"
  else
    warn "$m" "boş və ya yoxdur"
  fi
done

fi  # ── CI_MODE guard sonu ───────────────────────────────────────────────

section "Git təhlükəsizliyi (Excel tracking)"
if command -v git >/dev/null 2>&1 && [[ -d .git ]]; then
  # Yalnız Numuneler/ qovluğu və README.md icazəlidir
  # core.quotePath=false: non-ASCII fayl adlarını quote etmə (Azərbaycan diakritikası)
  leaked=$(git -c core.quotePath=false ls-files Excel_Fayllar/ 2>/dev/null \
           | grep -vE '^Excel_Fayllar/(Numuneler/|README\.md$)' \
           || true)
  if [[ -z "$leaked" ]]; then
    ok "Excel git tracking" "təmiz (yalnız Numuneler/)"
  else
    fail "Excel git tracking" "ŞƏXSİ MƏLUMAT GIT-DƏ!"
    echo "$leaked" | sed 's/^/      → /'
    echo "      Düzəliş: git rm --cached <fayl> && git commit"
    echo "      Tarixdən sil: bax Excel_Fayllar/README.md"
    problems=$((problems+1))
  fi
else
  warn "git" "tapılmadı və ya .git yoxdur"
fi

section "Git təhlükəsizliyi (.env tracking)"
if command -v git >/dev/null 2>&1 && [[ -d .git ]]; then
  # Real .env fayllar API açarları və DB parolları daşıyır — tracked OLMAMALIDIR.
  # Yalnız *.env.example faylları icazəlidir (şablonlar).
  leaked_env=$(git -c core.quotePath=false ls-files 2>/dev/null \
               | grep -E '(^|/)\.env(\.[^/]*)?$' \
               | grep -vE '\.env\.example$' \
               || true)
  if [[ -z "$leaked_env" ]]; then
    ok ".env git tracking" "təmiz (yalnız .env.example)"
  else
    fail ".env git tracking" "API AÇARI / PAROL GIT-DƏ!"
    echo "$leaked_env" | sed 's/^/      → /'
    echo "      Düzəliş:"
    echo "        1. git rm --cached <fayl> && git commit"
    echo "        2. ANTHROPIC_API_KEY-i RotASiya et: console.anthropic.com"
    echo "        3. Tarixdən sil: git filter-repo --path <fayl> --invert-paths"
    problems=$((problems+1))
  fi
fi

echo ""
if [[ $problems -eq 0 ]]; then
  echo "✅ Sistem hazırdır"
else
  echo "❌ $problems kritik problem tapıldı"
  exit 1
fi
