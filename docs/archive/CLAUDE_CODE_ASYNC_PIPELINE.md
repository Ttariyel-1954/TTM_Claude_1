# ⚡ Online_Agent — Asinxron icra və Real-time UI

> **Claude Code üçün tam tapşırıq sənədi**
> ARTI / Təlim Texnologiyaları Mərkəzi (TTM) · 2026
> Versiya 2.0 — Async/Promises

---

## 🎯 Tapşırığın xülasəsi

Mövcud `~/Desktop/TTM_Claude_1/Online_Agent/` tətbiqində iki problem var:

| Problem | Səbəb |
|---------|-------|
| 1. SQL kodu göstərilmir | `result_tabs` blokunda SQL tab səhv yerləşib və ya `state$nl` doldurulmadan göstərilir |
| 2. Faza progress görünmür | Shiny **synchronous observeEvent** içində `reactiveValues` yenilənmələri **yalnız** blok bitəndə UI-yə gedir |

**Həll:** `future` + `promises` paketləri ilə **asinxron icra**. Hər faza ayrıca background-da işləyir, bitdikdə UI dərhal yenilənir.

---

## 📐 Async arxitekturası

```
İstifadəçi "Sual ver" basır
   ↓
[ANA THREAD] state.phases[1] = "running" → UI yenilənir
   ↓
[BACKGROUND] future_promise → nl_to_sql()
   ↓ (bitdikdə)
[ANA THREAD] state.nl = nl, state.phases[1] = "done", state.phases[2] = "running"
   ↓
[BACKGROUND] future_promise → SQL təhlükəsizlik + dbGetQuery
   ↓ (bitdikdə)
[ANA THREAD] state.df = df, state.phases[3] = "done", state.phases[4] = "running"
   ↓
[BACKGROUND] future_promise → AI analizi
   ↓ (bitdikdə)
[ANA THREAD] state.ai_text = analiz, hamısı "done"
```

Hər mərhələ arasında **UI yenilənir** — istifadəçi real prosesi görür.

---

## 🛠️ ADDIM 1 — Lazımi paketləri yoxla

```bash
Rscript -e '
pkgs <- c("future", "promises", "ipc")
new <- pkgs[!pkgs %in% installed.packages()[,"Package"]]
if (length(new) > 0) install.packages(new, repos="https://cloud.r-project.org")
cat("✓ Async paketlər hazırdır\n")
'
```

---

## 🛠️ ADDIM 2 — `app.R`-i tam yenilə

`~/Desktop/TTM_Claude_1/Online_Agent/app.R` faylını **tam əvəz et**:

