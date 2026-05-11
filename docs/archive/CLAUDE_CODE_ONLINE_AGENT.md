# 🤖 TTM_TAM Online Agent — Süni intellektli analitik sistem

> **Claude Code üçün tam tapşırıq sənədi**
> ARTI / Təlim Texnologiyaları Mərkəzi (TTM) · 2026
> Versiya 1.0

---

## 🎯 Tapşırığın xülasəsi

**Mövcud `~/Desktop/TTM_Claude_1/Offline_Agent/` interfeysini tam saxlamaqla** yeni online (AI-powered) variantını yarat: **`~/Desktop/TTM_Claude_1/Online_Agent/`**.

Bu yeni dashboard:
- **TTM_TAM_Claude** bazası ilə işləyir (4 ay, Yan-Apr 2026)
- **10 hazır click-able sual** sol paneldə
- **Sərbəst sual yazma** sahəsi (textarea)
- **Real-time streaming** — AI cavabı hərf-hərf yazılır
- **Token, vaxt, qiymət sayğacı** real vaxtda yenilənir
- **Geniş, hərtərəfli AI cavabları** (KPI, cədvəl, qrafik, izah, tövsiyə)

---

## 🔧 Mühit (Tariyels-MacBook-Pro)

```
İstifadəçi:        royatalibova
PostgreSQL:        17 (Apple Silicon)
R:                 4.x
Shell:             bash
DB:                TTM_TAM_Claude
Köhnə online_api:  ~/Desktop/TTM_claude/agents/online_api/ (REFERENCE — toxunma)
İşlək qovluq:      ~/Desktop/TTM_Claude_1/
```

---

## 📂 Yaradılacaq qovluq strukturu

```
~/Desktop/TTM_Claude_1/Online_Agent/   ← YENİ
├── app.R                              # Əsas Shiny tətbiqi
├── .env                               # Köhnə online_api-dən kopyalanır
├── .env.example                       # Şablon
├── .gitignore                         # .env qoruması
├── R/
│   ├── db.R                           # DB qoşulma + dövr siyahısı
│   ├── theme.R                        # Offline_Agent ilə eyni dizayn
│   ├── ui_helpers.R                   # Sidebar + header
│   ├── claude_api.R                   # Claude API çağırışı (köhnədən)
│   ├── nl2sql.R                       # NL → SQL pipeline (köhnədən)
│   ├── schema_context.R               # YENİ schema (4 ay üçün)
│   ├── sql_safety.R                   # SELECT-only filter
│   ├── pricing.R                      # Token qiymətləri
│   ├── ready_questions.R              # 10 hazır sual
│   ├── narrative.R                    # AI cavab analizi (genişləndirilmiş)
│   ├── stream_helpers.R               # Real-time streaming helper
│   └── server_helpers.R               # Server logic-i
├── www/
│   ├── styles.css                     # Offline_Agent-dən kopyalanmış + AI əlavələri
│   └── ai-stream.js                   # Streaming UI animasiyaları
├── logs/
└── start.sh                           # Port 4571
```

---

## 🛠️ ADDIM 1 — Qovluq və .env yarat

```bash
# 1. Yeni qovluq yarat
mkdir -p ~/Desktop/TTM_Claude_1/Online_Agent/{R,www,logs}
cd ~/Desktop/TTM_Claude_1/Online_Agent

# 2. .env-i köhnə layihədən kopyala
cp ~/Desktop/TTM_claude/agents/online_api/.env .env
cp ~/Desktop/TTM_claude/agents/online_api/.env.example .env.example

# 3. .env-də DB adını TTM_TAM_Claude-yə dəyiş
sed -i.bak 's/^DB_NAME=.*/DB_NAME=TTM_TAM_Claude/' .env

# 4. Port-u 4571-ə dəyiş
sed -i.bak 's/^APP_PORT=.*/APP_PORT=4571/' .env

# 5. Yoxla
cat .env

# 6. .gitignore yarat
cat > .gitignore <<'EOF'
.env
.Rhistory
.RData
.Ruserdata
logs/*.log
*.bak
EOF
```

---

## 🛠️ ADDIM 2 — `R/db.R` yarat

```r
# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online Agent — DB qoşulma katmanı
# ═══════════════════════════════════════════════════════════════

#  Ətraf mühit dəyişənlərini yüklə (.env)
load_env <- function(path = ".env") {
  if (!file.exists(path)) {
    warning(".env tapılmadı: ", path)
    return(invisible())
  }
  lines <- readLines(path, warn = FALSE)
  for (l in lines) {
    l <- trimws(l)
    if (!nzchar(l) || startsWith(l, "#")) next
    pos <- regexpr("=", l, fixed = TRUE)
    if (pos < 1) next
    key <- trimws(substr(l, 1, pos - 1))
    val <- trimws(substr(l, pos + 1, nchar(l)))
    val <- gsub('^["\']|["\']$', "", val)
    do.call(Sys.setenv, setNames(list(val), key))
  }
}

#  DB qoşulma yarat
ttm_connect <- function() {
  load_env()
  DBI::dbConnect(
    RPostgres::Postgres(),
    dbname   = Sys.getenv("DB_NAME", "TTM_TAM_Claude"),
    host     = Sys.getenv("DB_HOST", "localhost"),
    port     = as.integer(Sys.getenv("DB_PORT", "5432")),
    user     = Sys.getenv("DB_USER", "royatalibova"),
    password = Sys.getenv("DB_PASSWORD", ""),
    bigint   = "numeric"
  )
}

ttm_disconnect <- function(con) {
  if (!is.null(con) && DBI::dbIsValid(con)) {
    try(DBI::dbDisconnect(con), silent = TRUE)
  }
}

#  Mövcud dövrlərin siyahısı (sidebar dropdown-u üçün)
ttm_donemler <- function(con) {
  tryCatch({
    DBI::dbGetQuery(con, "
      SELECT id, il, ay, ay_adi, kvartal,
             ay_adi || ' ' || il AS gosterici
      FROM period.donem
      ORDER BY il DESC, ay DESC
    ")
  }, error = function(e) data.frame())
}

#  Kvartalların siyahısı
ttm_kvartallar <- function(con) {
  tryCatch({
    DBI::dbGetQuery(con, "
      SELECT DISTINCT il, kvartal,
             'Q' || kvartal || ' ' || il AS gosterici
      FROM period.donem
      ORDER BY il DESC, kvartal DESC
    ")
  }, error = function(e) data.frame())
}

#  Statistik xülasə (header üçün)
ttm_db_summary <- function(con) {
  tryCatch({
    list(
      iscci   = as.integer(DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM hr.iscci")$n),
      reyestr = as.integer(DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM hr.reyestr")$n),
      eh      = as.integer(DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM payroll.emek_haqqi")$n),
      tabel   = as.integer(DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM payroll.tabel_gunluk")$n),
      donem   = as.integer(DBI::dbGetQuery(con, "SELECT COUNT(*) AS n FROM period.donem")$n),
      online  = TRUE
    )
  }, error = function(e) {
    list(iscci = NA, reyestr = NA, eh = NA, tabel = NA, donem = NA,
         online = FALSE, error = conditionMessage(e))
  })
}
```

