# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online · Claude API çağırışı (streaming dəstəyi ilə)
# ═══════════════════════════════════════════════════════════════

`%||%` <- function(a, b) if (is.null(a) || (length(a) == 1 && is.na(a))) b else a

#  Standart (qeyri-streaming) çağırış
call_claude <- function(messages, system_prompt = NULL,
                        max_tokens = 4096, temperature = 0.4) {
  load_env()

  api_key <- Sys.getenv("ANTHROPIC_API_KEY")
  model   <- Sys.getenv("ANTHROPIC_MODEL", "claude-sonnet-4-5")

  if (!nzchar(api_key)) stop("ANTHROPIC_API_KEY tapılmadı (.env-də)")

  body <- list(
    model       = model,
    max_tokens  = max_tokens,
    temperature = temperature,
    messages    = messages
  )
  if (!is.null(system_prompt)) body$system <- system_prompt

  start_time <- Sys.time()

  resp <- httr2::request("https://api.anthropic.com/v1/messages") |>
    httr2::req_headers(
      "x-api-key"         = api_key,
      "anthropic-version" = "2023-06-01",
      "content-type"      = "application/json"
    ) |>
    httr2::req_body_json(body) |>
    httr2::req_timeout(120) |>
    httr2::req_perform()

  elapsed <- as.numeric(difftime(Sys.time(), start_time, units = "secs"))

  json <- httr2::resp_body_json(resp)

  text <- ""
  if (length(json$content) > 0) {
    text <- paste(sapply(json$content, function(x) x$text %||% ""), collapse = "")
  }

  list(
    text          = text,
    model         = json$model %||% model,
    input_tokens  = json$usage$input_tokens %||% 0,
    output_tokens = json$usage$output_tokens %||% 0,
    elapsed_secs  = elapsed,
    raw           = json
  )
}

#  Streaming çağırışı — chunk-chunk verir
call_claude_stream <- function(messages, system_prompt = NULL,
                                max_tokens = 4096, temperature = 0.4,
                                callback = NULL) {
  load_env()

  api_key <- Sys.getenv("ANTHROPIC_API_KEY")
  model   <- Sys.getenv("ANTHROPIC_MODEL", "claude-sonnet-4-5")

  if (!nzchar(api_key)) stop("ANTHROPIC_API_KEY tapılmadı")

  body <- list(
    model       = model,
    max_tokens  = max_tokens,
    temperature = temperature,
    messages    = messages,
    stream      = TRUE
  )
  if (!is.null(system_prompt)) body$system <- system_prompt

  start_time <- Sys.time()
  accumulated <- ""
  input_tokens <- 0
  output_tokens <- 0

  httr2::request("https://api.anthropic.com/v1/messages") |>
    httr2::req_headers(
      "x-api-key"         = api_key,
      "anthropic-version" = "2023-06-01",
      "content-type"      = "application/json"
    ) |>
    httr2::req_body_json(body) |>
    httr2::req_timeout(180) |>
    httr2::req_perform_stream(
      callback = function(chunk_raw) {
        chunk_str <- rawToChar(chunk_raw)
        lines <- strsplit(chunk_str, "\n", fixed = TRUE)[[1]]
        for (line in lines) {
          if (startsWith(line, "data: ")) {
            data_str <- substring(line, 7)
            if (data_str == "[DONE]") next
            event <- tryCatch(jsonlite::fromJSON(data_str), error = function(e) NULL)
            if (is.null(event)) next

            if (!is.null(event$type) && event$type == "message_start") {
              input_tokens <<- event$message$usage$input_tokens %||% 0
            }

            if (!is.null(event$type) && event$type == "content_block_delta") {
              delta_text <- event$delta$text %||% ""
              if (nzchar(delta_text)) {
                accumulated <<- paste0(accumulated, delta_text)
                if (!is.null(callback)) {
                  callback(delta_text, accumulated)
                }
              }
            }

            if (!is.null(event$type) && event$type == "message_delta") {
              output_tokens <<- event$usage$output_tokens %||% output_tokens
            }
          }
        }
        TRUE
      },
      buffer_kb = 8
    )

  elapsed <- as.numeric(difftime(Sys.time(), start_time, units = "secs"))

  list(
    text          = accumulated,
    model         = model,
    input_tokens  = input_tokens,
    output_tokens = output_tokens,
    elapsed_secs  = elapsed
  )
}
