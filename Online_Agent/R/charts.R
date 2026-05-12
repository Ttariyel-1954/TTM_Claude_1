# magrittr pipe operatorunu təmin et
if (!exists("%>%")) `%>%` <- magrittr::`%>%`
# magrittr pipe operatorunu təmin et
if (!exists("%>%")) `%>%` <- magrittr::`%>%`
#  ─────────────────────────────────────────────────────────────────────────────
#  TTM_Claude — Plotly chart factory (v2 — defensive: bütün konfiq formatlarını qəbul edir)
#  ─────────────────────────────────────────────────────────────────────────────

`%||%` <- function(a, b) if (!is.null(a)) a else b

PALETTE <- c("#C04A22", "#355789", "#2D7A3F", "#B0651F",
             "#9B2C3D", "#1A2238", "#8A2E0F", "#F4C9B5")

PLOTLY_FONT <- list(family = "Newsreader, Georgia, serif",
                    size = 13, color = "#1F2330")

PLOTLY_TITLE_FONT <- list(family = "Fraunces, Georgia, serif",
                          size = 18, color = "#1F2330")

#  ──────────────────────────────────────────────────────────────────────────
#  DAYANIQLILIQ QATI — chart_config-də hər hansı ad istifadə olunsun deyə
#  alias-ları normalize edir. category/value (köhnə) → labels/values (yeni)
#  ──────────────────────────────────────────────────────────────────────────
.normalize_cfg <- function(cfg) {
  if (is.null(cfg)) return(list())
  # Pie/donut aliasları
  if (is.null(cfg$labels) && !is.null(cfg$category)) cfg$labels <- cfg$category
  if (is.null(cfg$values) && !is.null(cfg$value))    cfg$values <- cfg$value
  # Bar/line aliasları
  if (is.null(cfg$x) && !is.null(cfg$category))      cfg$x <- cfg$category
  if (is.null(cfg$y) && !is.null(cfg$value))         cfg$y <- cfg$value
  cfg
}

#  Pie/donut üçün auto-aqreqasiya (values numeric deyilsə, COUNT istifadə edir)
.prepare_pie_data <- function(df, cfg) {
  lab <- cfg$labels
  if (is.null(lab) || !lab %in% names(df)) return(NULL)
  
  val <- cfg$values
  needs_count <- is.null(val) || !val %in% names(df) ||
                 !is.numeric(df[[val]])
  
  if (needs_count) {
    tt <- table(df[[lab]], useNA = "no")
    return(list(labels = names(tt), values = as.numeric(tt), val_name = "Say"))
  }
  
  # Numeric — SUM by category
  agg <- aggregate(df[[val]], by = list(df[[lab]]),
                   FUN = function(x) sum(x, na.rm = TRUE))
  names(agg) <- c(lab, val)
  agg <- agg[!is.na(agg[[lab]]) & agg[[val]] > 0, , drop = FALSE]
  if (nrow(agg) == 0) return(NULL)
  list(labels = agg[[lab]], values = agg[[val]], val_name = val)
}

chart_layout <- function(p, title = NULL, xtitle = NULL, ytitle = NULL, showlegend = TRUE) {
  plotly::layout(p,
    title = if (!is.null(title)) list(text = title, font = PLOTLY_TITLE_FONT, x = 0.02) else NULL,
    paper_bgcolor = "#FFFFFF", plot_bgcolor = "#FFFFFF", font = PLOTLY_FONT,
    margin = list(l = 80, r = 30, t = 70, b = 60),
    xaxis = list(title = xtitle, gridcolor = "#E5DCC8", zerolinecolor = "#E5DCC8", tickfont = PLOTLY_FONT),
    yaxis = list(title = ytitle, gridcolor = "#E5DCC8", zerolinecolor = "#E5DCC8", tickfont = PLOTLY_FONT, automargin = TRUE),
    legend = list(font = PLOTLY_FONT, bgcolor = "#FFFFFF", bordercolor = "#E5DCC8"),
    showlegend = showlegend,
    hoverlabel = list(font = list(family = "Newsreader", size = 13, color = "#FFFFFF"),
                      bgcolor = "#1A2238", bordercolor = "#1A2238"))
}