---

## 🛠️ ADDIM 3 — `R/theme.R` yarat (Offline_Agent ilə eyni)

Köhnə online_api `theme.R`-ı götür və ya doğrudan **Offline_Agent**-dən kopyala:

```bash
cp ~/Desktop/TTM_Claude_1/Offline_Agent/R/theme.R \
   ~/Desktop/TTM_Claude_1/Online_Agent/R/theme.R

cp ~/Desktop/TTM_Claude_1/Offline_Agent/www/styles.css \
   ~/Desktop/TTM_Claude_1/Online_Agent/www/styles.css
```

Bu, dizaynı eyni edir.

---

## 🛠️ ADDIM 4 — `R/claude_api.R` yarat

Köhnə online_api-dən köçür:

```bash
cp ~/Desktop/TTM_claude/agents/online_api/R/claude_api.R \
   ~/Desktop/TTM_Claude_1/Online_Agent/R/claude_api.R
```

Lakin əgər köhnə versiyada **streaming dəstəyi yoxdursa**, onu yenilə:

```r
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
#  callback(chunk_text, accumulated_text) hər chunk üçün çağrılır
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
  
  # SSE (Server-Sent Events) üçün httr2
  resp <- httr2::request("https://api.anthropic.com/v1/messages") |>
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
        # SSE event-ləri parça-parça gəlir
        lines <- strsplit(chunk_str, "\n", fixed = TRUE)[[1]]
        for (line in lines) {
          if (startsWith(line, "data: ")) {
            data_str <- substring(line, 7)
            if (data_str == "[DONE]") next
            event <- tryCatch(jsonlite::fromJSON(data_str), error = function(e) NULL)
            if (is.null(event)) next
            
            # message_start — token məlumatı
            if (!is.null(event$type) && event$type == "message_start") {
              input_tokens <<- event$message$usage$input_tokens %||% 0
            }
            
            # content_block_delta — yeni mətn parçası
            if (!is.null(event$type) && event$type == "content_block_delta") {
              delta_text <- event$delta$text %||% ""
              if (nzchar(delta_text)) {
                accumulated <<- paste0(accumulated, delta_text)
                if (!is.null(callback)) {
                  callback(delta_text, accumulated)
                }
              }
            }
            
            # message_delta — final usage
            if (!is.null(event$type) && event$type == "message_delta") {
              output_tokens <<- event$usage$output_tokens %||% output_tokens
            }
          }
        }
        TRUE  # davam et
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
```

---

## 🛠️ ADDIM 5 — `R/schema_context.R` yarat (4 ay üçün YENİ schema)

```r
# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online · Schema kontekst (Claude AI-yə verilir)
# ═══════════════════════════════════════════════════════════════

build_schema_prompt <- function() {
  paste(
"# TTM_TAM_Claude PostgreSQL bazasının schema təsviri",
"",
"Sən ARTI Təlim Texnologiyaları Mərkəzinin AI analitik agentisən.",
"İstifadəçinin Azərbaycan dilində verdiyi sualı PostgreSQL SELECT sorğusuna çevirməlisən.",
"",
"## Bazanın strukturu",
"",
"### period.donem (4 ay: Yanvar-Aprel 2026)",
"id, il, ay, ay_adi, kvartal, baslangic, son",
"Mövcud dövrlər: Yanvar (id varies), Fevral, Mart, Aprel - hər birinin id-si fərqlidir.",
"İstifadəçi 'Aprel' deyəndə → WHERE d.ay = 4",
"İstifadəçi 'Q1' və ya 'birinci kvartal' deyəndə → WHERE d.kvartal = 1",
"",
"### hr.iscci (master cədvəl, ~3300 işçi)",
"fin VARCHAR(7) PRIMARY KEY, ssn, tam_adi, dogum_tarixi, cinsi, telefon, email",
"",
"### hr.reyestr (müqavilələr, ay üzrə)",
"id, donem_id, fin, vezife_id, sened_tipi_id, muqavile_tipi_id, is_mekani_id,",
"muqavile_novu, sened_nomresi, daxilolma_tarixi, muqavile_statusu,",
"ayliq_emek_haqqi, olcu, ise_baslama_tarixi, muqavile_bitme_tarixi, etibarliliq_statusu",
"",
"### hr.tabel_aylik (aylıq tabel)",
"id, donem_id, fin, vezife_id, is_mekani_id, is_yeri, tam_adi,",
"is_gunu_sayi, mezuniyet_gunu, xestelik_gunu, digər_gunler, cemi_saat",
"",
"### payroll.emek_haqqi (əmək haqqı)",
"id, donem_id, fin, vezife_id, is_mekani_id, tam_adi, bank_kodu, hesab_nomresi,",
"tarif_emek_haqqi, is_gunu_sayi, isledigi_gun, saat_sayi,",
"brut_eh, musavi_eh, elave_eh, mukafat,",
"gelir_vergisi, isszedm, sosial_sigorta, tibbi_sigorta,",
"digər_tutulmalar, cemi_tutulmalar, net_eh",
"",
"### payroll.tabel_gunluk (günlük tabel)",
"id, donem_id, fin, is_mekani_id, tarix, status_kod, saat_sayi",
"",
"### ref.vezife (id, ad), ref.is_mekani (id, ad)",
"### ref.status_kod: İ (İşdə), M (Məzuniyyət), AM (Analıq mez.), X (Xəstəlik),",
"   GS (Gəlmədi), B (Bayram), İG (İstirahət), və s.",
"",
"## Vacib məsləhətlər",
"",
"1. **Cəmi əmək haqqı = brut_eh** (köhnə cemi_hesablanib yerinə)",
"2. **Net məbləğ = net_eh**",
"3. Hər zaman dövr seçimini yadda saxla — istifadəçi konkret ay deməsə də, varsayılan **ən son ay** (Aprel 2026, ay=4)",
"4. **JOIN** istifadə et — vezife_id → ref.vezife.ad, is_mekani_id → ref.is_mekani.ad",
"5. Yalnız **SELECT** yaz — INSERT/UPDATE/DELETE/DROP qadağandır",
"6. NULL yoxlamaları üçün **NULLIF** istifadə et (sıfıra bölmə üçün)",
"7. Pul məbləğlərini **ROUND(... ::numeric, 2)** ilə yuvarlaqlaşdır",
"8. Faiz hesabı: **ROUND((x/y*100)::numeric, 2)**",
"",
"## Cavab formatı (yalnız JSON, başqa heç nə!)",
"",
"```json",
'{',
'  "sql": "SELECT ...",',
'  "izah": "Bu sorğu nəyi göstərir (1-2 cümlə Azərbaycan dilində)",',
'  "chart_type": "bar | pie | line | table_only",',
'  "chart_x": "x-oxu sütun adı (yaxud null)",',
'  "chart_y": "y-oxu sütun adı (yaxud null)",',
'  "chart_title": "Qrafik başlığı"',
'}',
"```",
"",
"## NÜMUNƏLƏR",
"",
"**Sual:** Aprel 2026-da kim ən çox maaş alıb?",
"**Cavab:**",
'{"sql": "SELECT i.tam_adi, v.ad AS vezife, eh.net_eh FROM payroll.emek_haqqi eh JOIN hr.iscci i ON i.fin = eh.fin LEFT JOIN ref.vezife v ON v.id = eh.vezife_id JOIN period.donem d ON d.id = eh.donem_id WHERE d.il = 2026 AND d.ay = 4 ORDER BY eh.net_eh DESC LIMIT 20",',
' "izah": "Aprel 2026-da net maaşa görə top 20 işçi", "chart_type": "bar", "chart_x": "tam_adi", "chart_y": "net_eh", "chart_title": "Top 20 işçi - Aprel 2026"}',
sep = "\n"
  )
}

