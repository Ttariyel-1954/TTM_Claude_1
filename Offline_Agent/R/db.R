#  ─────────────────────────────────────────────────────────────────────────────
#  TTM_TAM_Claude — DB qoşulma katmanı (çoxaylı)
#  ─────────────────────────────────────────────────────────────────────────────

DB_CONFIG <- list(
  dbname = "TTM_TAM_Claude",
  host   = "localhost",
  port   = 5432,
  user   = "royatalibova"
)

#  Yeni qoşulma yarat
ttm_connect <- function() {
  DBI::dbConnect(
    RPostgres::Postgres(),
    dbname = DB_CONFIG$dbname,
    host   = DB_CONFIG$host,
    port   = DB_CONFIG$port,
    user   = DB_CONFIG$user,
    bigint = "numeric"
  )
}

#  Təhlükəsiz bağlama
ttm_disconnect <- function(con) {
  if (!is.null(con) && DBI::dbIsValid(con)) {
    try(DBI::dbDisconnect(con), silent = TRUE)
  }
}

#  Mövcud dövrlərin siyahısı (sidebar üçün)
ttm_donemler <- function(con) {
  tryCatch({
    DBI::dbGetQuery(con, "
      SELECT d.id, d.il, d.ay, d.ay_adi, d.kvartal,
             d.ay_adi || ' ' || d.il AS gosterici
      FROM period.donem d
      WHERE EXISTS (SELECT 1 FROM payroll.emek_haqqi eh WHERE eh.donem_id = d.id)
      ORDER BY d.il DESC, d.ay DESC
    ")
  }, error = function(e) data.frame())
}

#  Mövcud kvartalların siyahısı
ttm_kvartallar <- function(con) {
  tryCatch({
    DBI::dbGetQuery(con, "
      SELECT DISTINCT d.il, d.kvartal,
             'Q' || d.kvartal || ' ' || d.il AS gosterici
      FROM period.donem d
      WHERE EXISTS (SELECT 1 FROM payroll.emek_haqqi eh WHERE eh.donem_id = d.id)
      ORDER BY d.il DESC, d.kvartal DESC
    ")
  }, error = function(e) data.frame())
}

#  Qısa baza statistikası — header üçün
ttm_db_summary <- function(con) {
  tryCatch({
    iscci   <- DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM hr.iscci")$n
    reyestr <- DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM hr.reyestr")$n
    eh      <- DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM payroll.emek_haqqi")$n
    tabel   <- DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM hr.tabel_aylik")$n
    donem   <- DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM period.donem")$n
    list(
      iscci   = as.integer(iscci),
      reyestr = as.integer(reyestr),
      eh      = as.integer(eh),
      tabel   = as.integer(tabel),
      donem   = as.integer(donem),
      online  = TRUE
    )
  }, error = function(e) {
    list(iscci = NA, reyestr = NA, eh = NA, tabel = NA, donem = NA,
         online = FALSE, error = conditionMessage(e))
  })
}
