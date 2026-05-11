# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online · Server köməkçi funksiyaları
# ═══════════════════════════════════════════════════════════════

#  Format
format_number <- function(x, digits = 2) {
  if (is.null(x) || is.na(x)) return("—")
  format(round(as.numeric(x), digits), big.mark = " ", decimal.mark = ",",
         nsmall = digits, scientific = FALSE, trim = TRUE)
}

format_int <- function(x) {
  if (is.null(x) || is.na(x)) return("—")
  format(as.integer(x), big.mark = " ", trim = TRUE)
}

format_secs <- function(x) {
  if (is.null(x) || is.na(x)) return("—")
  if (x < 60) sprintf("%.1fs", x) else sprintf("%dm %ds", as.integer(x / 60), as.integer(x %% 60))
}

#  KPI cards
kpi_cards_ui <- function(df) {
  if (is.null(df) || nrow(df) == 0) return(NULL)

  num_cols <- names(df)[sapply(df, is.numeric)]
  if (length(num_cols) == 0 || nrow(df) > 50) return(NULL)

  if (nrow(df) == 1 && length(num_cols) >= 2 && length(num_cols) <= 8) {
    cards <- lapply(num_cols, function(c) {
      div(class = "kpi-card",
        div(class = "kpi-label", toupper(gsub("_", " ", c))),
        div(class = "kpi-value", format_number(df[[c]][1]))
      )
    })
    return(div(class = "kpi-grid", cards))
  }
  NULL
}

#  Markdown render (commonmark)
markdown_block_ui <- function(md_text) {
  div(class = "narrative-card",
    div(class = "narrative-md",
      `data-markdown` = md_text,
      HTML(commonmark::markdown_html(md_text, extensions = c("table", "strikethrough")))
    )
  )
}
