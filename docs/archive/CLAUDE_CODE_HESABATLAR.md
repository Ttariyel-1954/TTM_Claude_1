# 📄 TTM_TAM_Claude — Rəsmi Hesabatlar Sistemi

> **Claude Code üçün tam tapşırıq sənədi**
> ARTI / Təlim Texnologiyaları Mərkəzi (TTM) · 2026
> Versiya 1.0

---

## 🎯 Tapşırığın xülasəsi

**Təlim Texnologiyaları Mərkəzi (TTM)** üçün Azərbaycan qanunvericiliyinə uyğun **6 rəsmi hesabat** sənədi yaratmaq sistemi qur. Hər hesabat həm **HTML5** (gözəl, brauzerdə baxış), həm də **PDF** (rəsmi imza, çap üçün) formatında olmalıdır.

### 6 hesabat növü

| # | Hesabat | Qanunvericilik |
|---|---------|----------------|
| 1 | DSMF Forma 1 (aylıq sosial sığorta) | Sosial sığorta haqqında qanun |
| 2 | Vergi Forma № 102 (gəlir vergisi) | Vergi Məcəlləsi 101 |
| 3 | ƏM 70 — 30 gün xəbərdarlıq | Əmək Məcəlləsi 70 |
| 4 | DSK Forma 1-Ə (statistika) | Dövlət Statistika |
| 5 | Kvartal hesabatı (Q1) | Maliyyə Nazirliyi |
| 6 | Yekun aylıq cəm (direktor imzalı) | Mühasibat uçotu 15 |

### İki istifadə yolu

| Yol | Necə |
|-----|------|
| **A — Komanda satırı** | `Rscript R/generate.R --ay 4 --il 2026 --hesabat hamisi` |
| **B — Dashboard inteqrasiyası** | Offline_Agent-də yeni "📄 Hesabatlar" tab |

---

## 📂 Yaradılacaq qovluq strukturu

```
~/Desktop/TTM_Claude_1/Hesabatlar/
├── R/
│   ├── generate.R              # Komanda satırı entry point
│   ├── reports.R               # 6 hesabatın funksiyaları
│   ├── pdf_render.R            # HTML → PDF (chromote)
│   └── helpers.R               # DB qoşulma, format funksiyaları
├── templates/
│   ├── _base.html              # Ortaq layout
│   ├── _styles.css             # Editorial dizayn + print
│   ├── dsmf_forma_1.html       # DSMF Forma 1
│   ├── vergi_forma_102.html    # Vergi Forma 102
│   ├── em_70_xeberdarliq.html  # ƏM 70
│   ├── dsk_forma_1e.html       # DSK 1-Ə
│   ├── kvartal_hesabati.html   # Kvartal
│   └── yekun_ayliq_cem.html    # Yekun
├── output/                     # Yaradılmış sənədlər
│   ├── 2026_01_Yanvar/
│   ├── 2026_02_Fevral/
│   ├── 2026_03_Mart/
│   ├── 2026_04_Aprel/
│   └── Q1_2026/
├── start_reports.command       # macOS double-click başladıcı
└── README.md
```

---

## 🔧 Mühit (Tariyels-MacBook-Pro)

```
İstifadəçi:        royatalibova
PostgreSQL:        17 (Homebrew, Apple Silicon)
Python:            3.14
R:                 4.x
Shell:             bash
DB superuser:      royatalibova (parolsuz)
DB:                TTM_TAM_Claude
İşlək qovluq:      ~/Desktop/TTM_Claude_1/
```

### Mövcud sistem

```
~/Desktop/TTM_Claude_1/
├── TTM_TAM_Claude/             # Əsas backend+frontend (toxunma)
└── Offline_Agent/               # R Shiny analitik dashboard
    ├── app.R
    ├── R/{db,queries,...}.R
    └── start.sh                 # port 4570
```

### Mövcud DB schema (xülasə)

| Cədvəl | Sütunlar (xülasə) |
|--------|-------------------|
| `payroll.emek_haqqi` | fin, donem_id, brut_eh, net_eh, gelir_vergisi, sosial_sigorta, isszedm, tibbi_sigorta, mukafat, cemi_tutulmalar |
| `hr.iscci` | fin, ssn, tam_adi, cinsi, dogum_tarixi |
| `hr.reyestr` | fin, donem_id, vezife_id, muqavile_bitme_tarixi, muqavile_statusu, ayliq_emek_haqqi |
| `hr.tabel_aylik` | fin, donem_id, is_gunu_sayi, mezuniyet_gunu, xestelik_gunu, cemi_saat |
| `period.donem` | id, il, ay, ay_adi, kvartal |
| `ref.vezife` | id, ad |

---

## 🛠️ ADDIM 1 — R paketləri quraşdır

```bash
Rscript -e '
pkgs <- c("DBI", "RPostgres", "glue", "stringr", "lubridate",
          "chromote", "pagedown", "htmltools", "fs", "optparse",
          "readr", "knitr", "rmarkdown")
new <- pkgs[!pkgs %in% installed.packages()[,"Package"]]
if (length(new) > 0) {
  install.packages(new, repos="https://cloud.r-project.org")
}
cat("✓ Bütün paketlər hazırdır\n")
'
```

---

## 🛠️ ADDIM 2 — Qovluq strukturu yarat

```bash
mkdir -p ~/Desktop/TTM_Claude_1/Hesabatlar/{R,templates,output}
cd ~/Desktop/TTM_Claude_1/Hesabatlar
```

---

## 🛠️ ADDIM 3 — `R/helpers.R` yarat

```r
# ═══════════════════════════════════════════════════════════════
#  TTM_TAM_Claude — Hesabat köməkçi funksiyaları
# ═══════════════════════════════════════════════════════════════

suppressPackageStartupMessages({
  library(DBI)
  library(RPostgres)
  library(glue)
  library(stringr)
  library(lubridate)
})

#  ── DB qoşulma ──
DB_CONFIG <- list(
  dbname = "TTM_TAM_Claude",
  host   = "localhost",
  port   = 5432,
  user   = "royatalibova"
)

ttm_connect <- function() {
  dbConnect(
    Postgres(),
    dbname = DB_CONFIG$dbname,
    host   = DB_CONFIG$host,
    port   = DB_CONFIG$port,
    user   = DB_CONFIG$user,
    bigint = "numeric"
  )
}

ttm_disconnect <- function(con) {
  if (!is.null(con) && dbIsValid(con)) try(dbDisconnect(con), silent = TRUE)
}

#  ── Format funksiyaları ──

# 1234567.89 → "1 234 567,89 AZN"
format_azn <- function(x, suffix = "AZN") {
  if (is.null(x) || is.na(x)) return("—")
  whole <- format(round(as.numeric(x), 2), big.mark = " ", decimal.mark = ",", 
                  nsmall = 2, scientific = FALSE, trim = TRUE)
  paste(whole, suffix)
}

# 1234 → "1 234"
format_int <- function(x) {
  if (is.null(x) || is.na(x)) return("—")
  format(as.integer(x), big.mark = " ", trim = TRUE)
}

# 0.1511 → "15,11%"
format_faiz <- function(x, digits = 2) {
  if (is.null(x) || is.na(x)) return("—")
  paste0(format(round(as.numeric(x), digits), decimal.mark = ",", nsmall = digits), "%")
}

# 2026-04-15 → "15 Aprel 2026"
format_tarix_az <- function(d) {
  if (is.null(d) || is.na(d)) return("—")
  d <- as.Date(d)
  aylar <- c("Yanvar","Fevral","Mart","Aprel","May","İyun",
             "İyul","Avqust","Sentyabr","Oktyabr","Noyabr","Dekabr")
  paste(format(d, "%d"), aylar[as.integer(format(d, "%m"))], format(d, "%Y"))
}

#  ── Dövr məlumatı al ──
get_donem <- function(con, il, ay) {
  res <- dbGetQuery(con, glue("
    SELECT id, il, ay, ay_adi, kvartal, baslangic, son
    FROM period.donem
    WHERE il = {il} AND ay = {ay}
  "))
  if (nrow(res) == 0) stop(glue("Dövr tapılmadı: {il}/{ay}"))
  as.list(res[1, ])
}

#  ── Kvartal məlumatı al ──
get_kvartal_donemler <- function(con, il, kvartal) {
  dbGetQuery(con, glue("
    SELECT id, ay, ay_adi
    FROM period.donem
    WHERE il = {il} AND kvartal = {kvartal}
    ORDER BY ay
  "))
}

#  ── Şablon doldur (sadə Mustache-stil) ──
fill_template <- function(template_path, vars) {
  tpl <- readr::read_file(template_path)
  for (nm in names(vars)) {
    pattern <- paste0("\\{\\{", nm, "\\}\\}")
    tpl <- gsub(pattern, as.character(vars[[nm]]), tpl, fixed = FALSE)
  }
  tpl
}

#  ── Çıxış qovluğu ──
get_output_dir <- function(il, ay = NULL, kvartal = NULL, base = "output") {
  if (!is.null(kvartal)) {
    dir_name <- glue("Q{kvartal}_{il}")
  } else {
    aylar <- c("Yanvar","Fevral","Mart","Aprel","May","İyun",
               "İyul","Avqust","Sentyabr","Oktyabr","Noyabr","Dekabr")
    dir_name <- glue("{il}_{sprintf('%02d', ay)}_{aylar[ay]}")
  }
  out <- file.path(base, dir_name)
  dir.create(out, showWarnings = FALSE, recursive = TRUE)
  out
}

#  ── Sənəd nömrəsi yarat (avtomatik) ──
generate_doc_number <- function(prefix, il, ay = NULL) {
  ts <- format(Sys.time(), "%Y%m%d-%H%M")
  if (!is.null(ay)) {
    glue("{prefix}-{il}/{sprintf('%02d', ay)}-{ts}")
  } else {
    glue("{prefix}-{il}-{ts}")
  }
}

cat("✓ helpers.R yükləndi\n")
```