empty_chart <- function(msg = "Bu sorğu üçün qrafik yoxdur") {
  plotly::plot_ly(type = "scatter", mode = "text", x = 0, y = 0, text = msg,
                  textfont = list(family = "Fraunces", size = 18, color = "#5A6175")) %>%
    chart_layout(title = NULL, showlegend = FALSE) %>%
    plotly::layout(xaxis = list(visible = FALSE), yaxis = list(visible = FALSE))
}

#  ── Vertikal bar
chart_bar <- function(df, cfg) {
  cfg <- .normalize_cfg(cfg)
  if (nrow(df) == 0) return(empty_chart("Məlumat yoxdur"))
  if (is.null(cfg$x) || !cfg$x %in% names(df) ||
      is.null(cfg$y) || !cfg$y %in% names(df)) {
    return(empty_chart(paste0("Bar üçün sütun tapılmadı (x=", cfg$x %||% "?", ", y=", cfg$y %||% "?", ")")))
  }
  plotly::plot_ly(x = df[[cfg$x]], y = df[[cfg$y]], type = "bar",
    marker = list(color = PALETTE[1], line = list(color = "#8A2E0F", width = 0.5)),
    hovertemplate = paste0("<b>%{x}</b><br>", cfg$y, ": %{y:,.2f}<extra></extra>")
  ) %>% chart_layout(title = cfg$title, xtitle = cfg$x, ytitle = cfg$y, showlegend = FALSE)
}

#  ── Horizontal bar
chart_hbar <- function(df, cfg) {
  cfg <- .normalize_cfg(cfg)
  if (nrow(df) == 0) return(empty_chart("Məlumat yoxdur"))
  if (is.null(cfg$x) || !cfg$x %in% names(df) ||
      is.null(cfg$y) || !cfg$y %in% names(df)) {
    return(empty_chart(paste0("Hbar üçün sütun tapılmadı (x=", cfg$x %||% "?", ", y=", cfg$y %||% "?", ")")))
  }
  df <- df[order(df[[cfg$x]]), , drop = FALSE]
  y_lvl <- factor(df[[cfg$y]], levels = df[[cfg$y]])
  plotly::plot_ly(x = df[[cfg$x]], y = y_lvl, type = "bar", orientation = "h",
    marker = list(color = PALETTE[1], line = list(color = "#8A2E0F", width = 0.5)),
    hovertemplate = paste0("<b>%{y}</b><br>", cfg$x, ": %{x:,.2f}<extra></extra>")
  ) %>% chart_layout(title = cfg$title, xtitle = cfg$x, ytitle = NULL, showlegend = FALSE)
}

chart_hbar_top <- function(df, cfg) {
  cfg <- .normalize_cfg(cfg); n <- cfg$n %||% 15
  if (is.null(cfg$x) || !cfg$x %in% names(df)) return(empty_chart("Hbar_top üçün x sütunu tapılmadı"))
  df <- df[order(-df[[cfg$x]]), , drop = FALSE]; df <- head(df, n)
  chart_hbar(df, cfg)
}

#  ── Pie (defensiv + auto-aggregation)
chart_pie <- function(df, cfg) {
  cfg <- .normalize_cfg(cfg)
  if (nrow(df) == 0) return(empty_chart("Məlumat yoxdur"))
  pp <- .prepare_pie_data(df, cfg)
  if (is.null(pp)) return(empty_chart(paste("Pie üçün 'labels' sütunu tapılmadı:", cfg$labels %||% "NULL")))
  plotly::plot_ly(labels = pp$labels, values = pp$values,
    type = "pie", textinfo = "label+percent",
    insidetextfont = list(color = "#FFFFFF", family = "Fraunces"),
    marker = list(colors = PALETTE, line = list(color = "#FFFFFF", width = 2)),
    hovertemplate = paste0("<b>%{label}</b><br>", pp$val_name,
                           ": %{value:,.0f}<br>Pay: %{percent}<extra></extra>")
  ) %>% chart_layout(title = cfg$title, showlegend = TRUE) %>%
    plotly::layout(xaxis = list(visible = FALSE), yaxis = list(visible = FALSE))
}

