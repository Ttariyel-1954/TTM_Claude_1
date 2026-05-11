-- ═══════════════════════════════════════════════════════════════════════
-- TTM_TAM_Claude — Tam avtomatlaşdırılmış buxalteriya bazası
-- ARTI / Təlim Texnologiyaları Mərkəzi
-- ═══════════════════════════════════════════════════════════════════════
-- Encoding: UTF8     | Saat zonası: Asia/Baku
-- Yeni xüsusiyyət: ÇOXAYLI DƏSTƏK (period.donem cədvəli ilə)
-- ═══════════════════════════════════════════════════════════════════════

-- Köhnə nüsxəni sil (təhlükəsiz - yalnız yenidən qurma zamanı)
DROP DATABASE IF EXISTS "TTM_TAM_Claude";

-- Yeni baza yarat
CREATE DATABASE "TTM_TAM_Claude"
    WITH OWNER     = royatalibova
         ENCODING  = 'UTF8'
         LC_COLLATE = 'en_US.UTF-8'
         LC_CTYPE   = 'en_US.UTF-8'
         TEMPLATE   = template0;

COMMENT ON DATABASE "TTM_TAM_Claude" IS
'ARTI - Təlim Texnologiyaları Mərkəzi.
Çoxaylı buxalteriya bazası: HR, tabel, əmək haqqı, kvartal hesabatları və AI agent infrastrukturu.
Versiya: 2.0 (TAM)';
