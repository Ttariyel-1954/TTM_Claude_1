# ─────────────────────────────────────────────────────────────────────────────
#  TTM_Claude — Offline Analitik Agent (Windows + Mac uyğun)
#  R Shiny tətbiqi (PostgreSQL + bslib + plotly + DT)
#
#  İSTİFADƏ:
#    RStudio-da bu faylı açın → sağ yuxarıdakı ▶ Run App düyməsinə basın
#    Brauzer öz-özünə açılacaq.
# ─────────────────────────────────────────────────────────────────────────────

Sys.setenv(TZ = "Asia/Baku")
options(encoding = "UTF-8", scipen = 999)

# ═════════════════════════════════════════════════════════════════════
#  1. APP_DIR — bu faylın yerini avtomatik tap
# ═════════════════════════════════════════════════════════════════════
APP_DIR <- local({
  d <- NULL
  if (requireNamespace("rstudioapi", quietly = TRUE) &&
      rstudioapi::isAvailable()) {
    ctx <- tryCatch(rstudioapi::getSourceEditorContext(),
                    error = function(e) NULL)
    if (!is.null(ctx) && nzchar(ctx$path)) {
      d <- dirname(normalizePath(ctx$path))
    }
  }
  if (is.null(d)) {
    d <- tryCatch(
      dirname(normalizePath(sys.frame(1)$ofile, mustWork = FALSE)),
      error = function(e) NULL)
  }
  if (is.null(d) && requireNamespace("shiny", quietly = TRUE)) {
    so <- tryCatch(shiny::getShinyOption("appDir"), error = function(e) NULL)
    if (!is.null(so) && nzchar(so)) d <- so
  }
  if (is.null(d) && file.exists("app.R")) d <- normalizePath(".")
  if (is.null(d)) d <- getwd()
  d
})
setwd(APP_DIR)
cat("\n📂 Tətbiq qovluğu:", APP_DIR, "\n")

# ═════════════════════════════════════════════════════════════════════
#  2. Tələb olunan R paketlərini avtomatik yüklə
# ═════════════════════════════════════════════════════════════════════
REQUIRED_PKGS <- c(
  "shiny", "bslib", "DT", "plotly",
  "DBI", "RPostgres",
  "htmltools", "openxlsx",
  "rstudioapi"
)
.installed <- rownames(installed.packages())
.missing   <- REQUIRED_PKGS[!REQUIRED_PKGS %in% .installed]
if (length(.missing) > 0) {
  cat("📦 Çatışmayan paketlər yüklənir (~3-5 dəq, internet lazımdır):\n   ",
      paste(.missing, collapse = ", "), "\n")
  install.packages(.missing, repos = "https://cloud.r-project.org/")
}

suppressPackageStartupMessages({
  library(shiny)
  library(bslib)
  library(DT)
  library(plotly)
  library(DBI)
  library(RPostgres)
  library(htmltools)
})

# ═════════════════════════════════════════════════════════════════════
#  3. .env faylından konfiqurasiya oxu (varsa)
# ═════════════════════════════════════════════════════════════════════
.env_file <- file.path(APP_DIR, ".env")
if (file.exists(.env_file)) {
  for (.line in readLines(.env_file, warn = FALSE, encoding = "UTF-8")) {
    .line <- trimws(.line)
    if (nchar(.line) == 0 || startsWith(.line, "#")) next
    .eq <- regexpr("=", .line, fixed = TRUE)
    if (.eq < 1) next
    .k <- trimws(substr(.line, 1, .eq - 1))
    .v <- trimws(substr(.line, .eq + 1, nchar(.line)))
    .v <- gsub('^["\']|["\']$', '', .v)
    if (nzchar(.k)) do.call(Sys.setenv, setNames(list(.v), .k))
  }
  cat("✓ .env faylı oxundu\n")
}

# ═════════════════════════════════════════════════════════════════════
#  4. R/ modullarının yoxlanılması
# ═════════════════════════════════════════════════════════════════════
R_DIR <- file.path(APP_DIR, "R")
.r_files <- if (dir.exists(R_DIR))
              list.files(R_DIR, "\\.R$", full.names = TRUE) else character()

