/**
 * ═══════════════════════════════════════════════════════════
 * TTM_TAM_Claude Backend Server
 * Express + PostgreSQL
 * ═══════════════════════════════════════════════════════════
 */
import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import compression from 'compression';
import rateLimit from 'express-rate-limit';
import dotenv from 'dotenv';
import { fileURLToPath } from 'url';
import { dirname, join } from 'path';

import periodRouter    from './routes/periods.js';
import uploadRouter    from './routes/upload.js';
import pipelineRouter  from './routes/pipeline.js';
import employeeRouter  from './routes/employees.js';
import payrollRouter   from './routes/payroll.js';
import reportsRouter   from './routes/reports.js';
import statsRouter     from './routes/stats.js';
import exportRouter    from './routes/export.js';

dotenv.config();
const __dirname = dirname(fileURLToPath(import.meta.url));
const app = express();
const PORT = process.env.PORT || 4000;

// ─── Middleware ───
app.use(helmet({ crossOriginResourcePolicy: false }));
app.use(cors({ origin: process.env.FRONTEND_URL || 'http://localhost:5173' }));
app.use(compression());
app.use(express.json({ limit: '50mb' }));
app.use(express.urlencoded({ extended: true, limit: '50mb' }));
app.use(morgan('combined'));

// Rate limit
app.use('/api', rateLimit({
  windowMs: 15 * 60 * 1000, // 15 dəqiqə
  max: 1000,
  message: { error: 'Çox sayda sorğu. Bir az gözləyin.' },
}));

// ─── Health check ───
app.get('/health', async (req, res) => {
  try {
    const { pool } = await import('./config/database.js');
    const r = await pool.query('SELECT NOW() AS vaxt, current_database() AS db');
    res.json({
      status: 'ok',
      version: '2.0.0',
      vaxt: r.rows[0].vaxt,
      database: r.rows[0].db,
    });
  } catch (e) {
    res.status(500).json({ status: 'error', message: e.message });
  }
});

// ─── API yolları ───
app.use('/api/periods',   periodRouter);
app.use('/api/upload',    uploadRouter);
app.use('/api/pipeline',  pipelineRouter);
app.use('/api/employees', employeeRouter);
app.use('/api/payroll',   payrollRouter);
app.use('/api/reports',   reportsRouter);
app.use('/api/stats',     statsRouter);
app.use('/api/export',    exportRouter);

// ─── 404 ───
app.use((req, res) => res.status(404).json({ error: 'Yol tapılmadı', path: req.path }));

// ─── Xəta tutucu ───
app.use((err, req, res, next) => {
  console.error('🔴 Server xətası:', err);
  res.status(err.status || 500).json({
    error: err.message || 'Daxili server xətası',
    path: req.path,
  });
});

app.listen(PORT, () => {
  console.log(`
╔═══════════════════════════════════════════════════╗
║  TTM_TAM_Claude Backend Server                    ║
║  ─────────────────────────────────────────────    ║
║  🚀 Port:     ${String(PORT).padEnd(38)}║
║  🗄️  DB:       ${(process.env.DB_NAME || 'TTM_TAM_Claude').padEnd(37)}║
║  🌐 Frontend: ${(process.env.FRONTEND_URL || 'http://localhost:5173').padEnd(38)}║
╚═══════════════════════════════════════════════════╝
  `);
});

export default app;
