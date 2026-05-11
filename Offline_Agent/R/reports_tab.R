# ═══════════════════════════════════════════════════════════════
#  TTM_TAM_Claude — Hesabatlar tabı
#  Dashboard-dan rəsmi hesabat yaratmaq üçün
# ═══════════════════════════════════════════════════════════════

# Hesabatlar sistem qovluğu
HESABATLAR_DIR <- "/Users/royatalibova/Desktop/TTM_Claude_1/Hesabatlar"

#  ── UI: Hesabatlar tab ─────────────────────────────────────────
reports_tab_ui <- function() {
  nav_panel(
    title = "📄 Hesabatlar",
    layout_sidebar(
      sidebar = sidebar(
        width = 360, padding = "1rem", gap = "1rem",

        # ── Dövr seçimi ──
        div(class = "rep-section",
          h6("📅 Hesabat dövrü", class = "rep-title"),
          radioButtons("rep_dovr_rejim", NULL,
                       choices = c("Aylıq" = "ay", "Kvartal" = "kvartal"),
                       selected = "ay", inline = TRUE),
          conditionalPanel(
            condition = "input.rep_dovr_rejim == 'ay'",
            selectInput("rep_donem_id", "Ayı seç:",
                        choices = NULL, width = "100%")
          ),
          conditionalPanel(
            condition = "input.rep_dovr_rejim == 'kvartal'",
            selectInput("rep_kvartal", "Kvartal seç:",
                        choices = NULL, width = "100%")
          )
        ),

        hr(),

        # ── Hesabat növü ──
        div(class = "rep-section",
          h6("📋 Hesabat növü", class = "rep-title"),
          conditionalPanel(
            condition = "input.rep_dovr_rejim == 'ay'",
            checkboxGroupInput("rep_types", NULL,
              choices = c(
                "🏛️ DSMF Forma 1"        = "dsmf",
                "💰 Vergi Forma № 102"   = "vergi",
                "👷 ƏM 70 — Xəbərdarlıq" = "em70",
                "📊 DSK Forma 1-Ə"       = "dsk",
                "📅 Yekun aylıq cəm"     = "yekun"
              ),
              selected = c("dsmf", "vergi", "em70", "dsk", "yekun"))
          ),
          conditionalPanel(
            condition = "input.rep_dovr_rejim == 'kvartal'",
            div(class = "rep-info",
                "Kvartal hesabatı 3 ay üzrə yekun məlumatları əhatə edir.")
          )
        ),

        hr(),

        # ── Yarat düyməsi ──
        actionButton("rep_generate",
                     label = tagList(icon("file-pdf"), " Hesabatları yarat"),
                     class = "btn-primary btn-lg",
                     style = "width: 100%; padding: 0.8rem;"),

        hr(),

        # ── Mövcud hesabatlar siyahısı ──
        div(class = "rep-section",
          h6("📂 Mövcud hesabatlar", class = "rep-title"),
          uiOutput("rep_existing_ui")
        )
      ),

      # ── Əsas məzmun ──
      div(class = "main-content",
        h2("📄 Rəsmi hesabatlar", style = "font-family: 'Fraunces', serif; font-style: italic;"),
        p(class = "lead",
          "Müəssisənin Azərbaycan qanunvericiliyinə uyğun verə biləcəyi rəsmi hesabatları seçin və yaradın."),

        # Status / progress
        uiOutput("rep_status_ui"),

        # Hesabat detalları
        div(class = "rep-cards", style = "display: grid; gap: 1rem; grid-template-columns: repeat(auto-fit, minmax(280px, 1fr)); margin-top: 1.5rem;",
          div(class = "rep-card",
              style = "padding: 1.2rem; background: white; border-radius: 8px; border-left: 4px solid #6B2C5F;",
              h5("🏛️ DSMF Forma 1", style = "margin-bottom: 0.4rem;"),
              p(style = "font-size: 0.85rem; color: #555;",
                "Aylıq sosial sığorta hesabatı. ",
                em("Növbəti ayın 15-dək DSMF-ə.")),
              p(style = "font-size: 0.78rem; color: #888;",
                "📜 Sosial sığorta qanunu (1997)")),

          div(class = "rep-card",
              style = "padding: 1.2rem; background: white; border-radius: 8px; border-left: 4px solid #355789;",
              h5("💰 Vergi Forma № 102", style = "margin-bottom: 0.4rem;"),
              p(style = "font-size: 0.85rem; color: #555;",
                "Aylıq gəlir vergisi hesabatı. ",
                em("Növbəti ayın 20-dək DVS-ə.")),
              p(style = "font-size: 0.78rem; color: #888;",
                "📜 Vergi Məcəlləsi, maddə 101")),

          div(class = "rep-card",
              style = "padding: 1.2rem; background: white; border-radius: 8px; border-left: 4px solid #C04A22;",
              h5("👷 ƏM 70 — Xəbərdarlıq", style = "margin-bottom: 0.4rem;"),
              p(style = "font-size: 0.85rem; color: #555;",
                "30 günlük xəbərdarlıq tələb olunan işçilər."),
              p(style = "font-size: 0.78rem; color: #888;",
                "📜 Əmək Məcəlləsi, maddə 70")),

          div(class = "rep-card",
              style = "padding: 1.2rem; background: white; border-radius: 8px; border-left: 4px solid #1F6E5A;",
              h5("📊 DSK Forma 1-Ə", style = "margin-bottom: 0.4rem;"),
              p(style = "font-size: 0.85rem; color: #555;",
                "Aylıq əmək haqqı statistikası. ",
                em("Növbəti ayın 8-dək DSK-ya.")),
              p(style = "font-size: 0.78rem; color: #888;",
                "📜 Statistika qanunu (1994)")),

          div(class = "rep-card",
              style = "padding: 1.2rem; background: white; border-radius: 8px; border-left: 4px solid #B0651F;",
              h5("📅 Kvartal hesabatı", style = "margin-bottom: 0.4rem;"),
              p(style = "font-size: 0.85rem; color: #555;",
                "Q1, Q2, Q3, Q4 yekun hesabatları."),
              p(style = "font-size: 0.78rem; color: #888;",
                "📜 Büdcə sistemi qanunu, maddə 14")),

          div(class = "rep-card",
              style = "padding: 1.2rem; background: white; border-radius: 8px; border-left: 4px solid #1a1a1a;",
              h5("📋 Yekun aylıq cəm", style = "margin-bottom: 0.4rem;"),
              p(style = "font-size: 0.85rem; color: #555;",
                "Direktor və baş mühasib imzası üçün."),
              p(style = "font-size: 0.78rem; color: #888;",
                "📜 Mühasibat uçotu qanunu, maddə 15"))
        )
      )
    )
  )
}

