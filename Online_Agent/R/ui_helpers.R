#  ─────────────────────────────────────────────────────────────────────────────
#  TTM_Claude — UI komponent yardımçıları
#  ─────────────────────────────────────────────────────────────────────────────

#  Sidebar ikonu + brend bloku
brand_block <- function() {
  div(class = "brand-block",
      div(class = "brand-mark", "TTM"),
      div(class = "brand-text",
          div(class = "brand-name", "TTM_TAM"),
          div(class = "brand-sub", "Çoxaylı Analitik Agent"))
  )
}

#  Header
top_header <- function(stats) {
  status_dot <- if (isTRUE(stats$online)) "ok" else "down"
  div(class = "top-header",
      div(class = "top-left",
          h1("TTM_TAM analitik göstəricilər"),
          p(class = "kicker",
            "PostgreSQL · 48 hazır sorğu (40 əsas + 8 Az qanunvericilik) · 4 aylıq baza")
      ),
      div(class = "top-right",
          stat_chip("Dövr", fmt_int(stats$donem)),
          stat_chip("İşçi", fmt_int(stats$iscci)),
          stat_chip("Müqavilə", fmt_int(stats$reyestr)),
          stat_chip("ƏH qeydi", fmt_int(stats$eh)),
          stat_chip("Tabel qeydi", fmt_int(stats$tabel)),
          div(class = paste("conn-chip", status_dot),
              span(class = "dot"),
              span(if (isTRUE(stats$online)) "TTM_TAM_Claude · qoşulu" else "Bağlantı yoxdur"))
      )
  )
}

#  Kiçik göstərici çipi (header üçün)
stat_chip <- function(label, value) {
  div(class = "stat-chip",
      div(class = "stat-chip-label", label),
      div(class = "stat-chip-value", value))
}

#  Aktiv sorğunun başlığı
query_header_ui <- function(q) {
  if (is.null(q)) {
    return(div(class = "query-header empty",
               h2("Sol paneldən bir sorğu seçin"),
               p("Maliyyə və HR/Analitika kateqoriyalarında 40 hazır göstərici sizi gözləyir.")))
  }
  div(class = "query-header",
      div(class = "qh-meta",
          span(class = "qh-tag", q$kateqoriya),
          span(class = "qh-icon", q$icon)),
      h2(q$baslıq),
      p(class = "qh-desc", q$tesvir)
  )
}

