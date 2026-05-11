import { useEffect, useState } from 'react';
import {
  ResponsiveContainer, PieChart, Pie, Cell, Tooltip, Legend,
  RadialBarChart, RadialBar, BarChart, Bar, XAxis, YAxis, CartesianGrid
} from 'recharts';
import { TrendingUp, Users, Briefcase } from 'lucide-react';

import Layout from '../components/Layout/Layout';
import { statsApi } from '../services/api';

const COLORS = ['#0A2540', '#B45309', '#15803D', '#486581', '#D97706', '#334E68', '#92400E'];

export default function Analytics() {
  const [data, setData] = useState(null);

  useEffect(() => {
    statsApi.dashboard().then(setData);
  }, []);

  if (!data) return <Layout title="Analitika"><div className="text-center py-16 text-navy-400">Yüklənir...</div></Layout>;

  const cinsiyyetData = (data.cinsiyyet || []).map(c => ({
    name: c.cinsi || 'Naməlum',
    value: parseInt(c.say) || 0,
  }));

  const vezifeData = (data.top_vezife || []).map((v, i) => ({
    name: v.vezife,
    value: Number(v.net_total) || 0,
    fill: COLORS[i % COLORS.length],
  }));

  return (
    <Layout title="Detallı analitika" subtitle="DƏRİN BAXIŞ">
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6 mb-6">
        {/* Cinsiyyət */}
        <div className="ed-card p-7">
          <div className="ed-eyebrow mb-1 flex items-center gap-2">
            <Users size={12} /> İŞÇİ TƏRKİBİ
          </div>
          <h3 className="font-display text-2xl font-semibold text-navy-900 mb-6">
            Cinsiyyət bölgüsü
          </h3>
          <ResponsiveContainer width="100%" height={300}>
            <PieChart>
              <Pie data={cinsiyyetData} cx="50%" cy="50%" innerRadius={70} outerRadius={110}
                   paddingAngle={3} dataKey="value">
                {cinsiyyetData.map((_, i) => (
                  <Cell key={i} fill={i === 0 ? '#0A2540' : '#B45309'} />
                ))}
              </Pie>
              <Tooltip contentStyle={{ borderRadius: 14, fontFamily: 'DM Sans', fontSize: 14 }} />
              <Legend wrapperStyle={{ fontSize: 15, fontFamily: 'DM Sans', paddingTop: 16 }} />
            </PieChart>
          </ResponsiveContainer>
        </div>

        {/* Top vəzifə */}
        <div className="ed-card p-7">
          <div className="ed-eyebrow mb-1 flex items-center gap-2">
            <Briefcase size={12} /> VƏZİFƏLƏR
          </div>
          <h3 className="font-display text-2xl font-semibold text-navy-900 mb-6">
            Top əmək haqqına görə
          </h3>
          <ResponsiveContainer width="100%" height={300}>
            <BarChart data={vezifeData} layout="vertical" margin={{ left: 100 }}>
              <CartesianGrid strokeDasharray="2 4" stroke="#E5D9BF" horizontal={false} />
              <XAxis type="number" stroke="#486581" style={{ fontSize: 12 }}
                     tickFormatter={(v) => `${(v/1000).toFixed(0)}k`} />
              <YAxis type="category" dataKey="name" width={100} stroke="#486581"
                     style={{ fontSize: 13 }} />
              <Tooltip contentStyle={{ borderRadius: 14, fontFamily: 'DM Sans', fontSize: 14 }} />
              <Bar dataKey="value" radius={[0, 6, 6, 0]}>
                {vezifeData.map((entry, i) => <Cell key={i} fill={entry.fill} />)}
              </Bar>
            </BarChart>
          </ResponsiveContainer>
        </div>
      </div>

      {/* Pipeline statistikası */}
      <div className="ed-card p-7">
        <div className="ed-eyebrow mb-1 flex items-center gap-2">
          <TrendingUp size={12} /> SİSTEM STATİSTİKASI
        </div>
        <h3 className="font-display text-2xl font-semibold text-navy-900 mb-6">
          ETL Pipeline tarixçəsi
        </h3>
        <p className="text-base text-navy-500">
          Bu səhifə daha sonra əlavə analitikalarla genişlənəcək.
        </p>
      </div>
    </Layout>
  );
}
