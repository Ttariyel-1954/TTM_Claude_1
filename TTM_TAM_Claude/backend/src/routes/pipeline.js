/**
 * /api/pipeline - ETL pipeline-ı işə salmaq
 */
import { Router } from 'express';
import { spawn } from 'child_process';
import { fileURLToPath } from 'url';
import { dirname, join } from 'path';

import { query, queryOne } from '../config/database.js';

const router = Router();
const __dirname = dirname(fileURLToPath(import.meta.url));
const PROJECT_ROOT = join(__dirname, '../../..');
const PYTHON_DIR = join(PROJECT_ROOT, 'pipeline', 'python');

// Aktiv prosessləri saxla (run_id → child process)
const activeRuns = new Map();

// ─── Pipeline-ı işə sal ───
router.post('/run', async (req, res, next) => {
  try {
    const { il, ay, reset_db = false } = req.body;
    if (!il || !ay) return res.status(400).json({ error: 'il və ay tələb olunur' });

    const args = [
      join(PYTHON_DIR, 'orchestrator.py'),
      '--year',  String(il),
      '--month', String(ay),
    ];
    if (reset_db) args.push('--reset-db');

    const child = spawn('python3', args, {
      cwd: PYTHON_DIR,
      env: { ...process.env, PYTHONUNBUFFERED: '1' },
    });

    const runUuid = `${il}-${ay}-${Date.now()}`;
    activeRuns.set(runUuid, { child, logs: [], status: 'işlənir' });

    child.stdout.on('data', (d) => activeRuns.get(runUuid).logs.push(d.toString()));
    child.stderr.on('data', (d) => activeRuns.get(runUuid).logs.push(d.toString()));

    child.on('close', (code) => {
      const r = activeRuns.get(runUuid);
      if (r) r.status = code === 0 ? 'uğurlu' : 'xətalı';
    });

    res.json({
      run_uuid: runUuid,
      status: 'işlənir',
      mesaj: 'Pipeline başladı. Statusu /api/pipeline/status/:run_uuid ilə izləyə bilərsiniz.',
    });
  } catch (e) { next(e); }
});

// ─── Aktiv pipeline statusu ───
router.get('/status/:run_uuid', (req, res) => {
  const r = activeRuns.get(req.params.run_uuid);
  if (!r) return res.status(404).json({ error: 'Run tapılmadı' });
  res.json({
    run_uuid: req.params.run_uuid,
    status:   r.status,
    log:      r.logs.join(''),
    log_size: r.logs.length,
  });
});

// ─── Pipeline tarixçəsi (DB-dən) ───
router.get('/history', async (req, res, next) => {
  try {
    const { donem_id, limit = 50 } = req.query;
    let sql = `
      SELECT p.*, d.il, d.ay, d.ay_adi
      FROM api.pipeline_run p
      LEFT JOIN period.donem d ON d.id = p.donem_id
    `;
    const params = [];
    if (donem_id) {
      sql += ' WHERE p.donem_id = $1';
      params.push(donem_id);
    }
    sql += ` ORDER BY p.baslama DESC LIMIT $${params.length + 1}`;
    params.push(limit);
    res.json(await query(sql, params));
  } catch (e) { next(e); }
});

export default router;
