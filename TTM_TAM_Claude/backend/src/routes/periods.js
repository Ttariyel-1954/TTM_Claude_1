/**
 * /api/periods - Dövrlər (aylar) ilə əlaqəli endpoints
 */
import { Router } from 'express';
import { query, queryOne } from '../config/database.js';

const router = Router();

// ─── Bütün dövrləri al ───
router.get('/', async (req, res, next) => {
  try {
    const rows = await query(`
      SELECT d.*,
             (SELECT COUNT(*) FROM hr.reyestr           WHERE donem_id = d.id) AS reyestr_say,
             (SELECT COUNT(*) FROM hr.tabel_aylik       WHERE donem_id = d.id) AS tabel_say,
             (SELECT COUNT(*) FROM payroll.emek_haqqi   WHERE donem_id = d.id) AS emek_haqqi_say
      FROM period.donem d
      ORDER BY d.il DESC, d.ay DESC
    `);
    res.json(rows);
  } catch (e) { next(e); }
});

// ─── Bir dövr ───
router.get('/:id', async (req, res, next) => {
  try {
    const row = await queryOne(`SELECT * FROM period.donem WHERE id = $1`, [req.params.id]);
    if (!row) return res.status(404).json({ error: 'Dövr tapılmadı' });
    res.json(row);
  } catch (e) { next(e); }
});

// ─── Dövr yarat ───
router.post('/', async (req, res, next) => {
  try {
    const { il, ay } = req.body;
    if (!il || !ay) return res.status(400).json({ error: 'il və ay tələb olunur' });
    const r = await queryOne(`SELECT period.donem_yarat_ve_ya_tap($1, $2) AS id`, [il, ay]);
    const donem = await queryOne(`SELECT * FROM period.donem WHERE id = $1`, [r.id]);
    res.status(201).json(donem);
  } catch (e) { next(e); }
});

// ─── Dövrü bağla / aç ───
router.patch('/:id/lock', async (req, res, next) => {
  try {
    const { bagli } = req.body;
    const row = await queryOne(`
      UPDATE period.donem SET bagli_mi = $1 WHERE id = $2 RETURNING *
    `, [bagli, req.params.id]);
    res.json(row);
  } catch (e) { next(e); }
});

// ─── Kvartallar ───
router.get('/list/quarters', async (req, res, next) => {
  try {
    const rows = await query(`SELECT * FROM analytics.v_kvartal_hesabati`);
    res.json(rows);
  } catch (e) { next(e); }
});

export default router;