if (length(.r_files) == 0) {
  cat("⚠ R/ qovluğu boş və ya tapılmadı:", R_DIR, "\n")

  ui <- fluidPage(
    title = "TTM Offline — Qurğu lazımdır",
    tags$head(tags$style(HTML("
      body{font-family:-apple-system,'Segoe UI',sans-serif;
           padding:40px;max-width:800px;margin:0 auto;background:#fafafa;}
      h1{color:#c0392b;border-bottom:2px solid #c0392b;padding-bottom:10px;}
      .err{background:#fff5f5;border-left:4px solid #e74c3c;
           padding:15px 20px;margin:15px 0;border-radius:4px;
           font-family:'Consolas',monospace;font-size:13px;line-height:1.6;}
      .info{background:#e8f4f8;border-left:4px solid #3498db;
            padding:15px 20px;margin:20px 0;border-radius:4px;}
      code{background:#f4f4f4;padding:2px 6px;border-radius:3px;
           font-family:'Consolas',monospace;}
    "))),
    h1("⚠ R/ qovluğu çatışmır"),
    p("Offline Agent başlaya bilmir. Aşağıdakı yola baxın:"),
    div(class = "err",
        tags$strong("Gözlənilən qovluq: "), br(),
        tags$code(R_DIR), br(), br(),
        "Bu qovluqda modul .R faylları olmalıdır:", br(),
        tags$code("ttm_theme.R, ttm_connect.R, queries.R, ui_helpers.R ..."), " və s."),
    div(class = "info",
        h3("Həll yolu"),
        tags$ol(
          tags$li("Offline_Agent qovluğunda ", tags$code("R"),
                  " adlı alt-qovluq olduğunu yoxlayın"),
          tags$li("Əgər yoxdursa — sizə layihənin tam paketi lazımdır"),
          tags$li("R/ qovluğu əlavə edildikdən sonra RStudio Console-da ",
                  tags$code("⏹"), " düyməsi → yenidən ", tags$code("▶ Run App"))
        ))
  )
  server <- function(input, output, session) {}

} else {
  # ═══════════════════════════════════════════════════════════════════
  #  5. Modulları yüklə
  # ═══════════════════════════════════════════════════════════════════
  for (f in .r_files) source(f, encoding = "UTF-8")
  message(sprintf("✓ %d modul yükləndi: %s", length(.r_files), R_DIR))

  # ───────────────────────────────────────────────────────────────────
  #  UI  (orijinal kod — toxunulmayıb)
  # ───────────────────────────────────────────────────────────────────
  ui <- page_navbar(

    tags$head(
      tags$style(HTML("
        /* ⭐ Selectize dropdown — maksimum 10 element, scroll */
        div.selectize-dropdown,
        div.selectize-dropdown.form-control,
        div.selectize-dropdown.single,
        div.selectize-dropdown-content,
        .selectize-dropdown,
        .selectize-dropdown-content {
          max-height: 320px !important;
        }
        .selectize-dropdown-content {
          overflow-y: auto !important;
          max-height: 320px !important;
        }
        .selectize-dropdown-content .option {
          padding: 7px 12px !important;
          line-height: 1.35 !important;
          font-size: 0.92rem !important;
        }
        .selectize-dropdown-content::-webkit-scrollbar { width: 8px; }
        .selectize-dropdown-content::-webkit-scrollbar-track { background: #FAF6EF; }
        .selectize-dropdown-content::-webkit-scrollbar-thumb {
          background: #C04A22; border-radius: 4px;
        }
      "))
    ),
    title = "TTM_TAM",
    theme = ttm_theme(),
    navbar_options = navbar_options(bg = "#FAF7F1", underline = FALSE),
    fillable  = FALSE,
    header    = ttm_head(),

    nav_panel(
      title = "📊 Sorğular",
      layout_sidebar(
        sidebar = sidebar(
          width = 360, padding = 0, gap = 0,
          sidebar_query_picker()
        ),
        div(class = "main-content",
            uiOutput("hdr_ui"),
            uiOutput("query_header_ui"),
            conditionalPanel(
              condition = "input.query_hr == 'q40_iscci_profil'",
              uiOutput("q40_picker_ui")
            ),
            uiOutput("kpi_cards_ui"),

            navset_card_tab(
              id = "result_tabs",
              nav_panel(
                "📋 Cədvəl",
                div(style = "background: #FAF6EF; padding: 12px 16px; border-radius: 8px;
                             margin-bottom: 14px; border: 1px solid #D9CFB9;
                             display: flex; gap: 10px; flex-wrap: wrap; align-items: center;",
                  tags$span(style = "font-family: 'JetBrains Mono', monospace; font-size: 0.85rem; color: #5A6175;",
                            "💾 Bütün sətirləri yüklə:"),
                  downloadButton("dl_xlsx", "📊 Excel (.xlsx)",
                                 style = "background: #2D7A3F; color: white; border: none;"),
                  downloadButton("dl_csv", "📥 CSV",
                                 style = "background: #355789; color: white; border: none;"),
                  downloadButton("dl_tsv", "📋 TSV (Excel kopyala)",
                                 style = "background: #5A6175; color: white; border: none;"),
                  tags$span(style = "color: #5A6175; font-size: 0.78rem; margin-left: auto;",
                            uiOutput("dl_info"))
                ),
                DT::DTOutput("result_table"),
                uiOutput("profile_ui")
              ),
              nav_panel("📈 Qrafik",
                plotly::plotlyOutput("result_chart", height = "520px")
              ),
              nav_panel("💻 SQL", uiOutput("sql_ui"))
            )
        )
      )
    ),

    nav_panel(
      title = "📖 Sorğu kataloqu",
      div(class = "main-content",
          h1("Sorğu kataloqu"),
          p("Aşağıda 58 hazır sorğunun tam siyahısı və izahı verilmişdir."),
          h3(class = "catalog-section-title", "💰 Maliyyə · 20 sorğu"),
          uiOutput("catalog_finance"),
          h3(class = "catalog-section-title", "👥 HR · 10 sorğu"),
          uiOutput("catalog_hr"),
          h3(class = "catalog-section-title", "🕐 Tabel · 10 sorğu"),
          uiOutput("catalog_tabel"),
          h3(class = "catalog-section-title", "⚖ Az qanunvericilik · 8 sorğu"),
          uiOutput("catalog_qanun"),
          h3(class = "catalog-section-title", "👨‍💼 Klient sualları · 10 sorğu"),
          uiOutput("catalog_klient")
      )
    ),

    nav_panel(
      title = "ℹ️ Baza haqqında",
      div(class = "main-content",
          h1("Baza strukturu"),
          p("TTM_Claude PostgreSQL bazasının üç əsas sxeması və cədvəlləri."),
          uiOutput("about_ui")
      )
    ),

    reports_tab_ui()
  )

  # ───────────────────────────────────────────────────────────────────
  #  SERVER  (orijinal kod — toxunulmayıb)
  # ───────────────────────────────────────────────────────────────────
  server <- function(input, output, session) {

    con <- reactiveVal(NULL)
    db_stats <- reactiveVal(list(online = FALSE))

    observeEvent(TRUE, {
      showNotification("TTM_Claude bazasına qoşulur…", type = "message", duration = 2)
      cn <- tryCatch(ttm_connect(), error = function(e) {
        showNotification(paste("DB xətası:", conditionMessage(e)),
                         type = "error", duration = 8)
        NULL
      })
      con(cn)
      if (!is.null(cn)) db_stats(ttm_db_summary(cn))
    }, once = TRUE)

    onStop(function() {
      cn <- isolate(con()); if (!is.null(cn)) ttm_disconnect(cn)
    })

    observe({
      cn <- con(); req(cn)
      donemler <- ttm_donemler(cn)
      if (nrow(donemler) > 0) {
        choices <- setNames(as.character(donemler$id), donemler$gosterici)
        updateSelectInput(session, "selected_donem_id",
                          choices = choices, selected = choices[[1]])
      }
      kvartallar <- ttm_kvartallar(cn)
      if (nrow(kvartallar) > 0) {
        kchoices <- setNames(
          paste0(kvartallar$il, "_", kvartallar$kvartal),
          kvartallar$gosterici)
        updateSelectInput(session, "selected_kvartal",
                          choices = kchoices, selected = kchoices[[1]])
      }
    })

    active_qid <- reactiveVal("q01_umumi_eh_stat")
    pickers <- c("query_finance", "query_hr", "query_tabel",
                 "query_qanun", "query_klient")
    for (p in pickers) local({
      pp <- p
      observeEvent(input[[pp]], {
        v <- input[[pp]]
        if (!is.null(v) && nzchar(v)) {
          active_qid(v)
          for (other in setdiff(pickers, pp)) {
            updateRadioButtons(session, other, selected = character(0))
          }
          updateQueryString(paste0("?q=", v), mode = "replace")
        }
      }, ignoreInit = TRUE)
    })

    observeEvent(session$clientData$url_search, {
      qs <- parseQueryString(session$clientData$url_search)
      if (!is.null(qs$q) && qs$q %in% names(QUERIES)) {
        active_qid(qs$q)
        qmeta <- QUERIES[[qs$q]]
        target <- switch(qmeta$kateqoriya,
                         "Maliyyə"           = "query_finance",
                         "HR"                = "query_hr",
                         "Tabel"             = "query_tabel",
                         "Az qanunvericilik" = "query_qanun",
                         "Klient sualları"   = "query_klient",
                         "query_finance")
        for (p in pickers) {
          updateRadioButtons(session, p,
                             selected = if (p == target) qs$q else character(0))
        }
      }
    }, once = TRUE)

    active_query <- reactive({
      qid <- active_qid(); QUERIES[[qid]]
    })

    current_donem <- reactive({
      if (is.null(input$selected_donem_id) ||
          !nzchar(input$selected_donem_id)) return(NULL)
      suppressWarnings(as.integer(input$selected_donem_id))
    })
    current_kvartal <- reactive({
      if (is.null(input$selected_kvartal) ||
          !nzchar(input$selected_kvartal)) return(NULL)
      parts <- strsplit(input$selected_kvartal, "_", fixed = TRUE)[[1]]
      list(il = as.integer(parts[1]), kvartal = as.integer(parts[2]))
    })

    iscci_choices <- reactive({
      req(con()); fetch_iscci_choices(con())
    })

    output$q40_picker_ui <- renderUI({
      req(active_query())
      if (!isTRUE(active_query()$parametrli)) return(NULL)
      q40_picker_ui(iscci_choices())
    })

    refresh_trigger <- reactiveVal(0)
    observeEvent(input$refresh_btn, {
      refresh_trigger(refresh_trigger() + 1)
      showNotification("Sorğu yeniləndi", type = "message", duration = 1.5)
    })

    result_data <- reactive({
      req(active_query(), con())
      refresh_trigger()
      q <- active_query()
      params <- list()
      if (isTRUE(q$parametrli)) {
        req(input$q40_fin)
        params <- list(fin = input$q40_fin)
      }
      is_kvartal_query <- isTRUE(q$kvartal)
      donem_id <- NULL; il <- NULL; kvartal <- NULL
      if (is_kvartal_query || identical(input$dovr_rejim, "kvartal")) {
        kv <- current_kvartal()
        if (!is.null(kv)) { il <- kv$il; kvartal <- kv$kvartal }
      }
      if (!is_kvartal_query) {
        donem_id <- current_donem()
        if (is.null(donem_id) && identical(input$dovr_rejim, "kvartal")) {
          cn <- con()
          if (!is.null(cn)) {
            row <- tryCatch(DBI::dbGetQuery(cn, sprintf(
              "SELECT id FROM period.donem WHERE il=%d AND kvartal=%d ORDER BY ay LIMIT 1",
              il %||% 0, kvartal %||% 0)), error = function(e) NULL)
            if (!is.null(row) && nrow(row) > 0)
              donem_id <- as.integer(row$id[1])
          }
        }
      }
      if (is_kvartal_query || identical(input$dovr_rejim, "kvartal")) {
        req(il, kvartal)
      } else {
        req(donem_id, !is.na(donem_id))
      }
      withProgress(message = "Sorğu icra olunur...", value = 0.4, {
        tryCatch({
          df <- run_query(con(), q, params,
                          donem_id = donem_id, il = il, kvartal = kvartal)
          incProgress(0.6); df
        }, error = function(e) {
          showNotification(paste("Sorğu xətası:", conditionMessage(e)),
                           type = "error", duration = 6)
          data.frame(Xeta = conditionMessage(e), stringsAsFactors = FALSE)
        })
      })
    })

    daily_data <- reactive({
      q <- active_query()
      if (is.null(q) || !isTRUE(q$parametrli)) return(NULL)
      req(input$q40_fin, con())
      tryCatch(fetch_daily_tabel(con(), input$q40_fin),
               error = function(e) NULL)
    })

    output$hdr_ui <- renderUI({ top_header(db_stats()) })
    output$query_header_ui <- renderUI({ query_header_ui(active_query()) })

    output$kpi_cards_ui <- renderUI({
      q <- active_query(); req(q)
      df <- result_data()
      if (is.null(df) || nrow(df) == 0) return(NULL)
      if (q$id == "q01_umumi_eh_stat") return(kpi_cards_q01(df))
      if (isTRUE(q$parametrli)) return(NULL)
      kpi_cards_generic(df)
    })

    output$result_table <- DT::renderDT({
      df <- result_data(); req(df); build_dt(df)
    })

    download_filename <- function(ext) {
      q <- tryCatch(active_query(), error = function(e) NULL)
      qid <- if (!is.null(q) && !is.null(q$id)) q$id else "export"
      sprintf("ttm_%s_%s.%s", qid, format(Sys.time(), "%Y%m%d_%H%M"), ext)
    }

    output$dl_info <- renderUI({
      df <- tryCatch(result_data(), error = function(e) NULL)
      if (is.null(df)) return(tags$span("(sorğu seçilməyib)"))
      tags$span(style = "color: #2D7A3F; font-weight: 600;",
                sprintf("✓ %s sətir hazırdır", format(nrow(df), big.mark = ",")))
    })

    output$dl_xlsx <- downloadHandler(
      filename = function() download_filename("xlsx"),
      content = function(file) {
        df <- result_data()
        if (is.null(df) || nrow(df) == 0) {
          openxlsx::write.xlsx(data.frame(qeyd = "Sorğu nəticəsi boşdur"), file)
          return()
        }
        if (file.exists(file)) try(file.remove(file), silent = TRUE)
        tryCatch({
          wb <- openxlsx::createWorkbook()
          openxlsx::addWorksheet(wb, "Nəticə")
          openxlsx::writeData(wb, "Nəticə", df,
            headerStyle = openxlsx::createStyle(
              textDecoration = "bold", fgFill = "#355789",
              fontColour = "#FFFFFF"))
          openxlsx::setColWidths(wb, "Nəticə",
            cols = 1:ncol(df), widths = "auto")
          openxlsx::saveWorkbook(wb, file, overwrite = TRUE)
        }, error = function(e) {
          msg <- paste("XƏTA:", conditionMessage(e))
          message("[dl_xlsx] ", msg)
          wb <- openxlsx::createWorkbook()
          openxlsx::addWorksheet(wb, "Xeta")
          openxlsx::writeData(wb, "Xeta", data.frame(xeta = msg))
          openxlsx::saveWorkbook(wb, file, overwrite = TRUE)
        })
      }
    )

    output$dl_csv <- downloadHandler(
      filename = function() download_filename("csv"),
      content = function(file) {
        df <- result_data()
        if (is.null(df) || nrow(df) == 0) {
          writeLines("Sorğu nəticəsi boşdur", file); return()
        }
        utils::write.csv(df, file, row.names = FALSE, fileEncoding = "UTF-8")
      }
    )

    output$dl_tsv <- downloadHandler(
      filename = function() download_filename("txt"),
      content = function(file) {
        df <- result_data()
        if (is.null(df) || nrow(df) == 0) {
          writeLines("Sorğu nəticəsi boşdur", file); return()
        }
        utils::write.table(df, file, sep = "\t", row.names = FALSE,
                           fileEncoding = "UTF-8", quote = FALSE, na = "")
      }
    )

    output$profile_ui <- renderUI({
      q <- active_query()
      if (is.null(q) || !isTRUE(q$parametrli)) return(NULL)
      df <- result_data()
      div(style = "margin-top: 22px;",
          h3(style = "font-style: italic; font-weight: 500;",
             "İşçi profili — strukturlu görünüş"),
          profile_layout(df))
    })

    output$result_chart <- plotly::renderPlotly({
      q <- active_query(); req(q)
      df <- result_data()
      if (isTRUE(q$parametrli)) {
        make_chart(df, q, daily = daily_data())
      } else {
        make_chart(df, q)
      }
    })

    output$sql_ui <- renderUI({
      q <- active_query()
      sql_block_ui(if (is.null(q)) "" else q$sql)
    })

    catalog_render <- function(cat) {
      qs <- queries_by_category(cat)
      cards <- lapply(qs, function(q) {
        div(class = "catalog-card",
            div(class = "cc-id", toupper(q$id)),
            h4(paste(q$icon, q$baslıq)),
            p(q$tesvir))
      })
      do.call(div, c(list(class = "catalog-grid"), cards))
    }
    output$catalog_finance <- renderUI({ catalog_render("Maliyyə") })
    output$catalog_hr      <- renderUI({ catalog_render("HR") })
    output$catalog_tabel   <- renderUI({ catalog_render("Tabel") })
    output$catalog_qanun   <- renderUI({ catalog_render("Az qanunvericilik") })
    output$catalog_klient  <- renderUI({ catalog_render("Klient sualları") })

    output$about_ui <- renderUI({
      s <- db_stats()
      conn_text <- sprintf(
        "dbname  = %s\nhost    = %s\nport    = %s\nuser    = %s\nschemas = period, ref, hr, payroll",
        Sys.getenv("DB_NAME", "TTM_TAM_Claude"),
        Sys.getenv("DB_HOST", "localhost"),
        Sys.getenv("DB_PORT", "5432"),
        Sys.getenv("DB_USER",
          if (.Platform$OS.type == "windows") "postgres" else Sys.info()[["user"]]))

      tagList(
        div(class = "schema-block",
            h3("Cəmi göstəricilər"),
            tags$table(
              tags$thead(tags$tr(tags$th("Cədvəl"), tags$th("Sətir sayı"))),
              tags$tbody(
                tags$tr(tags$td("period.donem"),       tags$td(fmt_int(s$donem))),
                tags$tr(tags$td("hr.iscci"),           tags$td(fmt_int(s$iscci))),
                tags$tr(tags$td("hr.reyestr"),         tags$td(fmt_int(s$reyestr))),
                tags$tr(tags$td("payroll.emek_haqqi"), tags$td(fmt_int(s$eh))),
                tags$tr(tags$td("hr.tabel_aylik"),     tags$td(fmt_int(s$tabel)))
              )
            )),
        div(class = "schema-block",
            h3("Sxema strukturu"),
            tags$table(
              tags$thead(tags$tr(tags$th("Sxema"), tags$th("Cədvəl"), tags$th("Təyinat"))),
              tags$tbody(
                tags$tr(tags$td("period"), tags$td("donem"),     tags$td("Aylıq dövr (çoxaylı dəstək)")),
                tags$tr(tags$td("ref"),    tags$td("vezife"),    tags$td("Vəzifə lüğəti")),
                tags$tr(tags$td("ref"),    tags$td("is_mekani"), tags$td("Məktəb / iş yeri lüğəti")),
                tags$tr(tags$td("hr"),     tags$td("iscci"),     tags$td("İşçi master cədvəli (FİN)")),
                tags$tr(tags$td("hr"),     tags$td("reyestr"),   tags$td("Müqavilə reyestri")),
                tags$tr(tags$td("hr"),     tags$td("tabel_aylik"), tags$td("Aylıq tabel (faktiki/normativ)")),
                tags$tr(tags$td("payroll"), tags$td("emek_haqqi"), tags$td("Aylıq əmək haqqı (38 sütun)"))
              )
            )),
        div(class = "schema-block",
            h3("Qoşulma parametrləri"),
            tags$pre(class = "language-sql", tags$code(conn_text))
        )
      )
    })

    observeEvent(input$about_btn, {
      showNotification("Yuxarıdakı 'ℹ️ Baza haqqında' tabına baxın", duration = 3)
    })

    reports_tab_server(input, output, session, con_reactive = con)
  }
}

# ─────────────────────────────────────────────────────────────────────
shinyApp(ui, server)
