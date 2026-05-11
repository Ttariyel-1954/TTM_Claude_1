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
    sual = "Bazada qeyri-adi məlumat varmı? Çox aşağı (50-dən az) və ya çox yüksək (5000+) maaşlar, doğum tarixi olmayanlar."
  )
)

#  ID → sual axtarışı
ready_question_lookup <- function(id) {
  for (q in READY_QUESTIONS) {
    if (q$id == id) return(q$sual)
  }
  NULL
}