---

## 🛠️ ADDIM 4 — `R/pdf_render.R` yarat

```r
# ═══════════════════════════════════════════════════════════════
#  TTM_TAM_Claude — HTML → PDF render
#  Chromote ilə (rəsmi keyfiyyət, A4, print styles)
# ═══════════════════════════════════════════════════════════════

suppressPackageStartupMessages({
  library(chromote)
  library(fs)
})

# HTML faylını PDF-ə çevirir
html_to_pdf <- function(html_path, pdf_path = NULL, 
                        paper = "A4", margin = 10) {
  if (is.null(pdf_path)) {
    pdf_path <- sub("\\.html?$", ".pdf", html_path, ignore.case = TRUE)
  }
  
  abs_html <- normalizePath(html_path, mustWork = TRUE)
  abs_pdf  <- normalizePath(pdf_path, mustWork = FALSE)
  
  message(glue::glue("📄 PDF yaradılır: {basename(pdf_path)}"))
  
  tryCatch({
    # pagedown::chrome_print() istifadə et (chromote daha sabitdir)
    pagedown::chrome_print(
      input = abs_html,
      output = abs_pdf,
      format = "pdf",
      options = list(
        paperWidth = 8.27,    # A4 inç
        paperHeight = 11.69,
        marginTop = margin / 25.4,
        marginBottom = margin / 25.4,
        marginLeft = margin / 25.4,
        marginRight = margin / 25.4,
        printBackground = TRUE,
        preferCSSPageSize = TRUE,
        scale = 1
      ),
      verbose = 0,
      timeout = 30
    )
    message(glue::glue("✓ PDF hazırdır: {abs_pdf}"))
    invisible(abs_pdf)
  }, error = function(e) {
    message(glue::glue("⚠ PDF yaradıla bilmədi: {conditionMessage(e)}"))
    message("   Yalnız HTML faylı yaradıldı.")
    NULL
  })
}

cat("✓ pdf_render.R yükləndi\n")
```

---

## 🛠️ ADDIM 5 — `R/reports.R` yarat (6 hesabat funksiyası)

