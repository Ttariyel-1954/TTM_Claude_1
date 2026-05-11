-- ═══════════════════════════════════════════════════════════════════════
-- 03. Dövr (period.donem) — ÇOXAYLI DƏSTƏK ÜÇÜN ƏSAS YENİLİK
-- ═══════════════════════════════════════════════════════════════════════
-- Hər ay üçün bir sətir. Bütün məlumat cədvəlləri donem_id ilə bağlanır.
-- Beləliklə eyni bazada onlarla ay saxlana bilər - kvartal hesabatları üçün.

\connect "TTM_TAM_Claude"

CREATE TABLE period.donem (
    id              SERIAL PRIMARY KEY,
    il              INTEGER  NOT NULL CHECK (il BETWEEN 2020 AND 2050),
    ay              INTEGER  NOT NULL CHECK (ay BETWEEN 1 AND 12),
    ay_adi          VARCHAR(20) NOT NULL,        -- 'Yanvar', 'Fevral', ...
    kvartal         INTEGER GENERATED ALWAYS AS (CEIL(ay::numeric / 3)) STORED,
    yarim_il        INTEGER GENERATED ALWAYS AS (CASE WHEN ay <= 6 THEN 1 ELSE 2 END) STORED,
    baslangic       DATE NOT NULL,
    son             DATE NOT NULL,
    aktiv_mi        BOOLEAN DEFAULT TRUE,
    bagli_mi        BOOLEAN DEFAULT FALSE,        -- Bağlanmış dövr - dəyişdirilə bilməz
    yaradilma       TIMESTAMPTZ DEFAULT NOW(),
    yenilenme       TIMESTAMPTZ DEFAULT NOW(),
    qeyd            TEXT,

    CONSTRAINT uq_donem_il_ay UNIQUE (il, ay),
    CONSTRAINT chk_donem_tarix CHECK (son >= baslangic)
);

CREATE INDEX idx_donem_il_ay   ON period.donem(il, ay);
CREATE INDEX idx_donem_kvartal ON period.donem(il, kvartal);
CREATE INDEX idx_donem_aktiv   ON period.donem(aktiv_mi) WHERE aktiv_mi = TRUE;

COMMENT ON TABLE  period.donem        IS 'Buxalteriya dövrləri (ay-ay). Hər ay üçün ayrı sətir.';
COMMENT ON COLUMN period.donem.kvartal IS 'Avtomatik hesablanır: ay 1-3=Q1, 4-6=Q2, 7-9=Q3, 10-12=Q4';
COMMENT ON COLUMN period.donem.bagli_mi IS 'Bağlanmış dövr - bu dövrə yeni məlumat əlavə edilə bilməz';

-- Köməkçi funksiya: ay adını avtomatik tapmaq üçün
CREATE OR REPLACE FUNCTION period.ay_adi_qaytar(ay_no INTEGER)
RETURNS VARCHAR(20) LANGUAGE SQL IMMUTABLE AS $$
    SELECT CASE ay_no
        WHEN 1 THEN 'Yanvar' WHEN 2 THEN 'Fevral' WHEN 3 THEN 'Mart'
        WHEN 4 THEN 'Aprel'  WHEN 5 THEN 'May'    WHEN 6 THEN 'İyun'
        WHEN 7 THEN 'İyul'   WHEN 8 THEN 'Avqust' WHEN 9 THEN 'Sentyabr'
        WHEN 10 THEN 'Oktyabr' WHEN 11 THEN 'Noyabr' WHEN 12 THEN 'Dekabr'
    END;
$$;

-- Köməkçi funksiya: dövr yarat və ya tap (UPSERT)
CREATE OR REPLACE FUNCTION period.donem_yarat_ve_ya_tap(p_il INTEGER, p_ay INTEGER)
RETURNS INTEGER LANGUAGE plpgsql AS $$
DECLARE
    v_id INTEGER;
    v_baslangic DATE;
    v_son DATE;
BEGIN
    -- Mövcuddursa qaytar
    SELECT id INTO v_id FROM period.donem WHERE il = p_il AND ay = p_ay;
    IF v_id IS NOT NULL THEN
        RETURN v_id;
    END IF;

    -- Yoxdursa yarat
    v_baslangic := MAKE_DATE(p_il, p_ay, 1);
    v_son := (v_baslangic + INTERVAL '1 month' - INTERVAL '1 day')::DATE;

    INSERT INTO period.donem (il, ay, ay_adi, baslangic, son)
    VALUES (p_il, p_ay, period.ay_adi_qaytar(p_ay), v_baslangic, v_son)
    RETURNING id INTO v_id;

    RETURN v_id;
END;
$$;

COMMENT ON FUNCTION period.donem_yarat_ve_ya_tap IS
'Dövr varsa id-ni qaytarır, yoxdursa yaradır və yeni id qaytarır. Pipeline-da istifadə olunur.';
