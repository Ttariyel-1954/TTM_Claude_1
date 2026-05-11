import { useEffect, useState } from 'react';
import { Download, FileBarChart, ChevronRight } from 'lucide-react';
import {
  ResponsiveContainer, BarChart, Bar, XAxis, YAxis,
  Tooltip, CartesianGrid, Legend
} from 'recharts';

import Layout from '../components/Layout/Layout';
import { reportsApi, exportApi } from '../services/api';

const formatAZN = (v) =>
  v ? new Intl.NumberFormat('az-AZ', { maximumFractionDigits: 0 }).format(v) : '—';

export default function QuarterlyReports() {
  const [quarters, setQuarters] = useState([]);
  const [comparison, setComparison] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    Promise.all([
      reportsApi.quarterly(),
      reportsApi.monthlyComparison(),
    ]).then(([q, c]) => {
      setQuarters(q);
      setComparison(c);
    }).finally(() => setLoading(false));
  }, []);

  const cariIl = new Date().getFullYear();
  const cariIlAylar = comparison.filter(c => c.il === cariIl);

  return (
    <Layout title="Kvartal hesabatları" subtitle="ANALİTİKA">
      <p className="text-lg text-navy-600 max-w-3xl mb-8 leading-relaxed">
        Hər kvartal üzrə əmək haqqı və tutulmaların xülasəsi. Ay-ay müqayisə və
        əvvəlki dövrlərlə dinamika.
      </p>

      {/* Comparison chart */}
      {cariIlAylar.length > 0 && (
        <div className="ed-card p-7 mb-8">
          <div className="ed-eyebrow mb-1">{cariIl} İLİ</div>
          <h3 className="font-display text-2xl font-semibold text-navy-900 mb-6">
            Aylar arası müqayisə
          </h3>

          <ResponsiveContainer width="100%" height={360}>
            <BarChart data={cariIlAylar.map(c => ({
              ay:    c.ay_adi,
              Brüt:  Number(c.brut)   || 0,
              Net:   Number(c.net)    || 0,
              Tutulma: Number(c.tutulma) || 0,
            }))}>
              <CartesianGrid strokeDasharray="2 4" stroke="#E5D9BF" vertical={false} />
              <XAxis dataKey="ay" stroke="#486581" style={{ fontSize: 14 }} />
              <YAxis stroke="#486581" style={{ fontSize: 13, fontFamily: 'JetBrains Mono' }}
                     tickFormatter={(v) => `${(v/1000).toFixed(0)}k`} />
              <Tooltip
                formatter={(value) => formatAZN(value)}
                contentStyle={{ borderRadius: 14, border: '1px solid #BCCCDC',
                                fontFamily: 'DM Sans', fontSize: 14 }}
              />
              <Legend wrapperStyle={{ fontSize: 14, fontFamily: 'DM Sans' }} />
              <Bar dataKey="Brüt"     fill="#0A2540" radius={[6, 6, 0, 0]} />
              <Bar dataKey="Tutulma"  fill="#DC2626" radius={[6, 6, 0, 0]} />
              <Bar dataKey="Net"      fill="#B45309" radius={[6, 6, 0, 0]} />
            </BarChart>
          </ResponsiveContainer>
        </div>
      )}

      {/* Quarters list */}
      <div className="ed-eyebrow mb-3">KVARTALLAR</div>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
        {loading ? (
          <div className="col-span-2 text-center py-16 text-navy-400">Yüklənir...</div>
        ) : quarters.length === 0 ? (
          <div className="col-span-2 ed-card p-12 text-center text-navy-400">
            <FileBarChart size={48} className="mx-auto mb-4 opacity-40" />
            <p className="text-base">Hələ kvartal məlumatı yoxdur. Aylıq məlumatları yükləyin.</p>
          </div>
        ) : quarters.map(q => (
          <div key={`${q.il}-${q.kvartal}`} className="ed-card p-7 group hover:border-gold-300">
            <div className="flex items-start justify-between mb-4">
              <div>
                <div className="ed-eyebrow mb-1">{q.il}</div>
                <h3 className="font-display text-3xl font-semibold text-navy-900">
                  Q{q.kvartal}
                  <span className="text-base text-navy-400 font-mono ml-2">
                    {q.aylar?.join(' · ')}
                  </span>
                </h3>
              </div>
              <a
                href={exportApi.quarterlyUrl(q.il, q.kvartal)}
                download
                className="p-3 rounded-soft hover:bg-cream-50 text-navy-600 hover:text-gold-600 transition-colors"
                title="Excel-ə ixrac et"
              >
                <Download size={20} />
              </a>
            </div>

            <div className="grid grid-cols-2 gap-x-6 gap-y-3 text-base mt-5">
              <div>
                <div className="text-sm text-navy-500">İşçi sayı</div>
                <div className="font-display text-xl font-medium text-navy-900">{q.unik_iscci_sayi}</div>
              </div>
              <div>
                <div className="text-sm text-navy-500">Daxil olan ay</div>
                <div className="font-display text-xl font-medium text-navy-900">{q.daxil_olan_ay_sayi}</div>
              </div>
              <div className="col-span-2 pt-3 border-t border-navy-100">
                <div className="text-sm text-navy-500 mb-1">Net əmək haqqı (cəmi)</div>
                <div className="font-display tabular text-2xl font-semibold text-gold-700">
                  {formatAZN(q.kvartal_net)}
                </div>
              </div>
            </div>
          </div>
        ))}
      </div>
    </Layout>
  );
}
