import { Routes, Route, Navigate } from 'react-router-dom';

import Home              from './pages/Home';
import DataUpload        from './pages/DataUpload';
import Employees         from './pages/Employees';
import Payroll           from './pages/Payroll';
import QuarterlyReports  from './pages/QuarterlyReports';
import Analytics         from './pages/Analytics';
import Periods           from './pages/Periods';

export default function App() {
  return (
    <Routes>
      <Route path="/"          element={<Home />} />
      <Route path="/upload"    element={<DataUpload />} />
      <Route path="/employees" element={<Employees />} />
      <Route path="/payroll"   element={<Payroll />} />
      <Route path="/quarterly" element={<QuarterlyReports />} />
      <Route path="/analytics" element={<Analytics />} />
      <Route path="/periods"   element={<Periods />} />
      <Route path="*"          element={<Navigate to="/" replace />} />
    </Routes>
  );
}
