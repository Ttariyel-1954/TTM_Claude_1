-- ═══════════════════════════════════════════════════════════════════════
-- 10. İlkin məlumatlar (seed) - reference cədvəllər
-- ═══════════════════════════════════════════════════════════════════════

\connect "TTM_TAM_Claude"

-- ─────────────────────────────────────────────
-- 10.1 Status kodları
-- ─────────────────────────────────────────────
INSERT INTO ref.status_kod (kod, ad, izah, odenilir_mi, standart_saat) VALUES
    ('İ',   'İşdə',                   'İşçi normal iş gününü tam gəlmişdir',     TRUE,  8.00),
    ('M',   'Məzuniyyət',             'İllik əmək məzuniyyəti',                 TRUE,  8.00),
    ('AM',  'Arxa məzuniyyət',        'Doğum/uşağa qulluq məzuniyyəti',         FALSE, 0.00),
    ('X',   'Xəstəlik',               'Xəstəlik vərəqəsi əsasında',             TRUE,  8.00),
    ('İB',  'İş yerində',             'İş yerində, lakin başqa tapşırıqda',      TRUE,  8.00),
    ('YB',  'Yarım iş günü',          'Yarım stavka',                            TRUE,  4.00),
    ('GS',  'Gəlmədi səbəbsiz',       'Gələcək günlərdə hesabat yoxlanılır',     FALSE, 0.00),
    ('İT',  'İstehsalat təlimi',      'Təlim və ya kurs',                        TRUE,  8.00),
    ('ƏZ',  'Əməkhaqqısız məzuniyyət','Şəxsi səbəblə',                          FALSE, 0.00),
    ('B',   'Bayram',                 'Rəsmi bayram günü',                       TRUE,  0.00),
    ('İG',  'İstirahət günü',         'Şənbə/Bazar - iş yoxdur',                 TRUE,  0.00)
ON CONFLICT (kod) DO NOTHING;

-- ─────────────────────────────────────────────
-- 10.2 Sənəd tipləri
-- ─────────────────────────────────────────────
INSERT INTO ref.sened_tipi (ad, qisaltma) VALUES
    ('Əmək müqaviləsi',              'ƏM'),
    ('Mülki-hüquqi müqavilə',        'MH'),
    ('Əlavə razılaşma',              'ƏR'),
    ('Əmr',                          'ƏMR'),
    ('Sərəncam',                     'SR'),
    ('Müsabiqə protokolu',           'MP')
ON CONFLICT (ad) DO NOTHING;

-- ─────────────────────────────────────────────
-- 10.3 Müqavilə tipləri
-- ─────────────────────────────────────────────
INSERT INTO ref.muqavile_tipi (ad) VALUES
    ('Müddətsiz'),
    ('Müddətli'),
    ('Mövsümi'),
    ('Müvəqqəti'),
    ('Layihə üzrə')
ON CONFLICT (ad) DO NOTHING;

-- ─────────────────────────────────────────────
-- 10.4 Cari dövrü əlavə et (cari il, cari ay)
-- ─────────────────────────────────────────────
SELECT period.donem_yarat_ve_ya_tap(
    EXTRACT(YEAR FROM CURRENT_DATE)::INTEGER,
    EXTRACT(MONTH FROM CURRENT_DATE)::INTEGER
);

-- Yoxlama
SELECT 'ref.status_kod' AS cedvel, COUNT(*) AS satir_sayi FROM ref.status_kod
UNION ALL SELECT 'ref.sened_tipi', COUNT(*) FROM ref.sened_tipi
UNION ALL SELECT 'ref.muqavile_tipi', COUNT(*) FROM ref.muqavile_tipi
UNION ALL SELECT 'period.donem', COUNT(*) FROM period.donem;
