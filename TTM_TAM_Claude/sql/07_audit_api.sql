-- ═══════════════════════════════════════════════════════════════════════
-- 07. audit + api schema — Audit log və yükləmə tarixçəsi
-- ═══════════════════════════════════════════════════════════════════════

\connect "TTM_TAM_Claude"

-- ─────────────────────────────────────────────
-- 7.1 audit.log — Bütün dəyişikliklərin tarixçəsi
-- ─────────────────────────────────────────────
CREATE TABLE audit.log (
    id              BIGSERIAL PRIMARY KEY,
    schema_adi      VARCHAR(50)  NOT NULL,
    cedvel_adi      VARCHAR(50)  NOT NULL,
    sened_id        TEXT,
    emeliyyat       VARCHAR(20)  CHECK (emeliyyat IN ('INSERT', 'UPDATE', 'DELETE')),
    kohne_data      JSONB,
    yeni_data       JSONB,
    fərq            JSONB,
    istifadeci      VARCHAR(100) DEFAULT current_user,
    aplikasiya      VARCHAR(50),       -- 'pipeline', 'frontend', 'api', 'admin'
    vaxt            TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_audit_schema_cedvel ON audit.log(schema_adi, cedvel_adi);
CREATE INDEX idx_audit_vaxt           ON audit.log(vaxt DESC);
CREATE INDEX idx_audit_istifadeci     ON audit.log(istifadeci);
COMMENT ON TABLE audit.log IS 'Bütün cədvəllərdə baş verən INSERT/UPDATE/DELETE əməliyyatları trigger ilə qeyd olunur.';

-- ─────────────────────────────────────────────
-- 7.2 api.upload_log — Yüklənən faylların tarixçəsi
-- ─────────────────────────────────────────────
CREATE TABLE api.upload_log (
    id              BIGSERIAL PRIMARY KEY,
    donem_id        INTEGER REFERENCES period.donem(id),
    fayl_adi        VARCHAR(500) NOT NULL,
    fayl_tipi       VARCHAR(50),                -- 'reyestr', 'tabel', 'emek_haqqi'
    fayl_olcu       BIGINT,                     -- bayt
    sətir_sayi      INTEGER,
    sutun_sayi      INTEGER,
    md5_hash        VARCHAR(32),
    status          VARCHAR(20) DEFAULT 'gözləyir'
                    CHECK (status IN ('gözləyir','işlənir','uğurlu','xətalı')),
    xeta_metni      TEXT,
    istifadeci      VARCHAR(100),
    yukleme_vaxti   TIMESTAMPTZ DEFAULT NOW(),
    bitme_vaxti     TIMESTAMPTZ
);
CREATE INDEX idx_upload_donem    ON api.upload_log(donem_id);
CREATE INDEX idx_upload_status   ON api.upload_log(status);
CREATE INDEX idx_upload_vaxt     ON api.upload_log(yukleme_vaxti DESC);
COMMENT ON TABLE api.upload_log IS 'Hər yüklənən Excel fayl üçün bir sətir - yükləmə tarixçəsi və statusu.';

-- ─────────────────────────────────────────────
-- 7.3 api.pipeline_run — ETL pipeline icra tarixçəsi
-- ─────────────────────────────────────────────
CREATE TABLE api.pipeline_run (
    id              BIGSERIAL PRIMARY KEY,
    donem_id        INTEGER REFERENCES period.donem(id),
    run_id          UUID DEFAULT uuid_generate_v4(),
    status          VARCHAR(20) DEFAULT 'işlənir'
                    CHECK (status IN ('işlənir','uğurlu','xətalı','dayandırılıb')),
    baslama         TIMESTAMPTZ DEFAULT NOW(),
    bitme           TIMESTAMPTZ,
    muddet_san      NUMERIC(10,2) GENERATED ALWAYS AS
                        (EXTRACT(EPOCH FROM (bitme - baslama))) STORED,
    merheleler      JSONB,             -- [{ad: "excel_to_csv", status: "ok", muddet: 1.2}, ...]
    netice_xulasesi JSONB,
    xeta_metni      TEXT,
    istifadeci      VARCHAR(100)
);
CREATE INDEX idx_pipeline_donem    ON api.pipeline_run(donem_id);
CREATE INDEX idx_pipeline_status   ON api.pipeline_run(status);
CREATE INDEX idx_pipeline_baslama  ON api.pipeline_run(baslama DESC);
COMMENT ON TABLE api.pipeline_run IS 'Hər ETL icrası üçün bir sətir - mərhələlər JSONB-də saxlanır.';
