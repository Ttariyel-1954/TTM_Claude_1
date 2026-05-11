-- ═══════════════════════════════════════════════════════════════════════
-- 02. Schemalar və genişləndirmələr
-- ═══════════════════════════════════════════════════════════════════════

\connect "TTM_TAM_Claude"

-- Saat zonası
SET TIME ZONE 'Asia/Baku';
ALTER DATABASE "TTM_TAM_Claude" SET timezone TO 'Asia/Baku';

-- Genişləndirmələr
CREATE EXTENSION IF NOT EXISTS pg_trgm;        -- Mətn axtarışı üçün
CREATE EXTENSION IF NOT EXISTS unaccent;       -- Diakritika ilə axtarış
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";    -- UUID generasiyası

-- Schemalar (məntiqi qovluqlar)
CREATE SCHEMA IF NOT EXISTS ref      AUTHORIZATION royatalibova;
CREATE SCHEMA IF NOT EXISTS period   AUTHORIZATION royatalibova;
CREATE SCHEMA IF NOT EXISTS hr       AUTHORIZATION royatalibova;
CREATE SCHEMA IF NOT EXISTS payroll  AUTHORIZATION royatalibova;
CREATE SCHEMA IF NOT EXISTS audit    AUTHORIZATION royatalibova;
CREATE SCHEMA IF NOT EXISTS api      AUTHORIZATION royatalibova;
CREATE SCHEMA IF NOT EXISTS analytics AUTHORIZATION royatalibova;

COMMENT ON SCHEMA ref       IS 'Lüğət (reference) cədvəlləri: vəzifə, iş məkanı, status kodu';
COMMENT ON SCHEMA period    IS 'Dövr (ay/kvartal) idarəetməsi - çoxaylı dəstək üçün';
COMMENT ON SCHEMA hr        IS 'Kadr (HR) cədvəlləri: işçi, reyestr, aylıq tabel';
COMMENT ON SCHEMA payroll   IS 'Əmək haqqı: günlük tabel, aylıq əmək haqqı';
COMMENT ON SCHEMA audit     IS 'Auditlog - bütün dəyişikliklərin tarixi';
COMMENT ON SCHEMA api       IS 'Backend API: yükləmə logu, pipeline icrası';
COMMENT ON SCHEMA analytics IS 'Hesabat və analitika view-ları';

-- search_path
ALTER DATABASE "TTM_TAM_Claude" SET search_path TO public, ref, period, hr, payroll, analytics;
