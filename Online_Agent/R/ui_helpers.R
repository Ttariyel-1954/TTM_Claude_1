# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online · UI helper funksiyaları
# ═══════════════════════════════════════════════════════════════

#  Head içəriyi — UI tree-də birinci uşaq olaraq verilir
#  (theme.R-dakı ttm_head()-ı override edir; daha tam versiya)
ttm_head <- function() {
  tags$head(
    tags$meta(charset = "UTF-8"),
    tags$meta(name = "viewport",
              content = "width=device-width, initial-scale=1"),
    tags$title("TTM_TAM — Online AI Agent"),
    tags$link(rel = "preconnect", href = "https://fonts.googleapis.com"),
    tags$link(rel = "preconnect", href = "https://fonts.gstatic.com",
              crossorigin = NA),
    tags$link(
      rel  = "stylesheet",
      href = paste0("https://fonts.googleapis.com/css2",
                    "?family=Fraunces:opsz,wght@9..144,300..700",
                    "&family=Newsreader:opsz,wght@6..72,300..700",
                    "&family=JetBrains+Mono:wght@400;500;600",
                    "&display=swap")
    ),
    tags$link(rel = "stylesheet", href = "styles.css"),
    tags$script(src = "ai-stream.js")
  )
}

#  Sol panel — hazır suallar + sərbəst sual
sidebar_ai_picker <- function() {
  div(class = "ai-sidebar",

    # ── Brand ──
    div(class = "ttm-brand",
      div(class = "ttm-logo", "TTM"),
      div(class = "ttm-text",
        div(class = "ttm-title", "TTM_TAM"),
        div(class = "ttm-subtitle", "ONLAYN AI AGENT")
      )
    ),

    hr(),

    # ── Hazır suallar ──
    div(class = "ai-section",
      h6(class = "ai-section-title", "🎯 HAZIR SUALLAR"),
      div(class = "ready-questions",
        lapply(READY_QUESTIONS, function(q) {
          actionLink(
            inputId = paste0("ready_", q$id),
            label = tagList(
              span(class = "rq-icon", q$icon),
              span(class = "rq-text", q$baslik)
            ),
            class = "ready-question"
          )
        })
      )
    ),

    hr(),

    # ── Sərbəst sual ──
    div(class = "ai-section",
      h6(class = "ai-section-title", "✍ SƏRBƏST SUAL"),
      tags$textarea(
        id = "user_question",
        class = "form-control free-question",
        placeholder = "Suallarınızı təbii dildə yazın...\n\nMəsələn: 'Mart ayında ən çox xəstə olan 10 işçi kimdir?'",
        rows = 5,
        style = "resize: vertical; min-height: 100px;"
      ),
      div(style = "margin-top: 0.6rem;",
        actionButton(
          "send_question",
          label = tagList(icon("paper-plane"), " Sual ver"),
          class = "btn-primary btn-block",
          style = "width: 100%;"
        )
      )
    ),

    hr(),

    # ── Statistika ──
    div(class = "ai-section",
      h6(class = "ai-section-title", "📊 SESSİYA STATİSTİKASI"),
      uiOutput("session_stats_ui")
    )
  )
}
