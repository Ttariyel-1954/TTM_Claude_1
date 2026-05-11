#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════════════
# TTM_Claude_1 — Bootstrap (tək əmrli quraşdırma)
# Yeni Mac-da: bash scripts/bootstrap.sh
# ════════════════════════════════════════════════════════════════════════
set -e

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

DB_NAME="TTM_TAM_Claude"
DB_USER="${USER}"

bold()  { printf "\033[1m%s\033[0m\n" "$*"; }
ok()    { printf "  ✅ %s\n" "$*"; }
warn()  { printf "  ⚠  %s\n" "$*"; }
info()  { printf "  ▸  %s\n" "$*"; }
fail()  { printf "  ❌ %s\n" "$*" >&2; }
section() { printf "\n\033[1;36m═══ %s ═══\033[0m\n" "$*"; }

# ── 1. Homebrew ──────────────────────────────────────────────────────────
section "1. Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  info "Homebrew tapılmadı, quraşdırılır…"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  if [[ -d /opt/homebrew/bin ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  fi
fi
ok "brew: $(brew --version | head -1)"

# ── 2. Sistem paketləri ──────────────────────────────────────────────────
section "2. Sistem paketləri (postgresql, node, r, python)"

# PostgreSQL: əgər hər hansı versiya işləyirsə, onu götür.
# Yoxsa, ən yüksək quraşdırılmış versiyanı götür.
# Heç biri yoxdursa, postgresql@17 quraşdır.
PG_FORMULA="$(brew services list 2>/dev/null | awk '$2=="started" && $1 ~ /^postgresql@/ {print $1; exit}')"
if [[ -n "$PG_FORMULA" ]]; then
  ok "$PG_FORMULA artıq işləyir"
else
  PG_FORMULA="$(brew list --formula 2>/dev/null | grep -E '^postgresql@[0-9]+$' | sort -V -r | head -1)"
  if [[ -z "$PG_FORMULA" ]]; then
    info "postgresql tapılmadı — postgresql@17 quraşdırılır…"
    brew install postgresql@17
    PG_FORMULA="postgresql@17"
  else
    ok "$PG_FORMULA quraşdırılıb (işləmir)"
  fi
fi

# Node, R, Python: spesifik formula adını yox, command mövcudluğunu yoxla.
ensure_cmd() {
  local cmd="$1"; local formula="$2"
  if command -v "$cmd" >/dev/null 2>&1; then
    ok "$cmd artıq mövcuddur ($("$cmd" --version 2>&1 | head -1))"
  else
    info "$formula quraşdırılır…"
    brew install "$formula"
  fi
}
ensure_cmd node    node
ensure_cmd R       r
ensure_cmd python3 python@3.12

# psql PATH (aşkar edilmiş postgres versiyasından)
if ! command -v psql >/dev/null 2>&1; then
  PG_BIN="/opt/homebrew/opt/${PG_FORMULA}/bin"
  if [[ -d "$PG_BIN" ]]; then
    export PATH="$PG_BIN:$PATH"
  fi
fi

# ── 3. PostgreSQL servisi ────────────────────────────────────────────────
section "3. PostgreSQL servisi ($PG_FORMULA)"
if brew services list 2>/dev/null | awk -v f="$PG_FORMULA" '$1==f && $2=="started" {found=1} END{exit !found}'; then
  ok "$PG_FORMULA işləyir"
else
  info "$PG_FORMULA başladılır…"
  if brew services start "$PG_FORMULA"; then
    sleep 3
  else
    warn "$PG_FORMULA başlamadı — manual yoxlayın: brew services list"
  fi
fi

# ── 4. Database ──────────────────────────────────────────────────────────
section "4. Database (\"$DB_NAME\")"
if psql -lqt 2>/dev/null | cut -d \| -f 1 | grep -qw "$DB_NAME"; then
  warn "\"$DB_NAME\" artıq mövcuddur — sxema yenidən qurulmadı"
  warn "tam yenidən qurmaq üçün: dropdb \"$DB_NAME\" && bash scripts/bootstrap.sh"
