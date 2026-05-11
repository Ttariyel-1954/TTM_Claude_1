#!/usr/bin/env Rscript
# ═══════════════════════════════════════════════════════════════
#  TTM_TAM_Claude — Hesabat generator (komanda satırı)
#
#  İstifadəsi:
#    Rscript R/generate.R --ay 4 --il 2026 --hesabat hamisi
#    Rscript R/generate.R --ay 4 --il 2026 --hesabat dsmf
#    Rscript R/generate.R --kvartal 1 --il 2026
#    Rscript R/generate.R --hamisi
# ═══════════════════════════════════════════════════════════════

suppressPackageStartupMessages({
  library(optparse)
})

# Skriptin olduğu qovluğa keç (mütləq yol)
get_script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  fpath <- sub("--file=", "", args[grep("--file=", args)])
  if (length(fpath) > 0) {
    return(dirname(normalizePath(fpath)))
  }
  if (!is.null(sys.frame(1)$ofile)) {
    return(dirname(normalizePath(sys.frame(1)$ofile)))
  }
  getwd()
}
script_dir <- tryCatch(get_script_dir(), error = function(e) getwd())
project_dir <- dirname(script_dir)
setwd(project_dir)

source("R/helpers.R")
source("R/pdf_render.R")
source("R/reports.R")

option_list <- list(
  make_option(c("-a", "--ay"), type = "integer", default = NULL,
              help = "Ay (1-12)"),
  make_option(c("-i", "--il"), type = "integer", default = 2026,
              help = "İl [default 2026]"),
  make_option(c("-k", "--kvartal"), type = "integer", default = NULL,
              help = "Kvartal (1-4)"),
  make_option(c("-r", "--hesabat"), type = "character", default = "hamisi",
              help = "Hesabat növü: dsmf, vergi, em70, dsk, kvartal, yekun, hamisi"),
  make_option(c("-A", "--hamisi"), action = "store_true", default = FALSE,
              help = "Bütün ay × 6 hesabat — yekun istehsal")
)

opt <- parse_args(OptionParser(option_list = option_list))

# Bayraq — hər şeyi yarat
if (opt$hamisi) {
  con <- ttm_connect()
  on.exit(ttm_disconnect(con))

  donemler <- dbGetQuery(con, "SELECT il, ay FROM period.donem ORDER BY il, ay")
  message(glue::glue("\n🚀 Bütün hesabatlar üçün {nrow(donemler)} ay tapıldı\n"))

  for (i in seq_len(nrow(donemler))) {
    il <- donemler$il[i]; ay <- donemler$ay[i]
    message(glue::glue("\n───── {il}-{sprintf('%02d', ay)} ─────"))

    out <- get_output_dir(il = il, ay = ay)

    tryCatch(report_dsmf_forma_1(con, il, ay, out), error = function(e) message("✗ DSMF: ", e$message))
    tryCatch(report_vergi_forma_102(con, il, ay, out), error = function(e) message("✗ Vergi: ", e$message))
    tryCatch(report_em_70(con, il, ay, out), error = function(e) message("✗ ƏM70: ", e$message))
    tryCatch(report_dsk_forma_1e(con, il, ay, out), error = function(e) message("✗ DSK: ", e$message))
    tryCatch(report_yekun(con, il, ay, out), error = function(e) message("✗ Yekun: ", e$message))

    generate_index(out, glue::glue("{donemler$ay[i]}/{il}"))
  }

  # Kvartal hesabatları
  kvartallar <- dbGetQuery(con, "SELECT DISTINCT il, kvartal FROM period.donem ORDER BY il, kvartal")
  for (j in seq_len(nrow(kvartallar))) {
    il_k <- kvartallar$il[j]; kv <- kvartallar$kvartal[j]
    out_k <- get_output_dir(il = il_k, kvartal = kv)
    tryCatch(report_kvartal(con, il_k, kv, out_k), error = function(e) message("✗ Kvartal: ", e$message))
    generate_index(out_k, glue::glue("Q{kv} {il_k}"))
  }

  message("\n✅ Bütün hesabatlar yaradıldı")
  message(glue::glue("📂 Çıxış: {file.path(getwd(), 'output')}"))
  quit(save = "no", status = 0)
}

# Kvartal rejimi
if (!is.null(opt$kvartal)) {
  con <- ttm_connect()
  on.exit(ttm_disconnect(con))
  out <- get_output_dir(il = opt$il, kvartal = opt$kvartal)
  report_kvartal(con, opt$il, opt$kvartal, out)
  generate_index(out, glue::glue("Q{opt$kvartal} {opt$il}"))
  message(glue::glue("\n✅ Kvartal hesabatı: {out}"))
  quit(save = "no", status = 0)
}

# Aylıq rejim
if (is.null(opt$ay)) {
  message("⚠ --ay parametri lazımdır. İstifadə: Rscript R/generate.R --ay 4 --hesabat hamisi")
  quit(save = "no", status = 1)
}

con <- ttm_connect()
on.exit(ttm_disconnect(con))
out <- get_output_dir(il = opt$il, ay = opt$ay)

hesabatlar <- if (opt$hesabat == "hamisi") {
  c("dsmf", "vergi", "em70", "dsk", "yekun")
} else {
  strsplit(opt$hesabat, ",")[[1]]
}

for (h in hesabatlar) {
  tryCatch({
    switch(h,
      "dsmf"    = report_dsmf_forma_1(con, opt$il, opt$ay, out),
      "vergi"   = report_vergi_forma_102(con, opt$il, opt$ay, out),
      "em70"    = report_em_70(con, opt$il, opt$ay, out),
      "dsk"     = report_dsk_forma_1e(con, opt$il, opt$ay, out),
      "yekun"   = report_yekun(con, opt$il, opt$ay, out),
      message(glue::glue("⚠ Naməlum hesabat: {h}"))
    )
  }, error = function(e) message(glue::glue("✗ {h}: {e$message}")))
}

donem <- get_donem(con, opt$il, opt$ay)
generate_index(out, glue::glue("{donem$ay_adi} {opt$il}"))

message(glue::glue("\n✅ Hesabatlar hazırdır: {out}"))
message(glue::glue("📂 Brauzerdə açın: file://{normalizePath(out)}/Index.html"))
