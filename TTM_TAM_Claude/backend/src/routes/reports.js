/**
 * /api/reports - Hesabatlar (kvartal, illik, müqayisə)
 */
import { Router } from 'express';
import { query } from '../config/database.js';

const router = Router();

// Kvartal hesabatı
router.get('/quarterly', async (req, res, next) => {
  try {
    const { il, kvartal } = req.query;
    let sql = `SELECT * FROM analytics.v_kvartal_hesabati`;
    const params = [];
    const where = [];
    if (il)      { params.push(il);      where.push(`il = $${params.length}`); }
    if (kvartal) { params.push(kvartal); where.push(`kvartal = $${params.length}`); }
    if (where.length) sql += ' WHERE ' + where.join(' AND ');
    sql += ' ORDER BY il DESC, kvartal DESC';
    res.json(await query(sql, params));
  } catch (e) { next(e); }
});

// Aylar arası müqayisə
router.get('/monthly-comparison', async (req, res, next) => {
  try {
    const { il } = req.query;
    let sql = `SELECT * FROM analytics.v_aylar_muqayise`;
    const params = [];
    if (il) { params.push(il); sql += ` WHERE il = $1`; }
    sql += ' ORDER BY il, ay';
    res.json(await query(sql, params));
  } catch (e) { next(e); }
});

// İllik xülasə
router.get('/annual/:il', async (req, res, next) => {
  try {
    const { il } = req.params;
    const monthly = await query(`
      SELECT * FROM analytics.v_ayliq_emek_haqqi WHERE il = $1 ORDER BY ay
    `, [il]);
    const quarterly = await query(`
      SELECT * FROM analytics.v_kvartal_hesabati WHERE il = $1 ORDER BY kvartal
    `, [il]);

    // Toplam
    const yekun = await query(`
      SELECT
        COUNT(DISTINCT eh.fin)        AS unik_iscci,
        SUM(eh.brut_eh)               AS umumi_brut,
        SUM(eh.net_eh)                AS umumi_net,
        SUM(eh.gelir_vergisi)         AS umumi_vergi
      FROM payroll.emek_haqqi eh
      JOIN period.donem d ON d.id = eh.donem_id
      WHERE d.il = $1
    `, [il]);

    res.json({ il: parseInt(il), monthly, quarterly, yekun: yekun[0] });
  } catch (e) { next(e); }
});

export default router;
