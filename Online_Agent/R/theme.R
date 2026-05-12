#  ─────────────────────────────────────────────────────────────────────────────
#  TTM_Claude — bslib editorial tema
#  ─────────────────────────────────────────────────────────────────────────────

ttm_theme <- function() {
  bslib::bs_theme(
    version       = 5,
    bg            = "#FAF7F1",
    fg            = "#1F2330",
    primary       = "#C04A22",
    secondary     = "#355789",
    success       = "#2D7A3F",
    warning       = "#B0651F",
    danger        = "#9B2C3D",
    info          = "#355789",
    base_font     = bslib::font_google("Newsreader", local = FALSE),
    heading_font  = bslib::font_google("Fraunces",   local = FALSE),
    code_font     = bslib::font_google("JetBrains Mono", local = FALSE),
    "border-color" = "#E5DCC8",
    "card-bg"      = "#FFFFFF",
    "card-border-color" = "#E5DCC8",
    "navbar-bg"    = "#FAF7F1",
    "body-color"   = "#1F2330"
  )
}

#  Yazıların və styles.css faylının yüklənməsi üçün <head>
ttm_head <- function() {
  htmltools::tags$head(
    htmltools::tags$meta(charset = "UTF-8"),
    htmltools::tags$meta(name = "viewport",
                         content = "width=device-width, initial-scale=1"),
    htmltools::tags$title("TTM_Claude — Offline Agent"),
    htmltools::tags$link(rel = "preconnect", href = "https://fonts.googleapis.com"),
    htmltools::tags$link(rel = "preconnect", href = "https://fonts.gstatic.com",
                         crossorigin = NA),
    htmltools::tags$link(
      rel  = "stylesheet",
      href = paste0("https://fonts.googleapis.com/css2",
                    "?family=Fraunces:opsz,wght@9..144,300..700",
                    "&family=Newsreader:opsz,wght@6..72,300..700",
                    "&family=JetBrains+Mono:wght@400;500;600",
                    "&display=swap")
    ),
    # Prism.js — SQL syntax highlight
    htmltools::tags$link(
      rel  = "stylesheet",
      href = "https://cdn.jsdelivr.net/npm/prismjs@1.29.0/themes/prism-tomorrow.min.css"
    ),
    htmltools::tags$link(rel = "stylesheet", href = "styles.css"),
    htmltools::tags$script(
      src = "https://cdn.jsdelivr.net/npm/prismjs@1.29.0/prism.min.js"
    ),
    htmltools::tags$script(
      src = "https://cdn.jsdelivr.net/npm/prismjs@1.29.0/components/prism-sql.min.js"
    )
  )
}


# ═══════════════════════════════════════════════════════════
#  Selectize dropdown — maksimum 10 sual göstərir, qalanı scroll
# ═══════════════════════════════════════════════════════════
selectize_max_height_css <- function() {
  tags$style(HTML("
    /* Selectize açılan menyu — maksimum hündürlük */
    .selectize-dropdown-content {
      max-height: 320px !important;  /* təxminən 10 element */
      overflow-y: auto !important;
    }
    
    /* Hər element üçün hündürlük */
    .selectize-dropdown-content .option {
      padding: 8px 12px;
      line-height: 1.4;
    }
    
    /* Scrollbar gözəl görünüş */
    .selectize-dropdown-content::-webkit-scrollbar {
      width: 8px;
    }
    .selectize-dropdown-content::-webkit-scrollbar-track {
      background: #FAF6EF;
    }
    .selectize-dropdown-content::-webkit-scrollbar-thumb {
      background: #C04A22;
      border-radius: 4px;
    }
    .selectize-dropdown-content::-webkit-scrollbar-thumb:hover {
      background: #9B3A1A;
    }
  "))
}
