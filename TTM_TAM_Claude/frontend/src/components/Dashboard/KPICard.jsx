import { TrendingUp, TrendingDown } from 'lucide-react';

/**
 * Editorial KPI card
 * @param {string}   eyebrow      - "ÜMUMI İŞÇİ" kimi başlıq
 * @param {string}   value        - "1,270" kimi əsas göstərici
 * @param {string}   suffix       - "ədəd" kimi əlavə
 * @param {number}   change       - +5.2 kimi faiz dəyişiklik
 * @param {string}   compareLabel - "əvvəlki ay" kimi əlavə mətn
 * @param {Component} icon        - lucide ikonu
 * @param {string}   accent       - 'gold' | 'navy' | 'forest'
 */
export default function KPICard({
  eyebrow, value, suffix, change, compareLabel = 'əvvəlki dövr',
  icon: Icon, accent = 'navy'
}) {
  const accentClasses = {
    gold:   'text-gold-600 bg-gold-50',
    navy:   'text-navy-700 bg-navy-50',
    forest: 'text-forest-600 bg-forest-500/10',
  };

  return (
    <div className="ed-card p-7 group relative overflow-hidden animate-slide-up">
      {/* Subtle decorative corner */}
      <div className="absolute -top-12 -right-12 w-32 h-32 rounded-full bg-gold-500/[0.03]
                      group-hover:bg-gold-500/[0.06] transition-colors duration-500" />

      <div className="flex items-start justify-between mb-5">
        <div className="ed-eyebrow">{eyebrow}</div>
        {Icon && (
          <div className={`w-11 h-11 rounded-soft flex items-center justify-center ${accentClasses[accent]}`}>
            <Icon size={20} strokeWidth={1.75} />
          </div>
        )}
      </div>

      <div className="flex items-baseline gap-2 mb-3">
        <div className="ed-number text-4xl">{value}</div>
        {suffix && <div className="text-base text-navy-400 font-mono">{suffix}</div>}
      </div>

      {change !== undefined && change !== null && (
        <div className="flex items-center gap-2 text-sm">
          <span className={`inline-flex items-center gap-1 font-medium tabular ${
            change >= 0 ? 'text-forest-600' : 'text-red-600'
          }`}>
            {change >= 0 ? <TrendingUp size={14} /> : <TrendingDown size={14} />}
            {change >= 0 ? '+' : ''}{Number(change).toFixed(1)}%
          </span>
          <span className="text-navy-400">{compareLabel}</span>
        </div>
      )}
    </div>
  );
}
