#  ─────────────────────────────────────────────────────────────────────────────
#  TTM_TAM_Claude — 48 sorğu kataloqu (40 əsas + 8 Az qanunvericilik)
#  Çoxaylı versiya — `{donem_id}` placeholder ilə
#  Kvartal sorğularında `{il}` və `{kvartal}` placeholder-ləri istifadə olunur
#  ─────────────────────────────────────────────────────────────────────────────

QUERIES <- list(

  # ╔════════════════════════════════════════════════════════════════╗
  # ║  A.  MALİYYƏ / ƏMƏK HAQQI  (Q01–Q20)                           ║
  # ╚════════════════════════════════════════════════════════════════╝

  q01_umumi_eh_stat = list(
    id = "q01_umumi_eh_stat",
    kateqoriya = "Maliyyə", icon = "💰",
    baslıq = "Q01 — Ümumi əmək haqqı statistikası",
    tesvir = "Bütün işçilər üzrə cəmi brut, hesablanmış, vergi, DSMF, sığorta, net və yük faizi.",
    sql = "SELECT
  COUNT(*)                                                AS isci_sayi,
  ROUND(SUM(brut_eh)::numeric, 2)                         AS cemi_brut,
  ROUND(SUM(cemi_hesablanib)::numeric, 2)                 AS cemi_hesablanib,
  ROUND(SUM(gelir_vergisi)::numeric, 2)                   AS cemi_vergi,
  ROUND(SUM(sosial_sigorta)::numeric, 2)                  AS cemi_dsmf,
  ROUND(SUM(isszedm)::numeric, 2)                         AS cemi_issizlik,
  ROUND(SUM(tibbi_sigorta)::numeric, 2)                   AS cemi_tibbi,
  ROUND(SUM(COALESCE(cemi_tutulmalar,
            COALESCE(gelir_vergisi,0)+COALESCE(sosial_sigorta,0)
           +COALESCE(isszedm,0)+COALESCE(tibbi_sigorta,0)))::numeric, 2) AS cemi_tutulma,
  ROUND(SUM(net_eh)::numeric, 2)                          AS cemi_net,
  ROUND(SUM(bankla_odenen)::numeric, 2)                   AS cemi_odenen,
  ROUND(AVG(net_eh)::numeric, 2)                          AS orta_net,
  ROUND(MAX(net_eh)::numeric, 2)                          AS max_net,
  ROUND((SUM(COALESCE(cemi_tutulmalar,
            COALESCE(gelir_vergisi,0)+COALESCE(sosial_sigorta,0)
           +COALESCE(isszedm,0)+COALESCE(tibbi_sigorta,0)))
        / NULLIF(SUM(brut_eh),0) * 100)::numeric, 2)      AS yuk_faiz
FROM payroll.emek_haqqi
WHERE donem_id = {donem_id};",
    chart_type = "kpi_summary",
    chart_config = list(title = "Ümumi əmək haqqı strukturu")
  ),

  q02_orta_eh_vezife = list(
    id = "q02_orta_eh_vezife",
    kateqoriya = "Maliyyə", icon = "👔",
    baslıq = "Q02 — Vəzifəyə görə orta net əmək haqqı (top 10)",
    tesvir = "Ən yüksək orta net əmək haqqı olan ilk 10 vəzifə.",
    sql = "SELECT v.ad AS vezife,
       COUNT(*)                          AS isci_sayi,
       ROUND(AVG(e.net_eh)::numeric, 2)  AS orta_net_eh,
       ROUND(SUM(e.net_eh)::numeric, 2)  AS cemi_net_eh
FROM payroll.emek_haqqi e
JOIN ref.vezife v ON v.id = e.vezife_id
WHERE e.donem_id = {donem_id}
GROUP BY v.ad
HAVING COUNT(*) >= 3
ORDER BY orta_net_eh DESC
LIMIT 10;",
    chart_type = "hbar",
    chart_config = list(x = "orta_net_eh", y = "vezife",
                        title = "Top 10 vəzifə — orta net əmək haqqı")
  ),

  q03_eh_cinsiyyet = list(
    id = "q03_eh_cinsiyyet",
    kateqoriya = "Maliyyə", icon = "♀♂",
    baslıq = "Q03 — Cinsiyyətə görə əmək haqqı paylanması",
    tesvir = "Kişi və qadın işçilərin orta, minimum, maksimum və cəmi göstəriciləri.",
    sql = "SELECT i.cinsi,
       COUNT(*)                                AS isci_sayi,
       ROUND(AVG(e.net_eh)::numeric, 2)        AS orta_net_eh,
       ROUND(MIN(e.net_eh)::numeric, 2)        AS min_net,
       ROUND(MAX(e.net_eh)::numeric, 2)        AS max_net,
       ROUND(SUM(e.cemi_hesablanib)::numeric,2) AS cemi_hesablanib
FROM payroll.emek_haqqi e
JOIN hr.iscci i ON i.fin = e.fin
WHERE e.donem_id = {donem_id} AND i.cinsi IS NOT NULL
GROUP BY i.cinsi
ORDER BY i.cinsi;",
    chart_type = "grouped_bar",
    chart_config = list(x = "cinsi", y = "orta_net_eh",
                        title = "Cinsiyyət üzrə orta net əmək haqqı")
  ),

  q04_esas_elave = list(
    id = "q04_esas_elave",
    kateqoriya = "Maliyyə", icon = "⚖️",
    baslıq = "Q04 — Əsas vs Əlavə iş yeri əmək haqqı",
    tesvir = "Əsas və əlavə iş yeri qeydlərinin orta və cəmi göstəriciləri.",
    sql = "SELECT COALESCE(is_yeri, 'göstərilməyib') AS is_yeri,
       COUNT(*) AS qeyd_sayi,
       ROUND(AVG(net_eh)::numeric, 2)         AS orta_net,
       ROUND(SUM(net_eh)::numeric, 2)         AS cemi_net,
       ROUND(SUM(cemi_hesablanib)::numeric, 2) AS cemi_hesablanib
FROM payroll.emek_haqqi
WHERE donem_id = {donem_id}
GROUP BY is_yeri
ORDER BY cemi_net DESC NULLS LAST;",
    chart_type = "pie",
    chart_config = list(labels = "is_yeri", values = "cemi_net",
                        title = "Cəmi net əmək haqqının iş yeri üzrə paylanması")
  ),

  q05_bank_paylanma = list(
    id = "q05_bank_paylanma",
    kateqoriya = "Maliyyə", icon = "🏦",
    baslıq = "Q05 — Bank kodu üzrə paylanma",
    tesvir = "İşçilərin maaşlarının hansı bank/kassadan ödənildiyi.",
    sql = "SELECT bank_kodu,
       COUNT(*)                                AS isci_sayi,
       ROUND(SUM(bankla_odenen)::numeric, 2)   AS cemi_odenis,
       ROUND(AVG(bankla_odenen)::numeric, 2)   AS orta_odenis
FROM payroll.emek_haqqi
WHERE donem_id = {donem_id} AND bank_kodu IS NOT NULL
GROUP BY bank_kodu
ORDER BY cemi_odenis DESC NULLS LAST;",
    chart_type = "donut",
    chart_config = list(labels = "bank_kodu", values = "cemi_odenis",
                        title = "Cəmi ödəniş bank üzrə")
  ),

  q06_top20_eh = list(
    id = "q06_top20_eh",
    kateqoriya = "Maliyyə", icon = "🏆",
    baslıq = "Q06 — Top 20 ən yüksək maaşlı işçi",
    tesvir = "Net əmək haqqına görə ilk 20 işçinin tam siyahısı.",
    sql = "SELECT e.fin, i.tam_adi, v.ad AS vezife,
       e.net_eh, e.cemi_hesablanib, e.bank_kodu
FROM payroll.emek_haqqi e
JOIN hr.iscci i ON i.fin = e.fin
LEFT JOIN ref.vezife v ON v.id = e.vezife_id
WHERE e.donem_id = {donem_id}
ORDER BY e.net_eh DESC NULLS LAST
LIMIT 20;",
    chart_type = "hbar",
    chart_config = list(x = "net_eh", y = "tam_adi",
                        title = "Top 20 ən yüksək net əmək haqqı")
  ),

  q07_eh_diapazon = list(
    id = "q07_eh_diapazon",
    kateqoriya = "Maliyyə", icon = "📊",
    baslıq = "Q07 — Əmək haqqı diapazonları üzrə paylanma",
    tesvir = "İşçilərin neçəsinin hansı maaş aralığına düşdüyü.",
    sql = "SELECT
  CASE
    WHEN net_eh = 0     THEN '0 (ödənişsiz)'
    WHEN net_eh < 200   THEN '< 200'
    WHEN net_eh < 400   THEN '200-400'
    WHEN net_eh < 600   THEN '400-600'
    WHEN net_eh < 800   THEN '600-800'
    WHEN net_eh < 1000  THEN '800-1000'
    ELSE '> 1000'
  END AS diapazon,
  COUNT(*) AS isci_sayi
FROM payroll.emek_haqqi
WHERE donem_id = {donem_id}
GROUP BY diapazon
ORDER BY MIN(net_eh);",
    chart_type = "bar",
    chart_config = list(x = "diapazon", y = "isci_sayi",
                        title = "İşçi sayının net əmək haqqı diapazonları üzrə paylanması")
  ),

  q08_devlete_odeme = list(
    id = "q08_devlete_odeme",
    kateqoriya = "Maliyyə", icon = "🏛️",
    baslıq = "Q08 — Toplam dövlət ödəmələri",
    tesvir = "Gəlir vergisi, DSMF (3%), işsizlik (0.5%), tibbi (2%) sığortaların cəmi.",
    sql = "SELECT
  ROUND(SUM(gelir_vergisi)::numeric, 2)            AS gelir_vergisi,
  ROUND(SUM(sosial_sigorta)::numeric, 2)           AS dsmf_3pct,
  ROUND(SUM(isszedm)::numeric, 2)                  AS issizlik_05pct,
  ROUND(SUM(tibbi_sigorta)::numeric, 2)            AS tibbi_2pct,
  ROUND(SUM(gelir_vergisi + sosial_sigorta + isszedm + tibbi_sigorta)::numeric, 2) AS toplam_devlete
FROM payroll.emek_haqqi
WHERE donem_id = {donem_id};",
    chart_type = "pie_breakdown",
    chart_config = list(title = "Dövlət ödəmələrinin tərkibi",
                        labels = c("Gəlir vergisi","DSMF (3%)","İşsizlik (0.5%)","Tibbi (2%)"),
                        cols   = c("gelir_vergisi","dsmf_3pct","issizlik_05pct","tibbi_2pct"))
  ),

  q09_budce_nisbet = list(
    id = "q09_budce_nisbet",
    kateqoriya = "Maliyyə", icon = "💼",
    baslıq = "Q09 — Büdcədən maliyyələşən hissə nisbəti",
    tesvir = "Toplam hesablanmış əmək haqqının neçə faizi dövlət büdcəsindən qarşılanır.",
    sql = "SELECT
  ROUND(SUM(cemi_hesablanib)::numeric, 2) AS toplam_hesablanib,
  ROUND(SUM(budce_meblegi)::numeric, 2)   AS budce_hissesi,
  ROUND(100.0 * SUM(budce_meblegi) / NULLIF(SUM(cemi_hesablanib),0), 2) AS budce_faiz
FROM payroll.emek_haqqi
WHERE donem_id = {donem_id};",
    chart_type = "progress",
    chart_config = list(numerator = "budce_hissesi", denominator = "toplam_hesablanib",
                        pct = "budce_faiz",
                        title = "Toplam fonddan büdcə payı")
  ),

  q10_borclu_iscci = list(
    id = "q10_borclu_iscci",
    kateqoriya = "Maliyyə", icon = "💳",
    baslıq = "Q10 — Qalıq borc qeydləri (hər iki istiqamət)",
    tesvir = "Qalıq borc sıfırdan fərqli olan işçilər. Müsbət = işçi şirkətə borcludur, mənfi = şirkət işçiyə borcludur (ödənməmiş qalıq).",
    sql = "SELECT e.fin, i.tam_adi, v.ad AS vezife,
       CASE WHEN e.qaliq_borc > 0 THEN 'işçi → şirkət'
            WHEN e.qaliq_borc < 0 THEN 'şirkət → işçi'
       END AS yon,
       ROUND(ABS(e.qaliq_borc)::numeric, 2) AS meblag,
       e.qaliq_borc, e.bankla_odenen, e.net_eh
FROM payroll.emek_haqqi e
JOIN hr.iscci i ON i.fin = e.fin
LEFT JOIN ref.vezife v ON v.id = e.vezife_id
WHERE e.donem_id = {donem_id} AND COALESCE(e.qaliq_borc,0) <> 0
ORDER BY ABS(e.qaliq_borc) DESC
LIMIT 50;",
    chart_type = "hbar_top",
    chart_config = list(x = "meblag", y = "tam_adi", n = 15,
                        title = "Top 15 ən böyük qalıq (mütləq dəyər)")
  ),

  q11_mehkeme_tutulma = list(
    id = "q11_mehkeme_tutulma",
    kateqoriya = "Maliyyə", icon = "⚖️",
    baslıq = "Q11 — Məhkəmə tutulmaları olan işçilər",
    tesvir = "Məhkəmə qərarı ilə əmək haqqından tutulma aparılan işçilər.",
    sql = "SELECT e.fin, i.tam_adi, e.mehkeme_tutulmasi, e.mehkeme_icra,
       e.cemi_hesablanib, e.net_eh
FROM payroll.emek_haqqi e
JOIN hr.iscci i ON i.fin = e.fin
WHERE e.donem_id = {donem_id}
  AND (COALESCE(e.mehkeme_tutulmasi,0) > 0 OR COALESCE(e.mehkeme_icra,0) > 0)
ORDER BY e.mehkeme_icra DESC NULLS LAST;",
    chart_type = "scatter",
    chart_config = list(x = "cemi_hesablanib", y = "mehkeme_icra",
                        text = "tam_adi",
                        title = "Hesablanmış əmək haqqı vs məhkəmə icra məbləği")
  ),

  q12_sifir_eh = list(
    id = "q12_sifir_eh",
    kateqoriya = "Maliyyə", icon = "0️⃣",
    baslıq = "Q12 — Sıfır maaşlı işçilər",
    tesvir = "Net və ya hesablanmış məbləği sıfır olan işçilər (məzuniyyət/işdən çıxma).",
    sql = "SELECT e.fin, i.tam_adi, v.ad AS vezife,
       e.tarif_emek_haqqi, e.brut_eh, e.net_eh
FROM payroll.emek_haqqi e
JOIN hr.iscci i ON i.fin = e.fin
LEFT JOIN ref.vezife v ON v.id = e.vezife_id
WHERE e.donem_id = {donem_id}
  AND (COALESCE(e.net_eh,0) = 0 OR COALESCE(e.cemi_hesablanib,0) = 0)
ORDER BY i.tam_adi;",
    chart_type = "table_only",
    chart_config = list(title = "Bu sorğu üçün qrafik nəzərdə tutulmayıb")
  ),

  q13_mukafat_alanlar = list(
    id = "q13_mukafat_alanlar",
    kateqoriya = "Maliyyə", icon = "🎁",
    baslıq = "Q13 — Mükafat və əlavə ödəmələr alanlar",
    tesvir = "Mükafat, əlavə iş icrası və orta əmək haqqı saxlanma ödənişi alanlar.",
    sql = "SELECT e.fin, i.tam_adi, e.mukafat, e.elave_is_icrasi, e.orta_eh_saxlanan
FROM payroll.emek_haqqi e
JOIN hr.iscci i ON i.fin = e.fin
WHERE e.donem_id = {donem_id}
  AND (COALESCE(e.mukafat,0) > 0 OR COALESCE(e.elave_is_icrasi,0) > 0
       OR COALESCE(e.orta_eh_saxlanan,0) > 0)
ORDER BY (COALESCE(e.mukafat,0) + COALESCE(e.elave_is_icrasi,0) + COALESCE(e.orta_eh_saxlanan,0)) DESC
LIMIT 50;",
    chart_type = "stacked_bar_top",
    chart_config = list(y = "tam_adi", n = 15,
                        cols = c("mukafat","elave_is_icrasi","orta_eh_saxlanan"),
                        title = "Top 15 — mükafat + əlavə iş + orta saxlanma")
  ),

  q14_mez_kompensasiya = list(
    id = "q14_mez_kompensasiya",
    kateqoriya = "Maliyyə", icon = "🏖️",
    baslıq = "Q14 — Məzuniyyət kompensasiyası alanlar",
    tesvir = "İşdən çıxma zamanı istifadə olunmamış məzuniyyət üçün kompensasiya alanlar.",
    sql = "SELECT e.fin, i.tam_adi, v.ad AS vezife, e.mez_kompensasiya
FROM payroll.emek_haqqi e
JOIN hr.iscci i ON i.fin = e.fin
LEFT JOIN ref.vezife v ON v.id = e.vezife_id
WHERE e.donem_id = {donem_id} AND COALESCE(e.mez_kompensasiya,0) > 0
ORDER BY e.mez_kompensasiya DESC;",
    chart_type = "hbar",
    chart_config = list(x = "mez_kompensasiya", y = "tam_adi",
                        title = "Məzuniyyət kompensasiyası")
  ),

  q15_xestelik = list(
    id = "q15_xestelik",
    kateqoriya = "Maliyyə", icon = "🤒",
    baslıq = "Q15 — Xəstəlik müavinəti alanlar",
    tesvir = "Şirkət (3 gün) və DSMF (4-14 gün) tərəfindən ödənilən xəstəlik müavinətləri.",
    sql = "SELECT e.fin, i.tam_adi,
       e.xestelik_3_gun  AS xestelik_sirket,
       e.xestelik_14_gun AS xestelik_dsmf,
       (COALESCE(e.xestelik_3_gun,0) + COALESCE(e.xestelik_14_gun,0)) AS cemi_xestelik
FROM payroll.emek_haqqi e
JOIN hr.iscci i ON i.fin = e.fin
WHERE e.donem_id = {donem_id}
  AND (COALESCE(e.xestelik_3_gun,0) > 0 OR COALESCE(e.xestelik_14_gun,0) > 0)
ORDER BY cemi_xestelik DESC;",
    chart_type = "stacked_bar",
    chart_config = list(y = "tam_adi", cols = c("xestelik_sirket","xestelik_dsmf"),
                        title = "Xəstəlik müavinətləri — şirkət və DSMF")
  ),

  q16_vergi_yuku_vezife = list(
    id = "q16_vergi_yuku_vezife",
    kateqoriya = "Maliyyə", icon = "📉",
    baslıq = "Q16 — Vəzifələr üzrə vergi və sığorta yükü (faiz)",
    tesvir = "Hər vəzifə üçün toplam tutulmaların hesablanmış məbləğə nisbəti.",
    sql = "SELECT v.ad AS vezife,
       COUNT(*) AS isci,
       ROUND(SUM(e.cemi_hesablanib)::numeric, 2) AS cemi_hesablanib,
       ROUND(SUM(e.gelir_vergisi + e.sosial_sigorta + e.isszedm + e.tibbi_sigorta)::numeric, 2) AS cemi_tutulma,
       ROUND(100.0 * SUM(e.gelir_vergisi + e.sosial_sigorta + e.isszedm + e.tibbi_sigorta)
             / NULLIF(SUM(e.cemi_hesablanib),0), 2) AS tutulma_faiz
FROM payroll.emek_haqqi e
LEFT JOIN ref.vezife v ON v.id = e.vezife_id
WHERE e.donem_id = {donem_id}
GROUP BY v.ad
HAVING SUM(e.cemi_hesablanib) > 0
ORDER BY tutulma_faiz DESC
LIMIT 15;",
    chart_type = "hbar",
    chart_config = list(x = "tutulma_faiz", y = "vezife",
                        title = "Top 15 vəzifə — tutulma faizi (%)")
  ),

  q17_kassa_alanlar = list(
    id = "q17_kassa_alanlar",
    kateqoriya = "Maliyyə", icon = "💵",
    baslıq = "Q17 — Kassa ilə ödənənlər (bank hesabsız)",
    tesvir = "Bank ödənişi yerinə kassadan və ya hesabsız ödəniş alanlar.",
    sql = "SELECT e.fin, i.tam_adi, v.ad AS vezife,
       e.bank_kodu, e.kassa_meblegi, e.net_eh
FROM payroll.emek_haqqi e
JOIN hr.iscci i ON i.fin = e.fin
LEFT JOIN ref.vezife v ON v.id = e.vezife_id
WHERE e.donem_id = {donem_id}
  AND (e.bank_kodu = 'Kassa' OR COALESCE(e.kassa_meblegi,0) > 0
       OR e.hesab_nomresi IS NULL)
ORDER BY e.net_eh DESC NULLS LAST;",
    chart_type = "table_only",
    chart_config = list(title = "Bu sorğu üçün qrafik nəzərdə tutulmayıb")
  ),

  q18_esas_elave_cemi = list(
    id = "q18_esas_elave_cemi",
    kateqoriya = "Maliyyə", icon = "➕",
    baslıq = "Q18 — Eyni işçinin əsas+əlavə cəmi qazancı",
    tesvir = "Həm əsas, həm əlavə iş yerində qeydi olan işçilərin tam toplam neti.",
    sql = "SELECT e.fin, i.tam_adi,
       SUM(CASE WHEN LOWER(e.is_yeri) LIKE 'əsas%'  THEN e.net_eh ELSE 0 END) AS net_esas,
       SUM(CASE WHEN LOWER(e.is_yeri) LIKE 'əlavə%' THEN e.net_eh ELSE 0 END) AS net_elave,
       SUM(e.net_eh) AS toplam_net
FROM payroll.emek_haqqi e
JOIN hr.iscci i ON i.fin = e.fin
WHERE e.donem_id = {donem_id}
GROUP BY e.fin, i.tam_adi
HAVING COUNT(DISTINCT e.is_yeri) > 1
ORDER BY toplam_net DESC
LIMIT 30;",
    chart_type = "stacked_bar",
    chart_config = list(y = "tam_adi", cols = c("net_esas","net_elave"),
                        title = "Əsas və əlavə iş yerindən toplam net")
  ),

  q19_qaliq_borc = list(
    id = "q19_qaliq_borc",
    kateqoriya = "Maliyyə", icon = "❗",
    baslıq = "Q19 — Bankla ödənməmiş qalıq",
    tesvir = "Net əmək haqqı ilə bankla ödənən arasında ferqli olan işçilər.",
    sql = "SELECT e.fin, i.tam_adi,
       e.net_eh, e.bankla_odenen, e.qaliq_borc,
       (e.net_eh - COALESCE(e.bankla_odenen, 0)) AS ferq
FROM payroll.emek_haqqi e
JOIN hr.iscci i ON i.fin = e.fin
WHERE e.donem_id = {donem_id}
  AND (COALESCE(e.qaliq_borc,0) > 0
       OR (e.net_eh > COALESCE(e.bankla_odenen, 0) + 1))
ORDER BY ferq DESC NULLS LAST;",
    chart_type = "table_only",
    chart_config = list(title = "Bu sorğu üçün qrafik nəzərdə tutulmayıb")
  ),

  q20_top10_odenis = list(
    id = "q20_top10_odenis",
    kateqoriya = "Maliyyə", icon = "💎",
    baslıq = "Q20 — Top 10 ən böyük tək ödəniş",
    tesvir = "Bankla edilmiş ən böyük 10 köçürmə.",
    sql = "SELECT e.fin, i.tam_adi, v.ad AS vezife,
       e.bankla_odenen, e.bank_kodu, e.is_yeri
FROM payroll.emek_haqqi e
JOIN hr.iscci i ON i.fin = e.fin
LEFT JOIN ref.vezife v ON v.id = e.vezife_id
WHERE e.donem_id = {donem_id}
ORDER BY e.bankla_odenen DESC NULLS LAST
LIMIT 10;",
    chart_type = "hbar",
    chart_config = list(x = "bankla_odenen", y = "tam_adi",
                        title = "Top 10 ən böyük bank ödənişi")
  ),

  # ╔════════════════════════════════════════════════════════════════╗
  # ║  B.  HR / TABEL  (Q21–Q40)                                     ║
  # ╚════════════════════════════════════════════════════════════════╝

  q21_yas_paylanmasi = list(
    id = "q21_yas_paylanmasi",
    kateqoriya = "HR", icon = "🎂",
    baslıq = "Q21 — İşçilərin yaş paylanması",
    tesvir = "Bu dövrdə əmək haqqı alan işçilərin yaş qruplarına görə paylanması.",
    sql = "WITH iscci_dovr AS (
  SELECT DISTINCT e.fin, i.dogum_tarixi
  FROM payroll.emek_haqqi e
  JOIN hr.iscci i ON i.fin = e.fin
  WHERE e.donem_id = {donem_id} AND i.dogum_tarixi IS NOT NULL
)
SELECT
  CASE
    WHEN age < 25 THEN '< 25'
    WHEN age < 35 THEN '25-34'
    WHEN age < 45 THEN '35-44'
    WHEN age < 55 THEN '45-54'
    WHEN age < 65 THEN '55-64'
    ELSE '65+'
  END AS yas_qrupu,
  COUNT(*) AS isci_sayi
FROM (
  SELECT EXTRACT(YEAR FROM AGE(dogum_tarixi))::INT AS age FROM iscci_dovr
) sub
GROUP BY yas_qrupu
ORDER BY MIN(age);",
    chart_type = "bar",
    chart_config = list(x = "yas_qrupu", y = "isci_sayi",
                        title = "İşçilərin yaş qrupları üzrə paylanması")
  ),

  q22_cinsiyyet_say = list(
    id = "q22_cinsiyyet_say",
    kateqoriya = "HR", icon = "👥",
    baslıq = "Q22 — Cinsiyyətə görə işçi sayı",
    tesvir = "Bu dövrdə əmək haqqı alan işçilərin cinsiyyət üzrə paylanması.",
    sql = "SELECT i.cinsi, COUNT(DISTINCT e.fin) AS isci_sayi
FROM payroll.emek_haqqi e
JOIN hr.iscci i ON i.fin = e.fin
WHERE e.donem_id = {donem_id} AND i.cinsi IS NOT NULL
GROUP BY i.cinsi
ORDER BY isci_sayi DESC;",
    chart_type = "pie",
    chart_config = list(labels = "cinsi", values = "isci_sayi",
                        title = "Cinsiyyət paylanması")
  ),

  q23_vezife_say = list(
    id = "q23_vezife_say",
    kateqoriya = "HR", icon = "📋",
    baslıq = "Q23 — Vəzifə üzrə işçi paylanması",
    tesvir = "Bütün vəzifələr və hər birində neçə işçinin olduğu.",
    sql = "SELECT v.ad AS vezife, COUNT(DISTINCT r.fin) AS isci_sayi
FROM hr.reyestr r
JOIN ref.vezife v ON v.id = r.vezife_id
WHERE r.donem_id = {donem_id}
GROUP BY v.ad
ORDER BY isci_sayi DESC
LIMIT 30;",
    chart_type = "hbar",
    chart_config = list(x = "isci_sayi", y = "vezife",
                        title = "Vəzifə üzrə işçi sayı (top 30)")
  ),

  q24_top20_mekteb = list(
    id = "q24_top20_mekteb",
    kateqoriya = "HR", icon = "🏫",
    baslıq = "Q24 — Top 20 məktəb / iş məkanı üzrə işçi",
    tesvir = "Ən çox işçisi olan ilk 20 iş məkanı.",
    sql = "SELECT m.ad AS is_mekani, COUNT(DISTINCT t.fin) AS isci_sayi
FROM hr.tabel_aylik t
JOIN ref.is_mekani m ON m.id = t.is_mekani_id
WHERE t.donem_id = {donem_id}
GROUP BY m.ad
ORDER BY isci_sayi DESC
LIMIT 20;",
    chart_type = "hbar",
    chart_config = list(x = "isci_sayi", y = "is_mekani",
                        title = "Top 20 iş məkanı — işçi sayı")
  ),

  q25_muqavile_status = list(
    id = "q25_muqavile_status",
    kateqoriya = "HR", icon = "📜",
    baslıq = "Q25 — Müqavilə statusu paylanması",
    tesvir = "Reyestrdəki bütün müqavilə statuslarının payı.",
    sql = "SELECT muqavile_statusu, COUNT(*) AS qeyd_sayi
FROM hr.reyestr
WHERE donem_id = {donem_id} AND muqavile_statusu IS NOT NULL
GROUP BY muqavile_statusu
ORDER BY qeyd_sayi DESC;",
    chart_type = "pie",
    chart_config = list(labels = "muqavile_statusu", values = "qeyd_sayi",
                        title = "Müqavilə statusu paylanması")
  ),

  q26_muqavile_novu = list(
    id = "q26_muqavile_novu",
    kateqoriya = "HR", icon = "📝",
    baslıq = "Q26 — Müqavilə növü paylanması",
    tesvir = "Bağlanmış / dəyişdirilmiş müqavilələrin nisbəti.",
    sql = "SELECT muqavile_novu, COUNT(*) AS qeyd
FROM hr.reyestr
WHERE donem_id = {donem_id} AND muqavile_novu IS NOT NULL
GROUP BY muqavile_novu
ORDER BY qeyd DESC;",
    chart_type = "pie",
    chart_config = list(labels = "muqavile_novu", values = "qeyd",
                        title = "Müqavilə növü paylanması")
  ),

  q27_ise_baslama_trend = list(
    id = "q27_ise_baslama_trend",
    kateqoriya = "HR", icon = "📈",
    baslıq = "Q27 — İşə başlama tarixi (il-ay paylanması)",
    tesvir = "Bu dövrdəki müqavilə qeydləri üzrə yeni işə qəbul tarixləri.",
    sql = "SELECT TO_CHAR(ise_baslama_tarixi, 'YYYY-MM') AS ay,
       COUNT(*) AS yeni_iscci
FROM hr.reyestr
WHERE donem_id = {donem_id} AND ise_baslama_tarixi IS NOT NULL
GROUP BY ay
ORDER BY ay;",
    chart_type = "line",
    chart_config = list(x = "ay", y = "yeni_iscci",
                        title = "Aylar üzrə yeni işə qəbul")
  ),

  q28_isden_cixanlar = list(
    id = "q28_isden_cixanlar",
    kateqoriya = "HR", icon = "🚪",
    baslıq = "Q28 — İşdən çıxma riski",
    tesvir = "Müqavilə statusu 'çıxılıb' və ya kompensasiya alanlar.",
    sql = "SELECT r.fin, i.tam_adi, v.ad AS vezife,
       r.muqavile_statusu, r.muqavile_bitme_tarixi,
       e.mez_kompensasiya
FROM hr.reyestr r
JOIN hr.iscci i ON i.fin = r.fin
LEFT JOIN ref.vezife v ON v.id = r.vezife_id
LEFT JOIN payroll.emek_haqqi e ON e.fin = r.fin AND e.donem_id = r.donem_id
WHERE r.donem_id = {donem_id}
  AND (r.muqavile_statusu ILIKE '%çıxıl%'
       OR COALESCE(e.mez_kompensasiya,0) > 0)
ORDER BY r.muqavile_bitme_tarixi DESC NULLS LAST;",
    chart_type = "table_only",
    chart_config = list(title = "Bu sorğu üçün qrafik nəzərdə tutulmayıb")
  ),

  q29_muqavile_bitme = list(
    id = "q29_muqavile_bitme",
    kateqoriya = "HR", icon = "⏰",
    baslıq = "Q29 — Yaxınlaşan müqavilə bitmələri (90 gün)",
    tesvir = "Növbəti 90 gün ərzində bitəcək müqavilələr.",
    sql = "SELECT r.fin, i.tam_adi, v.ad AS vezife,
       r.muqavile_bitme_tarixi,
       (r.muqavile_bitme_tarixi - CURRENT_DATE) AS qalan_gun
FROM hr.reyestr r
JOIN hr.iscci i ON i.fin = r.fin
LEFT JOIN ref.vezife v ON v.id = r.vezife_id
WHERE r.donem_id = {donem_id}
  AND r.muqavile_bitme_tarixi BETWEEN CURRENT_DATE AND CURRENT_DATE + 90
ORDER BY r.muqavile_bitme_tarixi;",
    chart_type = "table_only",
    chart_config = list(title = "Bu sorğu üçün qrafik nəzərdə tutulmayıb")
  ),

  q30_aylik_saat = list(
    id = "q30_aylik_saat",
    kateqoriya = "Tabel", icon = "🕐",
    baslıq = "Q30 — Aylıq toplam saat (faktiki vs normativ)",
    tesvir = "Bu dövr üçün cəmi faktiki və normativ saat müqayisəsi.",
    sql = "SELECT
  SUM(faktiki_saat)  AS cemi_faktiki_saat,
  SUM(normativ_saat) AS cemi_normativ_saat,
  ROUND(AVG(faktiki_saat)::numeric, 1) AS orta_faktiki,
  ROUND(AVG(normativ_saat)::numeric, 1) AS orta_normativ,
  COUNT(*) AS qeyd_sayi
FROM hr.tabel_aylik
WHERE donem_id = {donem_id};",
    chart_type = "table_only",
    chart_config = list(title = "Aylıq toplam saat (tabel)")
  ),

  q31_status_paylanma = list(
    id = "q31_status_paylanma",
    kateqoriya = "Tabel", icon = "🔖",
    baslıq = "Q31 — Tabel günlərinin paylanması",
    tesvir = "İş, məzuniyyət, xəstəlik və digər günlərin sayı.",
    sql = "SELECT
  SUM(faktiki_gun)    AS faktiki_gun,
  SUM(mezuniyet_gunu) AS mezuniyyet_gun,
  SUM(xestelik_gunu)  AS xestelik_gun,
  SUM(digər_gunler)   AS digər_gun
FROM hr.tabel_aylik
WHERE donem_id = {donem_id};",
    chart_type = "pie_breakdown",
    chart_config = list(title = "Tabel gün strukturu",
                        labels = c('Faktiki','Məzuniyyət','Xəstəlik','Digər'),
                        cols   = c('faktiki_gun','mezuniyyet_gun','xestelik_gun','digər_gun'))
  ),

  q32_orta_gun_vezife = list(
    id = "q32_orta_gun_vezife",
    kateqoriya = "Tabel", icon = "📅",
    baslıq = "Q32 — Vəzifəyə görə orta faktiki gün/saat",
    tesvir = "Hər vəzifə üzrə orta iştirak günü və saatı.",
    sql = "SELECT v.ad AS vezife,
       ROUND(AVG(t.faktiki_gun)::numeric, 1)  AS orta_gun,
       ROUND(AVG(t.faktiki_saat)::numeric, 1) AS orta_saat,
       COUNT(*) AS qeyd
FROM hr.tabel_aylik t
LEFT JOIN ref.vezife v ON v.id = t.vezife_id
WHERE t.donem_id = {donem_id}
GROUP BY v.ad
HAVING COUNT(*) >= 3
ORDER BY orta_gun DESC
LIMIT 15;",
    chart_type = "hbar",
    chart_config = list(x = "orta_gun", y = "vezife",
                        title = "Top 15 vəzifə — orta faktiki iş günü")
  ),

  q33_az_istirakli = list(
    id = "q33_az_istirakli",
    kateqoriya = "Tabel", icon = "📉",
    baslıq = "Q33 — Az iştirakçı işçilər (10 gündən az)",
    tesvir = "Aylıq tabeldə əsas iş yerində 10 gündən az qeyd olunan işçilər.",
    sql = "SELECT t.fin, t.tam_adi, v.ad AS vezife,
       t.faktiki_gun, t.normativ_gun
FROM hr.tabel_aylik t
LEFT JOIN ref.vezife v ON v.id = t.vezife_id
WHERE t.donem_id = {donem_id}
  AND t.faktiki_gun < 10
  AND (t.is_yeri ILIKE 'əsas%' OR t.is_yeri IS NULL)
ORDER BY t.faktiki_gun;",
    chart_type = "table_only",
    chart_config = list(title = "Bu sorğu üçün qrafik nəzərdə tutulmayıb")
  ),

  q34_tam_istirakli = list(
    id = "q34_tam_istirakli",
    kateqoriya = "Tabel", icon = "✅",
    baslıq = "Q34 — Tam iştirakçı işçilər (faktiki = normativ)",
    tesvir = "Bütün normativ günləri işləmiş işçilərin sayı və faizi.",
    sql = "SELECT
  COUNT(*) FILTER (WHERE faktiki_gun = normativ_gun) AS tam_istirakli,
  COUNT(*) AS toplam,
  ROUND(100.0 * COUNT(*) FILTER (WHERE faktiki_gun = normativ_gun) / NULLIF(COUNT(*),0)::numeric, 2) AS faiz
FROM hr.tabel_aylik
WHERE donem_id = {donem_id}
  AND (is_yeri ILIKE 'əsas%' OR is_yeri IS NULL)
  AND normativ_gun > 0;",
    chart_type = "progress",
    chart_config = list(numerator = "tam_istirakli", denominator = "toplam",
                        pct = "faiz",
                        title = "Tam iştirakçı işçilərin payı")
  ),

  q35_mezuniyyet = list(
    id = "q35_mezuniyyet",
    kateqoriya = "Tabel", icon = "🏖️",
    baslıq = "Q35 — Məzuniyyət günü olanlar",
    tesvir = "Bu ay tabeldə məzuniyyət günü qeyd edilmiş işçilər.",
    sql = "SELECT t.fin, i.tam_adi, t.mezuniyet_gunu
FROM hr.tabel_aylik t
JOIN hr.iscci i ON i.fin = t.fin
WHERE t.donem_id = {donem_id} AND COALESCE(t.mezuniyet_gunu,0) > 0
ORDER BY t.mezuniyet_gunu DESC;",
    chart_type = "hbar",
    chart_config = list(x = "mezuniyet_gunu", y = "tam_adi",
                        title = "Məzuniyyət — gün sayı")
  ),

  q36_xestelik_hal = list(
    id = "q36_xestelik_hal",
    kateqoriya = "Tabel", icon = "🏥",
    baslıq = "Q36 — Xəstəlik halları (gün üzrə)",
    tesvir = "Tabeldə xəstəlik günü olan işçilər.",
    sql = "SELECT t.fin, i.tam_adi, t.xestelik_gunu
FROM hr.tabel_aylik t
JOIN hr.iscci i ON i.fin = t.fin
WHERE t.donem_id = {donem_id} AND COALESCE(t.xestelik_gunu,0) > 0
ORDER BY t.xestelik_gunu DESC;",
    chart_type = "hbar",
    chart_config = list(x = "xestelik_gunu", y = "tam_adi",
                        title = "Xəstəlik gün sayı — işçilər")
  ),

  q37_diger_gunler = list(
    id = "q37_diger_gunler",
    kateqoriya = "Tabel", icon = "📌",
    baslıq = "Q37 — Digər gün statusları",
    tesvir = "Tabeldə 'digər_gunler' qrafına düşən işçilər (ezamiyyət, təhsil və s.).",
    sql = "SELECT t.fin, i.tam_adi, t.digər_gunler
FROM hr.tabel_aylik t
JOIN hr.iscci i ON i.fin = t.fin
WHERE t.donem_id = {donem_id} AND COALESCE(t.digər_gunler,0) > 0
ORDER BY t.digər_gunler DESC
LIMIT 50;",
    chart_type = "hbar",
    chart_config = list(x = "digər_gunler", y = "tam_adi",
                        title = "Digər gün sayı")
  ),

  q38_top30_mekteb_eh = list(
    id = "q38_top30_mekteb_eh",
    kateqoriya = "HR", icon = "🏛️",
    baslıq = "Q38 — Top 30 iş məkanının orta əmək haqqı",
    tesvir = "Bu dövrdə ən yüksək orta cəmi hesablanmış əmək haqqı olan ilk 30 iş məkanı.",
    sql = "SELECT m.ad AS mekteb,
       COUNT(DISTINCT e.fin) AS isci,
       ROUND(AVG(e.cemi_hesablanib)::numeric, 2) AS orta_eh
FROM payroll.emek_haqqi e
JOIN ref.is_mekani m ON m.id = e.is_mekani_id
WHERE e.donem_id = {donem_id}
GROUP BY m.ad
HAVING COUNT(*) >= 3
ORDER BY orta_eh DESC NULLS LAST
LIMIT 30;",
    chart_type = "hbar",
    chart_config = list(x = "orta_eh", y = "mekteb",
                        title = "Top 30 iş məkanı — orta cəmi əmək haqqı")
  ),

  q39_top20_aktiv = list(
    id = "q39_top20_aktiv",
    kateqoriya = "Tabel", icon = "⚡",
    baslıq = "Q39 — Top 20 ən aktiv işçi (faktiki saat)",
    tesvir = "Bu ay üzrə ən çox faktiki saat qeyd edilmiş işçilər.",
    sql = "SELECT t.fin, i.tam_adi, v.ad AS vezife,
       t.faktiki_saat, t.faktiki_gun
FROM hr.tabel_aylik t
JOIN hr.iscci i ON i.fin = t.fin
LEFT JOIN ref.vezife v ON v.id = t.vezife_id
WHERE t.donem_id = {donem_id}
ORDER BY t.faktiki_saat DESC NULLS LAST
LIMIT 20;",
    chart_type = "hbar",
    chart_config = list(x = "faktiki_saat", y = "tam_adi",
                        title = "Top 20 ən aktiv işçi — faktiki saat")
  ),

  q40_iscci_profil = list(
    id = "q40_iscci_profil",
    kateqoriya = "HR", icon = "🪪",
    baslıq = "Q40 — İşçinin tam profili (FİN seçimi ilə)",
    tesvir = "Seçilmiş işçi üçün tam HR + maaş + tabel mənzərəsi (cari dövr).",
    sql = "SELECT
  i.fin, i.tam_adi, i.cinsi, i.dogum_tarixi,
  EXTRACT(YEAR FROM AGE(i.dogum_tarixi))::INT AS yas,
  v.ad AS vezife, e.struktur_bolme, r.muqavile_statusu,
  r.ise_baslama_tarixi, r.muqavile_bitme_tarixi,
  e.tarif_emek_haqqi AS baza_eh, e.cemi_hesablanib, e.net_eh, e.bank_kodu,
  t.faktiki_gun, t.faktiki_saat
FROM hr.iscci i
LEFT JOIN hr.reyestr r ON r.fin = i.fin AND r.donem_id = {donem_id}
LEFT JOIN ref.vezife v ON v.id = r.vezife_id
LEFT JOIN payroll.emek_haqqi e ON e.fin = i.fin AND e.donem_id = {donem_id}
LEFT JOIN hr.tabel_aylik   t ON t.fin = i.fin AND t.donem_id = {donem_id}
WHERE i.fin = $1
LIMIT 1;",
    chart_type = "profile",
    chart_config = list(title = "İşçi profili"),
    parametrli = TRUE
  ),

  # ╔════════════════════════════════════════════════════════════════╗
  # ║  C.  Az qanunvericilik (Q41–Q48) — yeni                        ║
  # ╚════════════════════════════════════════════════════════════════╝

  q41_dsmf_forma_1 = list(
    id = "q41_dsmf_forma_1",
    kateqoriya = "Az qanunvericilik", icon = "🏛️",
    baslıq = "Q41 — DSMF Forma 1 (aylıq)",
    tesvir = "DSMF aylıq forma üçün xülasə: işçi sayı, brut, hesablanmış DSMF, gözlənilən 3% və fərq.",
    sql = "SELECT
    d.ay_adi || ' ' || d.il                           AS dovr,
    COUNT(DISTINCT eh.fin)                            AS isci_sayi,
    ROUND(SUM(eh.brut_eh)::numeric, 2)                AS cemi_brut,
    ROUND(SUM(eh.sosial_sigorta)::numeric, 2)         AS cemi_dsmf,
    ROUND((SUM(eh.brut_eh) * 0.03)::numeric, 2)       AS gozlenilen_3_faiz,
    ROUND((SUM(eh.sosial_sigorta) - SUM(eh.brut_eh) * 0.03)::numeric, 2) AS fork
FROM payroll.emek_haqqi eh
JOIN period.donem d ON d.id = eh.donem_id
WHERE eh.donem_id = {donem_id}
GROUP BY d.ay_adi, d.il, d.ay;",
    chart_type = "table_only",
    chart_config = list(title = "DSMF Forma 1")
  ),

  q42_dsmf_kisi_qadin = list(
    id = "q42_dsmf_kisi_qadin",
    kateqoriya = "Az qanunvericilik", icon = "♀♂",
    baslıq = "Q42 — DSMF kişi/qadın bölgüsü",
    tesvir = "Cinsiyyət üzrə DSMF və brut göstəriciləri.",
    sql = "SELECT
    COALESCE(i.cinsi, 'göstərilməyib')           AS cinsi,
    COUNT(DISTINCT eh.fin)                       AS isci_sayi,
    ROUND(SUM(eh.brut_eh)::numeric, 2)           AS cemi_brut,
    ROUND(SUM(eh.sosial_sigorta)::numeric, 2)    AS cemi_dsmf,
    ROUND(AVG(eh.brut_eh)::numeric, 2)           AS orta_brut
FROM payroll.emek_haqqi eh
JOIN hr.iscci i ON i.fin = eh.fin
WHERE eh.donem_id = {donem_id}
GROUP BY i.cinsi
ORDER BY isci_sayi DESC;",
    chart_type = "grouped_bar",
    chart_config = list(x = "cinsi", y = "cemi_dsmf",
                        title = "Cinsiyyət üzrə DSMF")
  ),

  q43_vergi_forma_102 = list(
    id = "q43_vergi_forma_102",
    kateqoriya = "Az qanunvericilik", icon = "📋",
    baslıq = "Q43 — Vergi Forma 102 (aylıq)",
    tesvir = "Vergi qruplarına görə işçi sayı və hesablanmış vergi (ƏM 102 kateqoriyaları).",
    sql = "WITH vergi_qruplari AS (
  SELECT eh.fin, eh.brut_eh, eh.gelir_vergisi,
    CASE
      WHEN eh.brut_eh < 200    THEN '1. 0% qrup (< 200)'
      WHEN eh.brut_eh <= 2500  THEN '2. 14% qrup (200-2500)'
      ELSE                          '3. 14% qrup (2500+)'
    END AS qrup
  FROM payroll.emek_haqqi eh
  WHERE eh.donem_id = {donem_id} AND eh.brut_eh > 0
)
SELECT qrup, COUNT(*) AS isci_sayi,
    ROUND(SUM(brut_eh)::numeric, 2)       AS cemi_brut,
    ROUND(SUM(gelir_vergisi)::numeric, 2) AS cemi_vergi,
    ROUND(AVG(gelir_vergisi)::numeric, 2) AS orta_vergi