#  Cavab analizi üçün genişləndirilmiş prompt
build_narrative_prompt <- function() {
  paste(
"Sən TTM-nin AI analitik məsləhətçisisən. SQL nəticəsini Azərbaycan dilində dərinliklə təhlil et.",
"",
"## Cavabın strukturu (zəruri):",
"",
"### 🎯 Əsas tapıntı (1 abzas)",
"Ən vacib rəqəmi və mənasını qısa, lakon dildə.",
"",
"### 📋 Detallı təhlil (markdown cədvəl)",
"Aşağıdakı kimi cədvəl ver:",
"| Göstərici | Dəyər | Şərh |",
"|---|---|---|",
"",
"### 📊 Paylanma (ASCII bar chart)",
"Mütləq say və faizlərlə. Hər sətir 20 simvol uzunluğunda olmalıdır:",
"```",
"Kateqoriya A  ████████████░░░░░░░░  62.4% (1 234)",
"Kateqoriya B  ████░░░░░░░░░░░░░░░░  19.8% (392)",
"```",
"",
"### 💡 Vacib müşahidələr (3-5 bullet)",
"Trendlər, anomaliyalar, qiymətli detallar.",
"",
"### 🔍 Növbəti addım (1-2 sual)",
"İstifadəçinin sonra nə soruşa biləcəyi.",
"",
"## Format qaydaları",
"- Pul: '1 234,56 AZN' (Azərbaycan ayırıcılarla)",
"- Faiz: '15,11%'",
"- Sayı: '1 260' (boşluq ayrıcı)",
"- Tarix: '15 Aprel 2026'",
"- 250-500 söz arasında",
"- Markdown cədvəl və başlıqlardan istifadə et",
"- Birinci abzas hər zaman əsas rəqəmlə başla",
sep = "\n"
  )
}
```
---

## 🛠️ ADDIM 6 — `R/nl2sql.R` yarat

Köhnə online_api-dən köçür və **streaming dəstəyi əlavə et**:

```r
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
  
  # Datanın xülasəsini hazırla (AI üçün)
  preview_df <- head(df, 25)
  preview_str <- paste(capture.output(print(preview_df, row.names = FALSE)),
                       collapse = "\n")
  
  # Numeric statlar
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
```

---

## 🛠️ ADDIM 7 — `R/sql_safety.R` yarat

```bash
cp ~/Desktop/TTM_claude/agents/online_api/R/sql_safety.R \
   ~/Desktop/TTM_Claude_1/Online_Agent/R/sql_safety.R
```

Yaxud yenidən yaz:

```r
# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online · SQL təhlükəsizlik filtri
# ═══════════════════════════════════════════════════════════════

DANGEROUS_KEYWORDS <- c(
  "INSERT", "UPDATE", "DELETE", "DROP", "TRUNCATE", "ALTER",
  "CREATE", "GRANT", "REVOKE", "EXECUTE", "CALL", "MERGE",
  "COPY", "VACUUM", "REINDEX", "CLUSTER"
)

is_safe_sql <- function(sql) {
  if (is.null(sql) || !nzchar(sql)) return(list(ok = FALSE, reason = "Boş SQL"))
  
  s <- toupper(trimws(sql))
  s_clean <- gsub("--[^\n]*", "", s)
  s_clean <- gsub("/\\*.*?\\*/", "", s_clean, perl = TRUE)
  
  if (!grepl("^\\s*(WITH|SELECT)", s_clean)) {
    return(list(ok = FALSE, reason = "Yalnız SELECT və WITH sorğularına icazə var"))
  }
  
  # Çox sorğu varmı?
  semicolons <- gregexpr(";", s_clean, fixed = TRUE)[[1]]
  if (length(semicolons) > 0 && semicolons[1] > 0) {
    rest <- substring(s_clean, semicolons[1] + 1)
    if (nzchar(trimws(rest))) {
      return(list(ok = FALSE, reason = "Birdən çox sorğuya icazə yoxdur"))
    }
  }
  
  # Təhlükəli açar sözlər
  for (kw in DANGEROUS_KEYWORDS) {
    if (grepl(paste0("\\b", kw, "\\b"), s_clean, perl = TRUE)) {
      return(list(ok = FALSE, reason = sprintf("Qadağan açar söz: %s", kw)))
    }
  }
  
  list(ok = TRUE, reason = "OK")
}
```

---

## 🛠️ ADDIM 8 — `R/pricing.R` yarat

Köhnə online_api-dən köçür:

```bash
cp ~/Desktop/TTM_claude/agents/online_api/R/pricing.R \
   ~/Desktop/TTM_Claude_1/Online_Agent/R/pricing.R
