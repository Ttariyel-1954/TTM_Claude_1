import {
  ResponsiveContainer, AreaChart, Area, XAxis, YAxis, Tooltip,
  CartesianGrid, Legend, BarChart, Bar
} from 'recharts';

const formatAZN = (v) => v ? new Intl.NumberFormat('az-AZ').format(v) : '0';

const TooltipContent = ({ active, payload, label }) => {
  if (!active || !payload?.length) return null;
  return (
    <div className="bg-white shadow-hover rounded-soft border border-navy-100 p-4">
      <div className="font-display font-semibold text-navy-900 mb-2 text-base">{label}</div>
      {payload.map((p, i) => (
        <div key={i} className="flex items-center gap-3 text-sm py-1">
          <div className="w-3 h-3 rounded-sm" style={{ background: p.color }} />
          <span className="text-navy-600">{p.name}:</span>
          <span className="font-mono tabular font-medium text-navy-900">
            {formatAZN(p.value)}
          </span>
        </div>
      ))}
    </div>
  );
};

export default function MonthlyChart({ data = [] }) {
  const chartData = data.map(d => ({
    name:   d.ay_adi,
    Brüt:   Number(d.umumi_brut)      || 0,
    Net:    Number(d.umumi_net)       || 0,
    Vergi:  Number(d.umumi_vergi)     || 0,
  }));

  return (
    <div className="ed-card p-7">
      <div className="mb-6">
        <div className="ed-eyebrow mb-1">SON 6 AY</div>
        <h3 className="font-display text-2xl font-semibold text-navy-900">
          Aylıq Əmək Haqqı Dinamikası
        </h3>
      </div>

      <ResponsiveContainer width="100%" height={340}>
        <AreaChart data={chartData} margin={{ top: 10, right: 20, left: 10, bottom: 5 }}>
          <defs>
            <linearGradient id="colorBrut" x1="0" y1="0" x2="0" y2="1">
              <stop offset="5%"  stopColor="#0A2540" stopOpacity={0.25}/>
              <stop offset="95%" stopColor="#0A2540" stopOpacity={0.02}/>
            </linearGradient>
            <linearGradient id="colorNet" x1="0" y1="0" x2="0" y2="1">
              <stop offset="5%"  stopColor="#B45309" stopOpacity={0.3}/>
              <stop offset="95%" stopColor="#B45309" stopOpacity={0.02}/>
            </linearGradient>
          </defs>
          <CartesianGrid strokeDasharray="2 4" stroke="#E5D9BF" vertical={false} />
          <XAxis dataKey="name" stroke="#486581" style={{ fontSize: 14, fontFamily: 'DM Sans' }} />
          <YAxis stroke="#486581" style={{ fontSize: 13, fontFamily: 'JetBrains Mono' }}
                 tickFormatter={(v) => `${(v/1000).toFixed(0)}k`} />
          <Tooltip content={<TooltipContent />} />
          <Legend wrapperStyle={{ fontSize: 14, fontFamily: 'DM Sans', paddingTop: 12 }} />
          <Area type="monotone" dataKey="Brüt" stroke="#0A2540" strokeWidth={2.5}
                fillOpacity={1} fill="url(#colorBrut)" />
          <Area type="monotone" dataKey="Net" stroke="#B45309" strokeWidth={2.5}
                fillOpacity={1} fill="url(#colorNet)" />
        </AreaChart>
      </ResponsiveContainer>
    </div>
  );
}

export function VezifeBarChart({ data = [] }) {
  const chartData = data.slice(0, 8).map(d => ({
    name: d.vezife,
    Net:  Number(d.net_total) || 0,
  }));

  return (
    <div className="ed-card p-7">
      <div className="mb-6">
        <div className="ed-eyebrow mb-1">VƏZİFƏLƏR</div>
        <h3 className="font-display text-2xl font-semibold text-navy-900">
          Top 8 Vəzifə üzrə Net Əmək Haqqı
        </h3>
      </div>

      <ResponsiveContainer width="100%" height={340}>
        <BarChart data={chartData} layout="vertical" margin={{ top: 10, right: 30, left: 100, bottom: 5 }}>
          <CartesianGrid strokeDasharray="2 4" stroke="#E5D9BF" horizontal={false} />
          <XAxis type="number" stroke="#486581"
                 style={{ fontSize: 13, fontFamily: 'JetBrains Mono' }}
                 tickFormatter={(v) => `${(v/1000).toFixed(0)}k`} />
          <YAxis type="category" dataKey="name" stroke="#486581" width={100}
                 style={{ fontSize: 13, fontFamily: 'DM Sans' }} />
          <Tooltip content={<TooltipContent />} />
          <Bar dataKey="Net" fill="#B45309" radius={[0, 6, 6, 0]} />
        </BarChart>
      </ResponsiveContainer>
    </div>
  );
}