```r
# ═══════════════════════════════════════════════════════════════
#  TTM_TAM_Claude — 6 rəsmi hesabat funksiyası
# ═══════════════════════════════════════════════════════════════

source("R/helpers.R")
source("R/pdf_render.R")

# Müəssisə məlumatı
TTM_INFO <- list(
  ad_qisa  = "TTM",
  ad_tam   = "Təlim Texnologiyaları Mərkəzi",
  parent   = "Azərbaycan Respublikası Təhsil İnstitutu (ARTI)",
  vohid    = "ARTI · TTM",
  unvan    = "Bakı şəhəri, Azərbaycan",
  vergi_id = "[VÖEN doldurmaq lazımdır]",
  email    = "[email]",
  telefon  = "[telefon]"
)

# ─────────────────────────────────────────────────────────────────
# HESABAT 1 — DSMF Forma 1 (aylıq)
# ─────────────────────────────────────────────────────────────────
report_dsmf_forma_1 <- function(con, il, ay, output_dir) {
  donem <- get_donem(con, il, ay)
  
  # Əsas məlumat
  esas <- dbGetQuery(con, glue("
    SELECT 
      COUNT(DISTINCT eh.fin)                       AS isci_sayi,
      ROUND(SUM(eh.brut_eh)::numeric, 2)           AS cemi_brut,
      ROUND(SUM(eh.sosial_sigorta)::numeric, 2)    AS dsmf_3_faiz,
      ROUND((SUM(eh.brut_eh) * 0.03)::numeric, 2)  AS gozlenilen,
      ROUND((SUM(eh.brut_eh) * 0.22)::numeric, 2)  AS isegoturen_22
    FROM payroll.emek_haqqi eh
    WHERE eh.donem_id = {donem$id}
  "))
  
  # Cins bölgüsü
  cins <- dbGetQuery(con, glue("
    SELECT 
      COALESCE(i.cinsi, 'göstərilməyib') AS cinsi,
      COUNT(DISTINCT eh.fin) AS isci_sayi,
      ROUND(SUM(eh.brut_eh)::numeric, 2) AS brut,
      ROUND(SUM(eh.sosial_sigorta)::numeric, 2) AS dsmf
    FROM payroll.emek_haqqi eh
    JOIN hr.iscci i ON i.fin = eh.fin
    WHERE eh.donem_id = {donem$id}
    GROUP BY i.cinsi
    ORDER BY isci_sayi DESC
  "))
  
  # Cins bölgü cədvəl HTML-i
  cins_rows <- paste(apply(cins, 1, function(r) {
    glue('<tr><td>{r["cinsi"]}</td>',
         '<td class="num">{format_int(r["isci_sayi"])}</td>',
         '<td class="num">{format_azn(r["brut"])}</td>',
         '<td class="num">{format_azn(r["dsmf"])}</td></tr>')
  }), collapse = "\n")
  
  # Şablon doldur
  vars <- list(
    sened_no       = generate_doc_number("DSMF1", il, ay),
    sened_tarixi   = format_tarix_az(Sys.Date()),
    hesabat_dovru  = glue("{donem$ay_adi} {il}"),
    muessise_ad    = TTM_INFO$ad_tam,
    parent         = TTM_INFO$parent,
    voen           = TTM_INFO$vergi_id,
    isci_sayi      = format_int(esas$isci_sayi),
    cemi_brut      = format_azn(esas$cemi_brut),
    dsmf_3         = format_azn(esas$dsmf_3_faiz),
    gozlenilen     = format_azn(esas$gozlenilen),
    isegoturen_22  = format_azn(esas$isegoturen_22),
    cins_satirlari = cins_rows
  )
  
  html <- fill_template("templates/dsmf_forma_1.html", vars)
  
  # Yaz
  fname <- glue("DSMF_Forma_1_{donem$ay_adi}_{il}")
  html_path <- file.path(output_dir, paste0(fname, ".html"))
  writeLines(html, html_path, useBytes = TRUE)
  message(glue("✓ HTML: {html_path}"))
  
  # PDF-ə çevir
  html_to_pdf(html_path)
  
  invisible(list(html = html_path, donem = donem, data = esas))
}

# ─────────────────────────────────────────────────────────────────
# HESABAT 2 — Vergi Forma № 102
# ─────────────────────────────────────────────────────────────────
report_vergi_forma_102 <- function(con, il, ay, output_dir) {
  donem <- get_donem(con, il, ay)
  
  # Vergi qrupları
  qruplar <- dbGetQuery(con, glue("
    WITH q AS (
      SELECT 
        eh.brut_eh, eh.gelir_vergisi,
        CASE 
          WHEN eh.brut_eh < 200    THEN '1. 0% qrup (< 200 AZN)'
          WHEN eh.brut_eh <= 2500  THEN '2. 14% qrup (200-2500)'
          ELSE                          '3. 14% qrup (2500+)'
        END AS qrup
      FROM payroll.emek_haqqi eh
      WHERE eh.donem_id = {donem$id} AND eh.brut_eh > 0
    )
    SELECT qrup, COUNT(*) AS isci_sayi,
      ROUND(SUM(brut_eh)::numeric, 2) AS cemi_brut,
      ROUND(SUM(gelir_vergisi)::numeric, 2) AS cemi_vergi,
      ROUND(AVG(gelir_vergisi)::numeric, 2) AS orta_vergi
    FROM q GROUP BY qrup ORDER BY qrup
  "))
  
  # Cəm
  yekun <- dbGetQuery(con, glue("
    SELECT COUNT(*) AS isci_sayi,
      ROUND(SUM(brut_eh)::numeric, 2) AS cemi_brut,
      ROUND(SUM(gelir_vergisi)::numeric, 2) AS cemi_vergi
    FROM payroll.emek_haqqi WHERE donem_id = {donem$id}
  "))
  
  qrup_rows <- paste(apply(qruplar, 1, function(r) {
    glue('<tr><td>{r["qrup"]}</td>',
         '<td class="num">{format_int(r["isci_sayi"])}</td>',
         '<td class="num">{format_azn(r["cemi_brut"])}</td>',
         '<td class="num">{format_azn(r["cemi_vergi"])}</td>',
         '<td class="num">{format_azn(r["orta_vergi"])}</td></tr>')
  }), collapse = "\n")
  
  vars <- list(
    sened_no       = generate_doc_number("V102", il, ay),
    sened_tarixi   = format_tarix_az(Sys.Date()),
    hesabat_dovru  = glue("{donem$ay_adi} {il}"),
    muessise_ad    = TTM_INFO$ad_tam,
    parent         = TTM_INFO$parent,
    voen           = TTM_INFO$vergi_id,
    qrup_satirlari = qrup_rows,
    yekun_isci     = format_int(yekun$isci_sayi),
    yekun_brut     = format_azn(yekun$cemi_brut),
    yekun_vergi    = format_azn(yekun$cemi_vergi)
  )
  
  html <- fill_template("templates/vergi_forma_102.html", vars)
  fname <- glue("Vergi_Forma_102_{donem$ay_adi}_{il}")
  html_path <- file.path(output_dir, paste0(fname, ".html"))
  writeLines(html, html_path, useBytes = TRUE)
  message(glue("✓ HTML: {html_path}"))
  html_to_pdf(html_path)
  invisible(list(html = html_path, donem = donem))
}

# ─────────────────────────────────────────────────────────────────
# HESABAT 3 — ƏM 70 — 30 gün xəbərdarlıq
# ─────────────────────────────────────────────────────────────────
report_em_70 <- function(con, il, ay, output_dir) {
  donem <- get_donem(con, il, ay)
  
  isciler <- dbGetQuery(con, glue("
    SELECT 
      r.fin, i.tam_adi, v.ad AS vezife,
      r.muqavile_bitme_tarixi,
      (r.muqavile_bitme_tarixi - CURRENT_DATE) AS qalan_gun,
      (r.muqavile_bitme_tarixi - INTERVAL '30 days')::date AS xeberdarliq_tarixi
    FROM hr.reyestr r
    JOIN hr.iscci i ON i.fin = r.fin
    LEFT JOIN ref.vezife v ON v.id = r.vezife_id
    WHERE r.donem_id = {donem$id}
      AND r.muqavile_bitme_tarixi BETWEEN CURRENT_DATE 
                                      AND CURRENT_DATE + INTERVAL '60 days'
    ORDER BY r.muqavile_bitme_tarixi ASC
  "))
  
  if (nrow(isciler) == 0) {
    isciler <- data.frame(
      fin = "—", tam_adi = "Bu dövrdə müqavilə bitməsi yoxdur",
      vezife = "—", muqavile_bitme_tarixi = NA, 
      qalan_gun = NA, xeberdarliq_tarixi = NA
    )
  }
  
  rows <- paste(apply(isciler, 1, function(r) {
    glue('<tr><td>{r["fin"]}</td>',
         '<td>{r["tam_adi"]}</td>',
         '<td>{r["vezife"]}</td>',
         '<td>{format_tarix_az(r["muqavile_bitme_tarixi"])}</td>',
         '<td class="num">{r["qalan_gun"]}</td>',
         '<td>{format_tarix_az(r["xeberdarliq_tarixi"])}</td></tr>')
  }), collapse = "\n")
  
  vars <- list(
    sened_no       = generate_doc_number("EM70", il, ay),
    sened_tarixi   = format_tarix_az(Sys.Date()),
    hesabat_dovru  = glue("{donem$ay_adi} {il}"),
    muessise_ad    = TTM_INFO$ad_tam,
    parent         = TTM_INFO$parent,
    isci_sayi      = format_int(nrow(isciler)),
    isci_satirlari = rows
  )
  
  html <- fill_template("templates/em_70_xeberdarliq.html", vars)
  fname <- glue("EM_70_Xeberdarliq_{donem$ay_adi}_{il}")
  html_path <- file.path(output_dir, paste0(fname, ".html"))
  writeLines(html, html_path, useBytes = TRUE)
  message(glue("✓ HTML: {html_path}"))
  html_to_pdf(html_path)
  invisible(list(html = html_path, donem = donem))
}

# ─────────────────────────────────────────────────────────────────
# HESABAT 4 — DSK Forma 1-Ə
# ─────────────────────────────────────────────────────────────────
report_dsk_forma_1e <- function(con, il, ay, output_dir) {
  donem <- get_donem(con, il, ay)
  
  esas <- dbGetQuery(con, glue("
    SELECT 
      COUNT(DISTINCT eh.fin)                        AS orta_isci,
      ROUND(SUM(eh.brut_eh)::numeric, 2)            AS eh_fondu,
      ROUND(AVG(eh.brut_eh)::numeric, 2)            AS orta_brut,
      ROUND(AVG(eh.net_eh)::numeric, 2)             AS orta_net,
      COUNT(*) FILTER (WHERE i.cinsi = 'qadın')     AS qadin,
      COUNT(*) FILTER (WHERE i.cinsi = 'kişi')      AS kisi
    FROM payroll.emek_haqqi eh
    JOIN hr.iscci i ON i.fin = eh.fin
    WHERE eh.donem_id = {donem$id}
  "))
  
  vezifeler <- dbGetQuery(con, glue("
    SELECT v.ad AS vezife,
      COUNT(DISTINCT eh.fin) AS isci,
      ROUND(SUM(eh.brut_eh)::numeric, 2) AS cemi_brut,
      ROUND(AVG(eh.brut_eh)::numeric, 2) AS orta_brut
    FROM payroll.emek_haqqi eh
    JOIN ref.vezife v ON v.id = eh.vezife_id
    WHERE eh.donem_id = {donem$id}
    GROUP BY v.ad ORDER BY isci DESC LIMIT 20
  "))
  
  vez_rows <- paste(apply(vezifeler, 1, function(r) {
    glue('<tr><td>{r["vezife"]}</td>',
         '<td class="num">{format_int(r["isci"])}</td>',
         '<td class="num">{format_azn(r["cemi_brut"])}</td>',
         '<td class="num">{format_azn(r["orta_brut"])}</td></tr>')
  }), collapse = "\n")
  
  vars <- list(
    sened_no       = generate_doc_number("DSK1E", il, ay),
    sened_tarixi   = format_tarix_az(Sys.Date()),
    hesabat_dovru  = glue("{donem$ay_adi} {il}"),
    muessise_ad    = TTM_INFO$ad_tam,
    parent         = TTM_INFO$parent,
    orta_isci      = format_int(esas$orta_isci),
    qadin_say      = format_int(esas$qadin),
    kisi_say       = format_int(esas$kisi),
    eh_fondu       = format_azn(esas$eh_fondu),
    orta_brut      = format_azn(esas$orta_brut),
    orta_net       = format_azn(esas$orta_net),
    vezife_satirlari = vez_rows
  )
  
  html <- fill_template("templates/dsk_forma_1e.html", vars)
  fname <- glue("DSK_Forma_1E_{donem$ay_adi}_{il}")
  html_path <- file.path(output_dir, paste0(fname, ".html"))
  writeLines(html, html_path, useBytes = TRUE)
  message(glue("✓ HTML: {html_path}"))
  html_to_pdf(html_path)
  invisible(list(html = html_path, donem = donem))
}

# ─────────────────────────────────────────────────────────────────
# HESABAT 5 — Kvartal hesabatı
# ─────────────────────────────────────────────────────────────────
report_kvartal <- function(con, il, kvartal, output_dir) {
  aylar <- get_kvartal_donemler(con, il, kvartal)
  if (nrow(aylar) == 0) stop(glue("Kvartal məlumatı yoxdur: Q{kvartal} {il}"))
  
  aylar_data <- dbGetQuery(con, glue("
    SELECT d.ay_adi, d.ay,
      COUNT(DISTINCT eh.fin) AS isci,
      ROUND(SUM(eh.brut_eh)::numeric, 2)         AS brut,
      ROUND(SUM(eh.gelir_vergisi)::numeric, 2)   AS vergi,
      ROUND(SUM(eh.sosial_sigorta)::numeric, 2)  AS dsmf,
      ROUND(SUM(eh.net_eh)::numeric, 2)          AS net
    FROM payroll.emek_haqqi eh
    JOIN period.donem d ON d.id = eh.donem_id
    WHERE d.il = {il} AND d.kvartal = {kvartal}
    GROUP BY d.ay_adi, d.ay ORDER BY d.ay
  "))
  
  yekun <- dbGetQuery(con, glue("
    SELECT COUNT(DISTINCT eh.fin) AS isci,
      ROUND(SUM(eh.brut_eh)::numeric, 2)         AS brut,
      ROUND(SUM(eh.gelir_vergisi)::numeric, 2)   AS vergi,
      ROUND(SUM(eh.sosial_sigorta)::numeric, 2)  AS dsmf,
      ROUND(SUM(eh.net_eh)::numeric, 2)          AS net
    FROM payroll.emek_haqqi eh
    JOIN period.donem d ON d.id = eh.donem_id
    WHERE d.il = {il} AND d.kvartal = {kvartal}
  "))
  
  ay_rows <- paste(apply(aylar_data, 1, function(r) {
    glue('<tr><td>{r["ay_adi"]}</td>',
         '<td class="num">{format_int(r["isci"])}</td>',
         '<td class="num">{format_azn(r["brut"])}</td>',
         '<td class="num">{format_azn(r["vergi"])}</td>',
         '<td class="num">{format_azn(r["dsmf"])}</td>',
         '<td class="num">{format_azn(r["net"])}</td></tr>')
  }), collapse = "\n")
  
  vars <- list(
    sened_no       = generate_doc_number(glue("Q{kvartal}"), il),
    sened_tarixi   = format_tarix_az(Sys.Date()),
    kvartal_no     = paste0("Q", kvartal),
    il             = il,
    muessise_ad    = TTM_INFO$ad_tam,
    parent         = TTM_INFO$parent,
    ay_satirlari   = ay_rows,
    yekun_isci     = format_int(yekun$isci),
    yekun_brut     = format_azn(yekun$brut),
    yekun_vergi    = format_azn(yekun$vergi),
    yekun_dsmf     = format_azn(yekun$dsmf),
    yekun_net      = format_azn(yekun$net)
  )
  
  html <- fill_template("templates/kvartal_hesabati.html", vars)
  fname <- glue("Kvartal_Q{kvartal}_{il}")
  html_path <- file.path(output_dir, paste0(fname, ".html"))
  writeLines(html, html_path, useBytes = TRUE)
  message(glue("✓ HTML: {html_path}"))
  html_to_pdf(html_path)
  invisible(list(html = html_path, kvartal = kvartal))
}

# ─────────────────────────────────────────────────────────────────
# HESABAT 6 — Yekun aylıq cəm (direktor imzası)
# ─────────────────────────────────────────────────────────────────
report_yekun <- function(con, il, ay, output_dir) {
  donem <- get_donem(con, il, ay)
  
  yekun <- dbGetQuery(con, glue("
    SELECT 
      COUNT(DISTINCT eh.fin) AS umumi_isci,
      COUNT(DISTINCT eh.fin) FILTER (WHERE i.cinsi = 'qadın') AS qadin,
      COUNT(DISTINCT eh.fin) FILTER (WHERE i.cinsi = 'kişi') AS kisi,
      ROUND(SUM(eh.brut_eh)::numeric, 2)               AS brut_cemi,
      ROUND(SUM(eh.tarif_emek_haqqi)::numeric, 2)      AS tarif_cemi,
      ROUND(SUM(eh.mukafat)::numeric, 2)               AS mukafat_cemi,
      ROUND(SUM(eh.gelir_vergisi)::numeric, 2)         AS vergi,
      ROUND(SUM(eh.sosial_sigorta)::numeric, 2)        AS dsmf,
      ROUND(SUM(eh.isszedm)::numeric, 2)               AS issizlik,
      ROUND(SUM(eh.tibbi_sigorta)::numeric, 2)         AS tibbi,
      ROUND(SUM(eh.cemi_tutulmalar)::numeric, 2)       AS cemi_tutulma,
      ROUND(SUM(eh.net_eh)::numeric, 2)                AS net_odenis
    FROM payroll.emek_haqqi eh
    JOIN hr.iscci i ON i.fin = eh.fin
    WHERE eh.donem_id = {donem$id}
  "))
  
  vars <- list(
    sened_no       = generate_doc_number("YEKUN", il, ay),
    sened_tarixi   = format_tarix_az(Sys.Date()),
    hesabat_dovru  = glue("{donem$ay_adi} {il}"),
    muessise_ad    = TTM_INFO$ad_tam,
    parent         = TTM_INFO$parent,
    umumi_isci     = format_int(yekun$umumi_isci),
    qadin          = format_int(yekun$qadin),
    kisi           = format_int(yekun$kisi),
    brut_cemi      = format_azn(yekun$brut_cemi),
    tarif_cemi     = format_azn(yekun$tarif_cemi),
    mukafat_cemi   = format_azn(yekun$mukafat_cemi),
    vergi          = format_azn(yekun$vergi),
    dsmf           = format_azn(yekun$dsmf),
    issizlik       = format_azn(yekun$issizlik),
    tibbi          = format_azn(yekun$tibbi),
    cemi_tutulma   = format_azn(yekun$cemi_tutulma),
    net_odenis     = format_azn(yekun$net_odenis)
  )
  
  html <- fill_template("templates/yekun_ayliq_cem.html", vars)
  fname <- glue("Yekun_Ayliq_Cem_{donem$ay_adi}_{il}")
  html_path <- file.path(output_dir, paste0(fname, ".html"))
  writeLines(html, html_path, useBytes = TRUE)
  message(glue("✓ HTML: {html_path}"))
  html_to_pdf(html_path)
  invisible(list(html = html_path, donem = donem))
}

# ─────────────────────────────────────────────────────────────────
# Index.html — bütün hesabatlara link
# ─────────────────────────────────────────────────────────────────
generate_index <- function(output_dir, hesabat_label) {
  files <- list.files(output_dir, pattern = "\\.html?$", full.names = FALSE)
  files <- files[files != "Index.html"]
  
  cards <- paste(sapply(files, function(f) {
    pdf_f <- sub("\\.html?$", ".pdf", f)
    has_pdf <- file.exists(file.path(output_dir, pdf_f))
    glue('
      <div class="card">
        <h3>{tools::file_path_sans_ext(f)}</h3>
        <p>
          <a href="{f}" class="btn btn-primary">📄 HTML aç</a>
          {if (has_pdf) glue("<a href=\"{pdf_f}\" class=\"btn btn-secondary\">📕 PDF yüklə</a>") else ""}
        </p>
      </div>
    ')
  }), collapse = "\n")
  
  index_html <- glue('
<!DOCTYPE html>
<html lang="az">
<head>
<meta charset="UTF-8">
<title>{hesabat_label} — TTM Hesabatları</title>
<style>
body {{ font-family: -apple-system, system-ui, sans-serif; max-width: 900px; margin: 2rem auto; padding: 2rem; background: #FAF6EF; color: #1F2330; }}
h1 {{ font-family: Georgia, serif; font-size: 2.4rem; font-weight: 350; font-style: italic; }}
.subtitle {{ color: #4A5060; margin-bottom: 2rem; }}
.cards {{ display: grid; gap: 1rem; grid-template-columns: 1fr; }}
.card {{ background: white; padding: 1.5rem; border-radius: 8px; box-shadow: 0 2px 6px rgba(0,0,0,0.08); border-left: 4px solid #C04A22; }}
.card h3 {{ margin: 0 0 0.8rem; font-family: Georgia, serif; font-size: 1.2rem; }}
.btn {{ display: inline-block; padding: 0.5rem 1rem; border-radius: 6px; text-decoration: none; font-size: 0.9rem; margin-right: 0.5rem; }}
.btn-primary {{ background: #355789; color: white; }}
.btn-secondary {{ background: #C04A22; color: white; }}
.btn:hover {{ opacity: 0.85; }}
footer {{ margin-top: 3rem; text-align: center; color: #8A8E9C; font-size: 0.85rem; }}
</style>
</head>
<body>
<h1>📄 TTM Hesabatları</h1>
<p class="subtitle">{hesabat_label} · {nrow(data.frame(f=files))} sənəd</p>
<div class="cards">
{cards}
</div>
<footer>Təlim Texnologiyaları Mərkəzi · ARTI · {format(Sys.Date(), "%Y")}</footer>
</body>
</html>
  ')
  
  writeLines(index_html, file.path(output_dir, "Index.html"))
  message(glue("✓ Index: {file.path(output_dir, 'Index.html')}"))
}

cat("✓ reports.R yükləndi (6 hesabat funksiyası)\n")
```
---

