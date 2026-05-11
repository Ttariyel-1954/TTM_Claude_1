import { useEffect, useState } from 'react';
import { Search, Download, Filter } from 'lucide-react';

import Layout from '../components/Layout/Layout';
import { payrollApi, periodsApi, exportApi } from '../services/api';

const formatAZN = (v) =>
  v ? new Intl.NumberFormat('az-AZ', { minimumFractionDigits: 2 }).format(v) : '—';

export default function Payroll() {
  const [periods, setPeriods] = useState([]);
  const [selectedDonem, setSelectedDonem] = useState(null);
  const [data, setData] = useState([]);
  const [search, setSearch] = useState('');
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    periodsApi.list().then(p => {
      setPeriods(p);
      if (p.length && !selectedDonem) setSelectedDonem(p[0].id);
    });
  }, []);

  useEffect(() => {
    if (!selectedDonem) return;
    setLoading(true);
    payrollApi.list({ donem_id: selectedDonem, search, limit: 500 })
      .then(setData)
      .finally(() => setLoading(false));
  }, [selectedDonem, search]);

  const total = data.reduce((s, r) => s + (Number(r.net_eh) || 0), 0);

  return (
    <Layout
      title="Əmək haqqı"
      subtitle="MALİYYƏ MƏLUMATLARI"
      actions={selectedDonem && (
        <a href={exportApi.payrollUrl(selectedDonem)} download className="ed-btn-gold">
          <Download size={18} /> Excel-ə ixrac et
        </a>
      )}
    >
      {/* Filters */}
      <div className="ed-card p-6 mb-6">
        <div className="grid grid-cols-1 md:grid-cols-3 gap-5">
          <div>
            <label className="ed-eyebrow block mb-2">DÖVR</label>
            <select
              value={selectedDonem || ''}
              onChange={(e) => setSelectedDonem(parseInt(e.target.value))}
              className="ed-input"
            >
              {periods.map(p => (
                <option key={p.id} value={p.id}>
                  {p.ay_adi} {p.il} ({p.emek_haqqi_say || 0} sətir)
                </option>
              ))}
            </select>
          </div>
          <div className="md:col-span-2">
            <label className="ed-eyebrow block mb-2">AXTARIŞ</label>
            <div className="relative">
              <Search size={20} className="absolute left-4 top-1/2 -translate-y-1/2 text-navy-400" />
              <input
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder="Tam ad və ya FİN..."
                className="ed-input pl-12"
              />
            </div>
          </div>
        </div>
      </div>

      {/* Stats banner */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-4 mb-6">
        <div className="ed-card p-5">
          <div className="ed-eyebrow mb-1">SƏTİR SAYI</div>
          <div className="ed-number text-3xl">{data.length}</div>
        </div>
        <div className="ed-card p-5">
          <div className="ed-eyebrow mb-1">CƏMİ NET</div>
          <div className="ed-number text-3xl">
            {formatAZN(total)}
          </div>
        </div>
        <div className="ed-card p-5">
          <div className="ed-eyebrow mb-1">ORTA NET</div>
          <div className="ed-number text-3xl">
            {data.length ? formatAZN(total / data.length) : '—'}
          </div>
        </div>
      </div>

      {/* Table */}
      <div className="ed-card overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead className="bg-navy-900 text-cream-50">
              <tr>
                <th className="px-5 py-4 text-left text-sm font-mono uppercase tracking-wider">FİN</th>
                <th className="px-5 py-4 text-left text-sm font-mono uppercase tracking-wider">Tam adı</th>
                <th className="px-5 py-4 text-left text-sm font-mono uppercase tracking-wider">Vəzifə</th>
                <th className="px-5 py-4 text-right text-sm font-mono uppercase tracking-wider">Brüt</th>
                <th className="px-5 py-4 text-right text-sm font-mono uppercase tracking-wider">Tutulma</th>
                <th className="px-5 py-4 text-right text-sm font-mono uppercase tracking-wider">Net</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-navy-100">
              {loading ? (
                <tr><td colSpan={6} className="px-5 py-12 text-center text-navy-400 text-base">Yüklənir...</td></tr>
              ) : data.map((r, i) => (
                <tr key={r.id} className={`hover:bg-cream-50 transition-colors ${i % 2 ? 'bg-cream-50/40' : ''}`}>
                  <td className="px-5 py-4 font-mono text-sm text-navy-700">{r.fin}</td>
                  <td className="px-5 py-4 text-base text-navy-900">{r.tam_adi}</td>
                  <td className="px-5 py-4 text-sm text-navy-600">{r.vezife_adi || '—'}</td>
                  <td className="px-5 py-4 text-right font-mono tabular text-navy-700">{formatAZN(r.brut_eh)}</td>
                  <td className="px-5 py-4 text-right font-mono tabular text-red-700">{formatAZN(r.cemi_tutulmalar)}</td>
                  <td className="px-5 py-4 text-right font-mono tabular font-semibold text-gold-700 text-base">
                    {formatAZN(r.net_eh)}
                  </td>
                </tr>
              ))}
              {!loading && data.length === 0 && (
                <tr><td colSpan={6} className="px-5 py-12 text-center text-navy-400 text-base">
                  Bu dövrdə məlumat tapılmadı
                </td></tr>
              )}
            </tbody>
          </table>
        </div>
      </div>
    </Layout>
  );
}