#  ── Donut
chart_donut <- function(df, cfg) {
  cfg <- .normalize_cfg(cfg)
  if (nrow(df) == 0) return(empty_chart("Məlumat yoxdur"))
  pp <- .prepare_pie_data(df, cfg)
  if (is.null(pp)) return(empty_chart(paste("Donut üçün 'labels' sütunu tapılmadı:", cfg$labels %||% "NULL")))
  plotly::plot_ly(labels = pp$labels, values = pp$values,
    type = "pie", hole = 0.55, textinfo = "label+percent",
    insidetextfont = list(color = "#FFFFFF", family = "Fraunces"),
    marker = list(colors = PALETTE, line = list(color = "#FFFFFF", width = 2)),
    hovertemplate = paste0("<b>%{label}</b><br>", pp$val_name,
                           ": %{value:,.0f}<br>Pay: %{percent}<extra></extra>")
  ) %>% chart_layout(title = cfg$title) %>%
    plotly::layout(xaxis = list(visible = FALSE), yaxis = list(visible = FALSE))
}

chart_line <- function(df, cfg) {
  cfg <- .normalize_cfg(cfg)
  if (nrow(df) == 0) return(empty_chart("Məlumat yoxdur"))
  if (is.null(cfg$x) || !cfg$x %in% names(df) ||
      is.null(cfg$y) || !cfg$y %in% names(df)) {
    return(empty_chart(paste0("Line üçün sütun tapılmadı (x=", cfg$x %||% "?", ", y=", cfg$y %||% "?", ")")))
  }
  plotly::plot_ly(x = df[[cfg$x]], y = df[[cfg$y]], type = "scatter", mode = "lines+markers",
    line = list(color = PALETTE[1], width = 2.5, shape = "spline"),
    marker = list(color = PALETTE[2], size = 7, line = list(color = "#FFFFFF", width = 1)),
    hovertemplate = "<b>%{x}</b><br>%{y:,.2f}<extra></extra>"
  ) %>% chart_layout(title = cfg$title, xtitle = cfg$x, ytitle = cfg$y, showlegend = FALSE)
}

chart_scatter <- function(df, cfg) {
  cfg <- .normalize_cfg(cfg)
  if (nrow(df) == 0) return(empty_chart("Məlumat yoxdur"))
  if (is.null(cfg$x) || !cfg$x %in% names(df) ||
      is.null(cfg$y) || !cfg$y %in% names(df)) {
    return(empty_chart("Scatter üçün sütun tapılmadı"))
  }
  plotly::plot_ly(x = df[[cfg$x]], y = df[[cfg$y]],
    text = if (!is.null(cfg$text)) df[[cfg$text]] else NULL,
    type = "scatter", mode = "markers",
    marker = list(color = PALETTE[1], size = 10, opacity = 0.7,
                  line = list(color = "#8A2E0F", width = 0.5)),
    hovertemplate = "<b>%{text}</b><br>X: %{x:,.2f}<br>Y: %{y:,.2f}<extra></extra>"
  ) %>% chart_layout(title = cfg$title, xtitle = cfg$x, ytitle = cfg$y, showlegend = FALSE)
}

chart_grouped_bar <- function(df, cfg) {
  cfg <- .normalize_cfg(cfg)
  if (nrow(df) == 0) return(empty_chart("Məlumat yoxdur"))
  if (is.null(cfg$x) || !cfg$x %in% names(df) ||
      is.null(cfg$y) || !cfg$y %in% names(df)) {
    return(empty_chart("Grouped bar üçün sütun tapılmadı"))
  }
  plotly::plot_ly(x = df[[cfg$x]], y = df[[cfg$y]], type = "bar",
    color = df[[cfg$x]], colors = PALETTE,
    hovertemplate = paste0("<b>%{x}</b><br>", cfg$y, ": %{y:,.2f}<extra></extra>")
  ) %>% chart_layout(title = cfg$title, xtitle = cfg$x, ytitle = cfg$y, showlegend = FALSE)
}