## 🛠️ ADDIM 6 — `R/generate.R` yarat (komanda satırı entry point)

```r
#!/usr/bin/env Rscript
# ═══════════════════════════════════════════════════════════════
#  TTM_TAM_Claude — Hesabat generator (komanda satırı)
#  
#  İstifadəsi:
#    Rscript R/generate.R --ay 4 --il 2026 --hesabat hamisi
#    Rscript R/generate.R --ay 4 --il 2026 --hesabat dsmf
#    Rscript R/generate.R --kvartal 1 --il 2026
#    Rscript R/generate.R --hamisi
# ═══════════════════════════════════════════════════════════════

suppressPackageStartupMessages({
  library(optparse)
})

# Skriptin olduğu qovluğa keç
script_dir <- dirname(normalizePath(sys.frame(1)$ofile, mustWork = FALSE))
project_dir <- dirname(script_dir)
setwd(project_dir)

source("R/helpers.R")
source("R/pdf_render.R")
source("R/reports.R")

option_list <- list(
  make_option(c("-a", "--ay"), type = "integer", default = NULL,
              help = "Ay (1-12)"),
  make_option(c("-i", "--il"), type = "integer", default = 2026,
              help = "İl [default 2026]"),
  make_option(c("-k", "--kvartal"), type = "integer", default = NULL,
              help = "Kvartal (1-4)"),
  make_option(c("-r", "--hesabat"), type = "character", default = "hamisi",
              help = "Hesabat növü: dsmf, vergi, em70, dsk, kvartal, yekun, hamisi"),
  make_option(c("-A", "--hamisi"), action = "store_true", default = FALSE,
              help = "Bütün 4 ay × 6 hesabat — yekun istehsal")
)

opt <- parse_args(OptionParser(option_list = option_list))

# Bayraq — hər şeyi yarat
if (opt$hamisi) {
  con <- ttm_connect()
  on.exit(ttm_disconnect(con))
  
  donemler <- dbGetQuery(con, "SELECT il, ay FROM period.donem ORDER BY il, ay")
  message(glue::glue("\n🚀 Bütün hesabatlar üçün {nrow(donemler)} ay tapıldı\n"))
  
  for (i in seq_len(nrow(donemler))) {
    il <- donemler$il[i]; ay <- donemler$ay[i]
    message(glue::glue("\n───── {il}-{sprintf('%02d', ay)} ─────"))
    
    out <- get_output_dir(il = il, ay = ay)
    
    tryCatch(report_dsmf_forma_1(con, il, ay, out), error = function(e) message("✗ DSMF: ", e$message))
    tryCatch(report_vergi_forma_102(con, il, ay, out), error = function(e) message("✗ Vergi: ", e$message))
    tryCatch(report_em_70(con, il, ay, out), error = function(e) message("✗ ƏM70: ", e$message))
    tryCatch(report_dsk_forma_1e(con, il, ay, out), error = function(e) message("✗ DSK: ", e$message))
    tryCatch(report_yekun(con, il, ay, out), error = function(e) message("✗ Yekun: ", e$message))
    
    generate_index(out, glue::glue("{donemler$ay[i]}/{il}"))
  }
  
  # Q1 kvartal
  for (kv in unique(dbGetQuery(con, "SELECT DISTINCT il, kvartal FROM period.donem")$kvartal)) {
    il_k <- 2026
    out_k <- get_output_dir(il = il_k, kvartal = kv)
    tryCatch(report_kvartal(con, il_k, kv, out_k), error = function(e) message("✗ Kvartal: ", e$message))
    generate_index(out_k, glue::glue("Q{kv} {il_k}"))
  }
  
  message("\n✅ Bütün hesabatlar yaradıldı")
  message(glue::glue("📂 Çıxış: {file.path(getwd(), 'output')}"))
  quit(save = "no", status = 0)
}

# Kvartal rejimi
if (!is.null(opt$kvartal)) {
  con <- ttm_connect()
  on.exit(ttm_disconnect(con))
  out <- get_output_dir(il = opt$il, kvartal = opt$kvartal)
  report_kvartal(con, opt$il, opt$kvartal, out)
  generate_index(out, glue::glue("Q{opt$kvartal} {opt$il}"))
  message(glue::glue("\n✅ Kvartal hesabatı: {out}"))
  quit(save = "no", status = 0)
}

# Aylıq rejim
if (is.null(opt$ay)) {
  message("⚠ --ay parametri lazımdır. İstifadə: Rscript R/generate.R --ay 4 --hesabat hamisi")
  quit(save = "no", status = 1)
}

con <- ttm_connect()
on.exit(ttm_disconnect(con))
out <- get_output_dir(il = opt$il, ay = opt$ay)

hesabatlar <- if (opt$hesabat == "hamisi") {
  c("dsmf", "vergi", "em70", "dsk", "yekun")
} else {
  strsplit(opt$hesabat, ",")[[1]]
}

for (h in hesabatlar) {
  tryCatch({
    switch(h,
      "dsmf"    = report_dsmf_forma_1(con, opt$il, opt$ay, out),
      "vergi"   = report_vergi_forma_102(con, opt$il, opt$ay, out),
      "em70"    = report_em_70(con, opt$il, opt$ay, out),
      "dsk"     = report_dsk_forma_1e(con, opt$il, opt$ay, out),
      "yekun"   = report_yekun(con, opt$il, opt$ay, out),
      message(glue::glue("⚠ Naməlum hesabat: {h}"))
    )
  }, error = function(e) message(glue::glue("✗ {h}: {e$message}")))
}

# Index yarat
donem <- get_donem(con, opt$il, opt$ay)
generate_index(out, glue::glue("{donem$ay_adi} {opt$il}"))

message(glue::glue("\n✅ Hesabatlar hazırdır: {out}"))
message(glue::glue("📂 Brauzerdə açın: file://{normalizePath(out)}/Index.html"))
```

