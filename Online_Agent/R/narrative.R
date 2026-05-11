# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online · AI cavab idarəsi (streaming + standard)
# ═══════════════════════════════════════════════════════════════

#  AI pipeline (sequential, status callbacks ilə)
run_ai_pipeline <- function(question, con, schema_prompt, narrative_prompt,
                             progress = NULL,
                             status_callback = NULL) {

  start_time <- Sys.time()
  results <- list(
    question = question,
    started  = start_time,
    phases   = list()
  )

  # ── Faza 1: NL → SQL ──
  if (!is.null(status_callback)) status_callback("📝 Sual SQL-ə çevrilir...")
  if (!is.null(progress)) progress$set(value = 0.2, message = "SQL yaradılır")

  nl <- tryCatch(
    nl_to_sql(question, schema_prompt),
    error = function(e) {
      stop(sprintf("SQL yaradıla bilmədi: %s", conditionMessage(e)))
    }
  )
  results$nl <- nl
  results$phases$nl2sql <- list(
    elapsed = as.numeric(difftime(Sys.time(), start_time, units = "secs")),
    input_tokens  = nl$api_meta$input_tokens,
    output_tokens = nl$api_meta$output_tokens
  )

  # ── Faza 2: SQL təhlükəsizlik ──
  if (!is.null(status_callback)) status_callback("🔐 SQL yoxlanılır...")
  if (!is.null(progress)) progress$set(value = 0.4, message = "Təhlükəsizlik yoxlanışı")

  safety <- is_safe_sql(nl$sql)
  if (!safety$ok) stop(sprintf("Təhlükəsizlik xətası: %s", safety$reason))

  # ── Faza 3: SQL icra ──
  if (!is.null(status_callback)) status_callback("⚡ Bazada axtarış...")
  if (!is.null(progress)) progress$set(value = 0.6, message = "Bazaya sorğu")

  query_start <- Sys.time()
  df <- tryCatch(
    DBI::dbGetQuery(con, nl$sql),
    error = function(e) stop(sprintf("SQL xətası: %s", conditionMessage(e)))
  )
  results$df <- df
  results$phases$query <- list(
    elapsed = as.numeric(difftime(Sys.time(), query_start, units = "secs")),
    rows = nrow(df)
  )

  results
}
