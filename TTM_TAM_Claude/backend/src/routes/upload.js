/**
 * /api/upload - Excel fayl yükləmə
 */
import { Router } from 'express';
import multer from 'multer';
import { fileURLToPath } from 'url';
import { dirname, join } from 'path';
import fs from 'fs/promises';
import crypto from 'crypto';

import { query, queryOne } from '../config/database.js';

const router = Router();
const __dirname = dirname(fileURLToPath(import.meta.url));
const PROJECT_ROOT = join(__dirname, '../../..');
const UPLOAD_BASE  = join(PROJECT_ROOT, 'data', 'input');

// Dinamik storage - dövrə görə qovluğa yazır
const storage = multer.diskStorage({
  destination: async (req, file, cb) => {
    const { il, ay } = req.body;
    if (!il || !ay) return cb(new Error('il və ay tələb olunur'));
    const dir = join(UPLOAD_BASE, `${il}_${String(ay).padStart(2, '0')}`);
    await fs.mkdir(dir, { recursive: true });
    cb(null, dir);
  },
  filename: (req, file, cb) => {
    // Orijinal adı saxla (Azərbaycan hərfləri ilə)
    const decoded = Buffer.from(file.originalname, 'latin1').toString('utf8');
    cb(null, decoded);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: 50 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const ok = /\.(xlsx|xls|csv)$/i.test(file.originalname);
    cb(ok ? null : new Error('Yalnız .xlsx, .xls, .csv qəbul edilir'), ok);
  },
});

// ─── Fayl tipini ad-dan tap ───
function detectFileType(filename) {
  const f = filename.toLowerCase();
  if (/(reyestr|cədvəl[_ ]?1|cedvel[_ ]?1)/i.test(filename)) return 'reyestr';
  if (/(tabel|cədvəl[_ ]?2|cedvel[_ ]?2)/i.test(filename))   return 'tabel';
  if (/(əmək|emek|cədvəl[_ ]?3|cedvel[_ ]?3)/i.test(filename)) return 'emek_haqqi';
  return 'naməlum';
}

// ─── 3 fayl yüklə ───
router.post('/', upload.array('files', 3), async (req, res, next) => {
  try {
    const { il, ay } = req.body;
    if (!req.files || req.files.length === 0)
      return res.status(400).json({ error: 'Heç bir fayl yüklənmədi' });

    // Dövr yarat/tap
    const { id: donemId } = await queryOne(
      `SELECT period.donem_yarat_ve_ya_tap($1, $2) AS id`, [il, ay]
    );

    const uploaded = [];
    for (const f of req.files) {
      const fileType = detectFileType(f.originalname);
      const data = await fs.readFile(f.path);
      const md5  = crypto.createHash('md5').update(data).digest('hex');

      const row = await queryOne(`
        INSERT INTO api.upload_log
            (donem_id, fayl_adi, fayl_tipi, fayl_olcu, md5_hash, status, istifadeci)
        VALUES ($1, $2, $3, $4, $5, 'gözləyir', $6)
        RETURNING id, fayl_adi, fayl_tipi, status, yukleme_vaxti
      `, [donemId, f.originalname, fileType, f.size, md5, 'frontend']);

      uploaded.push({ ...row, path: f.path });
    }

    res.status(201).json({
      donem_id: donemId,
      il, ay,
      faylar: uploaded,
      toplam: uploaded.length,
    });
  } catch (e) { next(e); }
});

// ─── Yükləmə tarixçəsi ───
router.get('/log', async (req, res, next) => {
  try {
    const { donem_id, limit = 50 } = req.query;
    let sql = `
      SELECT u.*, d.il, d.ay, d.ay_adi
      FROM api.upload_log u
      LEFT JOIN period.donem d ON d.id = u.donem_id
    `;
    const params = [];
    if (donem_id) {
      sql += ' WHERE u.donem_id = $1';
      params.push(donem_id);
    }
    sql += ` ORDER BY u.yukleme_vaxti DESC LIMIT $${params.length + 1}`;
    params.push(limit);
    const rows = await query(sql, params);
    res.json(rows);
  } catch (e) { next(e); }
});

export default router;