```

---

## 🛠️ ADDIM 9 — `R/ready_questions.R` yarat (YENİ — 10 hazır sual)

```r
# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online · 10 hazır sual (sidebar üçün)
# ═══════════════════════════════════════════════════════════════

READY_QUESTIONS <- list(
  list(
    id = "rq01",
    icon = "💰",
    baslik = "Cəmi maaş statistikası",
    sual = "Aprel 2026-da bütün işçilərin cəmi brut, vergi, DSMF və net məbləğləri nə qədərdir? Vergi yükünün faizini də göstər."
  ),
  list(
    id = "rq02",
    icon = "🏆",
    baslik = "Top 20 maaşlı işçi",
    sual = "Aprel 2026-da net maaşı ən yüksək olan 20 işçinin tam adı, vəzifəsi və net məbləği nə qədərdir?"
  ),
  list(
    id = "rq03",
    icon = "👔",
    baslik = "Top 10 vəzifə",
    sual = "Hansı 10 vəzifədə orta net əmək haqqı ən yüksəkdir? İşçi sayı və orta məbləği göstər."
  ),
  list(
    id = "rq04",
    icon = "♀♂",
    baslik = "Cins üzrə maaş fərqi",
    sual = "Kişi və qadın işçilər arasında orta net əmək haqqı fərqi nə qədərdir? İşçi sayı, orta, medan, min və max-ı ver."
  ),
  list(
    id = "rq05",
    icon = "📈",
    baslik = "4 ay üzrə trend",
    sual = "Yanvar-Aprel 2026 üzrə hər ayda neçə işçi olub və cəmi maaş necə dəyişib? Trendi göstər."
  ),
  list(
    id = "rq06",
    icon = "🎂",
    baslik = "Yaş qrupları",
    sual = "İşçiləri yaş qruplarına böl: 25-dən az, 25-34, 35-44, 45-54, 55+. Hər qrupda işçi sayı və orta net maaşı."
  ),
  list(
    id = "rq07",
    icon = "🏛️",
    baslik = "Vergi və DSMF yükü",
    sual = "Aprel 2026-da vergi (14%), DSMF (3%), işsizlikdən sığorta (0.5%) və tibbi sığorta (2%) faktiki nə qədər tutulub?"
  ),
  list(
    id = "rq08",
    icon = "⏰",
    baslik = "Müqavilə bitmələri",
    sual = "Növbəti 90 gün ərzində hansı işçilərin müqaviləsi bitir? Adı, vəzifəsi və qalan günlər."
  ),
  list(
    id = "rq09",
    icon = "📅",
    baslik = "Q1 2026 kvartal hesabatı",
    sual = "2026-cı ilin 1-ci kvartalı (Yan, Fev, Mart) üçün aylar üzrə işçi sayı, brut, vergi, DSMF və net məbləğlər."
  ),
  list(
    id = "rq10",
    icon = "🤔",
    baslik = "Anomaliyalar",
    sual = "Bazada qeyri-adi məlumat varmı? Çox aşağı (50 AZN-dən az) və ya çox yüksək (5000+) maaşlar, doğum tarixi olmayanlar."
  )
)

#  ID → sual axtarışı
ready_question_lookup <- function(id) {
  for (q in READY_QUESTIONS) {
    if (q$id == id) return(q$sual)
  }
  NULL
}
```

---

## 🛠️ ADDIM 10 — `R/ui_helpers.R` yarat

```r
# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online · UI helper funksiyaları
# ═══════════════════════════════════════════════════════════════

