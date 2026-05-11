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

  cins_rows <- paste(apply(cins, 1, function(r) {
    glue('<tr><td>{r["cinsi"]}</td>',
         '<td class="num">{format_int(r["isci_sayi"])}</td>',
         '<td class="num">{format_azn(r["brut"])}</td>',
         '<td class="num">{format_azn(r["dsmf"])}</td></tr>')
  }), collapse = "\n")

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

  fname <- glue("DSMF_Forma_1_{donem$ay_adi}_{il}")
  html_path <- file.path(output_dir, paste0(fname, ".html"))
  writeLines(html, html_path, useBytes = TRUE)
  message(glue("✓ HTML: {basename(html_path)}"))

  html_to_pdf(html_path)

  invisible(list(html = html_path, donem = donem, data = esas))
}

# ─────────────────────────────────────────────────────────────────
# HESABAT 2 — Vergi Forma № 102
# ─────────────────────────────────────────────────────────────────
report_vergi_forma_102 <- function(con, il, ay, output_dir) {
  donem <- get_donem(con, il, ay)

  qruplar <- dbGetQuery(con, glue("
    WITH q AS (
      SELECT
        eh.brut_eh, eh.gelir_vergisi,
        CASE
          WHEN eh.brut_eh < 200    THEN '1. 0% qrup (< 200)'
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
  message(glue("✓ HTML: {basename(html_path)}"))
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

  has_data <- nrow(isciler) > 0
  if (!has_data) {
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
    isci_sayi      = format_int(if (has_data) nrow(isciler) else 0),
    isci_satirlari = rows
  )

  html <- fill_template("templates/em_70_xeberdarliq.html", vars)
  fname <- glue("EM_70_Xeberdarliq_{donem$ay_adi}_{il}")
  html_path <- file.path(output_dir, paste0(fname, ".html"))
  writeLines(html, html_path, useBytes = TRUE)
  message(glue("✓ HTML: {basename(html_path)}"))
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
  message(glue("✓ HTML: {basename(html_path)}"))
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
  message(glue("✓ HTML: {basename(html_path)}"))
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
      ROUND(SUM(COALESCE(eh.cemi_tutulmalar,
                COALESCE(eh.gelir_vergisi,0)+COALESCE(eh.sosial_sigorta,0)
               +COALESCE(eh.isszedm,0)+COALESCE(eh.tibbi_sigorta,0)))::numeric, 2) AS cemi_tutulma,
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
  message(glue("✓ HTML: {basename(html_path)}"))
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
    pdf_link <- if (has_pdf) glue('<a href="{pdf_f}" class="btn btn-secondary">📕 PDF yüklə</a>') else ""
    glue('
      <div class="card">
        <h3>{tools::file_path_sans_ext(f)}</h3>
        <p>
          <a href="{f}" class="btn btn-primary">📄 HTML aç</a>
          {pdf_link}
        </p>
      </div>
    ')
  }), collapse = "\n")

  index_html <- paste0('
<!DOCTYPE html>
<html lang="az">
<head>
<meta charset="UTF-8">
<title>', hesabat_label, ' — TTM Hesabatları</title>
<style>
body { font-family: -apple-system, system-ui, sans-serif; max-width: 900px; margin: 2rem auto; padding: 2rem; background: #FAF6EF; color: #1F2330; }
h1 { font-family: Georgia, serif; font-size: 2.4rem; font-weight: 350; font-style: italic; }
.subtitle { color: #4A5060; margin-bottom: 2rem; }
.cards { display: grid; gap: 1rem; grid-template-columns: 1fr; }
.card { background: white; padding: 1.5rem; border-radius: 8px; box-shadow: 0 2px 6px rgba(0,0,0,0.08); border-left: 4px solid #C04A22; }
.card h3 { margin: 0 0 0.8rem; font-family: Georgia, serif; font-size: 1.2rem; }
.btn { display: inline-block; padding: 0.5rem 1rem; border-radius: 6px; text-decoration: none; font-size: 0.9rem; margin-right: 0.5rem; }
.btn-primary { background: #355789; color: white; }
.btn-secondary { background: #C04A22; color: white; }
.btn:hover { opacity: 0.85; }
footer { margin-top: 3rem; text-align: center; color: #8A8E9C; font-size: 0.85rem; }
</style>
</head>
<body>
<h1>📄 TTM Hesabatları</h1>
<p class="subtitle">', hesabat_label, ' · ', length(files), ' sənəd</p>
<div class="cards">
', cards, '
</div>
<footer>Təlim Texnologiyaları Mərkəzi · ARTI · ', format(Sys.Date(), "%Y"), '</footer>
</body>
</html>
')

  writeLines(index_html, file.path(output_dir, "Index.html"), useBytes = TRUE)
  message(glue("✓ Index: {file.path(output_dir, 'Index.html')}"))
}

cat("✓ reports.R yükləndi (6 hesabat funksiyası)\n")
