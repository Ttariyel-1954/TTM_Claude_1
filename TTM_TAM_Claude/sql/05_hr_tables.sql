-- ═══════════════════════════════════════════════════════════════════════
-- 05. hr schema — İnsan resursları cədvəlləri
-- ═══════════════════════════════════════════════════════════════════════

\connect "TTM_TAM_Claude"

-- ─────────────────────────────────────────────
-- 5.1 hr.iscci — Unikal işçilər (FİN-ə görə)
-- ─────────────────────────────────────────────
CREATE TABLE hr.iscci (
    fin             VARCHAR(7) PRIMARY KEY,
    ssn             VARCHAR(20),
    tam_adi         VARCHAR(200) NOT NULL,
    dogum_tarixi    DATE,
    cinsi           VARCHAR(10) CHECK (cinsi IN ('kişi', 'qadın')),
    telefon         VARCHAR(30),
    email           VARCHAR(150),
    foto_url        TEXT,
    qeyd            TEXT,
    yaradilma       TIMESTAMPTZ DEFAULT NOW(),
    yenilenme       TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_iscci_tam_adi_trgm  ON hr.iscci USING GIN (tam_adi gin_trgm_ops);
CREATE INDEX idx_iscci_dogum_tarixi  ON hr.iscci(dogum_tarixi);
CREATE INDEX idx_iscci_cinsi         ON hr.iscci(cinsi);
COMMENT ON TABLE hr.iscci IS 'Unikal işçilər - FİN əsas açardır. Bir işçinin bir neçə müqaviləsi ola bilər.';

-- ─────────────────────────────────────────────
-- 5.2 hr.reyestr — Müqavilələr/sənədlər (Cədvəl 1)
-- ─────────────────────────────────────────────
CREATE TABLE hr.reyestr (
    id                              BIGSERIAL PRIMARY KEY,
    donem_id                        INTEGER NOT NULL REFERENCES period.donem(id) ON DELETE RESTRICT,
    fin                             VARCHAR(7) NOT NULL REFERENCES hr.iscci(fin) ON UPDATE CASCADE,
    vezife_id                       INTEGER REFERENCES ref.vezife(id),
    sened_tipi_id                   INTEGER REFERENCES ref.sened_tipi(id),
    muqavile_tipi_id                INTEGER REFERENCES ref.muqavile_tipi(id),
    is_mekani_id                    INTEGER REFERENCES ref.is_mekani(id),

    muqavile_novu                   VARCHAR(200),
    sened_nomresi                   VARCHAR(100),
    daxilolma_tarixi                TIMESTAMPTZ,
    muqavile_statusu                VARCHAR(50),
    ayliq_emek_haqqi                NUMERIC(12,2),
    olcu                            VARCHAR(50),

    esas_muqavile_baslama_tarixi    DATE,
    muqavile_baglanma_tarixi        DATE,
    ise_baslama_tarixi              DATE,
    muqavile_bitme_tarixi           DATE,

    etibarliliq_statusu             VARCHAR(50),
    yaradilma                       TIMESTAMPTZ DEFAULT NOW(),
    yenilenme                       TIMESTAMPTZ DEFAULT NOW(),

    CONSTRAINT chk_reyestr_eh CHECK (ayliq_emek_haqqi IS NULL OR ayliq_emek_haqqi >= 0)
);
CREATE INDEX idx_reyestr_donem        ON hr.reyestr(donem_id);
CREATE INDEX idx_reyestr_fin          ON hr.reyestr(fin);
CREATE INDEX idx_reyestr_vezife       ON hr.reyestr(vezife_id);
CREATE INDEX idx_reyestr_sened_no     ON hr.reyestr(sened_nomresi);
CREATE INDEX idx_reyestr_daxilolma    ON hr.reyestr(daxilolma_tarixi);
CREATE INDEX idx_reyestr_donem_fin    ON hr.reyestr(donem_id, fin);
COMMENT ON TABLE hr.reyestr IS 'Reyestr cədvəli (Cədvəl 1). Hər ay üçün ayrı sətirlər. donem_id ilə hansı aya aid olduğu müəyyən olunur.';

-- ─────────────────────────────────────────────
-- 5.3 hr.tabel_aylik — Aylıq tabel (Cədvəl 2 üst hissəsi)
-- ─────────────────────────────────────────────
CREATE TABLE hr.tabel_aylik (
    id                  BIGSERIAL PRIMARY KEY,
    donem_id            INTEGER NOT NULL REFERENCES period.donem(id),
    fin                 VARCHAR(7) NOT NULL REFERENCES hr.iscci(fin),
    vezife_id           INTEGER REFERENCES ref.vezife(id),
    is_mekani_id        INTEGER REFERENCES ref.is_mekani(id),

    is_yeri             VARCHAR(500),                    -- Orijinal mətn
    tam_adi             VARCHAR(200),                    -- Cədvəldəki ad (yoxlama üçün)
    is_gunu_sayi        INTEGER,
    mezuniyet_gunu      INTEGER,
    xestelik_gunu       INTEGER,
    digər_gunler        INTEGER,
    cemi_saat           NUMERIC(7,2),

    yaradilma           TIMESTAMPTZ DEFAULT NOW(),

    CONSTRAINT uq_tabel_aylik_donem_fin UNIQUE (donem_id, fin, is_mekani_id)
);
CREATE INDEX idx_tabel_aylik_donem        ON hr.tabel_aylik(donem_id);
CREATE INDEX idx_tabel_aylik_fin          ON hr.tabel_aylik(fin);
CREATE INDEX idx_tabel_aylik_vezife       ON hr.tabel_aylik(vezife_id);
CREATE INDEX idx_tabel_aylik_is_mekani    ON hr.tabel_aylik(is_mekani_id);
COMMENT ON TABLE hr.tabel_aylik IS 'Aylıq tabel xülasəsi (Cədvəl 2). Hər ay hər işçi üçün ümumi göstəricilər.';