İcra icazəsi ver:

```bash
chmod +x ~/Desktop/TTM_Claude_1/Hesabatlar/R/generate.R
```

---

## 🛠️ ADDIM 7 — `templates/_styles.css` yarat

```css
/* ═══════════════════════════════════════════════════════════════
   TTM Hesabatları — Editorial print-ready dizayn
   A4 portret · Times New Roman + Inter · imza yerli
═══════════════════════════════════════════════════════════════ */

@page {
  size: A4 portrait;
  margin: 20mm 18mm 22mm 18mm;
  @bottom-center {
    content: "Səhifə " counter(page) " / " counter(pages);
    font-family: Inter, sans-serif;
    font-size: 9pt;
    color: #666;
  }
}

* { margin: 0; padding: 0; box-sizing: border-box; }

body {
  font-family: 'Times New Roman', Georgia, serif;
  font-size: 11pt;
  line-height: 1.5;
  color: #1a1a1a;
  background: white;
}

.page { min-height: 257mm; padding: 0; }

/* ── Header — rəsmi başlıq ── */
.doc-header {
  border-bottom: 2px solid #1a1a1a;
  padding-bottom: 12pt;
  margin-bottom: 18pt;
}

.doc-header .org-line-1 {
  font-size: 10pt; color: #555;
  font-family: Inter, sans-serif; letter-spacing: 0.05em;
  text-transform: uppercase;
}
.doc-header .org-line-2 {
  font-size: 14pt; font-weight: bold; margin-top: 2pt;
}
.doc-header .meta {
  display: flex; justify-content: space-between;
  margin-top: 12pt; font-size: 9.5pt; color: #444;
  font-family: Inter, sans-serif;
}
.doc-header .meta div { line-height: 1.4; }
.doc-header .meta strong { color: #1a1a1a; }

/* ── Title ── */
.doc-title {
  text-align: center; margin: 24pt 0 8pt;
}
.doc-title .form-no {
  font-family: Inter, sans-serif; font-size: 9pt;
  letter-spacing: 0.15em; text-transform: uppercase;
  color: #C04A22; font-weight: 600;
}
.doc-title h1 {
  font-size: 18pt; font-weight: bold; margin: 4pt 0;
  letter-spacing: -0.01em;
}
.doc-title .period {
  font-style: italic; color: #555; font-size: 12pt;
}
.doc-title hr {
  border: none; border-top: 1px solid #999;
  width: 60mm; margin: 14pt auto;
}

/* ── Hüquqi istinad qutusu ── */
.legal-ref {
  background: #F8F4ED; border-left: 3pt solid #6B2C5F;
  padding: 8pt 12pt; margin: 12pt 0;
  font-size: 9.5pt; color: #333;
}
.legal-ref strong { color: #6B2C5F; }

/* ── Cədvəl ── */
table.report-table {
  width: 100%; border-collapse: collapse;
  margin: 14pt 0; font-size: 10pt;
}
table.report-table th {
  background: #1a1a1a; color: white;
  padding: 7pt 9pt; text-align: left;
  font-family: Inter, sans-serif; font-size: 9.5pt;
  letter-spacing: 0.03em;
}
table.report-table td {
  padding: 6pt 9pt;
  border-bottom: 0.5pt solid #ccc;
}
table.report-table tr:nth-child(even) { background: #FAFAF7; }
table.report-table .num {
  text-align: right; font-family: 'Courier New', monospace;
  font-size: 10pt;
}
table.report-table tr.total {
  background: #F2EBDD; font-weight: bold;
  border-top: 1.5pt solid #1a1a1a;
}

/* ── KPI grid ── */
.kpi-grid {
  display: grid; grid-template-columns: repeat(2, 1fr);
  gap: 8pt; margin: 14pt 0;
}
.kpi-card {
  border: 1pt solid #ccc; padding: 10pt 12pt; border-radius: 3pt;
  background: #FAFAF7;
}
.kpi-card .label {
  font-family: Inter, sans-serif; font-size: 8.5pt;
  letter-spacing: 0.1em; text-transform: uppercase; color: #666;
}
.kpi-card .value {
  font-size: 14pt; font-weight: bold; margin-top: 3pt;
  color: #1a1a1a;
}

/* ── İmza yeri ── */
.signature-block {
  margin-top: 32pt; page-break-inside: avoid;
}
.signature-grid {
  display: grid; grid-template-columns: 1fr 1fr; gap: 30pt;
  margin-top: 16pt;
}
.signature-box {
  border-top: 1pt solid #1a1a1a; padding-top: 6pt;
  font-size: 10pt; min-height: 50pt;
}
.signature-box .role {
  font-weight: bold; margin-bottom: 4pt;
  font-family: Inter, sans-serif; font-size: 9.5pt;
  text-transform: uppercase; letter-spacing: 0.05em;
}
.signature-box .name {
  font-style: italic; color: #555; min-height: 24pt;
}
.muher-yeri {
  margin-top: 18pt; font-size: 9.5pt; color: #666;
  font-family: Inter, sans-serif; text-align: center;
  border: 1pt dashed #999; padding: 14pt;
  border-radius: 50%; width: 80pt; height: 80pt;
  display: flex; align-items: center; justify-content: center;
}

/* ── Footer ── */
.doc-footer {
  margin-top: 30pt; padding-top: 12pt;
  border-top: 0.5pt solid #999;
  font-size: 8.5pt; color: #666;
  font-family: Inter, sans-serif;
  display: flex; justify-content: space-between;
}

/* ── Print ── */
@media print {
  body { font-size: 10.5pt; }
  .no-print { display: none; }
  table.report-table { font-size: 9.5pt; }
  .kpi-card { background: #FAFAF7 !important; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
  table.report-table th { background: #1a1a1a !important; color: white !important; -webkit-print-color-adjust: exact; }
  tr:nth-child(even) { background: #FAFAF7 !important; -webkit-print-color-adjust: exact; }
  .legal-ref { background: #F8F4ED !important; -webkit-print-color-adjust: exact; }
}

/* ── Screen-only enhancements ── */
@media screen {
  body { max-width: 210mm; margin: 20pt auto; padding: 25mm 20mm;
         box-shadow: 0 4px 20px rgba(0,0,0,0.1); }
}
```

