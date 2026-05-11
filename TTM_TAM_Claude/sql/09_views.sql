-- ═══════════════════════════════════════════════════════════════════════
-- 09. View-lər — Hesabat və analitika
-- ═══════════════════════════════════════════════════════════════════════

\connect "TTM_TAM_Claude"

-- ─────────────────────────────────────────────
-- 9.1 İşçi xülasəsi - bütün dövrlərlə birləşmiş
-- ─────────────────────────────────────────────
CREATE OR REPLACE VIEW analytics.v_iscci_xulasesi AS
SELECT
    i.fin,
    i.tam_adi,
    i.cinsi,
    i.dogum_tarixi,
    EXTRACT(YEAR FROM AGE(CURRENT_DATE, i.dogum_tarixi))::INTEGER AS yas,
    COUNT(DISTINCT r.donem_id)                                AS aktiv_donem_sayi,
    MIN(r.ise_baslama_tarixi)                                 AS ilk_ise_baslama,
    MAX(r.muqavile_bitme_tarixi)                              AS sonuncu_muqavile_bitme,
    COUNT(DISTINCT r.id)                                      AS muqavile_sayi
FROM hr.iscci i
LEFT JOIN hr.reyestr r ON r.fin = i.fin
GROUP BY i.fin, i.tam_adi, i.cinsi, i.dogum_tarixi;

COMMENT ON VIEW analytics.v_iscci_xulasesi IS 'Hər işçi üzrə tam xülasə - bütün dövrlər birləşdirilir.';

-- ─────────────────────────────────────────────
-- 9.2 Aylıq əmək haqqı xülasəsi
-- ─────────────────────────────────────────────
CREATE OR REPLACE VIEW analytics.v_ayliq_emek_haqqi AS
SELECT
    d.id AS donem_id,
    d.il,
    d.ay,
    d.ay_adi,
    d.kvartal,
    COUNT(DISTINCT eh.fin)              AS iscci_sayi,
    SUM(eh.brut_eh)                     AS umumi_brut,
    SUM(eh.net_eh)                      AS umumi_net,
    SUM(eh.gelir_vergisi)               AS umumi_vergi,
    SUM(eh.sosial_sigorta)              AS umumi_sosial,
    SUM(eh.tibbi_sigorta)               AS umumi_tibbi,
    SUM(eh.cemi_tutulmalar)             AS umumi_tutulmalar,
    AVG(eh.brut_eh)                     AS orta_brut,
    AVG(eh.net_eh)                      AS orta_net,
    MIN(eh.net_eh)                      AS min_net,
    MAX(eh.net_eh)                      AS max_net
FROM period.donem d
LEFT JOIN payroll.emek_haqqi eh ON eh.donem_id = d.id
GROUP BY d.id, d.il, d.ay, d.ay_adi, d.kvartal
ORDER BY d.il, d.ay;

COMMENT ON VIEW analytics.v_ayliq_emek_haqqi IS 'Hər ay üçün əmək haqqı xülasəsi - sayma, cəmi, orta, min, max.';

-- ─────────────────────────────────────────────
-- 9.3 Kvartal hesabatı - ƏSAS YENİLİK
-- ─────────────────────────────────────────────
CREATE OR REPLACE VIEW analytics.v_kvartal_hesabati AS
SELECT
    d.il,
    d.kvartal,
    'Q' || d.kvartal || '/' || d.il        AS kvartal_kod,
    COUNT(DISTINCT d.ay)                   AS daxil_olan_ay_sayi,
    array_agg(DISTINCT d.ay_adi ORDER BY d.ay_adi) AS aylar,
    COUNT(DISTINCT eh.fin)                 AS unik_iscci_sayi,
    SUM(eh.brut_eh)                        AS kvartal_brut,
    SUM(eh.net_eh)                         AS kvartal_net,
    SUM(eh.gelir_vergisi)                  AS kvartal_vergi,
    SUM(eh.sosial_sigorta)                 AS kvartal_sosial,
    SUM(eh.tibbi_sigorta)                  AS kvartal_tibbi,
    SUM(eh.cemi_tutulmalar)                AS kvartal_tutulmalar,
    AVG(eh.brut_eh)                        AS orta_brut,
    AVG(eh.net_eh)                         AS orta_net
