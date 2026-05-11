-- ═══════════════════════════════════════════════════════════════════════
-- 04. ref schema — Lüğət (reference) cədvəlləri
-- ═══════════════════════════════════════════════════════════════════════

\connect "TTM_TAM_Claude"

-- ─────────────────────────────────────────────
-- 4.1 ref.vezife — Vəzifələr
-- ─────────────────────────────────────────────
CREATE TABLE ref.vezife (
    id          SERIAL PRIMARY KEY,
    ad          VARCHAR(200) UNIQUE NOT NULL,
    qisaltma    VARCHAR(50),
    kateqoriya  VARCHAR(50),         -- 'rəhbər', 'mütəxəssis', 'texnik' və s.
    yaradilma   TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_vezife_kateqoriya ON ref.vezife(kateqoriya);
COMMENT ON TABLE ref.vezife IS 'Bütün vəzifələrin lüğəti. Reyestr və əmək haqqı bunlara FK ilə bağlanır.';

-- ─────────────────────────────────────────────
-- 4.2 ref.is_mekani — İş məkanları (struktur bölmələr)
-- ─────────────────────────────────────────────
CREATE TABLE ref.is_mekani (
    id          SERIAL PRIMARY KEY,
    ad          VARCHAR(500) UNIQUE NOT NULL,
    qisaltma    VARCHAR(100),
    valideyn_id INTEGER REFERENCES ref.is_mekani(id),  -- Hierarxik: şöbə → idarə
    seviyye     INTEGER DEFAULT 1,
    yaradilma   TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_is_mekani_ad_trgm   ON ref.is_mekani USING GIN (ad gin_trgm_ops);
CREATE INDEX idx_is_mekani_valideyn  ON ref.is_mekani(valideyn_id);
COMMENT ON TABLE ref.is_mekani IS 'Struktur bölmələr (şöbə, sektor, mərkəz). Hierarxik strukturu valideyn_id ilə dəstəkləyir.';

-- ─────────────────────────────────────────────
-- 4.3 ref.status_kod — Tabel status kodları (İ, M, AM, və s.)
-- ─────────────────────────────────────────────
CREATE TABLE ref.status_kod (
    kod                 VARCHAR(10) PRIMARY KEY,
    ad                  VARCHAR(100) NOT NULL,
    izah                TEXT,
    odenilir_mi         BOOLEAN DEFAULT TRUE,
    standart_saat       NUMERIC(4,2),                -- Adətən 8 saat
    yaradilma           TIMESTAMPTZ DEFAULT NOW()
);
COMMENT ON TABLE ref.status_kod IS 'Günlük tabeldə istifadə olunan status kodları: İ=işdə, M=məzuniyyət, AM=arxa məzuniyyət...';

-- ─────────────────────────────────────────────
-- 4.4 ref.sened_tipi — Müqavilə/sənəd tipləri
-- ─────────────────────────────────────────────
CREATE TABLE ref.sened_tipi (
    id          SERIAL PRIMARY KEY,
    ad          VARCHAR(200) UNIQUE NOT NULL,
    qisaltma    VARCHAR(50),
    yaradilma   TIMESTAMPTZ DEFAULT NOW()
);
COMMENT ON TABLE ref.sened_tipi IS 'Sənəd/müqavilə tipləri: əmək müqaviləsi, mülki-hüquqi müqavilə, əmr...';

-- ─────────────────────────────────────────────
-- 4.5 ref.muqavile_tipi — Müqavilə novları
-- ─────────────────────────────────────────────
CREATE TABLE ref.muqavile_tipi (
    id          SERIAL PRIMARY KEY,
    ad          VARCHAR(200) UNIQUE NOT NULL,
    yaradilma   TIMESTAMPTZ DEFAULT NOW()
);
COMMENT ON TABLE ref.muqavile_tipi IS 'Müqavilə novları: müddətli, müddətsiz, mövsümi və s.';
