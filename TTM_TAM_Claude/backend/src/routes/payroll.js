/**
 * /api/payroll - Əmək haqqı
 */
import { Router } from 'express';
import { query } from '../config/database.js';

const router = Router();

router.get('/', async (req, res, next) => {
  try {
    const { donem_id, vezife_id, search, limit = 200, offset = 0 } = req.query;
    let sql = `
      SELECT eh.*,
             i.tam_adi, i.cinsi,
             v.ad AS vezife_adi,
             im.ad AS struktur_bolme,
             d.il, d.ay, d.ay_adi, d.kvartal
      FROM payroll.emek_haqqi eh
      LEFT JOIN hr.iscci i      ON i.fin = eh.fin
      LEFT JOIN ref.vezife v    ON v.id = eh.vezife_id
      LEFT JOIN ref.is_mekani im ON im.id = eh.is_mekani_id
      LEFT JOIN period.donem d  ON d.id = eh.donem_id
      WHERE 1=1
    `;
    const params = [];
    if (donem_id)  { params.push(donem_id);  sql += ` AND eh.donem_id = $${params.length}`; }
    if (vezife_id) { params.push(vezife_id); sql += ` AND eh.vezife_id = $${params.length}`; }
    if (search)    { params.push(`%${search}%`); sql += ` AND (i.tam_adi ILIKE $${params.length} OR eh.fin = '${String(search).replace(/'/g, "''")}')`; }
    params.push(limit, offset);
    sql += ` ORDER BY eh.net_eh DESC NULLS LAST LIMIT $${params.length - 1} OFFSET $${params.length}`;
    res.json(await query(sql, params));
  } catch (e) { next(e); }
});

router.get('/by-period/:donem_id', async (req, res, next) => {
  try {
    const xulase = await query(`
      SELECT * FROM analytics.v_ayliq_emek_haqqi WHERE donem_id = $1
    `, [req.params.donem_id]);
    const vezife = await query(`
      SELECT * FROM analytics.v_vezife_statistika
      WHERE (il, ay) = (
        SELECT il, ay FROM period.donem WHERE id = $1
      )
    `, [req.params.donem_id]);
    const struktur = await query(`
      SELECT * FROM analytics.v_struktur_statistika
      WHERE (il, ay) = (
        SELECT il, ay FROM period.donem WHERE id = $1
      )
    `, [req.params.donem_id]);
    res.json({ xulase: xulase[0] || null, vezife_uzre: vezife, struktur_uzre: struktur });
  } catch (e) { next(e); }
});

export default router;
