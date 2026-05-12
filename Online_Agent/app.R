# ═══════════════════════════════════════════════════════════════════
#  TTM_TAM Online — Süni intellektli analitik agent
# ═══════════════════════════════════════════════════════════════════

Sys.setenv(TZ = "Asia/Baku")
options(encoding = "UTF-8", scipen = 999)

# ─── 1. APP_DIR ────────────────────────────────────────────────────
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

# ─── 2. Paketlər ──────────────────────────────────────────────────
REQUIRED_PKGS <- c(
  "shiny", "bslib", "DT", "plotly",
  "DBI", "RPostgres",
  "htmltools", "openxlsx", "commonmark",
  "httr2", "jsonlite",
  "future", "promises", "ipc",
  "rstudioapi"
)
.installed <- rownames(installed.packages())
.missing   <- REQUIRED_PKGS[!REQUIRED_PKGS %in% .installed]
if (length(.missing) > 0) {
  cat("📦 Çatışmayan paketlər yüklənir:\n   ",
      paste(.missing, collapse = ", "), "\n")
  install.packages(.missing, repos = "https://cloud.r-project.org/")
}

suppressPackageStartupMessages({
  library(shiny); library(bslib); library(DT); library(plotly)
  library(DBI); library(RPostgres); library(htmltools)
  library(httr2); library(jsonlite); library(commonmark)
  library(future); library(promises); library(ipc)
})

# ─── 3. .env oxu ──────────────────────────────────────────────────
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

# ─── 4. R/ modulları ──────────────────────────────────────────────
R_DIR <- file.path(APP_DIR, "R")
.r_files <- if (dir.exists(R_DIR))
  list.files(R_DIR, "\\.R$", full.names = TRUE) else character()