```r
# ═══════════════════════════════════════════════════════════════════════
#  TTM_TAM Online — Süni intellektli analitik agent
#  ASYNC versiya — Real-time progress
# ═══════════════════════════════════════════════════════════════════════

Sys.setenv(TZ = "Asia/Baku")
options(encoding = "UTF-8", scipen = 999)

suppressPackageStartupMessages({
  library(shiny); library(bslib); library(DT); library(plotly)
  library(DBI); library(RPostgres); library(httr2); library(jsonlite)
  library(htmltools); library(commonmark)
  library(future); library(promises); library(ipc)
})

#  Async işləmə üçün
plan(multisession, workers = 4)

#  ── Modul yükləyici ──
APP_DIR <- tryCatch(
  dirname(normalizePath(sys.frame(1)$ofile, mustWork = TRUE)),
  error = function(e) {
    if (file.exists("app.R")) normalizePath(".") else getwd()
  }
)
setwd(APP_DIR)

R_DIR <- file.path(APP_DIR, "R")
if (dir.exists(R_DIR)) {
  for (f in list.files(R_DIR, "\\.R$", full.names = TRUE)) {
    source(f, encoding = "UTF-8")
  }
  message(sprintf("✓ %d modul yükləndi", length(list.files(R_DIR, "\\.R$"))))
}

SCHEMA_PROMPT    <- build_schema_prompt()
NARRATIVE_PROMPT <- build_narrative_prompt()

#  ─────────────────────────────────────────────────────────────────────
#  UI
#  ─────────────────────────────────────────────────────────────────────

ui <- page_sidebar(
  title = NULL,
  theme = ttm_theme(),
  fillable = FALSE,
  
  header = ttm_head(),
  
  sidebar = sidebar(
    width = 380, padding = 0, gap = 0,
    sidebar_ai_picker()
  ),
  
  div(class = "main-content",
    uiOutput("hdr_ui"),
    
    # Cari sual
    uiOutput("current_question_ui"),
    
    # Faza progress (real-time)
    uiOutput("phase_progress_ui"),
    
    # Metrika
    uiOutput("metrics_panel_ui"),
    
    # AI cavabı
    uiOutput("ai_response_ui"),
    
    # Nəticə tabları
    uiOutput("result_tabs_ui")
  )
)

#  ─────────────────────────────────────────────────────────────────────
#  SERVER
#  ─────────────────────────────────────────────────────────────────────

server <- function(input, output, session) {
  
  #  ── DB qoşulma ──
  con <- reactiveVal(NULL)
  
  observe({
    cn <- tryCatch(ttm_connect(), error = function(e) {
      showNotification(paste("DB qoşulma:", conditionMessage(e)),
                       type = "error", duration = 8)
      NULL
    })
    con(cn)
  })
  
  onSessionEnded(function() {
    ttm_disconnect(isolate(con()))
  })
  
  #  ── Reactive state ──
  state <- reactiveValues(
    current_question = NULL,
    df = NULL,
    nl = NULL,
    ai_text = "",
    is_running = FALSE,
    
    # Hər faza üçün ayrıca status
    phase_1 = "pending",  # pending | running | done | error
    phase_2 = "pending",
    phase_3 = "pending",
    phase_4 = "pending",
    
    phase_1_msg = "📝 Sual SQL-ə çevrilir",
    phase_2_msg = "🔐 SQL təhlükəsizlik yoxlanışı",
    phase_3_msg = "⚡ Bazada axtarış",
    phase_4_msg = "🤖 AI cavab analizi",
    
    metrics = list(
      input_tokens = 0, output_tokens = 0,
      elapsed = 0, cost_usd = 0, cost_azn = 0,
      model = "claude-sonnet-4-5",
      query_rows = 0, query_secs = 0
    ),
    
    session_total = list(
      questions = 0, input_tokens = 0, output_tokens = 0,
      elapsed = 0, cost_usd = 0
    ),
    
    overall_start = NULL
  )
  
  #  ── State sıfırla (yeni sual başlayanda) ──
  reset_state <- function(question) {
    state$current_question <- question
    state$df <- NULL
    state$nl <- NULL
    state$ai_text <- ""
    state$is_running <- TRUE
    state$phase_1 <- "running"
    state$phase_2 <- "pending"
    state$phase_3 <- "pending"
    state$phase_4 <- "pending"
    state$metrics$input_tokens <- 0
    state$metrics$output_tokens <- 0
    state$metrics$elapsed <- 0
    state$metrics$cost_usd <- 0
    state$metrics$cost_azn <- 0
    state$overall_start <- Sys.time()
  }
  
  #  ── Hazır sualların click handler-i ──
  for (q in READY_QUESTIONS) {
    local({
      qq <- q
      observeEvent(input[[paste0("ready_", qq$id)]], {
        updateTextAreaInput(session, "user_question", value = qq$sual)
      }, ignoreInit = TRUE)
    })
  }
  
  #  ── ASYNC PIPELINE ──
  observeEvent(input$send_question, {
    q_text <- trimws(input$user_question)
    if (!nzchar(q_text)) {
      showNotification("⚠ Sual yazın", type = "warning")
      return()
    }
    
    cn <- con()
    if (is.null(cn)) {
      showNotification("⚠ Bazaya qoşulmuyub", type = "error")
      return()
    }
    
    if (isolate(state$is_running)) {
      showNotification("⏳ Əvvəlki sorğu hələ icra olunur", type = "warning")
      return()
    }
    
    reset_state(q_text)
    
    # ════════════════════════════════════════════════════
    # FAZA 1: NL → SQL (background)
    # ════════════════════════════════════════════════════
    schema_p <- SCHEMA_PROMPT
    api_key <- Sys.getenv("ANTHROPIC_API_KEY")
    api_model <- Sys.getenv("ANTHROPIC_MODEL", "claude-sonnet-4-5")
    
    future_promise({
      # Background — bütün lazımi əmrlər lokal istifadədir
      Sys.setenv(ANTHROPIC_API_KEY = api_key)
      Sys.setenv(ANTHROPIC_MODEL = api_model)
      
      # Burada async işləyəcək kodu birbaşa yazırıq (modullar yoxdur)
      `%||%` <- function(a, b) if (is.null(a) || (length(a) == 1 && is.na(a))) b else a
      
      body <- list(
        model = api_model,
        max_tokens = 2048,
        temperature = 0,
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
      
      # JSON ekstrakt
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
        input_tokens = json$usage$input_tokens %||% 0,
        output_tokens = json$usage$output_tokens %||% 0,
        elapsed = elapsed,
        model = json$model %||% api_model
      )
    }, seed = TRUE) %...>% (function(nl) {
      
      # ── Faza 1 BİTDİ ──
      state$nl <- nl
      state$metrics$input_tokens <- nl$input_tokens
      state$metrics$output_tokens <- nl$output_tokens
      state$metrics$model <- nl$model
      state$phase_1 <- "done"
      state$phase_2 <- "running"
      
      # ════════════════════════════════════════════════════
      # FAZA 2: SQL təhlükəsizlik (sync — sürətli)
      # ════════════════════════════════════════════════════
      safety <- is_safe_sql(nl$sql)
      if (!safety$ok) {
        state$phase_2 <- "error"
        state$is_running <- FALSE
        showNotification(paste("⚠", safety$reason), type = "error", duration = 8)
        return(NULL)
      }
      
      state$phase_2 <- "done"
      state$phase_3 <- "running"
      
      # ════════════════════════════════════════════════════
      # FAZA 3: SQL icra (background)
      # ════════════════════════════════════════════════════
      sql <- nl$sql
      env_db <- list(
        dbname = Sys.getenv("DB_NAME", "TTM_TAM_Claude"),
        host = Sys.getenv("DB_HOST", "localhost"),
        port = as.integer(Sys.getenv("DB_PORT", "5432")),
        user = Sys.getenv("DB_USER", "royatalibova"),
        password = Sys.getenv("DB_PASSWORD", "")
      )
      
      future_promise({
        cn <- DBI::dbConnect(RPostgres::Postgres(),
                             dbname = env_db$dbname,
                             host = env_db$host,
                             port = env_db$port,
                             user = env_db$user,
                             password = env_db$password,
                             bigint = "numeric")
        on.exit(try(DBI::dbDisconnect(cn), silent = TRUE))
        
        start <- Sys.time()
        df <- DBI::dbGetQuery(cn, sql)
        list(
          df = df,
          rows = nrow(df),
          elapsed = as.numeric(difftime(Sys.time(), start, units = "secs"))
        )
      }, seed = TRUE)
      
    }) %...>% (function(query_result) {
      if (is.null(query_result)) return(NULL)
      
      # ── Faza 3 BİTDİ ──
      state$df <- query_result$df
      state$metrics$query_rows <- query_result$rows
      state$metrics$query_secs <- query_result$elapsed
      state$phase_3 <- "done"
      state$phase_4 <- "running"
      
      # ════════════════════════════════════════════════════
      # FAZA 4: AI analizi (background)
      # ════════════════════════════════════════════════════
      df_local <- query_result$df
      narrative_p <- NARRATIVE_PROMPT
      api_key2 <- Sys.getenv("ANTHROPIC_API_KEY")
      api_model2 <- isolate(state$metrics$model)
      q_text2 <- isolate(state$current_question)
      
      future_promise({
        `%||%` <- function(a, b) if (is.null(a) || (length(a) == 1 && is.na(a))) b else a
        
        # Data preview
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
          preview_str, "\n```", stats_str
        )
        
        body <- list(
          model = api_model2,
          max_tokens = 3000,
          temperature = 0.4,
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
        
        list(
          text = text,
          input_tokens = json$usage$input_tokens %||% 0,
          output_tokens = json$usage$output_tokens %||% 0,
          elapsed = elapsed
        )
      }, seed = TRUE)
      
    }) %...>% (function(analysis) {
      if (is.null(analysis)) return(NULL)
      
      # ── Faza 4 BİTDİ ──
      state$ai_text <- analysis$text
      state$metrics$input_tokens <- state$metrics$input_tokens + analysis$input_tokens
      state$metrics$output_tokens <- state$metrics$output_tokens + analysis$output_tokens
      state$phase_4 <- "done"
      
      # ── Yekun ──
      state$metrics$elapsed <- as.numeric(
        difftime(Sys.time(), state$overall_start, units = "secs"))
      
      cost <- calculate_cost(state$metrics$model,
                             state$metrics$input_tokens,
                             state$metrics$output_tokens)
      state$metrics$cost_usd <- cost$usd
      state$metrics$cost_azn <- cost$azn
      
      # Sessiya cəmi
      state$session_total$questions <- state$session_total$questions + 1
      state$session_total$input_tokens <- state$session_total$input_tokens + state$metrics$input_tokens
      state$session_total$output_tokens <- state$session_total$output_tokens + state$metrics$output_tokens
      state$session_total$elapsed <- state$session_total$elapsed + state$metrics$elapsed
      state$session_total$cost_usd <- state$session_total$cost_usd + state$metrics$cost_usd
      
      state$is_running <- FALSE
      
    }) %...!% (function(err) {
      # Xəta
      state$is_running <- FALSE
      showNotification(paste("Xəta:", conditionMessage(err)),
                       type = "error", duration = 10)
      message("[ERROR] ", conditionMessage(err))
    })
    
    # Async qaytarır — observeEvent dərhal bitir, UI dərhal yenilənir
    NULL
  })
  
  #  ─────────────────────────────────────────────────────────────────
  #  RENDER
  #  ─────────────────────────────────────────────────────────────────
  
  output$hdr_ui <- renderUI({
    cn <- con()
    summary <- if (is.null(cn)) list(online = FALSE) else ttm_db_summary(cn)
    
    div(class = "ttm-header",
      div(class = "ttm-header-text",
        h1(class = "ttm-h1", "TTM_TAM ", em("onlayn AI agent")),
        p(class = "ttm-subtitle",
          "Claude API · ", summary$donem %||% 0, " ay · ",
          format_int(summary$eh %||% 0), " maaş qeydi · ",
          format_int(summary$iscci %||% 0), " işçi"
        )
      ),
      div(class = "ttm-status",
        span(class = if (summary$online) "status-online" else "status-offline",
             if (summary$online) "● Bazaya qoşulu" else "● Bağlantı yoxdur")
      )
    )
  })
  
  #  Cari sual
  output$current_question_ui <- renderUI({
    if (is.null(state$current_question)) return(NULL)
    div(class = "current-question-box",
      div(class = "cq-label", "📝 SUALINIZ"),
      div(class = "cq-text", state$current_question)
    )
  })
  
  #  Faza progress (HƏR DEYİŞİKLİKDƏ YENİLƏNİR)
  output$phase_progress_ui <- renderUI({
    # Hər faza state-i izləyir
    p1 <- state$phase_1; p2 <- state$phase_2
    p3 <- state$phase_3; p4 <- state$phase_4
    
    if (p1 == "pending" && p2 == "pending" && p3 == "pending" && p4 == "pending") {
      return(NULL)
    }
    
    phase_item <- function(status, msg) {
      icon_html <- switch(status,
        "done" = "✓",
        "running" = "◌",
        "error" = "✗",
        "○"
      )
      div(class = paste0("phase-item ", status),
        span(class = "phase-icon", icon_html),
        span(class = "phase-text", msg)
      )
    }
    
    div(class = "phase-progress-card",
      if (state$is_running) {
        div(class = "streaming-indicator",
            "🔄 Süni intellekt işləyir...")
      },
      div(class = "phase-list",
        phase_item(p1, state$phase_1_msg),
        phase_item(p2, state$phase_2_msg),
        phase_item(p3, state$phase_3_msg),
        phase_item(p4, state$phase_4_msg)
      )
    )
  })
  
  #  Metrika
  output$metrics_panel_ui <- renderUI({
    if (state$metrics$elapsed == 0 && state$metrics$input_tokens == 0) return(NULL)
    
    cost <- calculate_cost(state$metrics$model,
                          state$metrics$input_tokens,
                          state$metrics$output_tokens)
    
    div(class = "metrics-panel",
      div(class = "metric-item",
        div(class = "metric-label", "⏱ VAXT"),
        div(class = "metric-value", format_secs(state$metrics$elapsed))
      ),
      div(class = "metric-item",
        div(class = "metric-label", "📥 INPUT"),
        div(class = "metric-value", format_int(state$metrics$input_tokens)),
        div(class = "metric-sub", "token")
      ),
      div(class = "metric-item",
        div(class = "metric-label", "📤 OUTPUT"),
        div(class = "metric-value", format_int(state$metrics$output_tokens)),
        div(class = "metric-sub", "token")
      ),
      div(class = "metric-item",
        div(class = "metric-label", "💰 QİYMƏT"),
        div(class = "metric-value", cost$formatted_usd),
        div(class = "metric-sub", cost$formatted_azn)
      )
    )
  })
  
  #  AI cavabı
  output$ai_response_ui <- renderUI({
    if (!nzchar(state$ai_text)) return(NULL)
    
    div(class = "ai-response",
      h3(class = "ai-response-title", "🤖 AI Cavabı"),
      div(class = "narrative-md",
        HTML(commonmark::markdown_html(state$ai_text,
                                       extensions = c("table", "strikethrough")))
      )
    )
  })
  
  #  Nəticə tabları (SQL HƏR ZAMAN GÖSTƏRİLİR — nl mövcud olduqda)
  output$result_tabs_ui <- renderUI({
    if (is.null(state$nl)) return(NULL)
    
    has_data <- !is.null(state$df) && nrow(state$df) > 0
    
    # SQL həmişə var (nl gələn kimi)
    nav_panels <- list(
      nav_panel("💻 SQL kodu",
        div(style = "padding: 1rem;",
          div(class = "sql-info",
            p(strong("İzah:"), " ", state$nl$izah)
          ),
          tags$pre(class = "sql-block",
            tags$code(class = "language-sql", state$nl$sql)
          ),
          div(style = "margin-top: 0.8rem;",
            tags$button(
              class = "btn btn-sm btn-secondary",
              onclick = sprintf(
                "navigator.clipboard.writeText(%s); this.textContent='✓ Kopyalandı';",
                jsonlite::toJSON(state$nl$sql, auto_unbox = TRUE)
              ),
              "📋 Kopyala"
            )
          )
        )
      )
    )
    
    if (has_data) {
      nav_panels <- c(
        list(
          nav_panel("📋 Cədvəl",
            div(style = "padding: 1rem;",
              DT::DTOutput("result_table")
            )
          ),
          nav_panel("📊 Qrafik",
            div(style = "padding: 1rem;",
              plotly::plotlyOutput("result_chart", height = "500px")
            )
          )
        ),
        nav_panels
      )
    }
    
    do.call(navset_card_tab, c(list(id = "result_tabs"), nav_panels))
  })
  
  #  Cədvəl
  output$result_table <- DT::renderDT({
    if (is.null(state$df) || nrow(state$df) == 0) return(NULL)
    DT::datatable(
      state$df,
      options = list(
        pageLength = 25, dom = 'Bfrtip',
        buttons = c('copy', 'csv', 'excel'),
        scrollX = TRUE
      ),
      extensions = 'Buttons',
      rownames = FALSE,
      filter = "top"
    )
  })
  
  #  Qrafik
  output$result_chart <- plotly::renderPlotly({
    if (is.null(state$df) || is.null(state$nl)) return(NULL)
    nl <- state$nl
    df <- state$df
    if (nl$chart_type == "table_only" || is.null(nl$chart_x) || is.null(nl$chart_y)) {
      return(NULL)
    }
    if (!nl$chart_x %in% names(df) || !nl$chart_y %in% names(df)) return(NULL)
    
    p <- switch(nl$chart_type,
      "bar"  = plotly::plot_ly(df, x = ~.data[[nl$chart_x]], y = ~.data[[nl$chart_y]],
                                type = "bar", marker = list(color = "#355789")),
      "pie"  = plotly::plot_ly(df, labels = ~.data[[nl$chart_x]], values = ~.data[[nl$chart_y]],
                                type = "pie"),
      "line" = plotly::plot_ly(df, x = ~.data[[nl$chart_x]], y = ~.data[[nl$chart_y]],
                                type = "scatter", mode = "lines+markers"),
      plotly::plot_ly(df, x = ~.data[[nl$chart_x]], y = ~.data[[nl$chart_y]], type = "bar")
    )
    p |> plotly::layout(title = nl$chart_title %||% "Nəticə",
                        font = list(family = "Newsreader, Georgia, serif"))
  })
  
  #  Sessiya statistikası
  output$session_stats_ui <- renderUI({
    s <- state$session_total
    div(class = "session-stats",
      div(class = "session-stat-row",
        span(class = "stat-label", "Suallar:"),
        span(class = "stat-value", s$questions)
      ),
      div(class = "session-stat-row",
        span(class = "stat-label", "Token:"),
        span(class = "stat-value",
             format_int(s$input_tokens + s$output_tokens))
      ),
      div(class = "session-stat-row",
        span(class = "stat-label", "Vaxt:"),
        span(class = "stat-value", format_secs(s$elapsed))
      ),
      div(class = "session-stat-row",
        span(class = "stat-label", "Qiymət:"),
        span(class = "stat-value", sprintf("$%.4f", s$cost_usd))
      )
    )
  })
}