#  Sidebar — dövr seçici + sorğu seçicisi
sidebar_query_picker <- function() {
  fin_choices    <- queries_choices("Maliyyə")
  hr_choices     <- queries_choices("HR")
  tabel_choices  <- queries_choices("Tabel")
  qan_choices    <- queries_choices("Az qanunvericilik")
  klient_choices <- queries_choices("Klient sualları")

  div(class = "sidebar-inner",
      tags$style(HTML("
        /* ═══════════════════════════════════════════════════════
           SIDEBAR — ümumi scroll + yapışıq kateqoriya başlıqları
           ═══════════════════════════════════════════════════════ */
        
        /* Sidebar konteynerinin scroll davranışı — yalnız məzmun qədər */
        .sidebar-inner {
          max-height: 100vh;
          height: auto !important;     /* məzmun qədər */
          overflow-y: auto;
          overflow-x: hidden;
          padding-bottom: 12px;
        }
        /* Sidebar parent — boş yer qalmasın */
        .bslib-sidebar-layout > .sidebar,
        aside.sidebar {
          height: auto !important;
          align-self: flex-start !important;
        }
        
        /* Kateqoriya başlıqları yapışıq */
        .side-section-title {
          position: sticky !important;
          top: 0;
          z-index: 10;
          background: linear-gradient(180deg, #FAF6EF 0%, #FAF6EF 92%, rgba(250,246,239,0.9) 100%) !important;
          padding: 10px 14px 8px !important;
          margin: 0 !important;
          border-bottom: 1px solid rgba(192, 74, 34, 0.15);
          font-weight: 600;
          color: #1F2330;
          backdrop-filter: blur(4px);
          -webkit-backdrop-filter: blur(4px);
        }
        
        /* Radio konteynerlər — maksimum 6 sual göstərir, qalanı scroll */
        .side-radio-wrap {
          max-height: 200px !important;       /* təxminən 6 element */
          overflow-y: auto !important;
          overflow-x: hidden !important;
          padding: 4px 14px 12px !important;
          margin: 0 0 6px 0 !important;
          border-bottom: 1px dashed rgba(192, 74, 34, 0.15);
        }
        /* Daxili scrollbar (radio konteynerləri üçün) */
        .side-radio-wrap::-webkit-scrollbar {
          width: 5px;
        }
        .side-radio-wrap::-webkit-scrollbar-track {
          background: rgba(192, 74, 34, 0.04);
        }
        .side-radio-wrap::-webkit-scrollbar-thumb {
          background: rgba(192, 74, 34, 0.5);
          border-radius: 3px;
        }
        .side-radio-wrap::-webkit-scrollbar-thumb:hover {
          background: #C04A22;
        }
        
        /* Radio düyməcikləri yığcam */
        .side-radio-wrap .radio {
          margin: 3px 0 !important;
        }
        .side-radio-wrap label {
          font-size: 0.88rem;
          line-height: 1.3;
          padding-left: 4px;
        }
        
        /* Sidebar scrollbar */
        .sidebar-inner::-webkit-scrollbar {
          width: 8px;
        }
        .sidebar-inner::-webkit-scrollbar-track {
          background: rgba(192, 74, 34, 0.05);
        }
        .sidebar-inner::-webkit-scrollbar-thumb {
          background: #C04A22;
          border-radius: 4px;
        }
        .sidebar-inner::-webkit-scrollbar-thumb:hover {
          background: #9B3A1A;
        }
        
        /* Dövr seçici də sticky */
        .sidebar-inner > div:has(> .side-section-title:first-child) {
          position: sticky;
          top: 0;
          z-index: 11;
          background: #FAF6EF;
        }
      ")),
      brand_block(),

      # ── Dövr seçicisi ──
      div(class = "side-section-title", "📅 Hesabat dövrü"),
      div(style = "padding: 0 14px 8px;",
          radioButtons("dovr_rejim", NULL,
                       choices  = c("Aylıq" = "ay", "Kvartal" = "kvartal"),
                       selected = "ay", inline = TRUE),
          conditionalPanel(
            condition = "input.dovr_rejim == 'ay'",
            selectInput("selected_donem_id", "Ay seç:",
                        choices = NULL, width = "100%")
          ),
          conditionalPanel(
            condition = "input.dovr_rejim == 'kvartal'",
            selectInput("selected_kvartal", "Kvartal seç:",
                        choices = NULL, width = "100%")
          )
      ),
      hr(),

      # ── Sorğu seçicisi ──
      div(class = "side-section-title", "💰 Maliyyə · 20 sorğu"),
      div(class = "side-radio-wrap",
          radioButtons("query_finance", label = NULL,
                       choices = fin_choices,
                       selected = fin_choices[[1]])),
      div(class = "side-section-title", "👥 HR · sorğular"),
      div(class = "side-radio-wrap",
          radioButtons("query_hr", label = NULL,
                       choices = hr_choices,
                       selected = character(0))),
      div(class = "side-section-title", "🕐 Tabel · sorğular"),
      div(class = "side-radio-wrap",
          radioButtons("query_tabel", label = NULL,
                       choices = tabel_choices,
                       selected = character(0))),
      div(class = "side-section-title", "⚖ Az qanunvericilik · 8 sorğu"),
      div(class = "side-radio-wrap",
          radioButtons("query_qanun", label = NULL,
                       choices = qan_choices,
                       selected = character(0))),
      div(class = "side-section-title", "🧾 Klient sualları · 10 sorğu"),
      div(class = "side-radio-wrap",
          radioButtons("query_klient", label = NULL,
                       choices = klient_choices,
                       selected = character(0))),
      hr(),
      div(class = "side-foot",
          actionLink("refresh_btn", "↻ Yenilə",   class = "side-link"),
          actionLink("about_btn",   "ℹ Haqqında", class = "side-link"))
  )
}

#  SQL kodunu Prism.js ilə vurğulanmış göstərmək
sql_block_ui <- function(sql) {
  if (is.null(sql) || !nzchar(sql)) {
    return(tags$pre("-- Sorğu seçilməyib"))
  }
  htmltools::tagList(
    tags$pre(class = "language-sql",
             tags$code(class = "language-sql", sql)),
    # Prism-i yenidən işə sal
    tags$script(htmltools::HTML(
      "if (window.Prism) { Prism.highlightAll(); }"
    ))
  )
}

#  Q40 üçün xüsusi parametr seçici
q40_picker_ui <- function(choices) {
  div(class = "q40-picker",
      h4("İşçi seçin"),
      selectizeInput(
        "q40_fin", label = NULL,
        choices  = choices,
        selected = choices[[1]],
        width    = "100%",
        options  = list(maxOptions = 50,
                        placeholder = "FİN və ya ad ilə axtar...")
      )
  )
}