chart_stacked_bar <- function(df, cfg) {
  cfg <- .normalize_cfg(cfg)
  if (nrow(df) == 0) return(empty_chart("Məlumat yoxdur"))
  cols <- cfg$cols
  if (is.null(cols) || !all(cols %in% names(df))) return(empty_chart("Stacked bar üçün sütunlar tapılmadı"))
  if (is.null(cfg$y) || !cfg$y %in% names(df)) return(empty_chart("Stacked bar üçün y sütunu tapılmadı"))
  totals <- rowSums(df[cols], na.rm = TRUE)
  ord <- order(totals); df <- df[ord, , drop = FALSE]
  y_lvl <- factor(df[[cfg$y]], levels = df[[cfg$y]])
  p <- plotly::plot_ly()
  for (i in seq_along(cols)) {
    p <- plotly::add_trace(p, x = df[[cols[i]]], y = y_lvl, type = "bar", orientation = "h",
      name = cols[i],
      marker = list(color = PALETTE[i], line = list(color = "#FFFFFF", width = 0.5)),
      hovertemplate = paste0("<b>%{y}</b><br>", cols[i], ": %{x:,.2f}<extra></extra>"))
  }
  p %>% plotly::layout(barmode = "stack") %>%
    chart_layout(title = cfg$title, xtitle = NULL, ytitle = NULL, showlegend = TRUE)
}

chart_stacked_bar_top <- function(df, cfg) {
  cfg <- .normalize_cfg(cfg); n <- cfg$n %||% 15
  if (is.null(cfg$cols) || !all(cfg$cols %in% names(df))) return(empty_chart("Stacked_top üçün sütunlar yox"))
  totals <- rowSums(df[cfg$cols], na.rm = TRUE)
  df <- df[order(-totals), , drop = FALSE]; df <- head(df, n)
  chart_stacked_bar(df, cfg)
}

chart_histogram <- function(df, cfg) chart_bar(df, cfg)

chart_pie_breakdown <- function(df, cfg) {
  cfg <- .normalize_cfg(cfg)
  if (nrow(df) == 0) return(empty_chart("Məlumat yoxdur"))
  if (is.null(cfg$cols) || !all(cfg$cols %in% names(df))) return(empty_chart("Pie_breakdown üçün sütunlar yox"))
  vals <- as.numeric(df[1, cfg$cols])
  plotly::plot_ly(labels = cfg$labels, values = vals, type = "pie", textinfo = "label+percent",
    insidetextfont = list(color = "#FFFFFF", family = "Fraunces"),
    marker = list(colors = PALETTE, line = list(color = "#FFFFFF", width = 2)),
    hovertemplate = "<b>%{label}</b><br>Məbləğ: %{value:,.2f}<br>Pay: %{percent}<extra></extra>"
  ) %>% chart_layout(title = cfg$title) %>%
    plotly::layout(xaxis = list(visible = FALSE), yaxis = list(visible = FALSE))
}

chart_kpi_summary <- function(df, cfg) {
  cfg <- .normalize_cfg(cfg)
  if (nrow(df) == 0) return(empty_chart("Məlumat yoxdur"))
  cols <- c("cemi_hesablanib","cemi_vergi","cemi_dsmf","cemi_issizlik",
            "cemi_tibbi","cemi_net","cemi_odenen")
  cols <- intersect(cols, names(df))
  if (length(cols) == 0) return(empty_chart("KPI sütunları tapılmadı"))
  vals <- as.numeric(df[1, cols])
  labs <- c(cemi_hesablanib = "Cəmi hesablanmış", cemi_vergi = "Gəlir vergisi",
            cemi_dsmf = "DSMF (3%)", cemi_issizlik = "İşsizlik (0.5%)",
            cemi_tibbi = "Tibbi (2%)", cemi_net = "Net əmək haqqı",
            cemi_odenen = "Bankla ödənən")[cols]
  ord <- order(vals)
  plotly::plot_ly(x = vals[ord], y = factor(labs[ord], levels = labs[ord]),
    type = "bar", orientation = "h",
    marker = list(color = PALETTE[seq_along(cols)][ord], line = list(color = "#FFFFFF", width = 1)),
    hovertemplate = "<b>%{y}</b><br>%{x:,.2f}<extra></extra>"
  ) %>% chart_layout(title = cfg$title, xtitle = NULL, ytitle = NULL, showlegend = FALSE)
}

