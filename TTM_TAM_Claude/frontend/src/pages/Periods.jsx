import { useEffect, useState } from 'react';
import { Lock, Unlock, Calendar, Database } from 'lucide-react';

import Layout from '../components/Layout/Layout';
import { periodsApi } from '../services/api';

export default function Periods() {
  const [periods, setPeriods] = useState([]);
  const [loading, setLoading] = useState(true);

  const load = () => {
    setLoading(true);
    periodsApi.list().then(setPeriods).finally(() => setLoading(false));
  };

  useEffect(() => { load(); }, []);

  const toggleLock = async (id, currentState) => {
    if (!confirm(currentState ? 'Dövrü açmaq istəyirsiniz?' : 'Dövrü bağlamaq istəyirsiniz? Bağlanmış dövrə yeni məlumat əlavə edilə bilməz.')) return;
    await periodsApi.toggleLock(id, !currentState);
    load();
  };

  const grouped = periods.reduce((acc, p) => {
    if (!acc[p.il]) acc[p.il] = [];
    acc[p.il].push(p);
    return acc;
  }, {});

  return (
    <Layout title="Dövrlər" subtitle="İDARƏETMƏ">
      <p className="text-lg text-navy-600 max-w-3xl mb-8 leading-relaxed">
        Bütün buxalteriya dövrlərinin siyahısı. Bağlanmış dövrlərə yeni məlumat əlavə edilə bilməz —
        bu məlumatın bütövlüyünü qoruyur.
      </p>

      {loading ? (
        <div className="text-center py-16 text-navy-400">Yüklənir...</div>
      ) : (
        Object.keys(grouped).sort((a, b) => b - a).map(il => (
          <div key={il} className="mb-10">
            <div className="ed-divider mb-5">
              <span className="ed-eyebrow text-lg">{il}</span>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
              {grouped[il].sort((a, b) => b.ay - a.ay).map(p => (
                <div key={p.id} className={`ed-card p-6 ${p.bagli_mi ? 'bg-navy-50' : ''}`}>
                  <div className="flex items-start justify-between mb-4">
                    <div>
                      <div className="ed-eyebrow mb-1">Q{p.kvartal}</div>
                      <h3 className="font-display text-2xl font-semibold text-navy-900">
                        {p.ay_adi}
                      </h3>
                    </div>
                    <button
                      onClick={() => toggleLock(p.id, p.bagli_mi)}
                      className={`p-2 rounded-soft transition-colors ${
                        p.bagli_mi
                          ? 'bg-red-100 text-red-700 hover:bg-red-200'
                          : 'bg-cream-100 text-navy-600 hover:bg-cream-200'
                      }`}
                      title={p.bagli_mi ? 'Bağlıdır - klikləyin açmaq üçün' : 'Açıqdır'}
                    >
                      {p.bagli_mi ? <Lock size={18} /> : <Unlock size={18} />}
                    </button>
                  </div>

                  <div className="space-y-2 text-sm">
                    <div className="flex justify-between">
                      <span className="text-navy-500">Reyestr</span>
                      <span className="font-mono tabular text-navy-900">{p.reyestr_say || 0}</span>
                    </div>
                    <div className="flex justify-between">
                      <span className="text-navy-500">Tabel</span>
                      <span className="font-mono tabular text-navy-900">{p.tabel_say || 0}</span>
                    </div>
                    <div className="flex justify-between">
                      <span className="text-navy-500">Əmək haqqı</span>
                      <span className="font-mono tabular text-navy-900">{p.emek_haqqi_say || 0}</span>
                    </div>
                  </div>

                  <div className="mt-4 pt-3 border-t border-navy-100 flex items-center justify-between">
                    <span className={p.bagli_mi ? 'pill-error' : 'pill-active'}>
                      {p.bagli_mi ? 'Bağlı' : 'Aktiv'}
                    </span>
                    <span className="text-xs text-navy-400 font-mono">
                      {p.baslangic && new Date(p.baslangic).toLocaleDateString('az-AZ')}
                    </span>
                  </div>
                </div>
              ))}
            </div>
          </div>
        ))
      )}
    </Layout>
  );
}
