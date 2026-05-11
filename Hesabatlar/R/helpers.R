# ═══════════════════════════════════════════════════════════════
#  TTM_TAM_Claude — Hesabat köməkçi funksiyaları
# ═══════════════════════════════════════════════════════════════

suppressPackageStartupMessages({
  library(DBI)
  library(RPostgres)
  library(glue)
  library(stringr)
  library(lubridate)
})

#  ── DB qoşulma ──
DB_CONFIG <- list(
  dbname = "TTM_TAM_Claude",
  host   = "localhost",
  port   = 5432,
  user   = "royatalibova"
)

ttm_connect <- function() {
  dbConnect(
    Postgres(),
    dbname = DB_CONFIG$dbname,
    host   = DB_CONFIG$host,
    port   = DB_CONFIG$port,
    user   = DB_CONFIG$user,
    bigint = "numeric"
  )
}

ttm_disconnect <- function(con) {
  if (!is.null(con) && dbIsValid(con)) try(dbDisconnect(con), silent = TRUE)
}

#  ── Format funksiyaları ──

# 1234567.89 → "1 234 567,89"
format_azn <- function(x, suffix = "") {
  if (is.null(x) || length(x) == 0) return("—")
  if (is.na(x)) return("—")
  whole <- format(round(as.numeric(x), 2), big.mark = " ", decimal.mark = ",",
                  nsmall = 2, scientific = FALSE, trim = TRUE)
  if (nzchar(suffix)) paste(whole, suffix) else whole
}

# 1234 → "1 234"
format_int <- function(x) {
  if (is.null(x) || length(x) == 0) return("—")
  if (is.na(x)) return("—")
  format(as.integer(x), big.mark = " ", trim = TRUE)
}

# 0.1511 → "15,11%"
format_faiz <- function(x, digits = 2) {
  if (is.null(x) || length(x) == 0) return("—")
  if (is.na(x)) return("—")
  paste0(format(round(as.numeric(x), digits), decimal.mark = ",", nsmall = digits), "%")
}

# 2026-04-15 → "15 Aprel 2026"
format_tarix_az <- function(d) {
  if (is.null(d) || length(d) == 0) return("—")
  if (is.na(d)) return("—")
  d <- as.Date(d)
  if (is.na(d)) return("—")
  aylar <- c("Yanvar","Fevral","Mart","Aprel","May","İyun",
             "İyul","Avqust","Sentyabr","Oktyabr","Noyabr","Dekabr")
  paste(format(d, "%d"), aylar[as.integer(format(d, "%m"))], format(d, "%Y"))
}

#  ── Dövr məlumatı al ──
get_donem <- function(con, il, ay) {
  res <- dbGetQuery(con, glue("
    SELECT id, il, ay, ay_adi, kvartal, baslangic, son
    FROM period.donem
    WHERE il = {il} AND ay = {ay}
  "))
  if (nrow(res) == 0) stop(glue("Dövr tapılmadı: {il}/{ay}"))
  as.list(res[1, ])
}

#  ── Kvartal məlumatı al ──
get_kvartal_donemler <- function(con, il, kvartal) {
  dbGetQuery(con, glue("
    SELECT id, ay, ay_adi
    FROM period.donem
    WHERE il = {il} AND kvartal = {kvartal}
    ORDER BY ay
  "))
}

#  ── Şablon doldur (sadə Mustache-stil) ──
#  CSS-i avtomatik inline edir (PDF render üçün vacibdir)
fill_template <- function(template_path, vars) {
  tpl <- readr::read_file(template_path)
  for (nm in names(vars)) {
    pattern <- paste0("\\{\\{", nm, "\\}\\}")
    tpl <- gsub(pattern, as.character(vars[[nm]]), tpl, fixed = FALSE)
  }
  # CSS link-ini inline <style>-ə çevir (Chrome PDF render üçün)
  css_path <- file.path("templates", "_styles.css")
  if (file.exists(css_path)) {
    css_content <- readr::read_file(css_path)
    inline_style <- paste0("<style>\n", css_content, "\n</style>")
    tpl <- gsub('<link rel="stylesheet" href="\\.\\./\\.\\./templates/_styles\\.css">',
                inline_style, tpl)
    tpl <- gsub('<link rel="stylesheet" href="_styles\\.css">',
                inline_style, tpl)
  }
  tpl
}

#  ── Çıxış qovluğu ──
get_output_dir <- function(il, ay = NULL, kvartal = NULL, base = "output") {
  if (!is.null(kvartal)) {
    dir_name <- glue("Q{kvartal}_{il}")
  } else {
    aylar <- c("Yanvar","Fevral","Mart","Aprel","May","İyun",
               "İyul","Avqust","Sentyabr","Oktyabr","Noyabr","Dekabr")
    dir_name <- glue("{il}_{sprintf('%02d', ay)}_{aylar[ay]}")
  }
  out <- file.path(base, dir_name)
  dir.create(out, showWarnings = FALSE, recursive = TRUE)
  out
}

#  ── Sənəd nömrəsi yarat (avtomatik) ──
generate_doc_number <- function(prefix, il, ay = NULL) {
  ts <- format(Sys.time(), "%Y%m%d-%H%M")
  if (!is.null(ay)) {
    glue("{prefix}-{il}/{sprintf('%02d', ay)}-{ts}")
  } else {
    glue("{prefix}-{il}-{ts}")
  }
}

cat("✓ helpers.R yükləndi\n")