else
  info "Sxema fayllarından baza yaradılır…"
  for sql in TTM_TAM_Claude/sql/*.sql; do
    [[ -f "$sql" ]] || continue
    info "  $(basename "$sql")"
    psql -d postgres -f "$sql" >/dev/null
  done
  ok "Sxema tətbiq edildi"
fi

# ── 5. Node.js dependencies ──────────────────────────────────────────────
section "5. Node.js dependencies"
if [[ -f TTM_TAM_Claude/backend/package.json ]]; then
  info "backend/ → npm install"
  (cd TTM_TAM_Claude/backend && npm install --silent)
  ok "backend node_modules hazırdır"
fi
if [[ -f TTM_TAM_Claude/frontend/package.json ]]; then
  info "frontend/ → npm install"
  (cd TTM_TAM_Claude/frontend && npm install --silent)
  ok "frontend node_modules hazırdır"
fi

# ── 6. Python paketləri ──────────────────────────────────────────────────
section "6. Python paketləri (pipeline)"
REQ="TTM_TAM_Claude/pipeline/python/requirements.txt"
if [[ -f "$REQ" ]]; then
  if python3 -c "import pandas, psycopg2, openpyxl, sqlalchemy" 2>/dev/null; then
    ok "Əsas Python paketləri artıq mövcuddur"
  else
    info "pip install -r requirements.txt"
    # PEP 668 (Homebrew Python 3.12+) sistem mühitində pip-i blok edir.
    # Lokal dev üçün --break-system-packages işlədirik.
    PIP_FLAGS=""
    if python3 -m pip install --help 2>/dev/null | grep -q break-system-packages; then
      PIP_FLAGS="--break-system-packages"
    fi
    python3 -m pip install --quiet $PIP_FLAGS -r "$REQ"
    ok "Python paketləri quraşdırıldı"
  fi
fi

# ── 7. R paketləri ───────────────────────────────────────────────────────
section "7. R paketləri (Shiny ekosistemi)"
Rscript - <<'RSCRIPT'
pkgs <- c("shiny","bslib","DT","DBI","RPostgres","jsonlite","htmltools",
          "plotly","httr2","promises","future","ipc","commonmark",
          "readxl","openxlsx","dplyr","tidyr","lubridate")
to_install <- pkgs[!pkgs %in% rownames(installed.packages())]
if (length(to_install)) {
  options(repos = c(CRAN = "https://cloud.r-project.org"))
  install.packages(to_install, quiet = TRUE)
  cat("Quraşdırıldı:", paste(to_install, collapse=", "), "\n")
} else {
  cat("Bütün R paketləri artıq mövcuddur\n")
}
RSCRIPT
ok "R paketləri hazırdır"

# ── 8. .env faylları ─────────────────────────────────────────────────────
section "8. .env faylları"
copy_env() {
  local example="$1"; local target="$2"
  if [[ -f "$target" ]]; then
    ok "$target artıq mövcuddur"
  elif [[ -f "$example" ]]; then
    cp "$example" "$target"
    warn "$target yaradıldı — API açarlarını doldurun"
  fi
}
copy_env "TTM_TAM_Claude/.env.example"          "TTM_TAM_Claude/.env"
copy_env "TTM_TAM_Claude/backend/.env.example"  "TTM_TAM_Claude/backend/.env"
copy_env "Online_Agent/.env.example"            "Online_Agent/.env"

# ── 9. İcazələr ──────────────────────────────────────────────────────────
section "9. İcra icazələri"
chmod +x scripts/*.sh 2>/dev/null || true
chmod +x scripts/git-hooks/* 2>/dev/null || true
chmod +x Launcher/start.command Offline_Agent/start.sh Online_Agent/start.sh \
         Hesabatlar/start_reports.command 2>/dev/null || true
ok "Skriptlər icra edilə bilər"

# ── 10. Git pre-commit hook ──────────────────────────────────────────────
section "10. Git pre-commit hook (Excel + .env leak guard)"
if [[ -d .git ]] && [[ -d scripts/git-hooks ]]; then
  CURRENT="$(git config --local core.hooksPath 2>/dev/null || echo '')"
  if [[ "$CURRENT" == "scripts/git-hooks" ]]; then
    ok "core.hooksPath artıq qurulub"
  else
    git config --local core.hooksPath scripts/git-hooks
    ok "core.hooksPath = scripts/git-hooks"
  fi
else
  warn "git və ya hook-lar tapılmadı — atlanır"
fi

# ── Yekun ────────────────────────────────────────────────────────────────
section "Hazır"
ok "Bootstrap tamamlandı"
echo ""
bold "Növbəti addımlar:"
echo "  1. Online_Agent/.env içində ANTHROPIC_API_KEY-i doldurun"
echo "  2. Excel fayllarını köçürün:  Excel_Fayllar/<Ay>/"
echo "  3. Bütün ayları import edin:  bash scripts/import_all.sh"
echo "  4. Sistemi başladın:          ./Launcher/start.command"
echo "  5. Status yoxlayın:           bash scripts/check.sh"
echo ""
echo "Pre-commit hook quraşdırılıb (Excel + .env leak guard)."
echo "Bypass etmək üçün (TƏHLÜKƏLİ): git commit --no-verify"
