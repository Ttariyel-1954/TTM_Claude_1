# ═══════════════════════════════════════════════════════════
# pipeline/R/visualizations/ayliq_analitika.R
# Aylıq əmək haqqı vizualizasiyaları (ggplot2)
# ═══════════════════════════════════════════════════════════

source(file.path(dirname(sys.frame(1)$ofile %||% "."), "..", "lib", "db_connect.R"))

suppressPackageStartupMessages({
  library(ggplot2)
  library(scales)
  library(dplyr)
})

# Editorial Finance theme
theme_editorial <- function() {
  theme_minimal(base_family = "DM Sans", base_size = 14) +
    theme(
      plot.title       = element_text(family = "Fraunces", size = 22, face = "bold",
                                       color = "#0A2540", margin = margin(b = 8)),
      plot.subtitle    = element_text(size = 14, color = "#486581", margin = margin(b = 20)),
      plot.background  = element_rect(fill = "#FAF7F2", color = NA),
      panel.background = element_rect(fill = "white", color = NA),
      panel.grid.major = element_line(color = "#E5D9BF", linetype = "dashed"),
      panel.grid.minor = element_blank(),
      axis.text        = element_text(size = 12, color = "#486581"),
      axis.title       = element_text(size = 13, color = "#243B53"),
      legend.position  = "top",
      legend.text      = element_text(size = 12),
      plot.margin      = margin(20, 30, 20, 30)
    )
}

# ─── Aylıq dinamika qrafiki ───
plot_ayliq_dinamika <- function(il = NULL) {
  sql <- "SELECT * FROM analytics.v_ayliq_emek_haqqi"
  if (!is.null(il)) sql <- paste0(sql, sprintf(" WHERE il = %d", il))
  sql <- paste0(sql, " ORDER BY il, ay")

  d <- db_query(sql)
  if (nrow(d) == 0) {
    message("Məlumat yoxdur")
    return(NULL)
  }

  d$donem <- factor(paste0(substr(d$ay_adi, 1, 3), " ", d$il),
                     levels = paste0(substr(d$ay_adi, 1, 3), " ", d$il))

  ggplot(d, aes(x = donem)) +
    geom_col(aes(y = umumi_brut, fill = "Brüt"), alpha = 0.85, width = 0.7) +
    geom_col(aes(y = umumi_net, fill = "Net"), alpha = 0.95, width = 0.5) +
    geom_line(aes(y = umumi_vergi, group = 1, color = "Vergi"),
              size = 1.2, linetype = "solid") +
    geom_point(aes(y = umumi_vergi, color = "Vergi"), size = 3) +
    scale_fill_manual(values = c("Brüt" = "#0A2540", "Net" = "#B45309")) +
    scale_color_manual(values = c("Vergi" = "#DC2626")) +
    scale_y_continuous(labels = label_number(big.mark = ",")) +
    labs(
      title    = "Aylıq Əmək Haqqı Dinamikası",
      subtitle = paste("Brüt, Net və Vergi göstəriciləri",
                        if (!is.null(il)) paste("·", il) else "· Bütün dövrlər"),
      x = NULL, y = NULL, fill = NULL, color = NULL
    ) +
    theme_editorial()
}

# ─── Vəzifə üzrə bölgü ───
plot_vezife_uzre <- function(il, ay) {
  d <- db_query("
    SELECT * FROM analytics.v_vezife_statistika
    WHERE il = $1 AND ay = $2 ORDER BY cemi_net DESC LIMIT 12
  ", list(il, ay))

  if (nrow(d) == 0) return(NULL)

  d$vezife <- factor(d$vezife, levels = rev(d$vezife))

  ggplot(d, aes(x = vezife, y = cemi_net)) +
    geom_col(fill = "#B45309", width = 0.7) +
    geom_text(aes(label = label_number(big.mark = ",")(cemi_net)),
              hjust = -0.1, size = 4, color = "#243B53", family = "JetBrains Mono") +
    coord_flip() +
    scale_y_continuous(labels = label_number(big.mark = ","),
                        expand = expansion(mult = c(0, 0.15))) +
    labs(title = "Top 12 Vəzifə Üzrə Net Əmək Haqqı",
         subtitle = sprintf("%d-%02d dövrü", il, ay),
         x = NULL, y = NULL) +
    theme_editorial()
}

# ─── Şəkil saxla ───
save_plot <- function(plot, filename, width = 12, height = 7) {
  out_dir <- file.path(.PROJECT_ROOT, "data", "exports")
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
  ggsave(file.path(out_dir, filename), plot,
         width = width, height = height, dpi = 150, bg = "#FAF7F2")
  message(sprintf("✅ Şəkil saxlanıldı: %s", filename))
}
