/**
 * /api/stats - Dashboard üçün KPI-lar
 */
import { Router } from 'express';
import { query, queryOne } from '../config/database.js';

const router = Router();

// Dashboard ümumi KPI-lar
router.get('/dashboard', async (req, res, next) => {
  try {
    const totals = await queryOne(`
      SELECT
        (SELECT COUNT(*) FROM hr.iscci)                 AS umumi_iscci,
        (SELECT COUNT(*) FROM period.donem)             AS dovr_sayi,
        (SELECT COUNT(*) FROM payroll.emek_haqqi)       AS emek_haqqi_sayi,
        (SELECT COUNT(*) FROM hr.reyestr)               AS muqavile_sayi
    `);

    // Son 6 ay brut/net
    const son_aylar = await query(`
      SELECT * FROM analytics.v_ayliq_emek_haqqi
      ORDER BY il DESC, ay DESC LIMIT 6
    `);

    // Cari kvartal
    const cari_kvartal = await queryOne(`
      SELECT *
      FROM analytics.v_kvartal_hesabati
      WHERE il = EXTRACT(YEAR FROM CURRENT_DATE)
        AND kvartal = CEIL(EXTRACT(MONTH FROM CURRENT_DATE) / 3.0)
    `);

    // Top 5 vəzifə əmək haqqına görə
    const top_vezife = await query(`
      SELECT vezife, SUM(cemi_net) AS net_total, SUM(iscci_sayi) AS iscci
      FROM analytics.v_vezife_statistika
      GROUP BY vezife
      ORDER BY net_total DESC NULLS LAST
      LIMIT 5
    `);

    // Cinsiyyət bölgüsü
    const cinsiyyet = await query(`
      SELECT cinsi, COUNT(*) AS say FROM hr.iscci GROUP BY cinsi
    `);

    res.json({
      kpi: totals,
      son_aylar: son_aylar.reverse(), // qrafik üçün xronoloji
      cari_kvartal,
      top_vezife,
      cinsiyyet,
    });
  } catch (e) { next(e); }
});

// Vəzifələr üzrə xülasə
router.get('/by-vezife', async (req, res, next) => {
  try {
    const { donem_id } = req.query;
    let sql = `
      SELECT v.ad AS vezife,
             COUNT(DISTINCT eh.fin) AS iscci_sayi,
             SUM(eh.brut_eh)        AS brut,
             SUM(eh.net_eh)         AS net,
             AVG(eh.net_eh)         AS orta_net
      FROM payroll.emek_haqqi eh
      LEFT JOIN ref.vezife v ON v.id = eh.vezife_id
    `;
    const params = [];
    if (donem_id) {
      params.push(donem_id);
      sql += ` WHERE eh.donem_id = $1`;
    }
    sql += ' GROUP BY v.ad ORDER BY net DESC NULLS LAST';
    res.json(await query(sql, params));
  } catch (e) { next(e); }
});

// Pipeline run statistikası
router.get('/pipeline', async (req, res, next) => {
  try {
    const last = await query(`
      SELECT p.*, d.il, d.ay, d.ay_adi
      FROM api.pipeline_run p
      LEFT JOIN period.donem d ON d.id = p.donem_id
      ORDER BY p.baslama DESC LIMIT 10
    `);
    const total = await queryOne(`
      SELECT
        COUNT(*) AS umumi,
        COUNT(*) FILTER (WHERE status = 'uğurlu') AS ugurlu,
        COUNT(*) FILTER (WHERE status = 'xətalı') AS xetali,
        AVG(muddet_san) AS orta_muddet
      FROM api.pipeline_run
    `);
    res.json({ last, total });
  } catch (e) { next(e); }
});

export default router;
