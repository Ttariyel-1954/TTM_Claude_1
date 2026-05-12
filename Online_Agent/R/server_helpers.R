#  ─────────────────────────────────────────────────────────────────────────────
#  TTM_Claude — Server tərəfli kömək funksiyaları
#  ─────────────────────────────────────────────────────────────────────────────

#  Null-safe coalesce
`%||%` <- function(a, b) if (is.null(a) || length(a) == 0 || (length(a) == 1 && is.na(a))) b else a

#  Pul formatlaşdırması — "12 345,67"
fmt_azn <- function(x, suffix = "") {
  if (is.null(x) || length(x) == 0) return("—")
  v <- suppressWarnings(as.numeric(x))
  out <- ifelse(is.na(v), "—",
                paste0(formatC(v, format = "f", big.mark = " ",
                               decimal.mark = ",", digits = 2), suffix))
  out
}

#  Tarix formatlaşdırması
fmt_date <- function(x) {
  if (is.null(x) || length(x) == 0) return("—")
  ifelse(is.na(x), "—", format(as.Date(x), "%d.%m.%Y"))
}

#  Tam ədəd formatlaşdırması
fmt_int <- function(x) {
  if (is.null(x) || length(x) == 0) return("—")
  v <- suppressWarnings(as.numeric(x))
  ifelse(is.na(v), "—",
         formatC(v, format = "d", big.mark = " "))
}

#  ── DT cədvəlinin pul sütunlarını avto-formatlama
detect_money_cols <- function(df) {
  patterns <- c("eh","emek_haqqi","vergi","dsmf","sigorta","tibbi","net",
                "mukafat","odenen","odenis","mehkeme","borc","kompensasiya",
                "xestelik","meblag","baza","cemi","bankla","tutulma","budce",
                "icra","mez_kompensasiya")
  hits <- sapply(names(df), function(nm) {
    any(sapply(patterns, function(p) grepl(p, nm, ignore.case = TRUE)))
  })
  hits <- hits & sapply(df, is.numeric)
  names(df)[hits]
}

detect_int_cols <- function(df) {
  patterns <- c("sayi","gun","saat","yas","qeyd","say$","_say$","gunluk_qeyd")
  hits <- sapply(names(df), function(nm) {
    any(sapply(patterns, function(p) grepl(p, nm, ignore.case = TRUE)))
  })
  hits <- hits & sapply(df, function(x) is.numeric(x))
  names(df)[hits]
}

detect_date_cols <- function(df) {
  hits <- sapply(df, inherits, what = c("Date","POSIXct","POSIXt"))
  names(df)[hits]
}

#  ── DT::datatable konfiquratoru
build_dt <- function(df) {
  if (is.null(df) || nrow(df) == 0) {
    return(DT::datatable(data.frame(Mesaj = "Bu sorğu boş cavab qaytardı."),
                         options = list(dom = "t"), rownames = FALSE))
  }
  money_cols <- detect_money_cols(df)
  int_cols   <- setdiff(detect_int_cols(df), money_cols)
  date_cols  <- detect_date_cols(df)

  for (c in date_cols) df[[c]] <- format(as.Date(df[[c]]), "%d.%m.%Y")

  dt <- DT::datatable(
    df,
    rownames  = FALSE,
    extensions = c("Buttons", "FixedHeader"),
    selection = "none",
    options = list(
      pageLength    = 15,
      lengthMenu    = list(c(15, 25, 50, 100, 500, -1), c("15", "25", "50", "100", "500", "Hamısı")),
      scrollX       = TRUE,
      fixedHeader   = TRUE,
      dom           = "Bfrtip",
      buttons       = list(
        list(extend = "copy",  text = "📋 Hamısını kopyala",
             exportOptions = list(modifier = list(page = "all"))),
        list(extend = "csv",   text = "📥 CSV (hamısı)", filename = "ttm_export",
             exportOptions = list(modifier = list(page = "all"))),
        list(extend = "excel", text = "📊 Excel (hamısı)", filename = "ttm_export",
             exportOptions = list(modifier = list(page = "all"))),
        list(extend = "pdf",   text = "📄 PDF (hamısı)", filename = "ttm_export",
             exportOptions = list(modifier = list(page = "all")),
             orientation = "landscape", pageSize = "A4"),
        list(extend = "print", text = "🖨 Çap (hamısı)",
             exportOptions = list(modifier = list(page = "all")))
      ),
      autoWidth     = TRUE,
      language = list(
        search          = "Axtar:",
        lengthMenu      = "_MENU_ qeyd göstər",
        info            = "_START_–_END_ / _TOTAL_",
        infoEmpty       = "Qeyd yoxdur",
        infoFiltered    = "(_MAX_ qeyddən filterləndi)",
        zeroRecords     = "Heç nə tapılmadı",
        emptyTable      = "Cədvəl boşdur",
        paginate        = list(`first` = "Əvvəl", `previous` = "‹",
                               `next` = "›", `last` = "Son")
      )
    )
  )
  if (length(money_cols) > 0) {
    dt <- DT::formatCurrency(dt, money_cols, currency = "",
                              before = FALSE, mark = " ", dec.mark = ",", digits = 2)
  }
  if (length(int_cols) > 0) {
    dt <- DT::formatRound(dt, int_cols, mark = " ", digits = 0)
  }
  dt
}

