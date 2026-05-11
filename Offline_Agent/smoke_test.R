#  ─────────────────────────────────────────────────────────────────────────────
#  TTM_Claude — 40 sorğu smoke test
#  ─────────────────────────────────────────────────────────────────────────────

suppressPackageStartupMessages({
  library(DBI); library(RPostgres)
})

setwd(dirname(normalizePath(sys.frames()[[1L]]$ofile %||% "smoke_test.R", mustWork = FALSE)))
`%||%` <- function(a, b) if (is.null(a)) b else a

source("R/db.R", encoding = "UTF-8")
source("R/server_helpers.R", encoding = "UTF-8")
source("R/queries.R", encoding = "UTF-8")

con <- ttm_connect()
cat("\n── TTM_Claude · smoke-test (", length(QUERIES), "sorğu)\n", sep = "")

ok <- 0; bad <- character(0)
test_fin <- DBI::dbGetQuery(con, "SELECT fin FROM hr.iscci ORDER BY fin LIMIT 1")$fin

for (id in names(QUERIES)) {
  q <- QUERIES[[id]]
  t0 <- Sys.time()
  res <- tryCatch({
    if (isTRUE(q$parametrli)) {
      DBI::dbGetQuery(con, q$sql, params = list(test_fin))
    } else {
      DBI::dbGetQuery(con, q$sql)
    }
  }, error = function(e) e)
  dt <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  if (inherits(res, "error")) {
    bad <- c(bad, id)
    cat(sprintf("  ✗ %s  (%.2fs)  %s\n", id, dt, conditionMessage(res)))
  } else {
    ok <- ok + 1
    cat(sprintf("  ✓ %s  (%.2fs)  %d sətir × %d sütun\n",
                id, dt, nrow(res), ncol(res)))
  }
}

cat(sprintf("\n──  %d / %d uğurlu  ──\n", ok, length(QUERIES)))
if (length(bad)) cat("Uğursuz:\n  - ", paste(bad, collapse = "\n  - "), "\n", sep = "")

ttm_disconnect(con)
quit(status = if (length(bad)) 1 else 0)