if (length(.r_files) == 0) {
  ui <- fluidPage(
    title = "TTM Online — Qurğu lazımdır",
    h1(style="color:#c0392b", "⚠ R/ qovluğu çatışmır")
  )
  server <- function(input, output, session) {}
  
} else {
  for (f in .r_files) source(f, encoding = "UTF-8")
  message(sprintf("✓ %d modul yükləndi", length(.r_files)))
  
  plan(multisession, workers = 4)
  
  SCHEMA_PROMPT    <- build_schema_prompt()
  NARRATIVE_PROMPT <- build_narrative_prompt()
  
  `%||%` <- function(a, b) {
    if (is.null(a) || length(a) == 0 ||
        (length(a) == 1 && is.na(a))) b else a
  }
  
  as_safe_num <- function(x, default = 0) {
    if (is.null(x) || length(x) == 0) return(default)
    v <- suppressWarnings(as.numeric(x[1]))
    if (is.na(v)) default else v
  }
  
  # ═══════════════════════════════════════════════════════════════
  #  ★ ÖZ QRAFIK FUNKSIYAMIZ — charts.R-dan asılı deyil
  # ═══════════════════════════════════════════════════════════════
  
  PALETTE_ONLINE <- c("#C04A22", "#355789", "#2D7A3F", "#B0651F",
                      "#9B2C3D", "#1A2238", "#8A2E0F", "#F4C9B5")
  
  empty_chart_online <- function(msg = "Bu sorğu üçün qrafik yoxdur") {
    plotly::plot_ly(type = "scatter", mode = "text",
                    x = 0, y = 0, text = msg,
                    textfont = list(family = "Newsreader, serif",
                                    size = 16, color = "#5A6175")) |>
      plotly::layout(
        xaxis = list(visible = FALSE),
        yaxis = list(visible = FALSE),
        paper_bgcolor = "#FFFFFF", plot_bgcolor = "#FFFFFF",
        showlegend = FALSE,
        margin = list(l = 40, r = 30, t = 30, b = 30))
  }
  
  # Əsas qrafik funksiyası: cədvələ baxır, ən uyğun bar chart yaradır
  make_online_chart <- function(df, q = NULL) {
    
    if (is.null(df) || nrow(df) == 0)
      return(empty_chart_online("Nəticə boşdur"))
    
    is_num <- sapply(df, is.numeric)
    num_cols <- names(df)[is_num]
    cat_cols <- names(df)[!is_num]
    
    # Çox sətr varsa, qrafik mənalı olmur
    if (nrow(df) > 60)
      return(empty_chart_online(sprintf("Çox sətr (%d) — qrafik yararsızdır", nrow(df))))
    
    # 1 sətr varsa, qrafiq lazım deyil
    if (nrow(df) < 2)
      return(empty_chart_online("Tək sətirli nəticə üçün qrafik lazım deyil"))
    
    if (length(cat_cols) == 0 || length(num_cols) == 0)
      return(empty_chart_online("Qrafik üçün kateqoriya + ədəd sütunu lazımdır"))
    
    # X = AI-nin verdiyi sütun (əgər mövcuddursa), yoxsa ilk kateqoriya
    x_col <- if (!is.null(q$chart_x) && q$chart_x %in% cat_cols) q$chart_x
    else cat_cols[1]
    
    # Y = AI-nin verdiyi sütun (əgər mövcud və ədəddirsə), yoxsa
    # "orta/avg/mean/net/maas/haqq" patterning uyğun gələn,
    # yoxsa 2-ci ədəd (1-ci adətən count olur), yoxsa 1-ci
    y_col <- if (!is.null(q$chart_y) && q$chart_y %in% num_cols) {
      q$chart_y
    } else {
      pref <- num_cols[grepl(
        "orta|avg|mean|average|net|gross|maas|haqq|cem|sum|total",
        num_cols, ignore.case = TRUE)]
      if (length(pref) > 0) pref[1]
      else if (length(num_cols) >= 2) num_cols[2]
      else num_cols[1]
    }
    
    title_txt <- if (!is.null(q$chart_title) && nzchar(q$chart_title)) {
      q$chart_title
    } else {
      sprintf("%s · %s üzrə", y_col, x_col)
    }
    
    # Bar chart yarat
    x_vals <- df[[x_col]]
    y_vals <- df[[y_col]]
    
    # Rəng — hər kateqoriyaya bir rəng
    n <- length(x_vals)
    colors <- rep(PALETTE_ONLINE, length.out = n)
    
    plotly::plot_ly(
      x = x_vals,
      y = y_vals,
      type = "bar",
      marker = list(
        color = colors,
        line = list(color = "#1A2238", width = 1)
      ),
      text = sapply(y_vals, function(v) {
        if (is.numeric(v)) format(round(v, 2), big.mark = ",", scientific = FALSE)
        else as.character(v)
      }),
      textposition = "outside",
      hoverinfo = "x+y"
    ) |>
      plotly::layout(
        title = list(
          text = title_txt,
          font = list(family = "Newsreader, Georgia, serif",
                      size = 18, color = "#1F2330"),
          x = 0.02
        ),
        xaxis = list(
          title = list(text = x_col,
                       font = list(family = "Newsreader, serif",
                                   size = 14, color = "#1F2330")),
          gridcolor = "#E5DCC8", zerolinecolor = "#E5DCC8",
          tickfont = list(family = "Newsreader, serif",
                          size = 12, color = "#1F2330")
        ),
        yaxis = list(
          title = list(text = y_col,
                       font = list(family = "Newsreader, serif",
                                   size = 14, color = "#1F2330")),
          gridcolor = "#E5DCC8", zerolinecolor = "#E5DCC8",
          tickfont = list(family = "Newsreader, serif",
                          size = 12, color = "#1F2330"),
          automargin = TRUE
        ),
        paper_bgcolor = "#FFFFFF",
        plot_bgcolor = "#FFFFFF",
        margin = list(l = 80, r = 30, t = 70, b = 80),
        showlegend = FALSE,
        hoverlabel = list(
          font = list(family = "Newsreader", size = 13, color = "#FFFFFF"),
          bgcolor = "#1A2238",
          bordercolor = "#1A2238"
        )
      ) |>
      plotly::config(displayModeBar = TRUE,
                     modeBarButtonsToRemove = c("lasso2d", "select2d"))
  }
  
  # ───────────────────────────────────────────────────────────────
  #  UI
  # ───────────────────────────────────────────────────────────────
  ui <- page_navbar(
    
    tags$head(
      tags$style(HTML("
        div.selectize-dropdown,
        div.selectize-dropdown-content,
        .selectize-dropdown { max-height: 320px !important; }
        .selectize-dropdown-content {
          overflow-y: auto !important; max-height: 320px !important;
        }
        .selectize-dropdown-content::-webkit-scrollbar { width: 8px; }
        .selectize-dropdown-content::-webkit-scrollbar-thumb {
          background: #C04A22; border-radius: 4px;
        }

        .online-hero {
          background: linear-gradient(135deg, #F4EEE2 0%, #FFFCF6 100%);
          border-bottom: 2px solid #C04A22;
          padding: 26px 32px;
          margin-bottom: 20px;
          border-radius: 0 0 12px 12px;
        }
        .online-hero h1 {
          font-family: 'Newsreader', Georgia, serif;
          font-size: 1.85rem;
          font-weight: 500;
          color: #1F2433;
          margin: 0 0 4px 0;
          letter-spacing: -0.01em;
        }
        .online-hero h1 .accent { color: #C04A22; }
        .online-hero .subtitle {
          font-family: 'Newsreader', Georgia, serif;
          font-style: italic;
          font-size: 1.08rem;
          color: #5A6175;
          margin-bottom: 16px;
        }
        .online-hero .meta {
          display: flex;
          gap: 24px;
          flex-wrap: wrap;
          font-family: 'JetBrains Mono', monospace;
          font-size: 0.8rem;
          color: #5A6175;
        }
        .online-hero .meta span strong {
          color: #C04A22;
          font-weight: 600;
        }

        .ai-sidebar-section {
          padding: 14px 16px; border-bottom: 1px solid #E9DFCB;
        }
        .ai-sidebar-title {
          font-family: 'JetBrains Mono', monospace;
          font-size: 0.72rem; letter-spacing: 0.12em;
          text-transform: uppercase; color: #5A6175;
          margin-bottom: 10px; font-weight: 600;
        }
        .current-question-box {
          background: #F4EEE2; border-left: 4px solid #C04A22;
          padding: 14px 18px; margin: 14px 0; border-radius: 0 6px 6px 0;
        }
        .cq-label {
          font-family: 'JetBrains Mono', monospace;
          font-size: 0.7rem; letter-spacing: 0.12em;
          color: #C04A22; font-weight: 600; margin-bottom: 4px;
        }
        .cq-text {
          font-family: 'Newsreader', Georgia, serif;
          font-style: italic; font-size: 1.05rem; color: #1F2433;
        }
        .phase-progress-card {
          background: #FFFCF6; border: 1px solid #E9DFCB;
          border-radius: 8px; padding: 14px 18px; margin: 12px 0;
        }
        .phase-list { display: flex; flex-direction: column; gap: 6px; }
        .phase-item {
          display: flex; align-items: center; gap: 10px;
          font-size: 0.9rem; padding: 4px 0;
        }
        .phase-icon {
          width: 22px; height: 22px;
          display: inline-flex; align-items: center; justify-content: center;
          border-radius: 50%; font-weight: 700; font-size: 0.85rem;
        }
        .phase-item.pending .phase-icon { background: #E9DFCB; color: #8B92A7; }
        .phase-item.pending .phase-text { color: #8B92A7; }
        .phase-item.running .phase-icon {
          background: #355789; color: white;
          animation: pulse 1.2s ease-in-out infinite;
        }
        .phase-item.running .phase-text { color: #355789; font-weight: 600; }
        .phase-item.done .phase-icon { background: #2D7A3F; color: white; }
        .phase-item.done .phase-text { color: #2D7A3F; }
        .phase-item.error .phase-icon { background: #B23226; color: white; }
        .phase-item.error .phase-text { color: #B23226; }
        @keyframes pulse {
          0%, 100% { transform: scale(1); }
          50% { transform: scale(1.15); }
        }
        .metrics-panel {
          display: grid; grid-template-columns: repeat(4, 1fr);
          gap: 10px; margin: 12px 0;
        }
        .metric-item {
          background: #FFFCF6; border: 1px solid #E9DFCB;
          border-radius: 6px; padding: 10px 12px; text-align: center;
        }
        .metric-label {
          font-family: 'JetBrains Mono', monospace;
          font-size: 0.65rem; letter-spacing: 0.1em;
          color: #5A6175; margin-bottom: 4px;
        }
        .metric-value {
          font-family: 'Newsreader', Georgia, serif;
          font-size: 1.3rem; font-weight: 600; color: #C04A22;
        }
        .metric-sub { font-size: 0.7rem; color: #8B92A7; margin-top: 2px; }
        .ai-response {
          background: linear-gradient(135deg, #F4EEE2 0%, #FFFCF6 100%);
          border: 1px solid #D9CFB9; border-radius: 8px;
          padding: 22px 26px; margin: 16px 0;
        }
        .ai-response-title {
          font-family: 'Newsreader', Georgia, serif;
          font-style: italic; color: #C04A22; margin-bottom: 12px;
        }
        .narrative-md {
          font-family: 'Newsreader', Georgia, serif;
          font-size: 1.02rem; line-height: 1.65; color: #1F2433;
        }
        .narrative-md h2, .narrative-md h3 {
          font-family: 'Newsreader', Georgia, serif;
          color: #8C2F12; margin-top: 18px; margin-bottom: 8px;
        }
        .narrative-md table {
          border-collapse: collapse; margin: 12px 0; font-size: 0.92rem;
        }
        .narrative-md th, .narrative-md td {
          border: 1px solid #D9CFB9; padding: 6px 12px;
        }
        .narrative-md th { background: #F4EEE2; font-weight: 600; }
        .ready-q-link {
          display: block; padding: 8px 12px; margin: 4px 0;
          background: #FFFCF6; border: 1px solid #E9DFCB;
          border-radius: 4px; font-size: 0.85rem;
          color: #355789 !important; cursor: pointer; text-decoration: none !important;
        }
        .ready-q-link:hover {
          background: #F4EEE2; border-color: #C04A22; color: #C04A22 !important;
        }

        .session-card {
          background: #FFFFFF;
          border: 1px solid #C04A22;
          border-radius: 8px;
          padding: 14px 18px;
          margin-top: 4px;
          box-shadow: 0 2px 8px rgba(192, 74, 34, 0.08);
        }
        .session-stat-row {
          display: flex;
          justify-content: space-between;
          align-items: center;
          padding: 6px 0;
          font-size: 0.9rem;
          border-bottom: 1px dashed #E9DFCB;
        }
        .session-stat-row:last-child { border-bottom: none; }
        .session-stat-row .stat-label {
          color: #1F2433 !important;
          font-weight: 500;
        }
        .session-stat-row .stat-value {
          font-family: 'JetBrains Mono', monospace;
          font-weight: 700;
          color: #C04A22 !important;
          font-size: 0.95rem;
        }
      "))
    ),
    title = "TTM_TAM",
    theme = ttm_theme(),
    navbar_options = navbar_options(bg = "#FAF7F1", underline = FALSE),
    fillable  = FALSE,
    
    nav_panel(
      title = "🤖 AI Sorğu",
      layout_sidebar(
        sidebar = sidebar(
          width = 380, padding = 0, gap = 0,
          
          div(class = "ai-sidebar-section",
              div(class = "ai-sidebar-title", "📝 Sualınızı yazın"),
              textAreaInput("user_question", NULL, "",
                            placeholder = "Məsələn: Aprel ayında neçə qadın işçi var və orta əmək haqqı nə qədərdir?",
                            rows = 4, width = "100%"),
              actionButton("send_question", "🚀 Soruş",
                           class = "btn btn-primary",
                           style = "width: 100%; background: #C04A22; border-color: #C04A22; font-weight: 600;")
          ),
          
          div(class = "ai-sidebar-section",
              div(class = "ai-sidebar-title", "📅 Cari dövr"),
              selectInput("selected_donem_id", NULL,
                          choices = c("Yüklənir..." = ""), width = "100%")
          ),
          
          div(class = "ai-sidebar-section",
              div(class = "ai-sidebar-title", "💡 Hazır suallar"),
              uiOutput("ready_questions_ui")
          ),
          
          div(class = "ai-sidebar-section",
              div(class = "ai-sidebar-title", "📊 Sessiya statistikası"),
              uiOutput("session_stats_ui")
          )
        ),
        
        div(class = "main-content",
            uiOutput("hdr_ui"),
            uiOutput("current_question_ui"),
            uiOutput("phase_progress_ui"),
            uiOutput("metrics_panel_ui"),
            uiOutput("ai_response_ui"),
            uiOutput("kpi_cards_ui"),
            uiOutput("result_section_ui")
        )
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
  
  # ───────────────────────────────────────────────────────────────
  #  SERVER
  # ───────────────────────────────────────────────────────────────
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
                          choices = choices,
                          selected = choices[[length(choices)]])
      }
    })
    
    state <- reactiveValues(
      current_question = NULL,
      df = NULL, nl = NULL, ai_text = "",
      is_running = FALSE,
      
      phase_1 = "pending", phase_2 = "pending",
      phase_3 = "pending", phase_4 = "pending",
      
      phase_1_msg = "📝 Sual SQL-ə çevrilir",
      phase_2_msg = "🔒 SQL təhlükəsizlik yoxlanışı",
      phase_3_msg = "⚡ Bazada axtarış",
      phase_4_msg = "🤖 AI cavab analizi",
      
      metrics_input_tokens = 0,
      metrics_output_tokens = 0,
      metrics_elapsed = 0,
      metrics_cost_usd = 0,
      metrics_cost_azn = 0,
      metrics_model = "claude-sonnet-4-5",
      metrics_query_rows = 0,
      metrics_query_secs = 0,
      
      session_questions = 0,
      session_input_tokens = 0,
      session_output_tokens = 0,
      session_elapsed = 0,
      session_cost_usd = 0,
      
      overall_start = NULL
    )
    
    reset_state <- function(question) {
      state$current_question <- question
      state$df <- NULL; state$nl <- NULL; state$ai_text <- ""
      state$is_running <- TRUE
      state$phase_1 <- "running"; state$phase_2 <- "pending"
      state$phase_3 <- "pending"; state$phase_4 <- "pending"
      state$metrics_input_tokens <- 0; state$metrics_output_tokens <- 0
      state$metrics_elapsed <- 0
      state$metrics_cost_usd <- 0; state$metrics_cost_azn <- 0
      state$overall_start <- Sys.time()
    }
    
    output$ready_questions_ui <- renderUI({
      lapply(READY_QUESTIONS, function(q) {
        actionLink(
          inputId = paste0("ready_", q$id),
          label = q$sual,
          class = "ready-q-link"
        )
      })
    })
    
    for (q in READY_QUESTIONS) {
      local({
        qq <- q
        observeEvent(input[[paste0("ready_", qq$id)]], {
          updateTextAreaInput(session, "user_question", value = qq$sual)
        }, ignoreInit = TRUE)
      })
    }
    
    observeEvent(input$send_question, {
      q_text <- trimws(input$user_question %||% "")
      if (!nzchar(q_text)) {
        showNotification("⚠ Sual yazın", type = "warning"); return()
      }
      cn <- con()
      if (is.null(cn)) {
        showNotification("⚠ Bazaya qoşulmuyub", type = "error"); return()
      }
      if (isolate(state$is_running)) {
        showNotification("⏳ Əvvəlki sorğu hələ icra olunur", type = "warning")
        return()
      }
      
      reset_state(q_text)
      
      donem_id_raw <- input$selected_donem_id
      donem_id <- suppressWarnings(as.integer(donem_id_raw))
      donem_context <- if (!is.na(donem_id)) {
        sprintf("\n\nCari seçilmiş dövr: donem_id = %d. Əgər istifadəçi konkret ay göstərməyibsə, bu dövrü istifadə et.",
                donem_id)
      } else ""
      
      schema_p <- paste0(SCHEMA_PROMPT, donem_context)
      api_key <- Sys.getenv("ANTHROPIC_API_KEY")
      api_model <- Sys.getenv("ANTHROPIC_MODEL", "claude-sonnet-4-5")
      
      future_promise({
        `%||%` <- function(a, b) {
          if (is.null(a) || length(a) == 0 ||
              (length(a) == 1 && is.na(a))) b else a
        }
        
        body <- list(
          model = api_model, max_tokens = 2048, temperature = 0,
          system = schema_p,
          messages = list(list(role = "user", content = q_text))
        )
        
        start <- Sys.time()
        resp <- httr2::request("https://api.anthropic.com/v1/messages") |>
          httr2::req_headers(
            "x-api-key" = api_key,
            "anthropic-version" = "2023-06-01",
            "content-type" = "application/json"
          ) |>
          httr2::req_body_json(body) |>
          httr2::req_timeout(120) |>
          httr2::req_perform()
        
        elapsed <- as.numeric(difftime(Sys.time(), start, units = "secs"))
        json <- httr2::resp_body_json(resp)
        text <- if (length(json$content) > 0) {
          paste(sapply(json$content, function(x) x$text %||% ""), collapse = "")
        } else ""
        
        s <- text
        s <- gsub("^```(?:json)?\\s*", "", s, perl = TRUE)
        s <- gsub("\\s*```\\s*$", "", s, perl = TRUE)
        s <- trimws(s)
        open_b <- regexpr("\\{", s)
        close_b <- max(gregexpr("\\}", s)[[1]])
        json_str <- substr(s, open_b, close_b)
        parsed <- jsonlite::fromJSON(json_str, simplifyVector = TRUE)
        
        list(
          sql = trimws(parsed$sql %||% ""),
          izah = parsed$izah %||% "",
          chart_type = parsed$chart_type %||% "table_only",
          chart_x = parsed$chart_x %||% NULL,
          chart_y = parsed$chart_y %||% NULL,
          chart_title = parsed$chart_title %||% "Nəticə",
          input_tokens = as.integer(json$usage$input_tokens %||% 0),
          output_tokens = as.integer(json$usage$output_tokens %||% 0),
          elapsed = elapsed,
          model = json$model %||% api_model
        )
      }, seed = TRUE) %...>% (function(nl) {
        
        synthetic_q <- list(
          id = paste0("ai_", as.integer(Sys.time())),
          icon = "🤖", baslıq = "AI Sorğusu",
          tesvir = nl$izah, kateqoriya = "AI",
          sql = nl$sql, izah = nl$izah,
          chart_type = nl$chart_type,
          chart_x = nl$chart_x, chart_y = nl$chart_y,
          chart_title = nl$chart_title,
          parametrli = FALSE, kvartal = FALSE
        )
        
        state$nl <- synthetic_q
        state$metrics_input_tokens  <- as_safe_num(nl$input_tokens)
        state$metrics_output_tokens <- as_safe_num(nl$output_tokens)
        state$metrics_model <- nl$model %||% "claude-sonnet-4-5"
        state$phase_1 <- "done"; state$phase_2 <- "running"
        
        safety <- is_safe_sql(nl$sql)
        if (!safety$ok) {
          state$phase_2 <- "error"; state$is_running <- FALSE
          showNotification(paste("⚠", safety$reason), type = "error", duration = 8)
          return(NULL)
        }
        state$phase_2 <- "done"; state$phase_3 <- "running"
        
        sql <- nl$sql
        env_db <- list(
          dbname   = Sys.getenv("DB_NAME", "TTM_TAM_Claude"),
          host     = Sys.getenv("DB_HOST", "localhost"),
          port     = as.integer(Sys.getenv("DB_PORT", "5432")),
          user     = Sys.getenv("DB_USER",
                                if (.Platform$OS.type == "windows") "postgres" else Sys.info()[["user"]]),
          password = Sys.getenv("DB_PASSWORD", "")
        )
        
        future_promise({
          cn <- DBI::dbConnect(RPostgres::Postgres(),
                               dbname = env_db$dbname, host = env_db$host,
                               port = env_db$port, user = env_db$user,
                               password = env_db$password, bigint = "numeric")
          on.exit(try(DBI::dbDisconnect(cn), silent = TRUE))
          start <- Sys.time()
          df <- DBI::dbGetQuery(cn, sql)
          list(df = df, rows = nrow(df),
               elapsed = as.numeric(difftime(Sys.time(), start, units = "secs")))
        }, seed = TRUE)
        
      }) %...>% (function(query_result) {
        if (is.null(query_result)) return(NULL)
        
        state$df <- query_result$df
        state$metrics_query_rows <- as_safe_num(query_result$rows)
        state$metrics_query_secs <- as_safe_num(query_result$elapsed)
        state$phase_3 <- "done"; state$phase_4 <- "running"
        
        df_local <- query_result$df
        narrative_p <- NARRATIVE_PROMPT
        api_key2 <- Sys.getenv("ANTHROPIC_API_KEY")
        api_model2 <- isolate(state$metrics_model)
        q_text2 <- isolate(state$current_question)
        
        future_promise({
          `%||%` <- function(a, b) {
            if (is.null(a) || length(a) == 0 ||
                (length(a) == 1 && is.na(a))) b else a
          }
          preview_df <- head(df_local, 25)
          preview_str <- paste(capture.output(print(preview_df, row.names = FALSE)),
                               collapse = "\n")
          num_cols <- names(df_local)[sapply(df_local, is.numeric)]
          stats_str <- ""
          if (length(num_cols) > 0 && nrow(df_local) > 1) {
            stats <- lapply(num_cols, function(c) {
              v <- df_local[[c]]
              sprintf("%s: cəmi=%.2f, orta=%.2f, min=%.2f, max=%.2f",
                      c, sum(v, na.rm = TRUE), mean(v, na.rm = TRUE),
                      min(v, na.rm = TRUE), max(v, na.rm = TRUE))
            })
            stats_str <- paste0("\n\n## Statistik xülasə\n",
                                paste(stats, collapse = "\n"))
          }
          user_msg <- paste0(
            "## İstifadəçi sualı\n", q_text2,
            "\n\n## SQL nəticəsi (ilk 25 sətir, cəmi ", nrow(df_local), ")\n```\n",
            preview_str, "\n```", stats_str)
          
          body <- list(
            model = api_model2, max_tokens = 3000, temperature = 0.4,
            system = narrative_p,
            messages = list(list(role = "user", content = user_msg))
          )
          start <- Sys.time()
          resp <- httr2::request("https://api.anthropic.com/v1/messages") |>
            httr2::req_headers(
              "x-api-key" = api_key2,
              "anthropic-version" = "2023-06-01",
              "content-type" = "application/json"
            ) |>
            httr2::req_body_json(body) |>
            httr2::req_timeout(180) |>
            httr2::req_perform()
          
          elapsed <- as.numeric(difftime(Sys.time(), start, units = "secs"))
          json <- httr2::resp_body_json(resp)
          text <- if (length(json$content) > 0) {
            paste(sapply(json$content, function(x) x$text %||% ""), collapse = "")
          } else ""
          
          list(text = text,
               input_tokens = as.integer(json$usage$input_tokens %||% 0),
               output_tokens = as.integer(json$usage$output_tokens %||% 0),
               elapsed = elapsed)
        }, seed = TRUE)
        
      }) %...>% (function(analysis) {
        if (is.null(analysis)) return(NULL)
        
        state$ai_text <- analysis$text %||% ""
        state$metrics_input_tokens  <- as_safe_num(state$metrics_input_tokens)  + as_safe_num(analysis$input_tokens)
        state$metrics_output_tokens <- as_safe_num(state$metrics_output_tokens) + as_safe_num(analysis$output_tokens)
        state$phase_4 <- "done"
        
        state$metrics_elapsed <- as_safe_num(
          as.numeric(difftime(Sys.time(), state$overall_start, units = "secs")))
        
        cost <- tryCatch(
          calculate_cost(state$metrics_model,
                         state$metrics_input_tokens,
                         state$metrics_output_tokens),
          error = function(e) list(usd = 0, azn = 0)
        )
        state$metrics_cost_usd <- as_safe_num(cost$usd, 0)
        state$metrics_cost_azn <- as_safe_num(cost$azn, 0)
        
        state$session_questions     <- as_safe_num(state$session_questions)     + 1
        state$session_input_tokens  <- as_safe_num(state$session_input_tokens)  + as_safe_num(state$metrics_input_tokens)
        state$session_output_tokens <- as_safe_num(state$session_output_tokens) + as_safe_num(state$metrics_output_tokens)
        state$session_elapsed       <- as_safe_num(state$session_elapsed)       + as_safe_num(state$metrics_elapsed)
        state$session_cost_usd      <- as_safe_num(state$session_cost_usd)      + as_safe_num(state$metrics_cost_usd)
        
        state$is_running <- FALSE
        
      }) %...!% (function(err) {
        state$is_running <- FALSE
        showNotification(paste("Xəta:", conditionMessage(err)),
                         type = "error", duration = 10)
        message("[ERROR] ", conditionMessage(err))
      })
      
      NULL
    })
    
    # ═══════════════════════════════════════════════════════════════
    #  RENDER OUTPUTS
    # ═══════════════════════════════════════════════════════════════
    
    output$hdr_ui <- renderUI({
      s <- db_stats()
      fmt_int <- function(n) {
        if (is.null(n) || is.na(n)) return("—")
        format(n, big.mark = ",", scientific = FALSE)
      }
      
      div(class = "online-hero",
          h1(span(class = "accent", "TTM"), " Təmir-Tikinti İdarəsi"),
          div(class = "subtitle", "Onlayn Süni İntellekt Agentı"),
          div(class = "meta",
              span("📅 ", tags$strong(fmt_int(s$donem)), " dövr"),
              span("👥 ", tags$strong(fmt_int(s$iscci)), " işçi"),
              span("💰 ", tags$strong(fmt_int(s$eh)), " əmək haqqı qeydi"),
              span("🤖 ", tags$strong("Claude AI"), " · SQL yaradıcı")
          )
      )
    })
    
    output$current_question_ui <- renderUI({
      if (is.null(state$current_question)) return(NULL)
      div(class = "current-question-box",
          div(class = "cq-label", "📝 SUALINIZ"),
          div(class = "cq-text", state$current_question)
      )
    })
    
    output$phase_progress_ui <- renderUI({
      p1 <- state$phase_1; p2 <- state$phase_2
      p3 <- state$phase_3; p4 <- state$phase_4
      if (p1 == "pending" && p2 == "pending" &&
          p3 == "pending" && p4 == "pending") return(NULL)
      phase_item <- function(status, msg) {
        icon_html <- switch(status, "done" = "✓", "running" = "◌",
                            "error" = "✗", "○")
        div(class = paste0("phase-item ", status),
            span(class = "phase-icon", icon_html),
            span(class = "phase-text", msg))
      }
      div(class = "phase-progress-card",
          div(class = "phase-list",
              phase_item(p1, state$phase_1_msg),
              phase_item(p2, state$phase_2_msg),
              phase_item(p3, state$phase_3_msg),
              phase_item(p4, state$phase_4_msg)))
    })
    
    output$metrics_panel_ui <- renderUI({
      el <- as_safe_num(state$metrics_elapsed)
      it <- as_safe_num(state$metrics_input_tokens)
      ot <- as_safe_num(state$metrics_output_tokens)
      if (el == 0 && it == 0) return(NULL)
      
      cost <- tryCatch(
        calculate_cost(state$metrics_model, it, ot),
        error = function(e) list(usd = 0, azn = 0)
      )
      cu <- as_safe_num(cost$usd, 0)
      ca <- as_safe_num(cost$azn, 0)
      
      fmt_int <- function(n) format(as.integer(n), big.mark = ",", scientific = FALSE)
      fmt_secs <- function(s) {
        if (s < 60) sprintf("%.1fs", s)
        else sprintf("%d:%02d", as.integer(s/60), as.integer(s %% 60))
      }
      
      div(class = "metrics-panel",
          div(class = "metric-item",
              div(class = "metric-label", "⏱ VAXT"),
              div(class = "metric-value", fmt_secs(el))),
          div(class = "metric-item",
              div(class = "metric-label", "📥 INPUT"),
              div(class = "metric-value", fmt_int(it)),
              div(class = "metric-sub", "token")),
          div(class = "metric-item",
              div(class = "metric-label", "📤 OUTPUT"),
              div(class = "metric-value", fmt_int(ot)),
              div(class = "metric-sub", "token")),
          div(class = "metric-item",
              div(class = "metric-label", "💰 QİYMƏT"),
              div(class = "metric-value", sprintf("$%.4f", cu)),
              div(class = "metric-sub", sprintf("%.4f AZN", ca))))
    })
    
    output$ai_response_ui <- renderUI({
      if (!nzchar(state$ai_text)) return(NULL)
      div(class = "ai-response",
          h3(class = "ai-response-title", "🤖 AI Cavabı"),
          div(class = "narrative-md",
              HTML(commonmark::markdown_html(state$ai_text,
                                             extensions = c("table", "strikethrough"))))
      )
    })
    
    output$kpi_cards_ui <- renderUI({
      df <- state$df
      if (is.null(df) || nrow(df) == 0) return(NULL)
      kpi_cards_generic(df)
    })
    
    output$result_section_ui <- renderUI({
      if (is.null(state$df)) return(NULL)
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
          DT::DTOutput("result_table")
        ),
        nav_panel("📈 Qrafik",
                  plotly::plotlyOutput("result_chart", height = "520px")
        ),
        nav_panel("💻 SQL", uiOutput("sql_ui"))
      )
    })
    
    output$result_table <- DT::renderDT({
      df <- state$df; req(df)
      build_dt(df)
    })
    
    # ★ ÖZ QRAFIK FUNKSIYAMIZ — make_chart yerinə make_online_chart
    output$result_chart <- plotly::renderPlotly({
      df <- state$df; req(df)
      q <- state$nl
      tryCatch(
        make_online_chart(df, q),
        error = function(e) {
          empty_chart_online(paste("Qrafik xətası:", conditionMessage(e)))
        }
      )
    })
    
    output$sql_ui <- renderUI({
      q <- state$nl
      sql_block_ui(if (is.null(q)) "" else q$sql)
    })
    
    download_filename <- function(ext) {
      q <- state$nl
      qid <- if (!is.null(q) && !is.null(q$id)) q$id else "ai_export"
      sprintf("ttm_%s_%s.%s", qid, format(Sys.time(), "%Y%m%d_%H%M"), ext)
    }
    
    output$dl_info <- renderUI({
      df <- state$df
      if (is.null(df)) return(tags$span("(sorğu seçilməyib)"))
      tags$span(style = "color: #2D7A3F; font-weight: 600;",
                sprintf("✓ %s sətir hazırdır", format(nrow(df), big.mark = ",")))
    })
    
    output$dl_xlsx <- downloadHandler(
      filename = function() download_filename("xlsx"),
      content = function(file) {
        df <- state$df
        if (is.null(df) || nrow(df) == 0) {
          openxlsx::write.xlsx(data.frame(qeyd = "Sorğu nəticəsi boşdur"), file); return()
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
          wb <- openxlsx::createWorkbook()
          openxlsx::addWorksheet(wb, "Xeta")
          openxlsx::writeData(wb, "Xeta", data.frame(xeta = conditionMessage(e)))
          openxlsx::saveWorkbook(wb, file, overwrite = TRUE)
        })
      }
    )
    
    output$dl_csv <- downloadHandler(
      filename = function() download_filename("csv"),
      content = function(file) {
        df <- state$df
        if (is.null(df) || nrow(df) == 0) {
          writeLines("Sorğu nəticəsi boşdur", file); return()
        }
        utils::write.csv(df, file, row.names = FALSE, fileEncoding = "UTF-8")
      }
    )
    
    output$dl_tsv <- downloadHandler(
      filename = function() download_filename("txt"),
      content = function(file) {
        df <- state$df
        if (is.null(df) || nrow(df) == 0) {
          writeLines("Sorğu nəticəsi boşdur", file); return()
        }
        utils::write.table(df, file, sep = "\t", row.names = FALSE,
                           fileEncoding = "UTF-8", quote = FALSE, na = "")
      }
    )
    
    output$about_ui <- renderUI({
      s <- db_stats()
      fmt_int <- function(n) {
        if (is.null(n) || is.na(n)) return("—")
        format(n, big.mark = ",", scientific = FALSE)
      }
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
    
    output$session_stats_ui <- renderUI({
      q  <- as_safe_num(state$session_questions, 0)
      it <- as_safe_num(state$session_input_tokens, 0)
      ot <- as_safe_num(state$session_output_tokens, 0)
      el <- as_safe_num(state$session_elapsed, 0)
      cu <- as_safe_num(state$session_cost_usd, 0)
      
      fmt_int <- function(n) format(as.integer(n), big.mark = ",", scientific = FALSE)
      fmt_secs <- function(s) {
        if (s < 60) sprintf("%.1fs", s)
        else sprintf("%d:%02d", as.integer(s/60), as.integer(s %% 60))
      }
      
      div(class = "session-card",
          div(class = "session-stat-row",
              span(class = "stat-label", "Suallar"),
              span(class = "stat-value", as.character(as.integer(q)))),
          div(class = "session-stat-row",
              span(class = "stat-label", "Token"),
              span(class = "stat-value", fmt_int(it + ot))),
          div(class = "session-stat-row",
              span(class = "stat-label", "Vaxt"),
              span(class = "stat-value", fmt_secs(el))),
          div(class = "session-stat-row",
              span(class = "stat-label", "Qiymət"),
              span(class = "stat-value", sprintf("$%.4f", cu)))
      )
    })
    
    reports_tab_server(input, output, session, con_reactive = con)
  }
}

shinyApp(ui, server)