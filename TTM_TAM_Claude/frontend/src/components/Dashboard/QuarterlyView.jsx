import { Sparkles, Calendar } from 'lucide-react';

const formatAZN = (v) => v ? new Intl.NumberFormat('az-AZ', { maximumFractionDigits: 0 }).format(v) : '—';

export default function QuarterlyView({ data }) {
  if (!data) return null;

  const items = [
    { label: 'Brüt əmək haqqı', value: data.kvartal_brut,  accent: 'navy' },
    { label: 'Net əmək haqqı',  value: data.kvartal_net,   accent: 'gold' },
    { label: 'Cəmi tutulma',    value: data.kvartal_tutulmalar },
    { label: 'Vergi',           value: data.kvartal_vergi },
    { label: 'Sosial sığorta',  value: data.kvartal_sosial },
    { label: 'Tibbi sığorta',   value: data.kvartal_tibbi },
  ];

  return (
    <div className="ed-card p-8 relative overflow-hidden">
      {/* Decorative element */}
      <div className="absolute top-0 right-0 w-64 h-64 -translate-y-1/3 translate-x-1/3
                      rounded-full bg-gradient-to-br from-gold-200/30 to-transparent" />

      <div className="relative">
        <div className="flex items-center justify-between mb-6">
          <div>
            <div className="flex items-center gap-2 ed-eyebrow mb-2">
              <Sparkles size={12} />
              <span>CARİ KVARTAL</span>
            </div>
            <h3 className="font-display text-3xl font-semibold text-navy-900 leading-tight">
              {data.kvartal_kod}
            </h3>
            <div className="flex items-center gap-2 mt-2 text-sm text-navy-500">
              <Calendar size={14} />
              <span>{data.aylar?.join(', ')} • {data.unik_iscci_sayi} işçi</span>
            </div>
          </div>
        </div>

        <div className="grid grid-cols-2 md:grid-cols-3 gap-x-8 gap-y-6 mt-8">
          {items.map((item, i) => (
            <div key={i} className={`pb-4 border-b ${
              item.accent === 'gold' ? 'border-gold-300' :
              item.accent === 'navy' ? 'border-navy-300' :
              'border-navy-100'
            }`}>
              <div className="text-sm text-navy-500 mb-2">{item.label}</div>
              <div className={`font-display tabular text-2xl font-medium ${
                item.accent === 'gold' ? 'text-gold-700' :
                item.accent === 'navy' ? 'text-navy-900' :
                'text-navy-700'
              }`}>
                {formatAZN(item.value)}
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
