import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  Users, Wallet, Calendar, FileBarChart,
  ArrowRight, Upload as UploadIcon
} from 'lucide-react';

import Layout from '../components/Layout/Layout';
import KPICard from '../components/Dashboard/KPICard';
import MonthlyChart, { VezifeBarChart } from '../components/Dashboard/MonthlyChart';
import QuarterlyView from '../components/Dashboard/QuarterlyView';
import { statsApi } from '../services/api';

export default function Home() {
  const [stats, setStats] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    statsApi.dashboard()
      .then(setStats)
      .finally(() => setLoading(false));
  }, []);

  const formatNum = (v) => v ? new Intl.NumberFormat('az-AZ').format(v) : '—';

  // Faiz hesablanması (son 2 ay arasında)
  const change = (() => {
    if (!stats?.son_aylar?.length || stats.son_aylar.length < 2) return null;
    const arr = stats.son_aylar;
    const cari  = Number(arr[arr.length - 1]?.umumi_net) || 0;
    const evvel = Number(arr[arr.length - 2]?.umumi_net) || 0;
    if (!evvel) return null;
    return ((cari - evvel) / evvel) * 100;
  })();

  return (
    <Layout
      title="Buxalteriya idarəetmə paneli"
      subtitle="ÜMUMİ BAXIŞ"
      actions={
        <Link to="/upload" className="ed-btn-gold">
          <UploadIcon size={18} />
          Yeni ay yüklə
        </Link>
      }
    >
      {loading ? (
        <div className="text-center py-32">
          <div className="inline-block animate-pulse text-2xl text-navy-400">Yüklənir...</div>
        </div>
      ) : (
        <>
          {/* Header section */}
          <div className="mb-10">
            <div className="ed-divider mb-4">
              <span className="ed-eyebrow">2026 — MALİYYƏ İLİ</span>
            </div>
            <p className="text-lg text-navy-600 max-w-3xl leading-relaxed">
              Təlim Texnologiyaları Mərkəzinin buxalteriya əməliyyatlarının tam avtomatlaşdırılmış
              idarəetmə paneli. Hər ay üçün üç Excel faylı yükləyin —
              <span className="text-gold-700 font-medium"> sistem qalanını edir</span>.
            </p>
          </div>

          {/* KPI cards */}
          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6 mb-10">
            <KPICard
              eyebrow="ÜMUMI İŞÇİ"
              value={formatNum(stats?.kpi?.umumi_iscci)}
              icon={Users}
              accent="navy"
            />
            <KPICard
              eyebrow="DÖVR SAYI"
              value={formatNum(stats?.kpi?.dovr_sayi)}
              suffix="ay"
              icon={Calendar}
              accent="gold"
            />
            <KPICard
              eyebrow="MÜQAVİLƏ"
              value={formatNum(stats?.kpi?.muqavile_sayi)}
              icon={FileBarChart}
              accent="forest"
            />
            <KPICard
              eyebrow="ƏMƏK HAQQI YAZILAR"
              value={formatNum(stats?.kpi?.emek_haqqi_sayi)}
              change={change}
              compareLabel="əvvəlki aydan"
              icon={Wallet}
              accent="navy"
            />
          </div>

          {/* Quarterly */}
          {stats?.cari_kvartal && (
            <div className="mb-10">
              <QuarterlyView data={stats.cari_kvartal} />
            </div>
          )}

          {/* Charts */}
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-6 mb-10">
            <MonthlyChart data={stats?.son_aylar || []} />
            <VezifeBarChart data={stats?.top_vezife || []} />
          </div>

          {/* Quick actions */}
          <div className="ed-card p-8 mt-10">
            <div className="ed-eyebrow mb-2">SÜRƏTLİ ƏMƏLİYYATLAR</div>
            <h3 className="font-display text-2xl font-semibold text-navy-900 mb-6">
              Növbəti addım
            </h3>
            <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
              {[
                { to: '/upload',    label: 'Yeni ay yüklə',    desc: '3 Excel fayl ilə bazanı yenilə' },
                { to: '/quarterly', label: 'Kvartal hesabat',  desc: 'Q1, Q2, Q3, Q4 hesabatları' },
                { to: '/employees', label: 'İşçilər',          desc: 'Bütün işçilər və müqavilələr' },
              ].map(a => (
                <Link key={a.to} to={a.to}
                      className="group p-5 rounded-soft border border-navy-100
                                 hover:border-gold-300 hover:bg-cream-50 transition-all">
                  <div className="flex items-center justify-between mb-2">
                    <div className="font-medium text-base text-navy-900">{a.label}</div>
                    <ArrowRight size={18} className="text-navy-300 group-hover:text-gold-600
                                                     group-hover:translate-x-1 transition-all" />
                  </div>
                  <div className="text-sm text-navy-500">{a.desc}</div>
                </Link>
              ))}
            </div>
          </div>
        </>
      )}
    </Layout>
  );
}
