/**
 * /api/employees - İşçilər
 */
import { Router } from 'express';
import { query, queryOne } from '../config/database.js';

const router = Router();

// Bütün işçilər (xülasə view-dan)
router.get('/', async (req, res, next) => {
  try {
    const { search, limit = 100, offset = 0 } = req.query;
    let sql = `
      SELECT v.*, COUNT(*) OVER() AS umumi_say
      FROM analytics.v_iscci_xulasesi v
    `;
    const params = [];
    if (search) {
      sql += ` WHERE v.tam_adi ILIKE $1 OR v.fin = $2`;
      params.push(`%${search}%`, search);
    }
    sql += ` ORDER BY v.tam_adi LIMIT $${params.length + 1} OFFSET $${params.length + 2}`;
    params.push(limit, offset);
    res.json(await query(sql, params));
  } catch (e) { next(e); }
});

// Bir işçi detalı + reyestr/əmək haqqı tarixçəsi
router.get('/:fin', async (req, res, next) => {
  try {
    const iscci = await queryOne(`SELECT * FROM hr.iscci WHERE fin = $1`, [req.params.fin]);
    if (!iscci) return res.status(404).json({ error: 'İşçi tapılmadı' });

    const reyestr = await query(`
      SELECT r.*, d.il, d.ay, d.ay_adi, v.ad AS vezife_adi, im.ad AS struktur_bolme
      FROM hr.reyestr r
      LEFT JOIN period.donem d ON d.id = r.donem_id
      LEFT JOIN ref.vezife v   ON v.id = r.vezife_id
      LEFT JOIN ref.is_mekani im ON im.id = r.is_mekani_id
      WHERE r.fin = $1 ORDER BY d.il DESC, d.ay DESC
    `, [req.params.fin]);

    const eh = await query(`
      SELECT eh.*, d.il, d.ay, d.ay_adi
      FROM payroll.emek_haqqi eh
      LEFT JOIN period.donem d ON d.id = eh.donem_id
      WHERE eh.fin = $1 ORDER BY d.il DESC, d.ay DESC
    `, [req.params.fin]);

    res.json({ iscci, reyestr, emek_haqqi: eh });
  } catch (e) { next(e); }
});

export default router;
