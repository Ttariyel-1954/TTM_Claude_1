# ═══════════════════════════════════════════════════════════════
#  TTM_TAM_Claude — HTML → PDF render
#  Chromote ilə (rəsmi keyfiyyət, A4, print styles)
# ═══════════════════════════════════════════════════════════════

suppressPackageStartupMessages({
  library(fs)
})

# HTML faylını PDF-ə çevirir
html_to_pdf <- function(html_path, pdf_path = NULL,
                        paper = "A4", margin = 10) {
  if (is.null(pdf_path)) {
    pdf_path <- sub("\\.html?$", ".pdf", html_path, ignore.case = TRUE)
  }

  abs_html <- normalizePath(html_path, mustWork = TRUE)
  abs_pdf  <- normalizePath(pdf_path, mustWork = FALSE)

  message(glue::glue("📄 PDF yaradılır: {basename(pdf_path)}"))

  tryCatch({
    pagedown::chrome_print(
      input = abs_html,
      output = abs_pdf,
      format = "pdf",
      options = list(
        paperWidth = 8.27,
        paperHeight = 11.69,
        marginTop = margin / 25.4,
        marginBottom = margin / 25.4,
        marginLeft = margin / 25.4,
        marginRight = margin / 25.4,
        printBackground = TRUE,
        preferCSSPageSize = TRUE,
        scale = 1
      ),
      verbose = 0,
      timeout = 30
    )
    message(glue::glue("✓ PDF hazırdır: {basename(abs_pdf)}"))
    invisible(abs_pdf)
  }, error = function(e) {
    message(glue::glue("⚠ PDF yaradıla bilmədi: {conditionMessage(e)}"))
    message("   Yalnız HTML faylı yaradıldı.")
    NULL
  })
}

cat("✓ pdf_render.R yükləndi\n")
