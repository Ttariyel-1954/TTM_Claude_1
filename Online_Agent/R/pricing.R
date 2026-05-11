#  ─────────────────────────────────────────────────────────────────────────────
#  TTM_Claude Online · Token qiymət hesablayıcısı (USD per 1M token)
#  ─────────────────────────────────────────────────────────────────────────────

PRICING <- list(
  # Claude 4.x ailəsi
  "claude-sonnet-4-5"  = list(input = 3.00,  output = 15.00, label = "Sonnet 4.5"),
  "claude-sonnet-4-6"  = list(input = 3.00,  output = 15.00, label = "Sonnet 4.6"),
  "claude-opus-4-7"    = list(input = 15.00, output = 75.00, label = "Opus 4.7"),
  "claude-haiku-4-5"   = list(input = 1.00,  output = 5.00,  label = "Haiku 4.5"),
  # 3.x backward
  "claude-sonnet-4-20250514" = list(input = 3.00,  output = 15.00, label = "Sonnet 4 (legacy)"),
  "claude-3-5-sonnet"  = list(input = 3.00,  output = 15.00, label = "Sonnet 3.5"),
  "claude-3-5-haiku"   = list(input = 0.80,  output = 4.00,  label = "Haiku 3.5"),
  "claude-3-opus"      = list(input = 15.00, output = 75.00, label = "Opus 3")
)

USD_TO_AZN <- 1.70

calculate_cost <- function(model, input_tokens = 0, output_tokens = 0) {
  p <- PRICING[[model]]
  if (is.null(p)) {
    # Tanınmayan model — Sonnet qiyməti ilə təxmin et
    p <- list(input = 3.00, output = 15.00, label = model)
  }
  cost_usd <- (input_tokens * p$input + output_tokens * p$output) / 1e6
  cost_azn <- cost_usd * USD_TO_AZN
  list(
    usd = cost_usd,
    azn = cost_azn,
    model_label = p$label,
    formatted_usd = sprintf("$%.4f", cost_usd),
    formatted_azn = sprintf("%.4f", cost_azn)
  )
}

model_label <- function(model) {
  p <- PRICING[[model]]
  if (is.null(p)) model else p$label
}
