# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online · NL → SQL pipeline (streaming dəstəyi ilə)
# ═══════════════════════════════════════════════════════════════

#  JSON ekstrakt edici
extract_json <- function(text) {
  if (is.null(text) || !nzchar(text)) stop("AI cavabı boşdur")
  s <- text
  s <- gsub("^```(?:json)?\\s*", "", s, perl = TRUE)
  s <- gsub("\\s*```\\s*$", "", s, perl = TRUE)
  s <- trimws(s)
  open_b  <- regexpr("\\{", s)
  if (open_b < 1) stop("AI JSON qaytarmadı")
  close_b <- max(gregexpr("\\}", s)[[1]])
  if (close_b < open_b) stop("AI cavabı tamamlanmamış JSON-dur")
  substr(s, open_b, close_b)
}

#  nl_to_sql — sual → SQL
nl_to_sql <- function(user_question, schema_prompt) {
  if (!nzchar(trimws(user_question))) stop("Sual boşdur")

  messages <- list(list(role = "user", content = user_question))
  result   <- call_claude(
    messages,
    system_prompt = schema_prompt,
    max_tokens    = 2048,
    temperature   = 0
  )

  json_str <- extract_json(result$text)
  parsed   <- tryCatch(
    jsonlite::fromJSON(json_str, simplifyVector = TRUE),
    error = function(e) {
      stop(sprintf("AI JSON parse xətası: %s\nGələn cavab: %s",
                   conditionMessage(e), substr(result$text, 1, 200)))
    }
  )

  list(
    sql         = trimws(parsed$sql %||% ""),
    izah        = parsed$izah %||% "",
    chart_type  = parsed$chart_type %||% "table_only",
    chart_x     = parsed$chart_x %||% NULL,
    chart_y     = parsed$chart_y %||% NULL,
    chart_title = parsed$chart_title %||% "Nəticə",
    api_meta    = result
  )
}

#  Streaming variant — analiz cavabını hərf-hərf alır
analyze_results_stream <- function(question, df, narrative_prompt, callback = NULL) {
  if (is.null(df) || nrow(df) == 0) {
    return(list(text = "Nəticə boşdur — heç bir məlumat tapılmadı.",
                input_tokens = 0, output_tokens = 0, elapsed_secs = 0))
  }

  preview_df <- head(df, 25)
  preview_str <- paste(capture.output(print(preview_df, row.names = FALSE)),
                       collapse = "\n")

  num_cols <- names(df)[sapply(df, is.numeric)]
  stats_str <- ""
  if (length(num_cols) > 0) {
    stats <- lapply(num_cols, function(c) {
      v <- df[[c]]
      sprintf("%s: cəmi=%.2f, orta=%.2f, min=%.2f, max=%.2f",
              c, sum(v, na.rm = TRUE), mean(v, na.rm = TRUE),
              min(v, na.rm = TRUE), max(v, na.rm = TRUE))
    })
    stats_str <- paste0("\n\n## Statistik xülasə\n",
                        paste(stats, collapse = "\n"))
  }

  user_msg <- paste0(
    "## İstifadəçinin sualı\n", question,
    "\n\n## Sorğu nəticəsi (ilk 25 sətir, cəmi ", nrow(df), " sətir)\n```\n",
    preview_str, "\n```",
    stats_str
  )

  messages <- list(list(role = "user", content = user_msg))

  call_claude_stream(
    messages,
    system_prompt = narrative_prompt,
    max_tokens    = 3000,
    temperature   = 0.4,
    callback      = callback
  )
}
