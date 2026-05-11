# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online Agent — DB qoşulma katmanı
# ═══════════════════════════════════════════════════════════════

#  Ətraf mühit dəyişənlərini yüklə (.env)
load_env <- function(path = ".env") {
  if (!file.exists(path)) {
    warning(".env tapılmadı: ", path)
    return(invisible())
  }
  lines <- readLines(path, warn = FALSE)
  for (l in lines) {
    l <- trimws(l)
    if (!nzchar(l) || startsWith(l, "#")) next
    pos <- regexpr("=", l, fixed = TRUE)
    if (pos < 1) next
    key <- trimws(substr(l, 1, pos - 1))
    val <- trimws(substr(l, pos + 1, nchar(l)))
    val <- gsub('^["\']|["\']$', "", val)
    do.call(Sys.setenv, setNames(list(val), key))
  }
}

#  DB qoşulma yarat
ttm_connect <- function() {
  load_env()
  DBI::dbConnect(
    RPostgres::Postgres(),
    dbname   = Sys.getenv("DB_NAME", "TTM_TAM_Claude"),
    host     = Sys.getenv("DB_HOST", "localhost"),
    port     = as.integer(Sys.getenv("DB_PORT", "5432")),
    user     = Sys.getenv("DB_USER", "royatalibova"),
    password = Sys.getenv("DB_PASSWORD", ""),
    bigint   = "numeric"
  )
}

ttm_disconnect <- function(con) {
  if (!is.null(con) && DBI::dbIsValid(con)) {
    try(DBI::dbDisconnect(con), silent = TRUE)
  }
}

#  Mövcud dövrlərin siyahısı
ttm_donemler <- function(con) {
  tryCatch({
    DBI::dbGetQuery(con, "
      SELECT id, il, ay, ay_adi, kvartal,
             ay_adi || ' ' || il AS gosterici
      FROM period.donem
      ORDER BY il DESC, ay DESC
    ")
  }, error = function(e) data.frame())
}

#  Kvartalların siyahısı
ttm_kvartallar <- function(con) {
  tryCatch({
    DBI::dbGetQuery(con, "
      SELECT DISTINCT il, kvartal,
             'Q' || kvartal || ' ' || il AS gosterici
      FROM period.donem
      ORDER BY il DESC, kvartal DESC
    ")
  }, error = function(e) data.frame())
}

#  Statistik xülasə (header üçün)
ttm_db_summary <- function(con) {
  tryCatch({
    list(
      iscci   = as.integer(DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM hr.iscci")$n),
      reyestr = as.integer(DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM hr.reyestr")$n),
      eh      = as.integer(DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM payroll.emek_haqqi")$n),
      tabel   = as.integer(DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM hr.tabel_aylik")$n),
      donem   = as.integer(DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM period.donem")$n),
      online  = TRUE
    )
  }, error = function(e) {
    list(iscci = NA, reyestr = NA, eh = NA, tabel = NA, donem = NA,
         online = FALSE, error = conditionMessage(e))
  })
}