FROM period.donem d
LEFT JOIN payroll.emek_haqqi eh ON eh.donem_id = d.id
GROUP BY d.il, d.kvartal
ORDER BY d.il DESC, d.kvartal DESC;

COMMENT ON VIEW analytics.v_kvartal_hesabati IS
'Kvartal hesabatı - 3 ayın məlumatları birləşdirilir. Q1=Yan-Mart, Q2=Apr-İyun, Q3=İyul-Sent, Q4=Okt-Dek.';

-- ─────────────────────────────────────────────
-- 9.4 Vəzifə üzrə statistika
-- ─────────────────────────────────────────────
CREATE OR REPLACE VIEW analytics.v_vezife_statistika AS
SELECT
    d.il,
    d.ay,
    d.ay_adi,
    v.ad                                   AS vezife,
    COUNT(DISTINCT eh.fin)                 AS iscci_sayi,
    SUM(eh.brut_eh)                        AS cemi_brut,
    SUM(eh.net_eh)                         AS cemi_net,
    AVG(eh.brut_eh)                        AS orta_brut,
    AVG(eh.net_eh)                         AS orta_net
FROM payroll.emek_haqqi eh
JOIN period.donem d ON d.id = eh.donem_id
LEFT JOIN ref.vezife v ON v.id = eh.vezife_id
GROUP BY d.il, d.ay, d.ay_adi, v.ad
ORDER BY d.il DESC, d.ay DESC, cemi_net DESC;

-- ─────────────────────────────────────────────
-- 9.5 İş məkanı (struktur bölmə) statistikası
-- ─────────────────────────────────────────────
CREATE OR REPLACE VIEW analytics.v_struktur_statistika AS
SELECT
    d.il,
    d.ay,
    d.ay_adi,
    im.ad                                  AS struktur_bolme,
    COUNT(DISTINCT eh.fin)                 AS iscci_sayi,
    SUM(eh.brut_eh)                        AS cemi_brut,
    SUM(eh.net_eh)                         AS cemi_net,
    AVG(eh.brut_eh)                        AS orta_brut
FROM payroll.emek_haqqi eh
JOIN period.donem d ON d.id = eh.donem_id
LEFT JOIN ref.is_mekani im ON im.id = eh.is_mekani_id
GROUP BY d.il, d.ay, d.ay_adi, im.ad
ORDER BY d.il DESC, d.ay DESC, cemi_net DESC;

-- ─────────────────────────────────────────────
-- 9.6 Aylıq gəlir-tutulma müqayisə
-- ─────────────────────────────────────────────
CREATE OR REPLACE VIEW analytics.v_aylar_muqayise AS
SELECT
    d.il,
    d.ay,
    d.ay_adi,
    d.kvartal,
    SUM(eh.brut_eh)                        AS brut,
    SUM(eh.cemi_tutulmalar)                AS tutulma,
    SUM(eh.net_eh)                         AS net,
    ROUND(SUM(eh.cemi_tutulmalar) * 100.0 / NULLIF(SUM(eh.brut_eh), 0), 2)
                                           AS tutulma_faizi,
    -- Əvvəlki aydan dəyişiklik
    LAG(SUM(eh.net_eh)) OVER (ORDER BY d.il, d.ay) AS əvvəlki_ay_net,
    ROUND((SUM(eh.net_eh) - LAG(SUM(eh.net_eh)) OVER (ORDER BY d.il, d.ay)) * 100.0
          / NULLIF(LAG(SUM(eh.net_eh)) OVER (ORDER BY d.il, d.ay), 0), 2)
                                           AS deyisiklik_faiz
FROM period.donem d
LEFT JOIN payroll.emek_haqqi eh ON eh.donem_id = d.id
GROUP BY d.id, d.il, d.ay, d.ay_adi, d.kvartal
ORDER BY d.il, d.ay;

COMMENT ON VIEW analytics.v_aylar_muqayise IS
'Aylar arası müqayisə - hər ayın əvvəlki aya nisbətən faizi göstərilir.';