#  ── KPI kartları — Q01 üçün xüsusi
kpi_cards_q01 <- function(df) {
  if (is.null(df) || nrow(df) == 0) return(tags$div())
  div(class = "kpi-row",
      kpi_card("İşçi sayı", fmt_int(df$isci_sayi[1]), "👥", "info"),
      kpi_card("Cəmi hesablanmış", fmt_azn(df$cemi_hesablanib[1]), "💰", "primary"),
      kpi_card("Cəmi net", fmt_azn(df$cemi_net[1]), "✅", "success"),
      kpi_card("Cəmi ödənən", fmt_azn(df$cemi_odenen[1]), "🏦", "info"),
      kpi_card("Orta net", fmt_azn(df$orta_net[1]), "⚖️", "primary"),
      kpi_card("Maksimum net", fmt_azn(df$max_net[1]), "📈", "warn")
  )
}

#  ── Ümumi (avto) KPI kartları — sayğac və cəm
kpi_cards_generic <- function(df) {
  if (is.null(df) || nrow(df) == 0) return(tags$div())
  cards <- list()
  cards[[1]] <- kpi_card("Sətir sayı", fmt_int(nrow(df)), "📋", "info")
  money_cols <- detect_money_cols(df)
  if (length(money_cols) > 0) {
    main <- money_cols[1]
    cards[[2]] <- kpi_card(paste("Cəmi", main),
                           fmt_azn(sum(df[[main]], na.rm = TRUE)),
                           "💰", "primary")
    cards[[3]] <- kpi_card(paste("Orta", main),
                           fmt_azn(mean(df[[main]], na.rm = TRUE)),
                           "⚖️", "success")
  }
  do.call(div, c(list(class = "kpi-row"), cards))
}

#  ── Tək KPI kart komponenti
kpi_card <- function(label, value, icon = "", tone = "primary") {
  div(class = paste0("kpi-card kpi-", tone),
      div(class = "kpi-icon", icon),
      div(class = "kpi-body",
          div(class = "kpi-label", label),
          div(class = "kpi-value", value))
  )
}

#  ── Sorğu icrası — universal (donem_id / il / kvartal placeholder dəstəyi ilə)
run_query <- function(con, q, params = list(),
                      donem_id = NULL, il = NULL, kvartal = NULL) {
  sql <- substitute_sql(q$sql, donem_id = donem_id, il = il, kvartal = kvartal)
  if (is.null(q$parametrli) || !isTRUE(q$parametrli)) {
    DBI::dbGetQuery(con, sql)
  } else {
    DBI::dbGetQuery(con, sql, params = params)
  }
}

#  ── Q40 üçün aylar üzrə əmək haqqı tarixçəsi (köhnə günlük tabel əvəzinə)
fetch_daily_tabel <- function(con, fin) {
  DBI::dbGetQuery(
    con,
    "SELECT d.ay_adi || ' ' || d.il AS dovr,
            d.ay,
            ROUND(eh.brut_eh::numeric, 2)         AS brut,
            ROUND(eh.cemi_hesablanib::numeric, 2) AS hesablanib,
            ROUND(eh.net_eh::numeric, 2)          AS net,
            t.faktiki_gun, t.faktiki_saat
     FROM payroll.emek_haqqi eh
     JOIN period.donem d ON d.id = eh.donem_id
     LEFT JOIN hr.tabel_aylik t ON t.fin = eh.fin AND t.donem_id = eh.donem_id
     WHERE eh.fin = $1
     ORDER BY d.il, d.ay",
    params = list(fin)
  )
}

#  ── İşçi siyahısı (Q40 üçün dropdown choices)
fetch_iscci_choices <- function(con) {
  df <- DBI::dbGetQuery(
    con,
    "SELECT i.fin, i.tam_adi
     FROM hr.iscci i
     ORDER BY i.tam_adi"
  )
  setNames(df$fin, paste0(df$tam_adi, " (", df$fin, ")"))
}

#  ── Q40 üçün kart-tip profil
profile_layout <- function(df) {
  if (is.null(df) || nrow(df) == 0) {
    return(div(class = "profile-empty",
               h4("Tapılmadı"),
               p("Seçdiyiniz FİN üçün məlumat mövcud deyil.")))
  }
  r <- df[1, ]
  div(class = "profile-grid",
      div(class = "profile-card profile-main",
          h3(r$tam_adi %||% "—"),
          div(class = "profile-meta",
              span(class = "tag", paste("FİN:", r$fin %||% "—")),
              if (!is.null(r$cinsi) && !is.na(r$cinsi)) span(class = "tag", r$cinsi),
              if (!is.null(r$yas) && !is.na(r$yas)) span(class = "tag", paste0(r$yas, " yaş"))
          )
      ),
      div(class = "profile-card",
          h5("Vəzifə"), p(r$vezife %||% "—"),
          h5("Struktur bölmə"), p(r$struktur_bolme %||% "—")
      ),
      div(class = "profile-card",
          h5("Müqavilə statusu"), p(r$muqavile_statusu %||% "—"),
          h5("İşə başlama"), p(fmt_date(r$ise_baslama_tarixi)),
          h5("Müqavilə bitmə"), p(fmt_date(r$muqavile_bitme_tarixi))
      ),
      div(class = "profile-card",
          h5("Bazis ƏH"), p(fmt_azn(r$baza_eh)),
          h5("Cəmi hesablanmış"), p(fmt_azn(r$cemi_hesablanib)),
          h5("Net ƏH"), p(fmt_azn(r$net_eh)),
          h5("Bank"), p(r$bank_kodu %||% "—")
      ),
      div(class = "profile-card",
          h5("Faktiki gün (sonuncu ay)"), p(fmt_int(r$faktiki_gun)),
          h5("Faktiki saat (sonuncu ay)"), p(fmt_int(r$faktiki_saat)),
          h5("Cəmi günlük qeyd"), p(fmt_int(r$gunluk_qeyd))
      )
  )
}