---

## 🛠️ ADDIM 8 — Şablonlar (6 HTML faylı)

**Şablon yazma qaydaları:**
- `{{deyisken}}` placeholder kimi (helpers.R-də əvəz olunur)
- `_styles.css` link et: `<link rel="stylesheet" href="../templates/_styles.css">` (HTML output qovluğunda olduğu üçün)
- Hər şablonda: header → title → legal-ref → main content → signatures → footer

### `templates/dsmf_forma_1.html`

```html
<!DOCTYPE html>
<html lang="az">
<head>
<meta charset="UTF-8">
<title>DSMF Forma 1 — {{hesabat_dovru}}</title>
<link rel="stylesheet" href="../../templates/_styles.css">
</head>
<body>
<div class="page">

<header class="doc-header">
  <div class="org-line-1">{{parent}}</div>
  <div class="org-line-2">{{muessise_ad}}</div>
  <div class="meta">
    <div><strong>Sənəd №:</strong> {{sened_no}}<br><strong>Tarix:</strong> {{sened_tarixi}}</div>
    <div><strong>VÖEN:</strong> {{voen}}<br><strong>Hesabat:</strong> Aylıq</div>
  </div>
</header>

<div class="doc-title">
  <div class="form-no">FORMA DSMF-1</div>
  <h1>Aylıq sosial sığorta hesabatı</h1>
  <div class="period">{{hesabat_dovru}}</div>
  <hr>
</div>

<div class="legal-ref">
  <strong>Hüquqi əsas:</strong> "Sosial sığorta haqqında" Azərbaycan Respublikasının Qanunu (18.02.1997, № 250-IQ).
  İşçi tərəfindən brut maaşdan <strong>3% sosial sığorta haqqı</strong>, işəgötürən tərəfindən isə <strong>22%</strong> ödənilir.
  Bu hesabat növbəti ayın <strong>15-i</strong>nə qədər DSMF-ə təqdim olunmalıdır.
</div>

<h2 style="font-size: 12pt; margin: 16pt 0 8pt; font-family: Inter, sans-serif;">1. Ümumi göstəricilər</h2>

<div class="kpi-grid">
  <div class="kpi-card"><div class="label">İşçi sayı</div><div class="value">{{isci_sayi}}</div></div>
  <div class="kpi-card"><div class="label">Cəmi əmək haqqı (brut)</div><div class="value">{{cemi_brut}}</div></div>
  <div class="kpi-card"><div class="label">İşçi 3% — Faktiki</div><div class="value">{{dsmf_3}}</div></div>
  <div class="kpi-card"><div class="label">İşçi 3% — Gözlənilən</div><div class="value">{{gozlenilen}}</div></div>
  <div class="kpi-card" style="grid-column: span 2;"><div class="label">İşəgötürən 22% (məlumat üçün)</div><div class="value">{{isegoturen_22}}</div></div>
</div>

<h2 style="font-size: 12pt; margin: 16pt 0 8pt; font-family: Inter, sans-serif;">2. Cins üzrə bölgü</h2>

<table class="report-table">
  <thead>
    <tr><th>Cinsi</th><th class="num">İşçi sayı</th><th class="num">Cəmi brut</th><th class="num">DSMF (3%)</th></tr>
  </thead>
  <tbody>
    {{cins_satirlari}}
  </tbody>
</table>

<div class="signature-block">
  <h3 style="font-size: 11pt; margin-bottom: 8pt; font-family: Inter, sans-serif;">İmzalar</h3>
  <div class="signature-grid">
    <div class="signature-box">
      <div class="role">Direktor</div>
      <div class="name">_____________________</div>
    </div>
    <div class="signature-box">
      <div class="role">Baş mühasib</div>
      <div class="name">_____________________</div>
    </div>
  </div>
  <div class="muher-yeri">M.Y.</div>
</div>

<footer class="doc-footer">
  <div>{{muessise_ad}}</div>
  <div>{{sened_no}}</div>
</footer>

</div>
</body>
</html>
```

### `templates/vergi_forma_102.html`

```html
<!DOCTYPE html>
<html lang="az">
<head><meta charset="UTF-8"><title>Vergi Forma 102 — {{hesabat_dovru}}</title>
<link rel="stylesheet" href="../../templates/_styles.css"></head>
<body><div class="page">

<header class="doc-header">
  <div class="org-line-1">{{parent}}</div>
  <div class="org-line-2">{{muessise_ad}}</div>
  <div class="meta">
    <div><strong>Sənəd №:</strong> {{sened_no}}<br><strong>Tarix:</strong> {{sened_tarixi}}</div>
    <div><strong>VÖEN:</strong> {{voen}}<br><strong>Hesabat:</strong> Aylıq</div>
  </div>
</header>

<div class="doc-title">
  <div class="form-no">FORMA № 102</div>
  <h1>Aylıq gəlir vergisi hesabatı</h1>
  <div class="period">{{hesabat_dovru}}</div>
  <hr>
</div>

<div class="legal-ref">
  <strong>Hüquqi əsas:</strong> Azərbaycan Respublikası Vergi Məcəlləsi, maddə 101 — fiziki şəxslərin əmək haqqından gəlir vergisi.
  200 AZN-dək — 0%; 200 AZN-dən artıq — 14%. Hesabat <strong>növbəti ayın 20-dək</strong> DVS-ə təqdim olunur.
</div>

<h2 style="font-size: 12pt; margin: 16pt 0 8pt; font-family: Inter, sans-serif;">Vergi pillələrinə görə bölgü</h2>

<table class="report-table">
  <thead>
    <tr><th>Qrup</th><th class="num">İşçi sayı</th><th class="num">Cəmi brut</th><th class="num">Cəmi vergi</th><th class="num">Orta vergi</th></tr>
  </thead>
  <tbody>{{qrup_satirlari}}</tbody>
  <tfoot>
    <tr class="total">
      <td>YEKUN CƏM</td>
      <td class="num">{{yekun_isci}}</td>
      <td class="num">{{yekun_brut}}</td>
      <td class="num">{{yekun_vergi}}</td>
      <td class="num">—</td>
    </tr>
  </tfoot>
</table>

<div class="signature-block">
  <div class="signature-grid">
    <div class="signature-box"><div class="role">Direktor</div><div class="name">_____________________</div></div>
    <div class="signature-box"><div class="role">Baş mühasib</div><div class="name">_____________________</div></div>
  </div>
  <div class="muher-yeri">M.Y.</div>
</div>

<footer class="doc-footer">
  <div>{{muessise_ad}}</div>
  <div>{{sened_no}}</div>
</footer>

</div></body></html>
```

### `templates/em_70_xeberdarliq.html`