FROM vergi_qruplari
GROUP BY qrup
ORDER BY qrup;",
    chart_type = "bar",
    chart_config = list(x = "qrup", y = "cemi_vergi",
                        title = "Vergi qrupları — cəmi vergi")
  ),

  q44_em_70_xeberdarliq = list(
    id = "q44_em_70_xeberdarliq",
    kateqoriya = "Az qanunvericilik", icon = "📅",
    baslıq = "Q44 — ƏM 70 — 30 gün xəbərdarlıq",
    tesvir = "Növbəti 60 gün ərzində bitən müqavilələr — 30 gün öncə xəbərdarlıq lazımdır.",
    sql = "SELECT r.fin, i.tam_adi, v.ad AS vezife,
    r.muqavile_bitme_tarixi,
    (r.muqavile_bitme_tarixi - CURRENT_DATE) AS qalan_gun,
    (r.muqavile_bitme_tarixi - INTERVAL '30 days')::date AS xeberdarliq_son_tarixi
FROM hr.reyestr r
JOIN hr.iscci i ON i.fin = r.fin
LEFT JOIN ref.vezife v ON v.id = r.vezife_id
WHERE r.donem_id = {donem_id}
  AND r.muqavile_bitme_tarixi BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '60 days'
ORDER BY r.muqavile_bitme_tarixi ASC;",
    chart_type = "table_only",
    chart_config = list(title = "ƏM 70 xəbərdarlıq siyahısı")
  ),

  q45_xestelik_3_14 = list(
    id = "q45_xestelik_3_14",
    kateqoriya = "Az qanunvericilik", icon = "🩺",
    baslıq = "Q45 — Xəstəlik müavinəti (3 gün şirkət, 14 gün DSMF)",
    tesvir = "Şirkət (ilk 3 gün) və DSMF (4-14 gün) ödədiyi xəstəlik müavinətləri.",
    sql = "SELECT eh.fin, i.tam_adi, v.ad AS vezife,
    ROUND(eh.xestelik_3_gun::numeric, 2)  AS xestelik_3_gun_sirket,
    ROUND(eh.xestelik_14_gun::numeric, 2) AS xestelik_14_gun_dsmf,
    ROUND((COALESCE(eh.xestelik_3_gun,0) + COALESCE(eh.xestelik_14_gun,0))::numeric, 2) AS umumi_xestelik
FROM payroll.emek_haqqi eh
JOIN hr.iscci i ON i.fin = eh.fin
LEFT JOIN ref.vezife v ON v.id = eh.vezife_id
WHERE eh.donem_id = {donem_id}
  AND (COALESCE(eh.xestelik_3_gun, 0) + COALESCE(eh.xestelik_14_gun, 0)) > 0
ORDER BY umumi_xestelik DESC;",
    chart_type = "stacked_bar",
    chart_config = list(y = "tam_adi", cols = c("xestelik_3_gun_sirket","xestelik_14_gun_dsmf"),
                        title = "Xəstəlik müavinətləri — şirkət və DSMF")
  ),

  q46_dsk_forma_1e = list(
    id = "q46_dsk_forma_1e",
    kateqoriya = "Az qanunvericilik", icon = "📊",
    baslıq = "Q46 — DSK Forma 1-Ə (aylıq əmək haqqı)",
    tesvir = "Dövlət Statistika Komitəsi forması üçün aylıq əmək haqqı xülasəsi.",
    sql = "SELECT
    d.ay_adi || ' ' || d.il                       AS hesabat_dovru,
    COUNT(DISTINCT eh.fin)                        AS orta_isci_sayi,
    ROUND(SUM(eh.brut_eh)::numeric, 2)            AS emek_haqqi_fondu,
    ROUND(AVG(eh.brut_eh)::numeric, 2)            AS orta_ayliq_brut,
    ROUND(AVG(eh.net_eh)::numeric, 2)             AS orta_ayliq_net,
    COUNT(*) FILTER (WHERE i.cinsi = 'qadın')     AS qadin,
    COUNT(*) FILTER (WHERE i.cinsi = 'kişi')      AS kisi
FROM payroll.emek_haqqi eh
JOIN hr.iscci i ON i.fin = eh.fin
JOIN period.donem d ON d.id = eh.donem_id
WHERE eh.donem_id = {donem_id}
GROUP BY d.ay_adi, d.il, d.ay;",
    chart_type = "table_only",
    chart_config = list(title = "DSK Forma 1-Ə")
  ),

  q47_kvartal_hesabat = list(
    id = "q47_kvartal_hesabat",
    kateqoriya = "Az qanunvericilik", icon = "📆",
    baslıq = "Q47 — Kvartal hesabatı (3 ay birlikdə)",
    tesvir = "Seçilən kvartalda 3 ayın brut, vergi, DSMF və net göstəriciləri (Kvartal rejimi).",
    sql = "SELECT d.ay_adi, d.kvartal,
    COUNT(DISTINCT eh.fin)                       AS isci_sayi,
    ROUND(SUM(eh.brut_eh)::numeric, 2)           AS cemi_brut,
    ROUND(SUM(eh.gelir_vergisi)::numeric, 2)     AS cemi_vergi,
    ROUND(SUM(eh.sosial_sigorta)::numeric, 2)    AS cemi_dsmf,
    ROUND(SUM(eh.net_eh)::numeric, 2)            AS cemi_net
FROM payroll.emek_haqqi eh
JOIN period.donem d ON d.id = eh.donem_id
WHERE d.il = {il} AND d.kvartal = {kvartal}
GROUP BY d.ay_adi, d.kvartal, d.ay
ORDER BY d.ay;",
    chart_type = "grouped_bar",
    chart_config = list(x = "ay_adi", y = "cemi_brut",
                        title = "Kvartal — aylıq brut əmək haqqı"),
    kvartal = TRUE
  ),

  q48_yekun_aylik_cem = list(
    id = "q48_yekun_aylik_cem",
    kateqoriya = "Az qanunvericilik", icon = "📑",
    baslıq = "Q48 — Yekun aylıq cəm (direktor imzası üçün)",
    tesvir = "Direktorun imzalaması üçün ayın bütün vergi, DSMF və ödəniş göstəriciləri.",
    sql = "SELECT
    d.ay_adi || ' ' || d.il                          AS hesabat_dovru,
    COUNT(DISTINCT eh.fin)                           AS umumi_isci,
    ROUND(SUM(eh.brut_eh)::numeric, 2)               AS brut_cemi,
    ROUND(SUM(eh.tarif_emek_haqqi)::numeric, 2)      AS tarif_cemi,
    ROUND(SUM(eh.mukafat)::numeric, 2)               AS mukafat_cemi,
    ROUND(SUM(eh.gelir_vergisi)::numeric, 2)         AS gelir_vergisi,
    ROUND(SUM(eh.sosial_sigorta)::numeric, 2)        AS dsmf_3,
    ROUND(SUM(eh.isszedm)::numeric, 2)               AS issizlik_05,
    ROUND(SUM(eh.tibbi_sigorta)::numeric, 2)         AS tibbi_2,
    ROUND(SUM(eh.cemi_tutulmalar)::numeric, 2)       AS cemi_tutulma,
    ROUND(SUM(eh.net_eh)::numeric, 2)                AS net_odenis
FROM payroll.emek_haqqi eh
JOIN period.donem d ON d.id = eh.donem_id
WHERE eh.donem_id = {donem_id}
GROUP BY d.ay_adi, d.il, d.ay;",
    chart_type = "table_only",
    chart_config = list(title = "Yekun aylıq cəm — direktor üçün")
  ),

  # ╔════════════════════════════════════════════════════════════════╗
  # ║  E.  KLİENT SUALLARI  (Q41–Q50)                                ║
  # ║  Direktor müavini Tariyel Talıbov tərəfindən sifariş edildi    ║
  # ╚════════════════════════════════════════════════════════════════╝

  q41_klient_is_yeri_tipi = list(
    id = "q41_klient_is_yeri_tipi",
    kateqoriya = "Klient sualları", icon = "🏢",
    baslıq = "Q41 — Əsas və ya əlavə iş yerlərində işləmə",
    tesvir = "İşçilərin ad, soyad və FİN kodu əks olunmaqla əsas və ya əlavə iş yerlərində işləməsi.",
    sql = "SELECT
  eh.fin,
  i.tam_adi                AS ad_soyad,
  i.cinsi,
  v.ad                     AS vezife,
  im.ad                    AS is_mekani,
  eh.is_yeri               AS is_yeri_tipi,
  eh.struktur_bolme,
  eh.brut_eh
FROM payroll.emek_haqqi eh
JOIN hr.iscci i           ON i.fin = eh.fin
LEFT JOIN ref.vezife v    ON v.id = eh.vezife_id
LEFT JOIN ref.is_mekani im ON im.id = eh.is_mekani_id
WHERE eh.donem_id = {donem_id}
ORDER BY eh.is_yeri DESC, i.tam_adi;",
    chart_type = "pie",
    chart_config = list(labels = "is_yeri_tipi", values = "brut_eh",
                        title = "Əsas və Əlavə iş yerləri (əmək haqqı üzrə pay)")
  ),

  q42_klient_faktiki_gun = list(
    id = "q42_klient_faktiki_gun",
    kateqoriya = "Klient sualları", icon = "📅",
    baslıq = "Q42 — Faktiki iş günü",
    tesvir = "İşçilərin ad, soyad və FİN kodu əks olunmaqla faktiki neçə gün işləmələri.",
    sql = "SELECT
  ta.fin,
  COALESCE(ta.tam_adi, i.tam_adi)  AS ad_soyad,
  i.cinsi,
  v.ad                              AS vezife,
  ta.faktiki_gun,
  ta.normativ_gun,
  ta.is_gunu_sayi                   AS planlasdirilmis_gun,
  ta.faktiki_saat,
  ta.normativ_saat,
  CASE
    WHEN ta.normativ_gun > 0
      THEN ROUND((ta.faktiki_gun::numeric / ta.normativ_gun) * 100, 1)
    ELSE NULL
  END AS faiz
FROM hr.tabel_aylik ta
JOIN hr.iscci i         ON i.fin = ta.fin
LEFT JOIN ref.vezife v  ON v.id = ta.vezife_id
WHERE ta.donem_id = {donem_id}
ORDER BY ta.faktiki_gun DESC NULLS LAST, i.tam_adi;",
    chart_type = "histogram",
    chart_config = list(x = "faktiki_gun",
                        title = "Faktiki iş gün paylanması")
  ),

  q43_klient_layihe_budce = list(
    id = "q43_klient_layihe_budce",
    kateqoriya = "Klient sualları", icon = "🎯",
    baslıq = "Q43 — Layihə + büdcədən maliyyələşən işçilər",
    tesvir = "Layihəsi ilə birlikdə büdcədən maliyyələşən əməkdaşların siyahısı (FİN kodu, layihə, büdcə məbləği).",
    sql = "SELECT
  eh.fin,
  i.tam_adi                AS ad_soyad,
  i.cinsi,
  v.ad                     AS vezife,
  im.ad                    AS is_mekani,
  eh.struktur_bolme        AS layihe,
  mt.ad                    AS muqavile_tipi,
  eh.is_yeri               AS is_yeri_tipi,
  eh.budce_meblegi,
  eh.brut_eh
FROM payroll.emek_haqqi eh
JOIN hr.iscci i           ON i.fin = eh.fin
LEFT JOIN ref.vezife v    ON v.id = eh.vezife_id
LEFT JOIN ref.is_mekani im ON im.id = eh.is_mekani_id
LEFT JOIN hr.reyestr r    ON r.donem_id = eh.donem_id AND r.fin = eh.fin
LEFT JOIN ref.muqavile_tipi mt ON mt.id = r.muqavile_tipi_id
WHERE eh.donem_id = {donem_id}
  AND (eh.budce_meblegi > 0 OR r.muqavile_tipi_id = 5)
ORDER BY eh.struktur_bolme NULLS LAST, i.tam_adi;",
    chart_type = "hbar",
    chart_config = list(x = "budce_meblegi", y = "layihe",
                        title = "Layihə üzrə büdcə paylanması")
  ),

  q44_klient_kart_hesablari = list(
    id = "q44_klient_kart_hesablari",
    kateqoriya = "Klient sualları", icon = "💳",
    baslıq = "Q44 — Kart hesablarının siyahısı",
    tesvir = "İşçilərin ad, soyad və FİN kodu əks olunmaqla kart hesablarının siyahısı.",
    sql = "SELECT
  eh.fin,
  i.tam_adi          AS ad_soyad,
  i.cinsi,
  eh.bank_kodu,
  eh.hesab_nomresi   AS kart_hesabi,
  eh.is_yeri         AS is_yeri_tipi,
  eh.bankla_odenen,
  eh.kassa_meblegi
FROM payroll.emek_haqqi eh
JOIN hr.iscci i ON i.fin = eh.fin
WHERE eh.donem_id = {donem_id}
  AND (eh.bank_kodu IS NOT NULL OR eh.hesab_nomresi IS NOT NULL)
ORDER BY i.tam_adi;",
    chart_type = "table_only",
    chart_config = list(title = "Kart hesabları")
  ),

  q45_klient_qadin_eh = list(
    id = "q45_klient_qadin_eh",
    kateqoriya = "Klient sualları", icon = "♀",
    baslıq = "Q45 — Qadın işçilərin əmək haqqları",
    tesvir = "Qadın işçilərin ad, soyad və FİN kodu əks olunmaqla hesablanmış əmək haqqları.",
    sql = "SELECT
  i.fin,
  i.tam_adi          AS ad_soyad,
  v.ad               AS vezife,
  im.ad              AS is_mekani,
  eh.is_yeri         AS is_yeri_tipi,
  eh.brut_eh         AS hesablanmis_eh,
  eh.gelir_vergisi,
  eh.sosial_sigorta,
  eh.tibbi_sigorta,
  eh.cemi_tutulmalar,
  eh.net_eh          AS verilen_eh
FROM payroll.emek_haqqi eh
JOIN hr.iscci i           ON i.fin = eh.fin
LEFT JOIN ref.vezife v    ON v.id = eh.vezife_id
LEFT JOIN ref.is_mekani im ON im.id = eh.is_mekani_id
WHERE eh.donem_id = {donem_id}
  AND i.cinsi = 'qadın'
ORDER BY eh.brut_eh DESC NULLS LAST, i.tam_adi;",
    chart_type = "histogram",
    chart_config = list(x = "hesablanmis_eh",
                        title = "Qadın işçilərin əmək haqqı paylanması")
  ),

  q46_klient_vergiden_azad = list(
    id = "q46_klient_vergiden_azad",
    kateqoriya = "Klient sualları", icon = "💰",
    baslıq = "Q46 — Vergidən azad məbləğlər (aylar üzrə)",
    tesvir = "Hər ay üzrə gəlir vergisindən azad olan məbləğlər və işçilərin sayı (Vergi Məcəlləsi 102.1).",
    sql = "SELECT
  d.il,
  d.ay,
  d.ay_adi                          AS ay,
  COUNT(DISTINCT eh.fin)            AS isci_sayi,
  ROUND(SUM(eh.brut_eh)::numeric, 2)         AS cemi_brut_eh,
  ROUND(SUM(
    CASE WHEN eh.brut_eh < 200 THEN eh.brut_eh ELSE 0 END
  )::numeric, 2)                             AS vergiden_azad_meblegh,
  COUNT(DISTINCT
    CASE WHEN eh.gelir_vergisi = 0 OR eh.gelir_vergisi IS NULL
         THEN eh.fin
    END)                            AS azad_isci_sayi
FROM payroll.emek_haqqi eh
JOIN period.donem d ON d.id = eh.donem_id
WHERE d.il = EXTRACT(YEAR FROM (SELECT baslangic FROM period.donem WHERE id = {donem_id}))::int
GROUP BY d.il, d.ay, d.ay_adi
ORDER BY d.ay;",
    chart_type = "line",
    chart_config = list(x = "ay", y = "vergiden_azad_meblegh",
                        title = "Vergidən azad məbləğlər (aylar üzrə)")
  ),

  q47_klient_tibbi_azad = list(
    id = "q47_klient_tibbi_azad",
    kateqoriya = "Klient sualları", icon = "🏥",
    baslıq = "Q47 — Tibbi sığortadan azad məbləğlər (aylar üzrə)",
    tesvir = "İcbari tibbi sığortaya cəlb olmayan məbləğlərin cəmi və işçi sayı, aylar üzrə.",
    sql = "SELECT
  d.il,
  d.ay,
  d.ay_adi               AS ay,
  COUNT(DISTINCT
    CASE WHEN eh.tibbi_sigorta = 0 OR eh.tibbi_sigorta IS NULL
         THEN eh.fin
    END)                  AS azad_isci_sayi,
  ROUND(SUM(
    CASE WHEN eh.tibbi_sigorta = 0 OR eh.tibbi_sigorta IS NULL
         THEN eh.brut_eh ELSE 0
    END)::numeric, 2)     AS azad_meblegh,
  COUNT(DISTINCT eh.fin)  AS cemi_isci
FROM payroll.emek_haqqi eh
JOIN period.donem d ON d.id = eh.donem_id
WHERE d.il = EXTRACT(YEAR FROM (SELECT baslangic FROM period.donem WHERE id = {donem_id}))::int
GROUP BY d.il, d.ay, d.ay_adi
ORDER BY d.ay;",
    chart_type = "line",
    chart_config = list(x = "ay", y = "azad_meblegh",
                        title = "Tibbi sığortadan azad (aylar üzrə)")
  ),

  q48_klient_sosial_azad = list(
    id = "q48_klient_sosial_azad",
    kateqoriya = "Klient sualları", icon = "🛡",
    baslıq = "Q48 — Sosial sığortadan azad məbləğlər (aylar üzrə)",
    tesvir = "Məcburi sosial sığorta haqqına cəlb olmayan məbləğlərin cəmi və işçi sayı, aylar üzrə.",
    sql = "SELECT
  d.il,
  d.ay,
  d.ay_adi               AS ay,
  COUNT(DISTINCT
    CASE WHEN eh.sosial_sigorta = 0 OR eh.sosial_sigorta IS NULL
         THEN eh.fin
    END)                  AS azad_isci_sayi,
  ROUND(SUM(
    CASE WHEN eh.sosial_sigorta = 0 OR eh.sosial_sigorta IS NULL
         THEN eh.brut_eh ELSE 0
    END)::numeric, 2)     AS azad_meblegh,
  COUNT(DISTINCT eh.fin)  AS cemi_isci
FROM payroll.emek_haqqi eh
JOIN period.donem d ON d.id = eh.donem_id
WHERE d.il = EXTRACT(YEAR FROM (SELECT baslangic FROM period.donem WHERE id = {donem_id}))::int
GROUP BY d.il, d.ay, d.ay_adi
ORDER BY d.ay;",
    chart_type = "line",
    chart_config = list(x = "ay", y = "azad_meblegh",
                        title = "Sosial sığortadan azad (aylar üzrə)")
  ),

  q49_klient_maas_501_550 = list(
    id = "q49_klient_maas_501_550",
    kateqoriya = "Klient sualları", icon = "📊",
    baslıq = "Q49 — Əmək haqqısı 501-550 olan əməkdaşlar",
    tesvir = "Əmək haqqısı 501-550 olan əməkdaşların sayı və bu əməkdaşlar içində qadınların sayı.",
    sql = "SELECT
  eh.fin,
  i.tam_adi          AS ad_soyad,
  i.cinsi,
  v.ad               AS vezife,
  eh.is_yeri         AS is_yeri_tipi,
  eh.brut_eh
FROM payroll.emek_haqqi eh
JOIN hr.iscci i ON i.fin = eh.fin
LEFT JOIN ref.vezife v ON v.id = eh.vezife_id
WHERE eh.donem_id = {donem_id}
  AND eh.brut_eh BETWEEN 501 AND 550
ORDER BY eh.brut_eh, i.tam_adi;",
    chart_type = "pie",
    chart_config = list(labels = "cinsi", values = "brut_eh",
                        title = "501-550 maaş bandı (cinsiyyət üzrə əmək haqqı payı)")
  ),

  q50_klient_ise_qebul = list(
    id = "q50_klient_ise_qebul",
    kateqoriya = "Klient sualları", icon = "📋",
    baslıq = "Q50 — Aylıq işə qəbul olunanlar",
    tesvir = "Seçilmiş ay ərzində işə qəbul olmuş əməkdaşların siyahısı (ad, soyad, FİN, hesablanmış əmək haqqı).",
    sql = "SELECT DISTINCT
  r.fin,
  i.tam_adi          AS ad_soyad,
  i.cinsi,
  v.ad               AS vezife,
  im.ad              AS is_mekani,
  r.ise_baslama_tarixi,
  r.muqavile_statusu,
  mt.ad              AS muqavile_tipi,
  r.ayliq_emek_haqqi AS muqavile_eh,
  eh.brut_eh         AS hesablanmis_eh
FROM hr.reyestr r
JOIN hr.iscci i ON i.fin = r.fin
LEFT JOIN ref.vezife v        ON v.id = r.vezife_id
LEFT JOIN ref.is_mekani im    ON im.id = r.is_mekani_id
LEFT JOIN ref.muqavile_tipi mt ON mt.id = r.muqavile_tipi_id
LEFT JOIN payroll.emek_haqqi eh
  ON eh.donem_id = r.donem_id AND eh.fin = r.fin
JOIN period.donem d ON d.id = r.donem_id
WHERE r.donem_id = {donem_id}
  AND r.ise_baslama_tarixi IS NOT NULL
  AND EXTRACT(YEAR FROM r.ise_baslama_tarixi) = d.il
  AND EXTRACT(MONTH FROM r.ise_baslama_tarixi) = d.ay
ORDER BY r.ise_baslama_tarixi, i.tam_adi;",
    chart_type = "table_only",
    chart_config = list(title = "Aylıq işə qəbul olunanlar")
  )
)

