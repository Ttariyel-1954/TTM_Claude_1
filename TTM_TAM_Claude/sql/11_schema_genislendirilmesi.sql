-- ═══════════════════════════════════════════════════════════════
-- TTM_TAM_Claude — Schema genişləndirilməsi
-- Mərhələ 1: 18 yeni sütun (payroll.emek_haqqi + hr.tabel_aylik)
-- ═══════════════════════════════════════════════════════════════

-- payroll.emek_haqqi-yə 14 yeni sütun
ALTER TABLE payroll.emek_haqqi
    ADD COLUMN IF NOT EXISTS cemi_hesablanib    NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS mehkeme_tutulmasi  NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS mehkeme_icra       NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS elave_is_icrasi    NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS orta_eh_saxlanan   NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS mez_kompensasiya   NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS xestelik_3_gun     NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS xestelik_14_gun    NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS kassa_meblegi      NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS bankla_odenen      NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS qaliq_borc         NUMERIC(12,2),
    ADD COLUMN IF NOT EXISTS is_yeri            VARCHAR(50),
    ADD COLUMN IF NOT EXISTS struktur_bolme     VARCHAR(200),
    ADD COLUMN IF NOT EXISTS budce_meblegi      NUMERIC(12,2);

-- hr.tabel_aylik-ə 4 yeni sütun
ALTER TABLE hr.tabel_aylik
    ADD COLUMN IF NOT EXISTS faktiki_gun     INTEGER,
    ADD COLUMN IF NOT EXISTS normativ_gun    INTEGER,
    ADD COLUMN IF NOT EXISTS faktiki_saat    NUMERIC(7,2),
    ADD COLUMN IF NOT EXISTS normativ_saat   NUMERIC(7,2);

-- İndekslər (analitika sürəti üçün)
CREATE INDEX IF NOT EXISTS idx_emek_haqqi_mehkeme   ON payroll.emek_haqqi(mehkeme_tutulmasi) WHERE mehkeme_tutulmasi > 0;
CREATE INDEX IF NOT EXISTS idx_emek_haqqi_borc      ON payroll.emek_haqqi(qaliq_borc)        WHERE qaliq_borc > 0;
CREATE INDEX IF NOT EXISTS idx_emek_haqqi_kassa     ON payroll.emek_haqqi(kassa_meblegi)     WHERE kassa_meblegi > 0;
CREATE INDEX IF NOT EXISTS idx_emek_haqqi_isyeri    ON payroll.emek_haqqi(is_yeri);
CREATE INDEX IF NOT EXISTS idx_emek_haqqi_struktur  ON payroll.emek_haqqi(struktur_bolme);

-- Yoxlama
SELECT
    table_schema || '.' || table_name AS cedvel,
    column_name,
    data_type,
    character_maximum_length AS max_uzunluq
FROM information_schema.columns
WHERE (table_schema = 'payroll' AND table_name = 'emek_haqqi')
   OR (table_schema = 'hr'      AND table_name = 'tabel_aylik')
ORDER BY table_schema, table_name, ordinal_position;