```html
<!DOCTYPE html>
<html lang="az">
<head><meta charset="UTF-8"><title>ƏM 70 — {{hesabat_dovru}}</title>
<link rel="stylesheet" href="../../templates/_styles.css"></head>
<body><div class="page">

<header class="doc-header">
  <div class="org-line-1">{{parent}}</div>
  <div class="org-line-2">{{muessise_ad}}</div>
  <div class="meta">
    <div><strong>Sənəd №:</strong> {{sened_no}}<br><strong>Tarix:</strong> {{sened_tarixi}}</div>
    <div><strong>Növ:</strong> Daxili HR sənəd</div>
  </div>
</header>

<div class="doc-title">
  <div class="form-no">ƏM MADDƏ 70</div>
  <h1>30 günlük xəbərdarlıq tələb olunan işçilər</h1>
  <div class="period">{{hesabat_dovru}}</div>
  <hr>
</div>

<div class="legal-ref">
  <strong>Hüquqi əsas:</strong> Əmək Məcəlləsi, maddə 70 — işəgötürən tərəfindən əmək müqaviləsinin xitamı haqqında işçiyə 30 gün öncədən yazılı xəbərdarlıq verilməlidir.
  Xəbərdarlıq verilmədikdə, işçiyə <strong>1 aylıq orta əmək haqqı</strong> ödənilir (maddə 70.7).
</div>

<p style="margin: 12pt 0;"><strong>Cəmi:</strong> {{isci_sayi}} işçi diqqət tələb edir.</p>

<table class="report-table">
  <thead>
    <tr><th>FİN</th><th>Tam ad</th><th>Vəzifə</th><th>Bitmə tarixi</th><th class="num">Qalan gün</th><th>Xəbərdarlıq son tarixi</th></tr>
  </thead>
  <tbody>{{isci_satirlari}}</tbody>
</table>

<div class="signature-block">
  <div class="signature-grid">
    <div class="signature-box"><div class="role">Direktor</div><div class="name">_____________________</div></div>
    <div class="signature-box"><div class="role">İnsan resursları rəisi</div><div class="name">_____________________</div></div>
  </div>
</div>

<footer class="doc-footer">
  <div>{{muessise_ad}}</div>
  <div>{{sened_no}}</div>
</footer>

</div></body></html>
```

### `templates/dsk_forma_1e.html`

```html
<!DOCTYPE html>
<html lang="az">
<head><meta charset="UTF-8"><title>DSK 1-Ə — {{hesabat_dovru}}</title>
<link rel="stylesheet" href="../../templates/_styles.css"></head>
<body><div class="page">

<header class="doc-header">
  <div class="org-line-1">{{parent}}</div>
  <div class="org-line-2">{{muessise_ad}}</div>
  <div class="meta">
    <div><strong>Sənəd №:</strong> {{sened_no}}<br><strong>Tarix:</strong> {{sened_tarixi}}</div>
    <div><strong>Hesabat:</strong> Aylıq · DSK</div>
  </div>
</header>

<div class="doc-title">
  <div class="form-no">FORMA 1-Ə</div>
  <h1>Aylıq əmək haqqı statistikası</h1>
  <div class="period">{{hesabat_dovru}}</div>
  <hr>
</div>

<div class="legal-ref">
  <strong>Hüquqi əsas:</strong> "Dövlət statistikası haqqında" qanun (1994) və DSK qaydaları.
  Forma <strong>növbəti ayın 8-dək</strong> Dövlət Statistika Komitəsinə təqdim olunur.
</div>

<h2 style="font-size: 12pt; margin: 16pt 0 8pt; font-family: Inter, sans-serif;">1. Ümumi göstəricilər</h2>

<div class="kpi-grid">
  <div class="kpi-card"><div class="label">Orta işçi sayı</div><div class="value">{{orta_isci}}</div></div>
  <div class="kpi-card"><div class="label">Əmək haqqı fondu</div><div class="value">{{eh_fondu}}</div></div>
  <div class="kpi-card"><div class="label">Qadın işçilər</div><div class="value">{{qadin_say}}</div></div>
  <div class="kpi-card"><div class="label">Kişi işçilər</div><div class="value">{{kisi_say}}</div></div>
  <div class="kpi-card"><div class="label">Orta brut maaş</div><div class="value">{{orta_brut}}</div></div>
  <div class="kpi-card"><div class="label">Orta net maaş</div><div class="value">{{orta_net}}</div></div>
</div>

<h2 style="font-size: 12pt; margin: 16pt 0 8pt; font-family: Inter, sans-serif;">2. Vəzifə üzrə bölgü (Top 20)</h2>

<table class="report-table">
  <thead>
    <tr><th>Vəzifə</th><th class="num">İşçi</th><th class="num">Cəmi brut</th><th class="num">Orta brut</th></tr>
  </thead>
  <tbody>{{vezife_satirlari}}</tbody>
</table>

<div class="signature-block">
  <div class="signature-grid">
    <div class="signature-box"><div class="role">Direktor</div><div class="name">_____________________</div></div>
    <div class="signature-box"><div class="role">Baş mühasib</div><div class="name">_____________________</div></div>
  </div>
  <div class="muher-yeri">M.Y.</div>
</div>

<footer class="doc-footer">
  <div>{{muessise_ad}}</div>
  <div>{{sened_no}}</div>
</footer>

</div></body></html>
```

### `templates/kvartal_hesabati.html`

```html
<!DOCTYPE html>
<html lang="az">
<head><meta charset="UTF-8"><title>{{kvartal_no}} {{il}}</title>
<link rel="stylesheet" href="../../templates/_styles.css"></head>
<body><div class="page">

<header class="doc-header">
  <div class="org-line-1">{{parent}}</div>
  <div class="org-line-2">{{muessise_ad}}</div>
  <div class="meta">
    <div><strong>Sənəd №:</strong> {{sened_no}}<br><strong>Tarix:</strong> {{sened_tarixi}}</div>
    <div><strong>Hesabat:</strong> Kvartal · Maliyyə Nazirliyi</div>
  </div>
</header>

<div class="doc-title">
  <div class="form-no">KVARTAL HESABATI</div>
  <h1>{{kvartal_no}} {{il}}-cü il</h1>
  <div class="period">3 ay üzrə yekun</div>
  <hr>
</div>

<div class="legal-ref">
  <strong>Hüquqi əsas:</strong> "Büdcə sistemi haqqında" qanun, maddə 14.
  Hər kvartalın sonundan <strong>25 gün ərzində</strong> Maliyyə Nazirliyinə təqdim olunur.
</div>

<table class="report-table">
  <thead>
    <tr><th>Ay</th><th class="num">İşçi</th><th class="num">Brut</th><th class="num">Vergi</th><th class="num">DSMF</th><th class="num">Net</th></tr>
  </thead>
  <tbody>{{ay_satirlari}}</tbody>
  <tfoot>
    <tr class="total">
      <td>{{kvartal_no}} {{il}} — CƏMİ</td>
      <td class="num">{{yekun_isci}}</td>
      <td class="num">{{yekun_brut}}</td>
      <td class="num">{{yekun_vergi}}</td>
      <td class="num">{{yekun_dsmf}}</td>
      <td class="num">{{yekun_net}}</td>
    </tr>
  </tfoot>
</table>

<div class="signature-block">
  <div class="signature-grid">
    <div class="signature-box"><div class="role">Direktor</div><div class="name">_____________________</div></div>
    <div class="signature-box"><div class="role">Baş mühasib</div><div class="name">_____________________</div></div>
  </div>
  <div class="muher-yeri">M.Y.</div>
</div>

<footer class="doc-footer">
  <div>{{muessise_ad}}</div>
  <div>{{sened_no}}</div>
</footer>

</div></body></html>
```

### `templates/yekun_ayliq_cem.html`

