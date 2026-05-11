# ═══════════════════════════════════════════════════════════
# pipeline/R/reports/kvartal_hesabati.R
# Kvartal hesabatı generatoru (HTML + Excel çıxışı)
# ═══════════════════════════════════════════════════════════

source(file.path(dirname(sys.frame(1)$ofile %||% "."), "..", "lib", "db_connect.R"))

suppressPackageStartupMessages({
  library(openxlsx)
  library(htmltools)
  library(stringr)
})

# ─── Kvartal məlumatlarını al ───
get_kvartal_data <- function(il, kvartal) {
  xulase <- db_query(
    "SELECT * FROM analytics.v_kvartal_hesabati WHERE il = $1 AND kvartal = $2",
    list(il, kvartal)
  )

  aylar <- db_query("
    SELECT * FROM analytics.v_ayliq_emek_haqqi
    WHERE il = $1 AND kvartal = $2 ORDER BY ay
  ", list(il, kvartal))

  vezife <- db_query("
    SELECT vezife, SUM(iscci_sayi) AS iscci, SUM(cemi_net) AS net
    FROM analytics.v_vezife_statistika
    WHERE il = $1 AND CEIL(ay/3.0) = $2
    GROUP BY vezife
    ORDER BY net DESC NULLS LAST
    LIMIT 15
  ", list(il, kvartal))

  list(xulase = xulase, aylar = aylar, vezife = vezife)
}

# ─── Excel çıxışı ───
generate_excel <- function(il, kvartal, output_path) {
  d <- get_kvartal_data(il, kvartal)

  wb <- createWorkbook()
  addWorksheet(wb, sprintf("Q%d %d", kvartal, il))

  # Başlıq stili
  hdr_style <- createStyle(
    fontName = "Calibri", fontSize = 14, textDecoration = "bold",
    fgFill = "#0A2540", fontColour = "#FFFFFF",
    halign = "center", valign = "center", border = "TopBottomLeftRight"
  )
  azn_style <- createStyle(numFmt = "#,##0.00")

  # Başlıq
  mergeCells(wb, 1, cols = 1:8, rows = 1)
  writeData(wb, 1, sprintf("Kvartal Hesabatı - Q%d/%d", kvartal, il),
            startCol = 1, startRow = 1)
  addStyle(wb, 1, createStyle(fontName = "Cambria", fontSize = 18,
                                textDecoration = "bold", fontColour = "#0A2540",
                                halign = "center"),
           rows = 1, cols = 1)

  # Aylıq cədvəl
  writeData(wb, 1, d$aylar, startRow = 3, startCol = 1)
  addStyle(wb, 1, hdr_style, rows = 3, cols = 1:ncol(d$aylar), gridExpand = TRUE)

  # Excel kaydet
  saveWorkbook(wb, output_path, overwrite = TRUE)
  message(sprintf("✅ Excel yaradıldı: %s", output_path))
}

# ─── HTML çıxışı ───
generate_html <- function(il, kvartal, output_path) {
  d <- get_kvartal_data(il, kvartal)

  html <- tags$html(lang = "az",
    tags$head(
      tags$meta(charset = "UTF-8"),
      tags$title(sprintf("Q%d/%d Hesabatı", kvartal, il)),
      tags$link(href = "https://fonts.googleapis.com/css2?family=Fraunces:wght@400;600;700&family=DM+Sans:wght@400;500;600&display=swap", rel = "stylesheet"),
      tags$style(HTML("
        body { font-family: 'DM Sans', sans-serif; font-size: 17px; line-height: 1.65;
               color: #102A43; background: #FAF7F2; padding: 60px; }
        h1 { font-family: 'Fraunces', serif; font-size: 48px; color: #0A2540;
             margin: 0 0 12px; }
        .eyebrow { color: #B45309; font-size: 13px; letter-spacing: 0.2em;
                   text-transform: uppercase; font-weight: 500; }
        .container { max-width: 1100px; margin: 0 auto; background: white;
                     padding: 60px; border-radius: 20px; box-shadow: 0 4px 20px rgba(10,37,64,0.08); }
        table { width: 100%; border-collapse: collapse; margin-top: 30px; font-size: 16px; }
        th { background: #0A2540; color: white; padding: 14px; text-align: left;
             font-family: 'JetBrains Mono', monospace; font-size: 13px;
             text-transform: uppercase; letter-spacing: 0.1em; }
        td { padding: 12px 14px; border-bottom: 1px solid #E5D9BF; }
        tr:nth-child(even) td { background: #FAF7F2; }
        .num { font-family: 'JetBrains Mono', monospace; text-align: right;
               font-variant-numeric: tabular-nums; }
        .total { font-weight: 600; background: #FEF6E7 !important; color: #92400E; }
      "))
    ),
    tags$body(
      tags$div(class = "container",
        tags$div(class = "eyebrow", "ARTI · TTM · BUXALTERIYA HESABATI"),
        tags$h1(sprintf("Q%d / %d", kvartal, il)),
        tags$p("Kvartal üzrə əmək haqqı və tutulmaların xülasəsi.",
               style = "color: #486581; font-size: 18px; margin-bottom: 30px;"),

        if (nrow(d$aylar) > 0) {
          tags$table(
            tags$thead(tags$tr(
              tags$th("Ay"), tags$th("İşçi"),
              tags$th("Brüt"), tags$th("Net"), tags$th("Vergi"),
              tags$th("Sosial"), tags$th("Tibbi")
            )),
            tags$tbody(
              lapply(seq_len(nrow(d$aylar)), function(i) {
                r <- d$aylar[i, ]
                tags$tr(
                  tags$td(r$ay_adi),
                  tags$td(class = "num", r$iscci_sayi),
                  tags$td(class = "num", format_azn(r$umumi_brut)),
                  tags$td(class = "num", format_azn(r$umumi_net)),
                  tags$td(class = "num", format_azn(r$umumi_vergi)),
                  tags$td(class = "num", format_azn(r$umumi_sosial)),
                  tags$td(class = "num", format_azn(r$umumi_tibbi))
                )
              })
            )
          )
        }
      )
    )
  )

  htmltools::save_html(html, output_path)
  message(sprintf("✅ HTML yaradıldı: %s", output_path))
}

# CLI üçün
if (!interactive() && length(commandArgs(trailingOnly = TRUE)) >= 2) {
  args <- commandArgs(trailingOnly = TRUE)
  il <- as.integer(args[1])
  kv <- as.integer(args[2])

  out_dir <- file.path(.PROJECT_ROOT, "data", "exports")
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

  generate_excel(il, kv, file.path(out_dir, sprintf("kvartal_%d_Q%d.xlsx", il, kv)))
  generate_html(il, kv, file.path(out_dir, sprintf("kvartal_%d_Q%d.html", il, kv)))
}