shinyApp(ui, server)
```

---

## 🛠️ ADDIM 3 — `www/styles.css`-ə əlavə CSS

`www/styles.css` faylının sonuna əlavə et:

```css
/* ── Cari sual qutusu ── */
.current-question-box {
  background: #FAF6EF;
  border-left: 4px solid #C04A22;
  padding: 1rem 1.4rem;
  border-radius: 0 8px 8px 0;
  margin: 1rem 0;
}
.current-question-box .cq-label {
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.72rem;
  letter-spacing: 0.15em;
  color: #C04A22;
  font-weight: 600;
  margin-bottom: 0.4rem;
}
.current-question-box .cq-text {
  font-family: 'Newsreader', Georgia, serif;
  font-size: 1.1rem;
  font-style: italic;
  color: #1F2330;
  line-height: 1.5;
}

/* ── Faza progress kartı ── */
.phase-progress-card {
  background: white;
  border: 1px solid #E5E0D5;
  border-radius: 8px;
  padding: 1.2rem 1.4rem;
  margin: 1rem 0;
  box-shadow: 0 1px 3px rgba(0,0,0,0.04);
}

.streaming-indicator {
  display: inline-block;
  padding: 0.4rem 0.9rem;
  background: linear-gradient(90deg, #355789, #C04A22);
  color: white;
  border-radius: 4px;
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.78rem;
  letter-spacing: 0.05em;
  text-transform: uppercase;
  animation: pulse 1.5s ease-in-out infinite;
  margin-bottom: 1rem;
}

@keyframes pulse {
  0%, 100% { opacity: 1; }
  50% { opacity: 0.6; }
}

/* ── Faza siyahısı ── */
.phase-list {
  list-style: none;
  padding: 0;
  margin: 0;
}

.phase-item {
  display: flex;
  align-items: center;
  gap: 0.7rem;
  padding: 0.55rem 0;
  font-size: 0.95rem;
  border-bottom: 1px dotted #EAE3D2;
  transition: all 0.3s;
}

.phase-item:last-child { border-bottom: none; }

.phase-item .phase-icon {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 24px;
  height: 24px;
  border-radius: 50%;
  font-weight: bold;
  flex-shrink: 0;
}

.phase-item.pending {
  color: #999;
}
.phase-item.pending .phase-icon {
  background: #F2EBDD;
  color: #BBB;
}

.phase-item.running {
  color: #355789;
  font-weight: 600;
  background: linear-gradient(90deg, rgba(53,87,137,0.08), transparent);
  padding-left: 0.5rem;
  margin-left: -0.5rem;
  border-radius: 4px;
}
.phase-item.running .phase-icon {
  background: #355789;
  color: white;
  animation: spin 1s linear infinite;
}

.phase-item.done {
  color: #2D7A3F;
}
.phase-item.done .phase-icon {
  background: #2D7A3F;
  color: white;
}

.phase-item.error {
  color: #C04A22;
}
.phase-item.error .phase-icon {
  background: #C04A22;
  color: white;
}

@keyframes spin { to { transform: rotate(360deg); } }

/* ── Metrika paneli ── */
.metrics-panel {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 1rem;
  background: linear-gradient(135deg, #FAF6EF 0%, #F2EBDD 100%);
  border-radius: 8px;
  padding: 1.2rem 1.4rem;
  margin: 1rem 0;
  font-family: 'JetBrains Mono', monospace;
  border: 1px solid #E5E0D5;
}

.metric-item {
  text-align: center;
  padding: 0.4rem;
  border-right: 1px solid rgba(0,0,0,0.06);
}
.metric-item:last-child { border-right: none; }

.metric-label {
  font-size: 0.7rem;
  letter-spacing: 0.12em;
  color: #888;
  margin-bottom: 0.4rem;
}

.metric-value {
  font-size: 1.4rem;
  font-weight: 700;
  color: #1F2330;
  line-height: 1;
}

.metric-sub {
  font-size: 0.7rem;
  color: #999;
  margin-top: 0.2rem;
}

/* ── AI cavab kartı ── */
.ai-response {
  background: white;
  border-radius: 10px;
  padding: 1.6rem 2rem;
  margin: 1.5rem 0;
  box-shadow: 0 2px 12px rgba(0,0,0,0.06);
  border-left: 4px solid #355789;
}

.ai-response-title {
  font-family: 'Fraunces', serif;
  font-style: italic;
  font-size: 1.4rem;
  margin-bottom: 1rem;
  color: #355789;
}

.narrative-md {
  font-size: 1rem;
  line-height: 1.7;
}

.narrative-md h2,
.narrative-md h3 {
  font-family: 'Fraunces', serif;
  margin: 1.3rem 0 0.6rem;
  color: #1F2330;
}

.narrative-md table {
  width: 100%;
  border-collapse: collapse;
  margin: 1rem 0;
  font-size: 0.92rem;
}

.narrative-md table th {
  background: #355789;
  color: white;
  padding: 0.6rem 0.9rem;
  text-align: left;
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.82rem;
  letter-spacing: 0.04em;
}

.narrative-md table td {
  padding: 0.55rem 0.9rem;
  border-bottom: 1px solid #E5E0D5;
}

.narrative-md table tr:nth-child(even) {
  background: #FAF6EF;
}

.narrative-md code {
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.86em;
  background: #F2EBDD;
  padding: 0.12em 0.4em;
  border-radius: 3px;
}

.narrative-md pre {
  background: #1E2128;
  color: #E8E5DC;
  padding: 1rem 1.2rem;
  border-radius: 6px;
  overflow-x: auto;
  font-size: 0.84rem;
  line-height: 1.5;
}

/* ── SQL bloku ── */
.sql-info {
  background: #FAF6EF;
  border-left: 3px solid #355789;
  padding: 0.6rem 1rem;
  border-radius: 0 4px 4px 0;
  margin-bottom: 0.8rem;
  font-style: italic;
  color: #555;
}

.sql-block {
  background: #1E2128;
  color: #E8E5DC;
  padding: 1.2rem 1.4rem;
  border-radius: 6px;
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.88rem;
  line-height: 1.6;
  overflow-x: auto;
  white-space: pre-wrap;
  word-wrap: break-word;
}
```

---

## 🛠️ ADDIM 4 — Yenidən başlat

```bash
# Köhnə proses öldür
lsof -ti:4571 | xargs kill -9 2>/dev/null
pkill -9 -f "Rscript.*4571" 2>/dev/null
sleep 2

# Yenidən başlat
cd ~/Desktop/TTM_Claude_1/Online_Agent
./start.sh
```

---

## ✅ Yoxlama

1. Brauzer **http://localhost:4571** açılır
2. Hazır sual seç (məs. Q01)
3. **Sual ver** düyməsinə bas
4. Real-time-da görəcəyin:

```
Faza 1: ◌ Sual SQL-ə çevrilir...     (3-5 san)
        ↓
Faza 1: ✓ Sual SQL-ə çevrildi
Faza 2: ◌ SQL təhlükəsizlik...       (anlıq)
        ↓
Faza 2: ✓ Yoxlandı
Faza 3: ◌ Bazada axtarış...          (1-2 san)
        ↓
Faza 3: ✓ 1260 sətir tapıldı
Faza 4: ◌ AI cavab analizi...        (8-12 san)
        ↓
Faza 4: ✓ Hazır

🤖 AI Cavabı görünür
📋 Cədvəl, 📊 Qrafik, 💻 SQL tabları
```

Əgər **SQL** **dərhal görünmür**sə, **Faza 1 bitən kimi** SQL tab göstəriləcək (əslində nəticə hələ gəlmədən).

---

## 🆘 Problem həlli

| Problem | Həll |
|---------|------|
| `future not found` | `install.packages(c("future", "promises", "ipc"))` |
| Faza progress hələ görünmür | F12 console-da xəta varmı? Yoxla. |
| Background-da xəta | `tail -f logs/*.log` log faylına bax |
| SQL göstərilmir | `state$nl` təyin olunmuyub deməkdir; Faza 1 xəta verib |

---

## 📊 Niyə bu yanaşma?

**Synchronous (köhnə)**:
```r
observeEvent({
  state$phase_1 <- "running"  # UI yenilənmir!
  result <- nl_to_sql(...)    # 5 saniyə blok
  state$phase_1 <- "done"
  state$phase_2 <- "running"
  result2 <- ...              # Daha 2 saniyə
  ...
})  # ← yalnız blok bitəndə UI yenilənir
```

**Async (yeni)**:
```r
observeEvent({
  state$phase_1 <- "running"  # UI dərhal yenilənir
  future_promise({...}) %...>% (function(r) {
    state$phase_1 <- "done"   # UI dərhal yenilənir
    state$phase_2 <- "running"
    future_promise({...})     # Ana thread bloka düşmür
  })
})  # ← dərhal bitir, UI fərqli vaxtlarda yenilənir
```

---

**Hazırlandı:** 2026 · ARTI · Təlim Texnologiyaları Mərkəzi (TTM)
**Versiya:** 2.0 — Async pipeline
