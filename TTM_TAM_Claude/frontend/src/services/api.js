import axios from 'axios';

const API_BASE = import.meta.env.VITE_API_URL || '';

export const api = axios.create({
  baseURL: API_BASE,
  timeout: 60000,
  headers: { 'Content-Type': 'application/json' },
});

// ─── Periods ───
export const periodsApi = {
  list:        ()           => api.get('/api/periods').then(r => r.data),
  get:         (id)         => api.get(`/api/periods/${id}`).then(r => r.data),
  create:      (il, ay)     => api.post('/api/periods', { il, ay }).then(r => r.data),
  toggleLock:  (id, bagli)  => api.patch(`/api/periods/${id}/lock`, { bagli }).then(r => r.data),
  quarters:    ()           => api.get('/api/periods/list/quarters').then(r => r.data),
};

// ─── Upload ───
export const uploadApi = {
  upload: (il, ay, files) => {
    const fd = new FormData();
    fd.append('il', il);
    fd.append('ay', ay);
    files.forEach(f => fd.append('files', f));
    return api.post('/api/upload', fd, {
      headers: { 'Content-Type': 'multipart/form-data' },
    }).then(r => r.data);
  },
  log: (donem_id) => api.get('/api/upload/log', { params: { donem_id } }).then(r => r.data),
};

// ─── Pipeline ───
export const pipelineApi = {
  run:      (il, ay, reset_db = false) =>
              api.post('/api/pipeline/run', { il, ay, reset_db }).then(r => r.data),
  status:   (run_uuid) => api.get(`/api/pipeline/status/${run_uuid}`).then(r => r.data),
  history:  (donem_id) => api.get('/api/pipeline/history', { params: { donem_id } }).then(r => r.data),
};

// ─── Employees ───
export const employeesApi = {
  list: (params) => api.get('/api/employees', { params }).then(r => r.data),
  get:  (fin)    => api.get(`/api/employees/${fin}`).then(r => r.data),
};

// ─── Payroll ───
export const payrollApi = {
  list:     (params)    => api.get('/api/payroll', { params }).then(r => r.data),
  byPeriod: (donem_id)  => api.get(`/api/payroll/by-period/${donem_id}`).then(r => r.data),
};

// ─── Reports ───
export const reportsApi = {
  quarterly:        (params)  => api.get('/api/reports/quarterly', { params }).then(r => r.data),
  monthlyComparison:(params)  => api.get('/api/reports/monthly-comparison', { params }).then(r => r.data),
  annual:           (il)      => api.get(`/api/reports/annual/${il}`).then(r => r.data),
};

// ─── Stats ───
export const statsApi = {
  dashboard: ()           => api.get('/api/stats/dashboard').then(r => r.data),
  byVezife:  (donem_id)   => api.get('/api/stats/by-vezife', { params: { donem_id } }).then(r => r.data),
  pipeline:  ()           => api.get('/api/stats/pipeline').then(r => r.data),
};

// ─── Export ───
export const exportApi = {
  payrollUrl:     (donem_id)        => `/api/export/payroll/${donem_id}`,
  quarterlyUrl:   (il, kvartal)     => `/api/export/quarterly/${il}/${kvartal}`,
  employeesUrl:   ()                => `/api/export/employees`,
};

export default api;
