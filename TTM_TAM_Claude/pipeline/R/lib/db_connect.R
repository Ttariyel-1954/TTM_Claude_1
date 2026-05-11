# ═══════════════════════════════════════════════════════════
# pipeline/R/lib/db_connect.R
# PostgreSQL bağlantısı və ortaq köməkçi funksiyalar
# ═══════════════════════════════════════════════════════════

suppressPackageStartupMessages({
  library(DBI)
  library(RPostgres)
  library(dplyr)
  library(dotenv)
})

# .env-i layihə kökündən yüklə
.PROJECT_ROOT <- normalizePath(file.path(dirname(sys.frame(1)$ofile %||% getwd()), "..", "..", ".."), mustWork = FALSE)
if (file.exists(file.path(.PROJECT_ROOT, ".env"))) {
  dotenv::load_dot_env(file.path(.PROJECT_ROOT, ".env"))
}

# ─── Bağlantı ───
db_connect <- function() {
  DBI::dbConnect(
    RPostgres::Postgres(),
    dbname   = Sys.getenv("DB_NAME",     "TTM_TAM_Claude"),
    host     = Sys.getenv("DB_HOST",     "localhost"),
    port     = as.integer(Sys.getenv("DB_PORT", "5432")),
    user     = Sys.getenv("DB_USER",     "royatalibova"),
    password = Sys.getenv("DB_PASSWORD", "")
  )
}

# ─── Təhlükəsiz sorğu ───
db_query <- function(sql, params = list()) {
  con <- db_connect(); on.exit(DBI::dbDisconnect(con))
  if (length(params)) {
    DBI::dbGetQuery(con, sql, params)
  } else {
    DBI::dbGetQuery(con, sql)
  }
}

# ─── Pul format ───
format_azn <- function(x) {
  if (is.na(x)) return("—")
  format(round(x, 2), big.mark = ",", nsmall = 2, scientific = FALSE)
}
