# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online · SQL təhlükəsizlik filtri
# ═══════════════════════════════════════════════════════════════

DANGEROUS_KEYWORDS <- c(
  "INSERT", "UPDATE", "DELETE", "DROP", "TRUNCATE", "ALTER",
  "CREATE", "GRANT", "REVOKE", "EXECUTE", "CALL", "MERGE",
  "COPY", "VACUUM", "REINDEX", "CLUSTER"
)

is_safe_sql <- function(sql) {
  if (is.null(sql) || !nzchar(sql)) return(list(ok = FALSE, reason = "Boş SQL"))

  s <- toupper(trimws(sql))
  s_clean <- gsub("--[^\n]*", "", s)
  s_clean <- gsub("/\\*.*?\\*/", "", s_clean, perl = TRUE)

  if (!grepl("^\\s*(WITH|SELECT)", s_clean)) {
    return(list(ok = FALSE, reason = "Yalnız SELECT və WITH sorğularına icazə var"))
  }

  semicolons <- gregexpr(";", s_clean, fixed = TRUE)[[1]]
  if (length(semicolons) > 0 && semicolons[1] > 0) {
    rest <- substring(s_clean, semicolons[1] + 1)
    if (nzchar(trimws(rest))) {
      return(list(ok = FALSE, reason = "Birdən çox sorğuya icazə yoxdur"))
    }
  }

  for (kw in DANGEROUS_KEYWORDS) {
    if (grepl(paste0("\\b", kw, "\\b"), s_clean, perl = TRUE)) {
      return(list(ok = FALSE, reason = sprintf("Qadağan açar söz: %s", kw)))
    }
  }

  list(ok = TRUE, reason = "OK")
}
