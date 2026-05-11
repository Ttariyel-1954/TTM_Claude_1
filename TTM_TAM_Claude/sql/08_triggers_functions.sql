-- ═══════════════════════════════════════════════════════════════════════
-- 08. Trigger və funksiyalar
-- ═══════════════════════════════════════════════════════════════════════

\connect "TTM_TAM_Claude"

-- ─────────────────────────────────────────────
-- 8.1 yenilenme tarixini avtomatik yenilə
-- ─────────────────────────────────────────────
CREATE OR REPLACE FUNCTION audit.yenilenme_tarixini_qoy()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    NEW.yenilenme = NOW();
    RETURN NEW;
END; $$;

CREATE TRIGGER trg_iscci_yenilenme
    BEFORE UPDATE ON hr.iscci
    FOR EACH ROW EXECUTE FUNCTION audit.yenilenme_tarixini_qoy();

CREATE TRIGGER trg_reyestr_yenilenme
    BEFORE UPDATE ON hr.reyestr
    FOR EACH ROW EXECUTE FUNCTION audit.yenilenme_tarixini_qoy();

CREATE TRIGGER trg_donem_yenilenme
    BEFORE UPDATE ON period.donem
    FOR EACH ROW EXECUTE FUNCTION audit.yenilenme_tarixini_qoy();

-- ─────────────────────────────────────────────
-- 8.2 Audit logger - bütün əsas cədvəllərə
-- ─────────────────────────────────────────────
CREATE OR REPLACE FUNCTION audit.log_changes()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_kohne JSONB;
    v_yeni  JSONB;
    v_id    TEXT;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_kohne := to_jsonb(OLD);
        v_yeni  := NULL;
        v_id    := COALESCE(v_kohne->>'id', v_kohne->>'fin', v_kohne->>'kod');
    ELSIF TG_OP = 'UPDATE' THEN
        v_kohne := to_jsonb(OLD);
        v_yeni  := to_jsonb(NEW);
        v_id    := COALESCE(v_yeni->>'id', v_yeni->>'fin', v_yeni->>'kod');
    ELSIF TG_OP = 'INSERT' THEN
        v_kohne := NULL;
        v_yeni  := to_jsonb(NEW);
        v_id    := COALESCE(v_yeni->>'id', v_yeni->>'fin', v_yeni->>'kod');
    END IF;

    INSERT INTO audit.log (schema_adi, cedvel_adi, sened_id, emeliyyat, kohne_data, yeni_data)
    VALUES (TG_TABLE_SCHEMA, TG_TABLE_NAME, v_id, TG_OP, v_kohne, v_yeni);

    RETURN COALESCE(NEW, OLD);
END; $$;

CREATE TRIGGER trg_audit_iscci
    AFTER INSERT OR UPDATE OR DELETE ON hr.iscci
    FOR EACH ROW EXECUTE FUNCTION audit.log_changes();

CREATE TRIGGER trg_audit_reyestr
    AFTER INSERT OR UPDATE OR DELETE ON hr.reyestr
    FOR EACH ROW EXECUTE FUNCTION audit.log_changes();

CREATE TRIGGER trg_audit_emek_haqqi
    AFTER INSERT OR UPDATE OR DELETE ON payroll.emek_haqqi
    FOR EACH ROW EXECUTE FUNCTION audit.log_changes();

-- ─────────────────────────────────────────────
-- 8.3 Bağlanmış dövrü qoru (bagli_mi=TRUE → INSERT/UPDATE qadağa)
-- ─────────────────────────────────────────────
CREATE OR REPLACE FUNCTION audit.bagli_donem_qoru()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_bagli BOOLEAN;
BEGIN
    SELECT bagli_mi INTO v_bagli FROM period.donem WHERE id = COALESCE(NEW.donem_id, OLD.donem_id);
    IF v_bagli THEN
        RAISE EXCEPTION 'Dövr bağlanıb - dəyişiklik mümkün deyil (donem_id=%)', COALESCE(NEW.donem_id, OLD.donem_id);
    END IF;
    RETURN COALESCE(NEW, OLD);
END; $$;

CREATE TRIGGER trg_qoru_reyestr
    BEFORE INSERT OR UPDATE OR DELETE ON hr.reyestr
    FOR EACH ROW EXECUTE FUNCTION audit.bagli_donem_qoru();

CREATE TRIGGER trg_qoru_emek_haqqi
    BEFORE INSERT OR UPDATE OR DELETE ON payroll.emek_haqqi
    FOR EACH ROW EXECUTE FUNCTION audit.bagli_donem_qoru();

-- ─────────────────────────────────────────────
-- 8.4 İşçi sayını dövr üzrə hesabla
-- ─────────────────────────────────────────────
CREATE OR REPLACE FUNCTION analytics.iscci_sayi_donem(p_donem_id INTEGER)
RETURNS TABLE(
    aktiv_iscci INTEGER,
    yeni_qebul  INTEGER,
    isden_cixma INTEGER
) LANGUAGE SQL AS $$
    SELECT
        COUNT(DISTINCT r.fin)::INTEGER AS aktiv_iscci,
        COUNT(DISTINCT CASE WHEN r.muqavile_baglanma_tarixi IS NOT NULL
                          AND DATE_TRUNC('month', r.muqavile_baglanma_tarixi) =
                              (SELECT DATE_TRUNC('month', baslangic) FROM period.donem WHERE id = p_donem_id)
                       THEN r.fin END)::INTEGER AS yeni_qebul,
        COUNT(DISTINCT CASE WHEN r.muqavile_bitme_tarixi IS NOT NULL
                          AND DATE_TRUNC('month', r.muqavile_bitme_tarixi) =
                              (SELECT DATE_TRUNC('month', baslangic) FROM period.donem WHERE id = p_donem_id)
                       THEN r.fin END)::INTEGER AS isden_cixma
    FROM hr.reyestr r
    WHERE r.donem_id = p_donem_id;
$$;
COMMENT ON FUNCTION analytics.iscci_sayi_donem IS 'Verilmiş dövrdə aktiv işçi, yeni qəbul, işdən çıxma sayını qaytarır.';
