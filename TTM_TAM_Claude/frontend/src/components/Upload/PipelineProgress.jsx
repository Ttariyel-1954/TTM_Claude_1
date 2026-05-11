import { CheckCircle2, Loader2, XCircle, Clock } from 'lucide-react';

const STEPS = [
  { key: 'excel',    label: 'Excel fayllar oxunur və CSV-yə çevrilir' },
  { key: 'database', label: 'PostgreSQL bazası, schema və cədvəllər yaradılır' },
  { key: 'load',     label: 'Məlumatlar bazaya yüklənir' },
  { key: 'index',    label: 'İndekslər və view-lar yenilənir' },
  { key: 'done',     label: 'Pipeline tamamlandı' },
];

export default function PipelineProgress({ status, log }) {
  // Log mətnindən hansı addımda olduğunu təxmin edirik
  const getStepStatus = (idx) => {
    if (status === 'işlənir' && log) {
      const lower = log.toLowerCase();
      const checks = [
        lower.includes('excel') && lower.includes('csv'),
        lower.includes('schema') || lower.includes('cədvəl'),
        lower.includes('hr.iscci') || lower.includes('csv → postgres'),
        lower.includes('index') || lower.includes('view'),
        lower.includes('tamamlandı') || lower.includes('✅ pipeline'),
      ];
      const lastDone = checks.lastIndexOf(true);
      if (idx < lastDone) return 'done';
      if (idx === lastDone + 1) return 'active';
      return 'pending';
    }
    if (status === 'uğurlu') return 'done';
    if (status === 'xətalı') return idx === 0 ? 'error' : 'pending';
    return 'pending';
  };

  return (
    <div className="ed-card p-7">
      <div className="ed-eyebrow mb-2">PİPELİNE STATUSU</div>
      <h3 className="font-display text-2xl font-semibold text-navy-900 mb-6">
        İcra mərhələləri
      </h3>

      <div className="space-y-2">
        {STEPS.map((step, idx) => {
          const st = getStepStatus(idx);
          return (
            <div key={step.key} className={`flex items-center gap-4 px-4 py-3 rounded-soft transition-all ${
              st === 'active' ? 'bg-gold-50 border border-gold-200' :
              st === 'done'   ? 'bg-forest-500/5' :
              st === 'error'  ? 'bg-red-50 border border-red-200' :
              'bg-cream-50'
            }`}>
              <div className="w-8 h-8 flex items-center justify-center shrink-0">
                {st === 'done'   && <CheckCircle2 size={22} className="text-forest-600" />}
                {st === 'active' && <Loader2 size={22} className="text-gold-600 animate-spin" />}
                {st === 'error'  && <XCircle size={22} className="text-red-600" />}
                {st === 'pending'&& <Clock size={22} className="text-navy-300" />}
              </div>
              <div className={`flex-1 text-base ${
                st === 'pending' ? 'text-navy-400' :
                st === 'active'  ? 'text-gold-800 font-medium' :
                st === 'error'   ? 'text-red-700' :
                'text-navy-800'
              }`}>
                {step.label}
              </div>
              <div className="text-xs font-mono uppercase tracking-wider text-navy-400">
                {st === 'done' ? 'tamam' : st === 'active' ? 'işlənir' : st === 'error' ? 'xəta' : ''}
              </div>
            </div>
          );
        })}
      </div>

      {log && (
        <details className="mt-6">
          <summary className="cursor-pointer text-sm text-navy-500 hover:text-navy-700">
            Detallı log baxışı
          </summary>
          <pre className="mt-3 p-4 bg-navy-900 text-cream-50 rounded-soft text-xs
                          font-mono overflow-auto max-h-64 leading-relaxed">
            {log}
          </pre>
        </details>
      )}
    </div>
  );
}