chart_progress <- function(df, cfg) {
  cfg <- .normalize_cfg(cfg)
  if (nrow(df) == 0) return(empty_chart("Məlumat yoxdur"))
  if (is.null(cfg$pct) || !cfg$pct %in% names(df)) return(empty_chart("Progress üçün 'pct' yoxdur"))
  pct <- as.numeric(df[[cfg$pct]][1]); if (is.na(pct)) pct <- 0
  plotly::plot_ly(domain = list(x = c(0, 1), y = c(0, 1)),
    value = pct, type = "indicator", mode = "gauge+number",
    number = list(suffix = "%", font = list(family = "Fraunces", size = 48, color = "#1F2330")),
    gauge = list(axis = list(range = list(0, 100), tickfont = PLOTLY_FONT, tickcolor = "#5A6175"),
      bar = list(color = PALETTE[1], thickness = 0.6),
      bgcolor = "#FAF7F1", borderwidth = 1, bordercolor = "#E5DCC8",
      steps = list(list(range = c(0, 33), color = "#F4C9B5"),
                   list(range = c(33, 66), color = "#FFE3CC"),
                   list(range = c(66, 100), color = "#FFFFFF")))
  ) %>% chart_layout(title = cfg$title, showlegend = FALSE)
}

chart_profile <- function(profile_df, daily_df, cfg) {
  cfg <- .normalize_cfg(cfg)
  if (is.null(daily_df) || nrow(daily_df) == 0) {
    return(empty_chart("Bu işçi üçün günlük tabel qeydi yoxdur"))
  }
  plotly::plot_ly(x = daily_df$tarix, y = daily_df$saat,
    type = "scatter", mode = "lines+markers",
    line = list(color = PALETTE[1], width = 2, shape = "spline"),
    marker = list(color = PALETTE[2], size = 6),
    hovertemplate = "<b>%{x|%d.%m.%Y}</b><br>%{y} saat<extra></extra>"
  ) %>% chart_layout(title = cfg$title, xtitle = "Tarix", ytitle = "Saat", showlegend = FALSE)
}

#  ── Universal switch — xəta mesajları görünür, gizlədilmir
make_chart <- function(df, q, ...) {
  cfg <- q$chart_config
  tryCatch(
    switch(q$chart_type %||% "table_only",
      "bar"             = chart_bar(df, cfg),
      "hbar"            = chart_hbar(df, cfg),
      "hbar_top"        = chart_hbar_top(df, cfg),
      "pie"             = chart_pie(df, cfg),
      "donut"           = chart_donut(df, cfg),
      "line"            = chart_line(df, cfg),
      "scatter"         = chart_scatter(df, cfg),
      "histogram"       = chart_histogram(df, cfg),
      "grouped_bar"     = chart_grouped_bar(df, cfg),
      "stacked_bar"     = chart_stacked_bar(df, cfg),
      "stacked_bar_top" = chart_stacked_bar_top(df, cfg),
      "pie_breakdown"   = chart_pie_breakdown(df, cfg),
      "kpi_summary"     = chart_kpi_summary(df, cfg),
      "progress"        = chart_progress(df, cfg),
      "profile"         = chart_profile(df, list(...)$daily, cfg),
      "table_only"      = empty_chart(cfg$title %||% "Bu sorğu üçün qrafik nəzərdə tutulmayıb"),
      empty_chart(paste("Naməlum chart_type:", q$chart_type))
    ),
    error = function(e) {
      msg <- paste("Qrafik xətası:", conditionMessage(e))
      message("[charts.R] ", msg)
      empty_chart(msg)
    }
  )
}
