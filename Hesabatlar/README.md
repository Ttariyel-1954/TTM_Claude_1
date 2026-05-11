# TTM Hesabatları

Təlim Texnologiyaları Mərkəzi (TTM) üçün Azərbaycan qanunvericiliyinə uyğun rəsmi hesabat sistemi.

## 📋 Hesabatlar

1. **DSMF Forma 1** — aylıq sosial sığorta
2. **Vergi Forma № 102** — gəlir vergisi
3. **ƏM 70** — 30 günlük xəbərdarlıq
4. **DSK Forma 1-Ə** — statistika
5. **Kvartal hesabatı** — Maliyyə Nazirliyi
6. **Yekun aylıq cəm** — direktor imzalı

## 🚀 İstifadə

### Bir kliklə (ən asan)
Finder-də `start_reports.command` faylına iki dəfə klik et.

### Komanda satırı
```bash
# Tək ay üçün hamısı
Rscript R/generate.R --ay 4 --il 2026 --hesabat hamisi

# Tək hesabat
Rscript R/generate.R --ay 4 --hesabat dsmf

# Kvartal
Rscript R/generate.R --kvartal 1 --il 2026

# Bütün dövrlər × bütün hesabatlar
Rscript R/generate.R --hamisi
```

## 📂 Çıxış

`output/2026_04_Aprel/Index.html` brauzerdə açın — bütün sənədlərə link.

Hər sənəd **HTML5** + **PDF** olaraq yaradılır.

## 🔧 Tələblər

- R 4.x
- PostgreSQL (TTM_TAM_Claude bazası)
- Chrome/Chromium (PDF üçün)

## 📐 Layihə

```
Hesabatlar/
├── R/
│   ├── generate.R       # Komanda satırı
│   ├── reports.R        # 6 hesabat funksiyası
│   ├── pdf_render.R     # HTML → PDF
│   └── helpers.R        # DB və format
├── templates/           # HTML5 şablonlar + CSS
├── output/              # Yaradılan sənədlər
└── start_reports.command
```