```html
<!DOCTYPE html>
<html lang="az">
<head><meta charset="UTF-8"><title>Yekun — {{hesabat_dovru}}</title>
<link rel="stylesheet" href="../../templates/_styles.css"></head>
<body><div class="page">

<header class="doc-header">
  <div class="org-line-1">{{parent}}</div>
  <div class="org-line-2">{{muessise_ad}}</div>
  <div class="meta">
    <div><strong>Sənəd №:</strong> {{sened_no}}<br><strong>Tarix:</strong> {{sened_tarixi}}</div>
    <div><strong>Hesabat:</strong> Aylıq yekun</div>
  </div>
</header>

<div class="doc-title">
  <div class="form-no">YEKUN AYLIQ HESABAT</div>
  <h1>Əmək haqqı yekunu</h1>
  <div class="period">{{hesabat_dovru}}</div>
  <hr>
</div>

<div class="legal-ref">
  <strong>Hüquqi əsas:</strong> "Mühasibat uçotu haqqında" qanun, maddə 15.
  Direktor və baş mühasib tərəfindən imzalanaraq maliyyə-uçot sənədlərinə əlavə edilir.
</div>

<h2 style="font-size: 12pt; margin: 16pt 0 8pt; font-family: Inter, sans-serif;">1. İşçi heyəti</h2>

<div class="kpi-grid">
  <div class="kpi-card"><div class="label">Ümumi işçi</div><div class="value">{{umumi_isci}}</div></div>
  <div class="kpi-card"><div class="label">Cins bölgüsü</div><div class="value">♀ {{qadin}} · ♂ {{kisi}}</div></div>
</div>

<h2 style="font-size: 12pt; margin: 16pt 0 8pt; font-family: Inter, sans-serif;">2. Hesablamalar</h2>

<table class="report-table">
  <tr><td>Tarif əmək haqqı</td><td class="num">{{tarif_cemi}}</td></tr>
  <tr><td>Mükafat</td><td class="num">{{mukafat_cemi}}</td></tr>
  <tr class="total"><td>Cəmi brut</td><td class="num">{{brut_cemi}}</td></tr>
</table>

<h2 style="font-size: 12pt; margin: 16pt 0 8pt; font-family: Inter, sans-serif;">3. Tutulmalar</h2>

<table class="report-table">
  <tr><td>Gəlir vergisi (14%)</td><td class="num">{{vergi}}</td></tr>
  <tr><td>Sosial sığorta (3%)</td><td class="num">{{dsmf}}</td></tr>
  <tr><td>İşsizlik sığortası (0.5%)</td><td class="num">{{issizlik}}</td></tr>
  <tr><td>Tibbi sığorta (2%)</td><td class="num">{{tibbi}}</td></tr>
  <tr class="total"><td>Cəmi tutulmalar</td><td class="num">{{cemi_tutulma}}</td></tr>
</table>

<h2 style="font-size: 12pt; margin: 16pt 0 8pt; font-family: Inter, sans-serif;">4. Yekun ödəniş</h2>

<div style="background: #F2EBDD; padding: 14pt 18pt; border: 1pt solid #1a1a1a; margin: 12pt 0;">
  <div style="font-family: Inter, sans-serif; font-size: 9pt; letter-spacing: 0.1em; text-transform: uppercase; color: #555;">NET ÖDƏNİŞ MƏBLƏĞİ</div>
  <div style="font-size: 22pt; font-weight: bold; margin-top: 4pt;">{{net_odenis}}</div>
</div>

<div class="signature-block">
  <h3 style="font-size: 11pt; margin-bottom: 8pt; font-family: Inter, sans-serif;">İmzalar və təsdiq</h3>
  <div class="signature-grid">
    <div class="signature-box"><div class="role">Direktor</div><div class="name">_____________________<br>(imza, ad, soyad)</div></div>
    <div class="signature-box"><div class="role">Baş mühasib</div><div class="name">_____________________<br>(imza, ad, soyad)</div></div>
  </div>
  <div class="muher-yeri">M.Y.</div>
</div>

<footer class="doc-footer">
  <div>{{muessise_ad}}</div>
  <div>{{sened_no}}</div>
</footer>

</div></body></html>
```

---

## 🛠️ ADDIM 9 — `start_reports.command` yarat (macOS double-click)

```bash
#!/usr/bin/env bash
# ════════════════════════════════════════════════════════════════
#  TTM Hesabatları — bir kliklə hamısı
# ════════════════════════════════════════════════════════════════
set -e
cd "$(dirname "$0")"

clear
echo ""
echo "  ╔════════════════════════════════════════════════════════════╗"
echo "  ║     📄 TTM Hesabatları — Avtomatik generator              ║"
echo "  ║     6 hesabat × 4 ay + 1 kvartal                          ║"
echo "  ╚════════════════════════════════════════════════════════════╝"
echo ""

# Bütün hesabatları yarat
Rscript R/generate.R --hamisi

echo ""
echo "  ✅ Hazırdır! Brauzerdə açılır..."
echo ""

# Output qovluğunu Finder-də aç
open output/

read -p "  Davam etmək üçün ENTER basın..."
```

İcra icazəsi:

```bash
chmod +x ~/Desktop/TTM_Claude_1/Hesabatlar/start_reports.command
```

---

## 🛠️ ADDIM 10 — `README.md` yarat

```markdown
# TTM Hesabatları

Təlim Texnologiyaları Mərkəzi (TTM) üçün Azərbaycan qanunvericiliyinə uyğun rəsmi hesabat sistemi.

## 📋 Hesabatlar

1. **DSMF Forma 1** — aylıq sosial sığorta
2. **Vergi Forma № 102** — gəlir vergisi
3. **ƏM 70** — 30 günlük xəbərdarlıq
4. **DSK Forma 1-Ə** — statistika
5. **Kvartal hesabatı** — Maliyyə Nazirliyi
6. **Yekun aylıq cəm** — direktor imzalı

## 🚀 İstifadə

### Bir kliklə (ən asan)
Finder-də `start_reports.command` faylına iki dəfə klik et.

### Komanda satırı
```bash
# Tək ay üçün hamısı
Rscript R/generate.R --ay 4 --il 2026 --hesabat hamisi

# Tək hesabat
Rscript R/generate.R --ay 4 --hesabat dsmf

# Kvartal
Rscript R/generate.R --kvartal 1 --il 2026

# Bütün dövrlər × bütün hesabatlar
Rscript R/generate.R --hamisi
```

## 📂 Çıxış

`output/2026_04_Aprel/Index.html` brauzerdə açın — bütün sənədlərə link.

Hər sənəd **HTML5** + **PDF** olaraq yaradılır.

## 🔧 Tələblər

- R 4.x
- PostgreSQL 17 (TTM_TAM_Claude bazası)
- Chrome/Chromium (PDF üçün)

## 📐 Layihə

```
Hesabatlar/
├── R/
│   ├── generate.R       # Komanda satırı
│   ├── reports.R        # 6 hesabat funksiyası
│   ├── pdf_render.R     # HTML → PDF
│   └── helpers.R        # DB və format
├── templates/           # HTML5 şablonlar + CSS
├── output/              # Yaradılan sənədlər
└── start_reports.command
```
```

---

## ✅ Yekun yoxlama

```bash
cd ~/Desktop/TTM_Claude_1/Hesabatlar

# 1. Aprel üçün hamısı
Rscript R/generate.R --ay 4 --il 2026 --hesabat hamisi

# 2. Kvartal Q1
Rscript R/generate.R --kvartal 1 --il 2026

# 3. Index aç
open output/2026_04_Aprel/Index.html

# 4. Bütün dövrlər
Rscript R/generate.R --hamisi
open output/
```

### Gözlənilən nəticələr

✅ `output/2026_04_Aprel/` qovluğu yaradılır
✅ İçində 5 HTML + 5 PDF + Index.html
✅ HTML brauzerdə gözəl görünür (editorial dizayn)
✅ PDF A4 portret, imza yerli, çapa hazırdır
✅ Bütün rəqəmlər doğrudur (DB-dən real)

---

## 🎯 Növbəti mərhələ — Dashboard inteqrasiyası

`~/Desktop/TTM_Claude_1/Offline_Agent/app.R`-də yeni nav_panel:

```r
nav_panel(
  title = "📄 Hesabatlar",
  layout_sidebar(
    sidebar = sidebar(
      width = 320,
      h6("📅 Dövr"),
      selectInput("rep_donem", NULL, choices = NULL),
      h6("📋 Hesabat növü"),
      checkboxGroupInput("rep_types", NULL,
        choices = c("DSMF Forma 1" = "dsmf",
                    "Vergi Forma 102" = "vergi",
                    "ƏM 70" = "em70",
                    "DSK 1-Ə" = "dsk",
                    "Yekun aylıq" = "yekun"),
        selected = c("dsmf", "vergi", "em70", "dsk", "yekun")),
      actionButton("rep_generate", "📄 Yarat", class = "btn-primary"),
      hr(),
      uiOutput("rep_links_ui")
    ),
    div(class = "main-content",
        h2("Rəsmi hesabatlar"),
        p("Müəssisənin verə biləcəyi rəsmi hesabatları seçin və yaradın."),
        verbatimTextOutput("rep_log"))
  )
)
```

Server tərəfində:

```r
observeEvent(input$rep_generate, {
  showNotification("Hesabatlar yaradılır...", duration = 3)
  # System çağırış
  cmd <- sprintf("cd '%s' && Rscript R/generate.R --ay %d --il %d --hesabat %s",
    "/Users/royatalibova/Desktop/TTM_Claude_1/Hesabatlar",
    selected_ay, selected_il, paste(input$rep_types, collapse = ","))
  result <- system(cmd, intern = TRUE)
  output$rep_log <- renderText(paste(result, collapse = "\n"))
})
```

---

## 🆘 Problem həlli

| Problem | Həll |
|---------|------|
| `chrome_print: Chrome not found` | `brew install --cask google-chrome` |
| PDF yaranmır | `Rscript -e 'pagedown::find_chrome()'` ilə Chrome yolunu yoxla |
| Şablon `{{...}}` qalır | `helpers.R` `fill_template()` çağrılmır — log yoxla |
| Türkdilli simvollar pozulur | `writeLines(..., useBytes = TRUE)` istifadə et |
| `output/` boşdur | DB-də həmin ay üçün məlumat yoxdur |

---

**Hazırlandı:** 2026, ARTI · Təlim Texnologiyaları Mərkəzi (TTM)
**Versiya:** 1.0
**Müəllif:** Tariyel Talıbov
