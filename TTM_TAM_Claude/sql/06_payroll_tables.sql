-- ═══════════════════════════════════════════════════════════════════════
-- 06. payroll schema — Əmək haqqı cədvəlləri
-- ═══════════════════════════════════════════════════════════════════════

\connect "TTM_TAM_Claude"

-- ─────────────────────────────────────────────
-- 6.1 payroll.tabel_gunluk — Günlük tabel (Cədvəl 2 detalları)
-- ─────────────────────────────────────────────
CREATE TABLE payroll.tabel_gunluk (
    id              BIGSERIAL PRIMARY KEY,
    donem_id        INTEGER NOT NULL REFERENCES period.donem(id),
    fin             VARCHAR(7) NOT NULL REFERENCES hr.iscci(fin),
    is_mekani_id    INTEGER REFERENCES ref.is_mekani(id),
    tarix           DATE NOT NULL,
    status_kod      VARCHAR(10) REFERENCES ref.status_kod(kod),
    saat_sayi       NUMERIC(4,2),
    qeyd            VARCHAR(200),
    yaradilma       TIMESTAMPTZ DEFAULT NOW(),

    CONSTRAINT uq_gunluk_donem_fin_tarix_mekan UNIQUE (donem_id, fin, tarix, is_mekani_id)
);
CREATE INDEX idx_gunluk_donem         ON payroll.tabel_gunluk(donem_id);
CREATE INDEX idx_gunluk_fin           ON payroll.tabel_gunluk(fin);
CREATE INDEX idx_gunluk_tarix         ON payroll.tabel_gunluk(tarix);
CREATE INDEX idx_gunluk_status        ON payroll.tabel_gunluk(status_kod);
CREATE INDEX idx_gunluk_fin_tarix     ON payroll.tabel_gunluk(fin, tarix);
CREATE INDEX idx_gunluk_donem_fin     ON payroll.tabel_gunluk(donem_id, fin);
COMMENT ON TABLE payroll.tabel_gunluk IS
'Günlük tabel - hər işçi üçün hər iş günü bir sətir. Bir aylıq baza ~42,800 sətir.';

-- ─────────────────────────────────────────────
-- 6.2 payroll.emek_haqqi — Aylıq əmək haqqı (Cədvəl 3)
-- ─────────────────────────────────────────────
CREATE TABLE payroll.emek_haqqi (
    id                  BIGSERIAL PRIMARY KEY,
    donem_id            INTEGER NOT NULL REFERENCES period.donem(id),
    fin                 VARCHAR(7) NOT NULL REFERENCES hr.iscci(fin),
    vezife_id           INTEGER REFERENCES ref.vezife(id),
    is_mekani_id        INTEGER REFERENCES ref.is_mekani(id),

    -- İşçi məlumatı (yoxlama üçün)
    tam_adi             VARCHAR(200),
    bank_kodu           VARCHAR(50),
    hesab_nomresi       VARCHAR(50),

    -- Tarif və hesablama
    tarif_emek_haqqi    NUMERIC(12,2),
    is_gunu_sayi        INTEGER,
    isledigi_gun        INTEGER,
    saat_sayi           NUMERIC(7,2),

    -- Brüt komponentlər
    brut_eh             NUMERIC(12,2),
    musavi_eh           NUMERIC(12,2),
    elave_eh            NUMERIC(12,2),
    mukafat             NUMERIC(12,2),

    -- Tutulmalar
    gelir_vergisi       NUMERIC(12,2),
    isszedm             NUMERIC(12,2),       -- İşsizlikdən sığorta
    sosial_sigorta      NUMERIC(12,2),
    tibbi_sigorta       NUMERIC(12,2),
    digər_tutulmalar    NUMERIC(12,2),
    cemi_tutulmalar     NUMERIC(12,2),

    -- Net
    net_eh              NUMERIC(12,2),

    yaradilma           TIMESTAMPTZ DEFAULT NOW(),

    CONSTRAINT chk_eh_brut    CHECK (brut_eh    IS NULL OR brut_eh    >= 0),
    CONSTRAINT chk_eh_net     CHECK (net_eh     IS NULL OR net_eh     >= 0),
    CONSTRAINT uq_emek_donem_fin UNIQUE (donem_id, fin, is_mekani_id)
);
CREATE INDEX idx_emek_donem         ON payroll.emek_haqqi(donem_id);
CREATE INDEX idx_emek_fin           ON payroll.emek_haqqi(fin);
CREATE INDEX idx_emek_vezife        ON payroll.emek_haqqi(vezife_id);
CREATE INDEX idx_emek_bank_kodu     ON payroll.emek_haqqi(bank_kodu);
CREATE INDEX idx_emek_net_eh        ON payroll.emek_haqqi(net_eh);
CREATE INDEX idx_emek_donem_fin     ON payroll.emek_haqqi(donem_id, fin);
COMMENT ON TABLE payroll.emek_haqqi IS
'Aylıq əmək haqqı (Cədvəl 3). Hər ay hər işçi üçün bir sətir, donem_id ilə dövr müəyyən olunur.';