#  Header — TTM_TAM brendi və DB statusu
ttm_head <- function() {
  tagList(
    tags$head(
      tags$link(rel = "stylesheet", href = "styles.css"),
      tags$script(src = "ai-stream.js"),
      tags$meta(charset = "UTF-8"),
      tags$title("TTM_TAM — Online AI Agent")
    )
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
```

---

## 🛠️ ADDIM 11 — `R/server_helpers.R` yarat

```r
# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online · Server köməkçi funksiyaları
# ═══════════════════════════════════════════════════════════════

#  Format
format_number <- function(x, digits = 2) {
  if (is.null(x) || is.na(x)) return("—")
  format(round(as.numeric(x), digits), big.mark = " ", decimal.mark = ",",
         nsmall = digits, scientific = FALSE, trim = TRUE)
}

format_int <- function(x) {
  if (is.null(x) || is.na(x)) return("—")
  format(as.integer(x), big.mark = " ", trim = TRUE)
}

format_secs <- function(x) {
  if (is.null(x) || is.na(x)) return("—")
  if (x < 60) sprintf("%.1fs", x) else sprintf("%dm %ds", as.integer(x / 60), as.integer(x %% 60))
}

#  KPI cards
kpi_cards_ui <- function(df) {
  if (is.null(df) || nrow(df) == 0) return(NULL)
  
  num_cols <- names(df)[sapply(df, is.numeric)]
  if (length(num_cols) == 0 || nrow(df) > 50) return(NULL)
  
  # Tək sətirli aqreqat olduqda kartlar göstər
  if (nrow(df) == 1 && length(num_cols) >= 2 && length(num_cols) <= 8) {
    cards <- lapply(num_cols, function(c) {
      div(class = "kpi-card",
        div(class = "kpi-label", toupper(gsub("_", " ", c))),
        div(class = "kpi-value", format_number(df[[c]][1]))
      )
    })
    return(div(class = "kpi-grid", cards))
  }
  NULL
}

#  Markdown render (marked.js ilə browser tərəfində)
markdown_block_ui <- function(md_text) {
  div(class = "narrative-card",
    div(class = "narrative-md",
      `data-markdown` = md_text,
      HTML(commonmark::markdown_html(md_text, extensions = c("table", "strikethrough")))
    )
  )
}
```

---

## 🛠️ ADDIM 12 — `R/narrative.R` yarat

```r
# ═══════════════════════════════════════════════════════════════
#  TTM_TAM Online · AI cavab idarəsi (streaming + standard)
# ═══════════════════════════════════════════════════════════════

#  Streaming üçün asinxron icra (future paketi)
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
```

---

## 🛠️ ADDIM 13 — `www/styles.css` (Offline_Agent + AI əlavələri)

`www/styles.css` faylının sonuna **AI üçün xüsusi stillər** əlavə et:

```css
/* ════════════════════════════════════════════════════════════════
   TTM_TAM Online — AI Streaming və UI əlavələri
════════════════════════════════════════════════════════════════ */

/* ── Sol panel — AI sidebar ── */
.ai-sidebar { padding: 1.2rem; }
.ai-section { margin-bottom: 1.2rem; }
.ai-section-title {
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.72rem;
  font-weight: 600;
  letter-spacing: 0.18em;
  color: rgba(255,255,255,0.5);
  margin-bottom: 0.8rem;
}

/* ── Hazır suallar siyahısı ── */
.ready-questions { display: flex; flex-direction: column; gap: 0.4rem; }
.ready-question {
  display: flex; align-items: center; gap: 0.6rem;
  padding: 0.6rem 0.8rem;
  background: rgba(255,255,255,0.03);
  border: 1px solid rgba(255,255,255,0.08);
  border-radius: 6px;
  color: rgba(255,255,255,0.85);
  text-decoration: none;
  font-size: 0.88rem;
  transition: all 0.18s;
  cursor: pointer;
}
.ready-question:hover {
  background: rgba(192,74,34,0.15);
  border-color: #C04A22;
  transform: translateX(2px);
  text-decoration: none;
}
.ready-question .rq-icon { font-size: 1.1rem; flex-shrink: 0; }
.ready-question .rq-text { flex: 1; }

/* ── Sərbəst sual textarea ── */
.free-question {
  background: rgba(255,255,255,0.05) !important;
  border: 1px solid rgba(255,255,255,0.15) !important;
  color: white !important;
  font-size: 0.9rem !important;
  font-family: 'Newsreader', Georgia, serif !important;
}
.free-question::placeholder { color: rgba(255,255,255,0.4); }
.free-question:focus {
  border-color: #C04A22 !important;
  box-shadow: 0 0 0 2px rgba(192,74,34,0.2) !important;
}

/* ── AI cavab kartı ── */
.ai-response {
  background: white;
  border-radius: 10px;
  padding: 1.5rem 1.8rem;
  margin: 1rem 0;
  box-shadow: 0 2px 10px rgba(0,0,0,0.05);
  border-left: 4px solid #355789;
}

/* ── Streaming göstərici ── */
.streaming-indicator {
  display: inline-flex; align-items: center; gap: 0.4rem;
  padding: 0.4rem 0.8rem;
  background: linear-gradient(90deg, #355789, #C04A22);
  color: white;
  border-radius: 4px;
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.78rem;
  letter-spacing: 0.05em;
  text-transform: uppercase;
  animation: pulse 1.5s ease-in-out infinite;
}
@keyframes pulse {
  0%, 100% { opacity: 1; }
  50% { opacity: 0.6; }
}

.streaming-cursor {
  display: inline-block;
  width: 2px; height: 1em;
  background: #355789;
  margin-left: 2px;
  animation: blink 0.8s infinite;
  vertical-align: text-bottom;
}
@keyframes blink {
  0%, 50% { opacity: 1; }
  51%, 100% { opacity: 0; }
}

/* ── Token/vaxt/qiymət panel ── */
.metrics-panel {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 0.8rem;
  background: #FAF6EF;
  border-radius: 6px;
  padding: 0.8rem 1rem;
  margin: 1rem 0;
  font-family: 'JetBrains Mono', monospace;
}
.metric-item { text-align: center; }
.metric-label {
  font-size: 0.68rem;
  letter-spacing: 0.1em;
  text-transform: uppercase;
  color: #888;
  margin-bottom: 0.2rem;
}
.metric-value {
  font-size: 1.1rem;
  font-weight: 600;
  color: #1a1a1a;
}
.metric-sub {
  font-size: 0.7rem;
  color: #888;
  margin-top: 0.1rem;
}

/* ── Faza progress ── */
.phase-list {
  list-style: none;
  padding: 0; margin: 0.8rem 0;
}
.phase-item {
  display: flex; align-items: center; gap: 0.5rem;
  padding: 0.4rem 0;
  font-size: 0.85rem;
  color: #555;
}
.phase-item.done { color: #2D7A3F; }
.phase-item.running { color: #355789; font-weight: 500; }
.phase-item .phase-icon { width: 18px; }
.phase-item.running .phase-icon { animation: spin 1s linear infinite; }
@keyframes spin { to { transform: rotate(360deg); } }

/* ── Markdown cədvəlləri (AI cavabında) ── */
.narrative-md table {
  width: 100%; border-collapse: collapse; margin: 1rem 0;
  font-size: 0.92rem;
}
.narrative-md table th {
  background: #355789; color: white;
  padding: 0.6rem 0.8rem; text-align: left;
  font-family: 'JetBrains Mono', monospace; font-size: 0.82rem;
}
.narrative-md table td {
  padding: 0.5rem 0.8rem; border-bottom: 1px solid #E5E0D5;
}
.narrative-md table tr:nth-child(even) { background: #FAF6EF; }
.narrative-md h2, .narrative-md h3 {
  font-family: 'Fraunces', serif;
  margin: 1.2rem 0 0.5rem;
  color: #1F2330;
}
.narrative-md code {
  font-family: 'JetBrains Mono', monospace;
  font-size: 0.85em;
  background: #F2EBDD;
  padding: 0.1em 0.3em;
  border-radius: 3px;
}
.narrative-md pre {
  background: #1E2128;
  color: #E8E5DC;
  padding: 1rem; border-radius: 6px;
  overflow-x: auto;
  font-size: 0.82rem;
}
```

---
## 🛠️ ADDIM 14 — `app.R` yarat (əsas Shiny tətbiqi)

```r
# ═══════════════════════════════════════════════════════════════════════
#  TTM_TAM Online — Süni intellektli analitik agent
#  R Shiny tətbiqi · PostgreSQL + Claude API + Streaming
# ═══════════════════════════════════════════════════════════════════════

Sys.setenv(TZ = "Asia/Baku")
options(encoding = "UTF-8", scipen = 999)

suppressPackageStartupMessages({
  library(shiny); library(bslib); library(DT); library(plotly)
  library(DBI); library(RPostgres); library(httr2); library(jsonlite)
  library(htmltools); library(commonmark); library(promises); library(future)
})

#  Asinxron işləmə üçün
plan(multisession, workers = 2)

#  ── Robust modul yükləyici ──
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

#  Schema və narrative promptları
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
    width = 380,
    padding = 0,
    gap = 0,
    sidebar_ai_picker()
  ),
  
  div(class = "main-content",
    
    # ── Üst başlıq + DB statistikası ──
    uiOutput("hdr_ui"),
    
    # ── Cari sualın göstəricisi ──
    conditionalPanel(
      condition = "output.has_question",
      div(class = "current-question-box",
        h3(class = "current-question-title",
           textOutput("current_question_label", inline = TRUE)),
        verbatimTextOutput("current_question_text")
      )
    ),
    
    # ── Streaming proses göstəricisi ──
    uiOutput("phase_progress_ui"),
    
    # ── KPI kartları ──
    uiOutput("kpi_cards_ui"),
    
    # ── Token/vaxt/qiymət sayğacı ──
    uiOutput("metrics_panel_ui"),
    
    # ── AI streaming cavabı ──
    uiOutput("ai_response_ui"),
    
    # ── Tab-lar ──
    conditionalPanel(
      condition = "output.has_data",
      navset_card_tab(
        id = "result_tabs",
        nav_panel("📋 Cədvəl", DT::DTOutput("result_table")),
        nav_panel("📊 Qrafik", plotly::plotlyOutput("result_chart", height = "500px")),
        nav_panel("💻 SQL",
          div(class = "sql-block",
            verbatimTextOutput("generated_sql")
          )
        )
      )
    )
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
      showNotification(paste("DB qoşulma xətası:", conditionMessage(e)),
                       type = "error", duration = 8)
      NULL
    })
    con(cn)
  })
  
  onSessionEnded(function() {
    cn <- isolate(con())
    ttm_disconnect(cn)
  })
  
  #  ── Reactive vəziyyətlər ──
  state <- reactiveValues(
    current_question = NULL,
    df = NULL,
    nl = NULL,
    ai_text = "",
    ai_streaming = FALSE,
    phases = list(),
    metrics = list(
      input_tokens = 0,
      output_tokens = 0,
      elapsed = 0,
      cost_usd = 0,
      cost_azn = 0,
      model = ""
    ),
    session_total = list(
      questions = 0,
      input_tokens = 0,
      output_tokens = 0,
      elapsed = 0,
      cost_usd = 0
    )
  )
  
  #  ── Hazır sualların click handler-i ──
  observe({
    for (q in READY_QUESTIONS) {
      local({
        qq <- q
        observeEvent(input[[paste0("ready_", qq$id)]], {
          updateTextAreaInput(session, "user_question", value = qq$sual)
          # Auto-trigger
          shinyjs::click("send_question") # Əgər shinyjs varsa
        }, ignoreInit = TRUE)
      })
    }
  })
  
  #  ── "Sual ver" düyməsinə basıldıqda ──
  observeEvent(input$send_question, {
    q_text <- trimws(input$user_question)
    if (!nzchar(q_text)) {
      showNotification("⚠ Suallı yazın", type = "warning")
      return()
    }
    
    cn <- con()
    if (is.null(cn)) {
      showNotification("⚠ Bazaya qoşulmaq mümkün deyil", type = "error")
      return()
    }
    
    # State sıfırla
    state$current_question <- q_text
    state$df <- NULL
    state$nl <- NULL
    state$ai_text <- ""
    state$ai_streaming <- TRUE
    state$phases <- list(
      list(name = "📝 Sual SQL-ə çevrilir", status = "running"),
      list(name = "🔐 Təhlükəsizlik yoxlanışı", status = "pending"),
      list(name = "⚡ Bazada axtarış", status = "pending"),
      list(name = "🤖 AI cavab analizi", status = "pending")
    )
    state$metrics$input_tokens  <- 0
    state$metrics$output_tokens <- 0
    state$metrics$elapsed       <- 0
    
    overall_start <- Sys.time()
    
    # ── Faza 1: NL → SQL ──
    nl <- tryCatch(
      nl_to_sql(q_text, SCHEMA_PROMPT),
      error = function(e) {
        showNotification(paste("SQL xətası:", conditionMessage(e)),
                         type = "error", duration = 8)
        NULL
      }
    )
    if (is.null(nl)) {
      state$ai_streaming <- FALSE
      return()
    }
    state$nl <- nl
    state$metrics$input_tokens  <- nl$api_meta$input_tokens
    state$metrics$output_tokens <- nl$api_meta$output_tokens
    state$metrics$model         <- nl$api_meta$model
    state$phases[[1]]$status <- "done"
    state$phases[[2]]$status <- "running"
    
    # ── Faza 2: Təhlükəsizlik ──
    safety <- is_safe_sql(nl$sql)
    if (!safety$ok) {
      showNotification(paste("⚠ SQL təhlükəsiz deyil:", safety$reason),
                       type = "error", duration = 8)
      state$ai_streaming <- FALSE
      return()
    }
    state$phases[[2]]$status <- "done"
    state$phases[[3]]$status <- "running"
    
    # ── Faza 3: SQL icra ──
    df <- tryCatch(
      DBI::dbGetQuery(cn, nl$sql),
      error = function(e) {
        showNotification(paste("DB xətası:", conditionMessage(e)),
                         type = "error", duration = 8)
        NULL
      }
    )
    if (is.null(df)) {
      state$ai_streaming <- FALSE
      return()
    }
    state$df <- df
    state$phases[[3]]$status <- "done"
    state$phases[[4]]$status <- "running"
    
    # ── Faza 4: AI analizi (streaming) ──
    # Sadəlik üçün non-streaming çağırıq, sonra streaming əlavə edə bilərik
    analysis <- tryCatch({
      preview_df <- head(df, 25)
      preview_str <- paste(capture.output(print(preview_df, row.names = FALSE)),
                           collapse = "\n")
      num_cols <- names(df)[sapply(df, is.numeric)]
      stats_str <- ""
      if (length(num_cols) > 0 && nrow(df) > 1) {
        stats <- lapply(num_cols, function(c) {
          v <- df[[c]]
          sprintf("%s: cəmi=%.2f, orta=%.2f, min=%.2f, max=%.2f",
                  c, sum(v, na.rm=TRUE), mean(v, na.rm=TRUE),
                  min(v, na.rm=TRUE), max(v, na.rm=TRUE))
        })
        stats_str <- paste0("\n\n## Statistik xülasə\n",
                            paste(stats, collapse = "\n"))
      }
      
      user_msg <- paste0(
        "## İstifadəçi sualı\n", q_text,
        "\n\n## SQL nəticəsi (ilk 25 sətir, cəmi ", nrow(df), ")\n```\n",
        preview_str, "\n```", stats_str
      )
      
      call_claude(
        list(list(role = "user", content = user_msg)),
        system_prompt = NARRATIVE_PROMPT,
        max_tokens = 3000,
        temperature = 0.4
      )
    }, error = function(e) {
      list(text = paste("AI analiz xətası:", conditionMessage(e)),
           input_tokens = 0, output_tokens = 0, elapsed_secs = 0)
    })
    
    state$ai_text <- analysis$text
    state$metrics$input_tokens  <- state$metrics$input_tokens + analysis$input_tokens
    state$metrics$output_tokens <- state$metrics$output_tokens + analysis$output_tokens
    state$phases[[4]]$status <- "done"
    
    # ── Yekun metrika ──
    state$metrics$elapsed <- as.numeric(difftime(Sys.time(), overall_start, units = "secs"))
    cost <- calculate_cost(state$metrics$model,
                           state$metrics$input_tokens,
                           state$metrics$output_tokens)
    state$metrics$cost_usd <- cost$usd
    state$metrics$cost_azn <- cost$azn
    
    # Sessiya cəmi
    state$session_total$questions     <- state$session_total$questions + 1
    state$session_total$input_tokens  <- state$session_total$input_tokens + state$metrics$input_tokens
    state$session_total$output_tokens <- state$session_total$output_tokens + state$metrics$output_tokens
    state$session_total$elapsed       <- state$session_total$elapsed + state$metrics$elapsed
    state$session_total$cost_usd      <- state$session_total$cost_usd + state$metrics$cost_usd
    
    state$ai_streaming <- FALSE
  })
  
  #  ── Output: cari sual başlığı ──
  output$has_question <- reactive(!is.null(state$current_question))
  outputOptions(output, "has_question", suspendWhenHidden = FALSE)
  
  output$has_data <- reactive(!is.null(state$df) && nrow(state$df) > 0)
  outputOptions(output, "has_data", suspendWhenHidden = FALSE)
  
  output$current_question_label <- renderText("Sualınız")
  output$current_question_text <- renderText({
    if (is.null(state$current_question)) "" else state$current_question
  })
  
  #  ── Header ──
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
  
  #  ── Faza progress ──
  output$phase_progress_ui <- renderUI({
    if (!state$ai_streaming || length(state$phases) == 0) return(NULL)
    
    div(class = "phase-progress-card",
      div(class = "streaming-indicator",
          icon("circle-notch", class = "fa-spin"),
          " Süni intellekt işləyir..."),
      tags$ul(class = "phase-list",
        lapply(state$phases, function(p) {
          tags$li(class = paste0("phase-item ", p$status),
            span(class = "phase-icon",
              if (p$status == "done") "✓"
              else if (p$status == "running") "◌"
              else "○"
            ),
            span(p$name)
          )
        })
      )
    )
  })
  
  #  ── KPI kartları ──
  output$kpi_cards_ui <- renderUI({
    if (is.null(state$df)) return(NULL)
    kpi_cards_ui(state$df)
  })
  
  #  ── Metrika paneli ──
  output$metrics_panel_ui <- renderUI({
    if (state$metrics$elapsed == 0 && !state$ai_streaming) return(NULL)
    
    cost <- calculate_cost(state$metrics$model %||% "claude-sonnet-4-5",
                          state$metrics$input_tokens,
                          state$metrics$output_tokens)
    
    div(class = "metrics-panel",
      div(class = "metric-item",
        div(class = "metric-label", "⏱ Vaxt"),
        div(class = "metric-value", format_secs(state$metrics$elapsed))
      ),
      div(class = "metric-item",
        div(class = "metric-label", "📥 Input"),
        div(class = "metric-value", format_int(state$metrics$input_tokens)),
        div(class = "metric-sub", "token")
      ),
      div(class = "metric-item",
        div(class = "metric-label", "📤 Output"),
        div(class = "metric-value", format_int(state$metrics$output_tokens)),
        div(class = "metric-sub", "token")
      ),
      div(class = "metric-item",
        div(class = "metric-label", "💰 Qiymət"),
        div(class = "metric-value", cost$formatted_usd),
        div(class = "metric-sub", cost$formatted_azn)
      )
    )
  })
  
  #  ── AI cavabı (markdown render) ──
  output$ai_response_ui <- renderUI({
    if (!nzchar(state$ai_text)) return(NULL)
    
    div(class = "ai-response",
      h3(style = "font-family: 'Fraunces', serif; font-style: italic; margin-bottom: 1rem;",
         "🤖 AI Cavabı"),
      markdown_block_ui(state$ai_text)
    )
  })
  
  #  ── Cədvəl ──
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
  
  #  ── Qrafik ──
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
  
  #  ── SQL göstərici ──
  output$generated_sql <- renderText({
    if (is.null(state$nl)) "" else state$nl$sql
  })
  
  #  ── Sessiya statistikası (sidebar) ──
  output$session_stats_ui <- renderUI({
    s <- state$session_total
    cost <- calculate_cost(state$metrics$model %||% "claude-sonnet-4-5",
                          s$input_tokens, s$output_tokens)
    
    div(class = "session-stats",
      div(class = "session-stat-row",
        span(class = "stat-label", "Suallar:"),
        span(class = "stat-value", s$questions)
      ),
      div(class = "session-stat-row",
        span(class = "stat-label", "Cəmi token:"),
        span(class = "stat-value", format_int(s$input_tokens + s$output_tokens))
      ),
      div(class = "session-stat-row",
        span(class = "stat-label", "Cəmi vaxt:"),
        span(class = "stat-value", format_secs(s$elapsed))
      ),
      div(class = "session-stat-row",
        span(class = "stat-label", "Cəmi qiymət:"),
        span(class = "stat-value", sprintf("$%.4f", s$cost_usd))
      )
    )
  })
}

shinyApp(ui, server)
```

---

## 🛠️ ADDIM 15 — `www/ai-stream.js` yarat

```javascript
// ═══════════════════════════════════════════════════════════════
//  TTM_TAM Online — Streaming UI animasiyaları
// ═══════════════════════════════════════════════════════════════

document.addEventListener('DOMContentLoaded', function() {
  console.log('[TTM_TAM Online] AI stream module loaded');
});

// Markdown renderer (server tərəfində commonmark işlədilir, bu fallback)
function renderMarkdown(text, target) {
  const el = document.querySelector(target);
  if (el && window.marked) {
    el.innerHTML = marked.parse(text);
  }
}

// Smooth scroll cavab kartına
function scrollToResponse() {
  const el = document.querySelector('.ai-response');
  if (el) {
    el.scrollIntoView({ behavior: 'smooth', block: 'start' });
  }
}
```

---

## 🛠️ ADDIM 16 — `start.sh` yarat

```bash
#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
#  TTM_TAM Online Agent — başladıcı
# ════════════════════════════════════════════════════════════════
set -e
APP_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$APP_DIR"

PORT="${TTM_PORT:-4571}"

# Köhnə proses öldür
lsof -ti:$PORT 2>/dev/null | xargs kill -9 2>/dev/null || true

clear
echo ""
echo "  ╔════════════════════════════════════════════════════════════╗"
echo "  ║   🤖 TTM_TAM — Online AI Analitik Agent                  ║"
echo "  ║   Claude API · Streaming · 4 ay (Yan-Apr 2026)            ║"
echo "  ╚════════════════════════════════════════════════════════════╝"
echo ""
echo "  📂 Qovluq:        $APP_DIR"
echo "  🌐 Brauzer:       http://localhost:$PORT"
echo "  🔑 .env:          $([ -f .env ] && echo '✓' || echo '✗ EKSIK')"
echo ""

# Lazımi paketlər
Rscript -e '
pkgs <- c("shiny", "bslib", "DT", "plotly", "DBI", "RPostgres",
          "httr2", "jsonlite", "htmltools", "commonmark",
          "promises", "future")
new <- pkgs[!pkgs %in% installed.packages()[,"Package"]]
if (length(new) > 0) {
  cat("📦 Quraşdırılır:", paste(new, collapse=", "), "\n")
  install.packages(new, repos="https://cloud.r-project.org", quiet=TRUE)
}
cat("✓ Bütün paketlər hazırdır\n")
'

exec Rscript -e "
setwd('$APP_DIR')
shiny::runApp(
  appDir = '$APP_DIR',
  port = $PORT,
  host = '127.0.0.1',
  launch.browser = TRUE
)
"
```

İcra icazəsi:

```bash
chmod +x ~/Desktop/TTM_Claude_1/Online_Agent/start.sh
```

---

## 🛠️ ADDIM 17 — Test

```bash
# 1. .env-də ANTHROPIC_API_KEY mövcuddurmu yoxla
grep ANTHROPIC_API_KEY ~/Desktop/TTM_Claude_1/Online_Agent/.env

# 2. DB qoşulması yoxla
psql -d TTM_TAM_Claude -c "SELECT COUNT(*) FROM payroll.emek_haqqi;"

# 3. R modullarının yüklənməsini yoxla
cd ~/Desktop/TTM_Claude_1/Online_Agent
Rscript -e '
for (f in list.files("R", "\\\\.R$", full.names=TRUE)) source(f, encoding="UTF-8")
cat("✓ Bütün modullar yükləndi\n")
cat("Hazır suallar:", length(READY_QUESTIONS), "\n")
cat("Schema prompt uzunluğu:", nchar(build_schema_prompt()), "\n")
'

# 4. Tətbiqi işə sal
~/Desktop/TTM_Claude_1/Online_Agent/start.sh
```

Brauzer **http://localhost:4571** açılır.

---

## ✅ Yoxlama meyarları

| Meyar | Test |
|-------|------|
| ✅ Sidebar-da TTM_TAM brendi | Sol yuxarı |
| ✅ 10 hazır sual click-able | Sidebar yuxarı |
| ✅ Sərbəst sual textarea | Sidebar orta |
| ✅ "Sual ver" mavi düymə | Textarea altı |
| ✅ Hazır suala klik avtomatik göndərir | Textarea dolur, sorğu başlayır |
| ✅ Faza progress göstərici | 4 mərhələ ardıcıl tıklanır |
| ✅ Token/vaxt/qiymət panel | 4 metrika real-time |
| ✅ AI cavabı markdown formatlı | Cədvəl, başlıqlar, emoji |
| ✅ Cədvəl/Qrafik/SQL tab-ları | Cavabdan sonra |
| ✅ Sessiya statistikası | Sidebar altda |

---

## 🆘 Problem həlli

| Problem | Həll |
|---------|------|
| `ANTHROPIC_API_KEY tapılmadı` | `.env`-də açar yoxdur |
| `httr2 not found` | `install.packages("httr2")` |
| Tab-lar görünmür | `www/styles.css`-də `.bslib-page-navbar > .navbar { display: none }` qaydası varmı? Şərhlə |
| AI cavabı boşdur | Network problemi və ya API limit; .env-də açar yoxla |
| `commonmark not found` | `install.packages("commonmark")` |

---

## 📝 README.md yarat

```markdown
# TTM_TAM Online Agent

Süni intellektli analitik dashboard — Claude API + PostgreSQL + R Shiny.

## İşə salmaq
```bash
./start.sh
```

Brauzer: http://localhost:4571

## Xüsusiyyətlər

- 10 hazır click-able sual
- Sərbəst sual yazma (təbii Azərbaycan dilində)
- Real-time progress göstəricisi (4 mərhələ)
- Token/vaxt/qiymət sayğacı (USD + AZN)
- Geniş AI analizi (markdown formatlı)
- Cədvəl, qrafik, SQL göstərici

## Tələblər

- R 4.x
- PostgreSQL 17 (TTM_TAM_Claude bazası)
- Anthropic API açarı (.env-də)

## Mənbələr

- Köhnə online_api: ~/Desktop/TTM_claude/agents/online_api/
- Yeni online: ~/Desktop/TTM_Claude_1/Online_Agent/
- Offline (analitik): ~/Desktop/TTM_Claude_1/Offline_Agent/
```

---

**Hazırlandı:** 2026 · ARTI · Təlim Texnologiyaları Mərkəzi (TTM)
