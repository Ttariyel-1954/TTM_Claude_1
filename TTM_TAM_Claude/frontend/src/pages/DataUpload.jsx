import { useState, useEffect } from 'react';
import { ChevronDown, Play, Database, Sparkles } from 'lucide-react';

import Layout from '../components/Layout/Layout';
import FileDropzone from '../components/Upload/FileDropzone';
import PipelineProgress from '../components/Upload/PipelineProgress';
import { uploadApi, pipelineApi } from '../services/api';

const AYLAR = [
  'Yanvar', 'Fevral', 'Mart', 'Aprel', 'May', 'İyun',
  'İyul', 'Avqust', 'Sentyabr', 'Oktyabr', 'Noyabr', 'Dekabr',
];

export default function DataUpload() {
  const now = new Date();
  const [il, setIl]   = useState(now.getFullYear());
  const [ay, setAy]   = useState(now.getMonth() + 1);
  const [files, setFiles] = useState({});
  const [resetDb, setResetDb] = useState(false);

  const [phase, setPhase] = useState('seçim');  // seçim | yüklənir | işlənir | bitdi | xəta
  const [runUuid, setRunUuid] = useState(null);
  const [pipelineStatus, setPipelineStatus] = useState(null);
  const [pipelineLog, setPipelineLog] = useState('');

  const allFilesReady = files.reyestr && files.tabel && files.emek_haqqi;

  // Pipeline statusunu polling
  useEffect(() => {
    if (!runUuid || (phase !== 'işlənir')) return;
    const interval = setInterval(async () => {
      try {
        const s = await pipelineApi.status(runUuid);
        setPipelineStatus(s.status);
        setPipelineLog(s.log);
        if (s.status === 'uğurlu' || s.status === 'xətalı') {
          setPhase(s.status === 'uğurlu' ? 'bitdi' : 'xəta');
          clearInterval(interval);
        }
      } catch (e) { /* keep polling */ }
    }, 2000);
    return () => clearInterval(interval);
  }, [runUuid, phase]);

  const handleStart = async () => {
    try {
      setPhase('yüklənir');
      // 1. Faylları yüklə
      await uploadApi.upload(il, ay, [files.reyestr, files.tabel, files.emek_haqqi]);

      // 2. Pipeline-ı başlat
      setPhase('işlənir');
      const r = await pipelineApi.run(il, ay, resetDb);
      setRunUuid(r.run_uuid);
      setPipelineStatus(r.status);
    } catch (e) {
      console.error(e);
      setPhase('xəta');
      setPipelineLog(String(e?.response?.data?.error || e.message));
    }
  };

  return (
    <Layout title="Yeni ay üçün məlumat yüklə" subtitle="MƏLUMAT YÜKLƏMƏ">
      <div className="mb-8">
        <p className="text-lg text-navy-600 max-w-3xl leading-relaxed">
          Üç Excel faylını yükləyin — sistem avtomatik olaraq onları oxuyub,
          PostgreSQL bazasına köçürəcək, indeks və view-ları yeniləyəcək.
        </p>
      </div>

      {/* Step 1: Period selection */}
      <div className="ed-card p-8 mb-6">
        <div className="flex items-center gap-3 mb-6">
          <div className="w-10 h-10 rounded-full bg-navy-900 text-cream-50 flex items-center justify-center font-display text-lg font-medium">
            1
          </div>
          <h3 className="font-display text-2xl font-semibold text-navy-900">
            Dövr seçimi
          </h3>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
          <div>
            <label className="ed-eyebrow block mb-3">İL</label>
            <div className="relative">
              <select value={il} onChange={(e) => setIl(parseInt(e.target.value))}
                      className="ed-input appearance-none pr-12">
                {[2024, 2025, 2026, 2027].map(y => <option key={y} value={y}>{y}</option>)}
              </select>
              <ChevronDown size={20} className="absolute right-4 top-1/2 -translate-y-1/2 text-navy-400 pointer-events-none" />
            </div>
          </div>
          <div>
            <label className="ed-eyebrow block mb-3">AY</label>
            <div className="relative">
              <select value={ay} onChange={(e) => setAy(parseInt(e.target.value))}
                      className="ed-input appearance-none pr-12">
                {AYLAR.map((nm, i) => <option key={i+1} value={i+1}>{nm}</option>)}
              </select>
              <ChevronDown size={20} className="absolute right-4 top-1/2 -translate-y-1/2 text-navy-400 pointer-events-none" />
            </div>
          </div>
        </div>
      </div>

      {/* Step 2: File upload */}
      <div className="ed-card p-8 mb-6">
        <div className="flex items-center gap-3 mb-6">
          <div className="w-10 h-10 rounded-full bg-navy-900 text-cream-50 flex items-center justify-center font-display text-lg font-medium">
            2
          </div>
          <h3 className="font-display text-2xl font-semibold text-navy-900">
            3 Excel faylı yükləyin
          </h3>
        </div>

        <div className="space-y-5">
          <FileDropzone files={files} onChange={setFiles}
                        fileType="reyestr"   label="REYESTR (CƏDVƏL 1)" />
          <FileDropzone files={files} onChange={setFiles}
                        fileType="tabel"     label="TABEL (CƏDVƏL 2)" />
          <FileDropzone files={files} onChange={setFiles}
                        fileType="emek_haqqi" label="ƏMƏK HAQQI (CƏDVƏL 3)" />
        </div>

        <label className="flex items-center gap-3 mt-6 cursor-pointer text-base text-navy-700">
          <input type="checkbox" checked={resetDb} onChange={(e) => setResetDb(e.target.checked)}
                 className="w-5 h-5 accent-gold-600" />
          <span>Bazanı tam silib yenidən qur (--reset-db)</span>
        </label>
      </div>

      {/* Step 3: Run */}
      <div className="ed-card p-8 mb-6">
        <div className="flex items-center gap-3 mb-6">
          <div className="w-10 h-10 rounded-full bg-navy-900 text-cream-50 flex items-center justify-center font-display text-lg font-medium">
            3
          </div>
          <h3 className="font-display text-2xl font-semibold text-navy-900">
            Pipeline-ı işə sal
          </h3>
        </div>

        <button
          disabled={!allFilesReady || phase === 'yüklənir' || phase === 'işlənir'}
          onClick={handleStart}
          className="ed-btn-primary text-lg px-8 py-4 disabled:opacity-40 disabled:cursor-not-allowed"
        >
          {phase === 'seçim' && (<><Play size={20} fill="currentColor" /> Bazanı yarat və yüklə</>)}
          {phase === 'yüklənir' && (<>Fayllar yüklənir...</>)}
          {phase === 'işlənir'  && (<><Database size={20} className="animate-pulse" /> İcra olunur...</>)}
          {phase === 'bitdi'    && (<><Sparkles size={20} /> Yenidən başla</>)}
          {phase === 'xəta'     && (<>Yenidən cəhd</>)}
        </button>

        {!allFilesReady && phase === 'seçim' && (
          <p className="mt-3 text-sm text-navy-500">
            Davam etmək üçün hər 3 faylı yükləyin.
          </p>
        )}
      </div>

      {/* Pipeline progress */}
      {(phase === 'işlənir' || phase === 'bitdi' || phase === 'xəta') && (
        <PipelineProgress status={pipelineStatus} log={pipelineLog} />
      )}

      {phase === 'bitdi' && (
        <div className="mt-6 ed-card p-8 bg-forest-500/5 border-forest-500/20">
          <div className="flex items-center gap-3 mb-2">
            <Sparkles size={24} className="text-forest-600" />
            <h3 className="font-display text-2xl font-semibold text-navy-900">Tamamlandı!</h3>
          </div>
          <p className="text-base text-navy-600 mb-4">
            Baza uğurla yaradıldı və məlumatlar yükləndi. İndi əmək haqqı, hesabatlar və işçilər səhifələrinə baxa bilərsiniz.
          </p>
          <div className="flex gap-3">
            <a href="/payroll" className="ed-btn-primary">Əmək haqqına bax</a>
            <a href="/quarterly" className="ed-btn-secondary">Kvartal hesabat</a>
          </div>
        </div>
      )}
    </Layout>
  );
}
