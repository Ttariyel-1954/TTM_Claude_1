import { NavLink } from 'react-router-dom';
import {
  LayoutDashboard, Upload, Users, Wallet,
  FileBarChart, TrendingUp, Calendar, Settings
} from 'lucide-react';

const NAV = [
  { to: '/',                icon: LayoutDashboard, label: 'Ümumi baxış',     section: 'main' },
  { to: '/upload',          icon: Upload,          label: 'Məlumat yüklə',   section: 'main' },
  { to: '/employees',       icon: Users,           label: 'İşçilər',         section: 'data' },
  { to: '/payroll',         icon: Wallet,          label: 'Əmək haqqı',      section: 'data' },
  { to: '/quarterly',       icon: FileBarChart,    label: 'Kvartal hesabat', section: 'reports' },
  { to: '/analytics',       icon: TrendingUp,      label: 'Analitika',       section: 'reports' },
  { to: '/periods',         icon: Calendar,        label: 'Dövrlər',         section: 'admin' },
];

export default function Sidebar() {
  return (
    <aside className="w-72 bg-navy-900 text-cream-50 flex flex-col h-screen sticky top-0 paper-texture">
      {/* Logo / Brand */}
      <div className="px-7 py-8 border-b border-navy-800/60">
        <div className="flex items-center gap-3">
          <div className="w-12 h-12 rounded-soft bg-gold-600 flex items-center justify-center
                          font-display text-2xl font-bold text-white shadow-editorial">
            T
          </div>
          <div>
            <div className="font-display text-xl font-semibold text-cream-50 leading-tight">
              TTM <span className="text-gold-400">TAM</span>
            </div>
            <div className="text-xs font-mono tracking-widest text-navy-300 uppercase">
              Buxalteriya
            </div>
          </div>
        </div>
      </div>

      {/* Navigation */}
      <nav className="flex-1 px-4 py-6 overflow-y-auto">
        {['main', 'data', 'reports', 'admin'].map(section => {
          const items = NAV.filter(n => n.section === section);
          if (!items.length) return null;
          const sectionNames = {
            main:    'Əsas',
            data:    'Məlumat',
            reports: 'Hesabatlar',
            admin:   'İdarəetmə',
          };
          return (
            <div key={section} className="mb-7">
              <div className="px-3 mb-2 text-xs font-mono tracking-widest text-navy-400 uppercase">
                — {sectionNames[section]}
              </div>
              {items.map(item => (
                <NavLink
                  key={item.to}
                  to={item.to}
                  end={item.to === '/'}
                  className={({ isActive }) =>
                    `flex items-center gap-3 px-3 py-3 my-0.5 rounded-soft text-base
                     transition-all duration-200 ${
                      isActive
                        ? 'bg-gold-600/20 text-gold-300 font-medium border-l-2 border-gold-500'
                        : 'text-navy-200 hover:bg-navy-800 hover:text-cream-50'
                     }`
                  }
                >
                  <item.icon size={20} strokeWidth={1.75} />
                  <span>{item.label}</span>
                </NavLink>
              ))}
            </div>
          );
        })}
      </nav>

      {/* Footer */}
      <div className="px-6 py-5 border-t border-navy-800/60 text-xs text-navy-400">
        <div className="font-mono tracking-wider mb-1">VERSION 2.0</div>
        <div>ARTI · TTM · 2026</div>
      </div>
    </aside>
  );
}