#  ── Server: Hesabatlar tab logic ────────────────────────────────
reports_tab_server <- function(input, output, session, con_reactive) {

  # Reaktiv vəziyyətlər
  rep_state <- reactiveValues(
    running    = FALSE,
    last_run   = NULL,
    last_log   = NULL,
    last_files = character(0),
    last_dir   = NULL
  )

  #  ── Dövr dropdown-larını doldur ──
  observe({
    cn <- con_reactive(); req(cn)

    donemler <- tryCatch(
      DBI::dbGetQuery(cn, "
        SELECT id, ay_adi || ' ' || il AS gosterici, il, ay
        FROM period.donem ORDER BY il DESC, ay DESC
      "),
      error = function(e) data.frame()
    )

    if (nrow(donemler) > 0) {
      choices <- setNames(as.character(donemler$id), donemler$gosterici)
      updateSelectInput(session, "rep_donem_id",
                        choices = choices, selected = choices[[1]])
    }

    kvartallar <- tryCatch(
      DBI::dbGetQuery(cn, "
        SELECT DISTINCT il, kvartal,
               'Q' || kvartal || ' ' || il AS gosterici
        FROM period.donem ORDER BY il DESC, kvartal DESC
      "),
      error = function(e) data.frame()
    )

    if (nrow(kvartallar) > 0) {
      kch <- setNames(
        paste0(kvartallar$il, "_", kvartallar$kvartal),
        kvartallar$gosterici
      )
      updateSelectInput(session, "rep_kvartal",
                        choices = kch, selected = kch[[1]])
    }
  })

  #  ── "Hesabatları yarat" düyməsi ──
  observeEvent(input$rep_generate, {
    cn <- con_reactive(); req(cn)

    rep_state$running <- TRUE
    rep_state$last_log <- NULL
    rep_state$last_files <- character(0)

    if (input$rep_dovr_rejim == "ay") {
      donem_id <- as.integer(input$rep_donem_id)
      donem <- DBI::dbGetQuery(cn, sprintf(
        "SELECT il, ay, ay_adi FROM period.donem WHERE id = %d", donem_id))

      if (nrow(donem) == 0) {
        showNotification("⚠ Dövr tapılmadı", type = "warning")
        rep_state$running <- FALSE
        return()
      }

      hesabatlar <- input$rep_types
      if (length(hesabatlar) == 0) {
        showNotification("⚠ Ən azı bir hesabat növü seçin", type = "warning")
        rep_state$running <- FALSE
        return()
      }

      hesabat_arg <- if (length(hesabatlar) == 5) "hamisi" else paste(hesabatlar, collapse = ",")

      cmd <- sprintf(
        "cd '%s' && Rscript R/generate.R --ay %d --il %d --hesabat '%s' 2>&1",
        HESABATLAR_DIR, donem$ay, donem$il, hesabat_arg
      )

      out_dir_name <- sprintf("%d_%02d_%s", donem$il, donem$ay, donem$ay_adi)

    } else {
      parts <- strsplit(input$rep_kvartal, "_", fixed = TRUE)[[1]]
      il <- as.integer(parts[1]); kvartal <- as.integer(parts[2])

      cmd <- sprintf(
        "cd '%s' && Rscript R/generate.R --kvartal %d --il %d 2>&1",
        HESABATLAR_DIR, kvartal, il
      )

      out_dir_name <- sprintf("Q%d_%d", kvartal, il)
    }

    showNotification("📄 Hesabatlar yaradılır... (30-60 saniyə)",
                     duration = NULL, id = "rep_progress", type = "message")

    withProgress(message = "Hesabatlar yaradılır", value = 0.2, {
      result <- tryCatch({
        log <- system(cmd, intern = TRUE)
        incProgress(0.6)
        list(success = TRUE, log = log)
      }, error = function(e) {
        list(success = FALSE, log = conditionMessage(e))
      }, warning = function(w) {
        list(success = TRUE, log = w$message)
      })
    })

    removeNotification("rep_progress")

    rep_state$last_log <- paste(result$log, collapse = "\n")
    rep_state$last_run <- Sys.time()
    rep_state$last_dir <- file.path(HESABATLAR_DIR, "output", out_dir_name)

    if (dir.exists(rep_state$last_dir)) {
      rep_state$last_files <- list.files(
        rep_state$last_dir,
        pattern = "\\.(html|pdf)$", full.names = FALSE
      )
    }

    rep_state$running <- FALSE

    if (result$success && length(rep_state$last_files) > 0) {
      showNotification(
        sprintf("✅ %d sənəd hazırdır!", length(rep_state$last_files)),
        type = "message", duration = 5
      )
    } else {
      showNotification("⚠ Hesabat yaratmada problem oldu — log-a baxın",
                       type = "error", duration = 8)
    }
  })

  #  ── Status UI ──
  output$rep_status_ui <- renderUI({
    if (rep_state$running) {
      div(class = "rep-status running",
          style = "padding: 1rem; background: #FFF8E7; border-left: 4px solid #B0651F; border-radius: 6px; margin-top: 1rem;",
          tags$strong("⏳ Hesabatlar yaradılır..."),
          tags$br(),
          "Bu 30-60 saniyə çəkə bilər. Lütfən gözləyin.")
    } else if (!is.null(rep_state$last_run) && length(rep_state$last_files) > 0) {

      file_links <- lapply(rep_state$last_files[grepl("\\.html$", rep_state$last_files)], function(f) {
        pdf_f <- sub("\\.html$", ".pdf", f)
        has_pdf <- pdf_f %in% rep_state$last_files
        full_html <- file.path(rep_state$last_dir, f)
        full_pdf  <- file.path(rep_state$last_dir, pdf_f)

        div(style = "padding: 0.6rem 0.8rem; background: white; border-radius: 4px; margin-bottom: 0.4rem; display: flex; justify-content: space-between; align-items: center;",
            tags$span(tools::file_path_sans_ext(f),
                      style = "font-family: 'Fraunces', serif; font-size: 0.95rem;"),
            div(
              tags$a("HTML", href = sprintf("file://%s", full_html),
                     target = "_blank", class = "btn btn-sm btn-outline-primary",
                     style = "margin-right: 0.4rem;"),
              if (has_pdf) tags$a("PDF", href = sprintf("file://%s", full_pdf),
                                 target = "_blank", class = "btn btn-sm btn-outline-danger")
            ))
      })

      div(class = "rep-status success",
          style = "padding: 1.2rem; background: #E8F5E9; border-left: 4px solid #1F6E5A; border-radius: 6px; margin-top: 1rem;",
          tags$strong(sprintf("✅ %d sənəd hazırdır!", length(rep_state$last_files))),
          tags$small(style = "display: block; color: #666; margin-top: 0.3rem;",
                     format(rep_state$last_run, "%d.%m.%Y %H:%M:%S")),
          tags$br(),
          tags$div(style = "margin-top: 1rem;",
            actionButton("rep_open_folder", "📂 Qovluğu Finder-də aç",
                         class = "btn-sm btn-secondary",
                         style = "margin-right: 0.5rem;"),
            actionButton("rep_open_index", "🌐 Index.html aç",
                         class = "btn-sm btn-primary")
          ),
          tags$hr(style = "margin: 1rem 0;"),
          tags$div(style = "max-height: 300px; overflow-y: auto;", file_links)
      )
    } else if (!is.null(rep_state$last_log) && length(rep_state$last_files) == 0) {
      div(class = "rep-status error",
          style = "padding: 1rem; background: #FFEBEE; border-left: 4px solid #C04A22; border-radius: 6px; margin-top: 1rem;",
          tags$strong("⚠ Problem oldu"),
          tags$pre(style = "max-height: 200px; overflow-y: auto; font-size: 0.78rem; margin-top: 0.5rem;",
                   rep_state$last_log))
    } else {
      div(class = "rep-status idle",
          style = "padding: 1rem; background: #F2EBDD; border-radius: 6px; margin-top: 1rem; color: #555;",
          tags$em("Sol paneldən dövr və hesabat növlərini seçib \"Hesabatları yarat\" düyməsinə basın."))
    }
  })

  #  ── "Qovluğu aç" düyməsi ──
  observeEvent(input$rep_open_folder, {
    if (!is.null(rep_state$last_dir) && dir.exists(rep_state$last_dir)) {
      system(sprintf("open '%s'", rep_state$last_dir))
    }
  })

  #  ── "Index aç" düyməsi ──
  observeEvent(input$rep_open_index, {
    if (!is.null(rep_state$last_dir)) {
      idx <- file.path(rep_state$last_dir, "Index.html")
      if (file.exists(idx)) {
        system(sprintf("open '%s'", idx))
      }
    }
  })

  #  ── Mövcud hesabatlar siyahısı (sidebar) ──
  output$rep_existing_ui <- renderUI({
    output_root <- file.path(HESABATLAR_DIR, "output")
    if (!dir.exists(output_root)) {
      return(tags$em(style = "color: #888; font-size: 0.85rem;",
                     "Hələ hesabat yaradılmayıb"))
    }

    dirs <- list.dirs(output_root, recursive = FALSE, full.names = FALSE)
    if (length(dirs) == 0) {
      return(tags$em(style = "color: #888; font-size: 0.85rem;",
                     "Hələ hesabat yaradılmayıb"))
    }

    dirs <- sort(dirs, decreasing = TRUE)[1:min(5, length(dirs))]

    div(style = "max-height: 200px; overflow-y: auto;",
      lapply(dirs, function(d) {
        full_path <- file.path(output_root, d)
        n_files <- length(list.files(full_path, pattern = "\\.pdf$"))
        idx_path <- file.path(full_path, "Index.html")

        div(style = "padding: 0.5rem 0.7rem; background: white; border-radius: 4px; margin-bottom: 0.3rem; cursor: pointer; font-size: 0.85rem;",
            onclick = sprintf("window.open('file://%s', '_blank')", idx_path),
            tags$div(style = "font-weight: 500;", d),
            tags$small(style = "color: #888;", sprintf("%d PDF sənəd", n_files)))
      })
    )
  })
}
