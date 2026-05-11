import { useEffect, useState } from 'react';
import { Search, Download, User, Calendar } from 'lucide-react';

import Layout from '../components/Layout/Layout';
import { employeesApi, exportApi } from '../services/api';

export default function Employees() {
  const [list, setList] = useState([]);
  const [search, setSearch] = useState('');
  const [loading, setLoading] = useState(true);
  const [selected, setSelected] = useState(null);
  const [detail, setDetail] = useState(null);

  useEffect(() => {
    setLoading(true);
    const t = setTimeout(() => {
      employeesApi.list({ search, limit: 200 })
        .then(setList)
        .finally(() => setLoading(false));
    }, 250);
    return () => clearTimeout(t);
  }, [search]);

  useEffect(() => {
    if (selected) {
      employeesApi.get(selected).then(setDetail);
    }
  }, [selected]);

  return (
    <Layout
      title="İşçilər"
      subtitle="MƏLUMAT BAZASI"
      actions={
        <a href={exportApi.employeesUrl()} download className="ed-btn-secondary">
          <Download size={18} /> Excel-ə ixrac et
        </a>
      }
    >
      {/* Search */}
      <div className="mb-8 relative max-w-2xl">
        <Search size={20} className="absolute left-4 top-1/2 -translate-y-1/2 text-navy-400" />
        <input
          type="text"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Tam ad və ya FİN ilə axtar..."
          className="ed-input pl-12 text-lg"
        />
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-5 gap-6">
        {/* List */}
        <div className="lg:col-span-3 ed-card overflow-hidden">
          <div className="px-6 py-4 border-b border-navy-100 bg-cream-50">
            <div className="ed-eyebrow">
              {loading ? 'Yüklənir...' : `${list.length} işçi tapıldı`}
            </div>
          </div>
          <div className="max-h-[calc(100vh-300px)] overflow-y-auto">
            {list.map(emp => (
              <button
                key={emp.fin}
                onClick={() => setSelected(emp.fin)}
                className={`w-full text-left px-6 py-4 border-b border-navy-100/50
                            hover:bg-cream-50 transition-colors ${
                  selected === emp.fin ? 'bg-gold-50' : ''
                }`}
              >
                <div className="flex items-center gap-4">
                  <div className="w-12 h-12 rounded-full bg-navy-100 flex items-center justify-center text-navy-700 font-display font-medium">
                    {(emp.tam_adi || '?')[0]}
                  </div>
                  <div className="flex-1 min-w-0">
                    <div className="font-medium text-base text-navy-900 truncate">{emp.tam_adi}</div>
                    <div className="flex items-center gap-3 text-sm text-navy-500 mt-0.5">
                      <span className="font-mono">{emp.fin}</span>
                      {emp.cinsi && <span>•</span>}
                      {emp.cinsi && <span>{emp.cinsi}</span>}
                      {emp.yas && <span>• {emp.yas} yaş</span>}
                    </div>
                  </div>
                  <div className="text-right">
                    <div className="text-sm font-medium text-navy-700">
                      {emp.aktiv_donem_sayi || 0}
                    </div>
                    <div className="text-xs text-navy-400">aktiv ay</div>
                  </div>
                </div>
              </button>
            ))}
            {list.length === 0 && !loading && (
              <div className="text-center py-12 text-navy-400">İşçi tapılmadı</div>
            )}
          </div>
        </div>

        {/* Detail */}
        <div className="lg:col-span-2">
          {detail ? (
            <div className="ed-card p-7 sticky top-32">
              <div className="ed-eyebrow mb-2">İŞÇİ MƏLUMATI</div>
              <h3 className="font-display text-2xl font-semibold text-navy-900 mb-1">
                {detail.iscci.tam_adi}
              </h3>
              <div className="font-mono text-sm text-navy-500 mb-6">{detail.iscci.fin}</div>

              <div className="space-y-4 mb-6 pb-6 border-b border-navy-100">
                {detail.iscci.cinsi && (
                  <div className="flex justify-between text-base">
                    <span className="text-navy-500">Cinsi</span>
                    <span className="font-medium text-navy-900">{detail.iscci.cinsi}</span>
                  </div>
                )}
                {detail.iscci.dogum_tarixi && (
                  <div className="flex justify-between text-base">
                    <span className="text-navy-500">Doğum tarixi</span>
                    <span className="font-mono text-navy-900">
                      {new Date(detail.iscci.dogum_tarixi).toLocaleDateString('az-AZ')}
                    </span>
                  </div>
                )}
              </div>

              {detail.reyestr?.length > 0 && (
                <div>
                  <div className="ed-eyebrow mb-3 flex items-center gap-2">
                    <Calendar size={12} /> MÜQAVİLƏLƏR ({detail.reyestr.length})
                  </div>
                  <div className="space-y-2 max-h-64 overflow-y-auto">
                    {detail.reyestr.map(r => (
                      <div key={r.id} className="px-3 py-2 bg-cream-50 rounded-soft text-sm">
                        <div className="font-medium text-navy-900">{r.vezife_adi}</div>
                        <div className="text-navy-500">{r.ay_adi} {r.il}</div>
                      </div>
                    ))}
                  </div>
                </div>
              )}
            </div>
          ) : (
            <div className="ed-card p-12 text-center text-navy-400">
              <User size={48} className="mx-auto mb-4 opacity-40" />
              <p className="text-base">Detalları görmək üçün işçi seçin</p>
            </div>
          )}
        </div>
      </div>
    </Layout>
  );
}
