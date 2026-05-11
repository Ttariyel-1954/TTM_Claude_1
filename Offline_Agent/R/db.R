#  ─────────────────────────────────────────────────────────────────────────────
#  TTM_TAM_Claude — DB qoşulma katmanı (cross-platform: Mac/Linux/Windows)
#  Bütün parametrlər .env faylından oxunur
#  ─────────────────────────────────────────────────────────────────────────────

# .env yüklə (əgər hələ yüklənməyibsə)
if (Sys.getenv("DB_HOST") == "") {
  if (file.exists(".env")) readRenviron(".env")
}

#  Yeni qoşulma yarat
ttm_connect <- function() {
  DBI::dbConnect(
    RPostgres::Postgres(),
    dbname   = Sys.getenv("DB_NAME", "TTM_TAM_Claude"),
    host     = Sys.getenv("DB_HOST", "localhost"),
    port     = as.integer(Sys.getenv("DB_PORT", "5432")),
    user     = Sys.getenv("DB_USER", "postgres"),
    password = Sys.getenv("DB_PASSWORD", ""),
    bigint   = "numeric"
  )
}

#  Təhlükəsiz bağlama
ttm_disconnect <- function(con) {
  if (!is.null(con) && DBI::dbIsValid(con)) {
    try(DBI::dbDisconnect(con), silent = TRUE)
  }
}

#  Mövcud dövrlərin siyahısı (yalnız verisi olanlar)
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

#  Mövcud kvartalların siyahısı (yalnız verisi olanlar)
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