import { useEffect, useState } from 'react';
import { Bell, Search, Server } from 'lucide-react';
import { api } from '../../services/api';

export default function Topbar({ title, subtitle, actions }) {
  const [health, setHealth] = useState(null);

  useEffect(() => {
    api.get('/health')
      .then(r => setHealth(r.data))
      .catch(() => setHealth({ status: 'error' }));
    const interval = setInterval(() => {
      api.get('/health').then(r => setHealth(r.data)).catch(() => setHealth({ status: 'error' }));
    }, 30000);
    return () => clearInterval(interval);
  }, []);

  return (
    <header className="bg-cream-50/80 backdrop-blur-sm border-b border-navy-100/50 sticky top-0 z-10">
      <div className="px-10 py-6 flex items-center justify-between gap-6">
        <div className="flex-1 min-w-0">
          {subtitle && (
            <div className="ed-eyebrow mb-1">{subtitle}</div>
          )}
          <h1 className="font-display text-3xl font-semibold text-navy-900 leading-tight truncate">
            {title}
          </h1>
        </div>

        <div className="flex items-center gap-3">
          {actions}

          {/* Server status */}
          <div className={`flex items-center gap-2 px-4 py-2 rounded-soft text-sm
                           ${health?.status === 'ok'
                              ? 'bg-forest-500/10 text-forest-600'
                              : 'bg-red-100 text-red-600'}`}>
            <Server size={16} />
            <span className="font-mono">
              {health?.status === 'ok' ? 'Bağlıdır' : 'Bağlantı yoxdur'}
            </span>
          </div>
        </div>
      </div>
    </header>
  );
}