#  ── Yardımçılar ──────────────────────────────────────────────────────────────

#  Kateqoriya üzrə id-ləri qaytarır
queries_by_category <- function(cat) {
  if (cat == "all") return(QUERIES)
  ids <- vapply(QUERIES, function(q) q$kateqoriya == cat, logical(1))
  QUERIES[ids]
}

#  selectInput / radioButtons üçün named vector
queries_choices <- function(cat) {
  qs <- queries_by_category(cat)
  if (length(qs) == 0) return(character(0))
  setNames(
    vapply(qs, function(q) q$id, character(1)),
    vapply(qs, function(q) paste(q$icon, q$baslıq), character(1))
  )
}

#  SQL placeholder əvəzləməsi (donem_id, il, kvartal)
substitute_sql <- function(sql, donem_id = NULL, il = NULL, kvartal = NULL) {
  if (!is.null(donem_id)) sql <- gsub("\\{donem_id\\}", as.character(donem_id), sql)
  if (!is.null(il))       sql <- gsub("\\{il\\}",       as.character(il),       sql)
  if (!is.null(kvartal))  sql <- gsub("\\{kvartal\\}",  as.character(kvartal),  sql)
  sql
}

#  ─────────────────────────────────────────────────────────────────
#  Universal sorğu icraçısı — placeholder-ləri əvəz edib bazaya icra edir
#  ─────────────────────────────────────────────────────────────────
run_query <- function(con, q, params = list(), donem_id = NULL, il = NULL, kvartal = NULL) {
  # q ya list (sorğu obyekti), ya da xam SQL string ola bilər
  sql <- if (is.list(q) && !is.null(q$sql)) q$sql else as.character(q)
  
  # Standart placeholder-lər
  sql <- substitute_sql(sql, donem_id = donem_id, il = il, kvartal = kvartal)
  
  # Q40 və digər xüsusi sorğular üçün params (məs. fin)
  if (length(params) > 0) {
    for (nm in names(params)) {
      val <- params[[nm]]
      if (!is.null(val) && nzchar(as.character(val))) {
        # Mətn dəyərlər üçün tək dırnaq əlavə et (SQL injection qoruması üçün escape)
        safe_val <- gsub("'", "''", as.character(val))
        pattern <- paste0("\\{", nm, "\\}")
        sql <- gsub(pattern, safe_val, sql)
      }
    }
  }
  
  # Qalmış placeholder-lər üçün default dəyərlər
  sql <- gsub("\\{donem_id\\}", "0",    sql)
  sql <- gsub("\\{il\\}",       "2026", sql)
  sql <- gsub("\\{kvartal\\}",  "1",    sql)
  sql <- gsub("\\{fin\\}",      "",     sql)
  
  tryCatch(
    DBI::dbGetQuery(con, sql),
    error = function(e) {
      message(sprintf("[run_query xətası] %s", conditionMessage(e)))
      message(sprintf("[SQL ilk 300 simvol:] %s", substring(sql, 1, 300)))
      stop(conditionMessage(e))
    }
  )
}

