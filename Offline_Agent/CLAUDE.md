# TTM_TAM_Claude · Offline Agent

R Shiny analitik panel — ARTI buxalteriya bazası üçün çoxaylı dəstək, kvartal hesabatları və Az qanunvericilik formaları.

## Mühit

- **DB**: `TTM_TAM_Claude` (PostgreSQL 16, port 5432, user `royatalibova`)
- **Port**: `4570`
- **R**: 4.x (RPostgres, shiny, bslib, plotly, DT)
- **Köhnə agent**: `~/Desktop/TTM_claude/agents/offline/` — toxunmaq lazım deyil, port 4567

## Strukturlar

| Fayl | Təyinat |
|------|---------|
| `app.R` | Shiny UI/server (page_navbar, 3 tab) |
| `R/db.R` | DB qoşulma + `ttm_donemler()` + `ttm_kvartallar()` |
| `R/queries.R` | 48 sorğu (Q01-Q40 əsas + Q41-Q48 Az qanunvericilik), `{donem_id}/{il}/{kvartal}` placeholder-lər |
| `R/ui_helpers.R` | Sidebar (ay/kvartal seçici + 4 kateqoriya radio) |
| `R/server_helpers.R` | `run_query()` — placeholder substitusiyası, KPI kartları, DT |
| `R/charts.R` | Plotly grafiklər |
| `R/theme.R` | bslib custom tema |
| `start.sh` | başladıcı (port 4570) |

## Sorğu kateqoriyaları

| Kateqoriya | Sayı | ID-lər |
|------------|------|--------|
| Maliyyə | 20 | Q01–Q20 |
| HR | ~7 | Q21-Q29, Q38, Q40 |
| Tabel | ~10 | Q30-Q37, Q39 |
| Az qanunvericilik | 8 | Q41–Q48 (DSMF Forma 1, Vergi Forma 102, ƏM 70, DSK 1-Ə, kvartal hesabat, yekun cəm) |

## Sorğuda placeholder-lər

- `{donem_id}` — Aylıq rejimdə cari dövr ID
- `{il}` və `{kvartal}` — Kvartal rejimində (yalnız Q47 üçün)

`R/queries.R` → `substitute_sql()` icradan əvvəl bunları əvəz edir.

## Əsas xüsusiyyətlər

1. **Çoxaylı dəstək** — 4 ay (Yan-Apr 2026) arasında keçid, sidebar-da ay seçicisi
2. **Kvartal rejimi** — Q1 2026 üçün 3 ay birlikdə xülasə
3. **Kateqoriya filteri** — sidebar-da 4 ayrı sorğu radio qrupu
4. **Az qanunvericilik bölməsi** — DSMF/Vergi formaları, kvartal hesabat
5. **Q40 profil drill-down** — bir işçinin tam HR + maaş + tabel mənzərəsi
6. **Excel ixrac** — DT-nin daxili Buttons extension (CSV/Excel)

## İşə salmaq

```bash
cd ~/Desktop/TTM_Claude_1/Offline_Agent
./start.sh
# → http://localhost:4570
```

## Problem həlli

| Problem | Həll |
|---------|------|
| `column eh.cemi_hesablanib does not exist` | `psql -d TTM_TAM_Claude -f ~/Desktop/TTM_Claude_1/TTM_TAM_Claude/sql/11_schema_genislendirilmesi.sql` |
| Yeni sütunlar boşdur | 01_excel_to_csv.py-də COLUMN_MAP-də başlığı yoxla, əlavə et |
| `port 4570 already in use` | `lsof -ti:4570 \| xargs kill -9` |
| Aylıq dropdown boşdur | DB qoşulmayıb, `pg_isready` yoxla |
| Q47 nəticəsi boşdur | "Kvartal" rejimini seç, sonra Q47-yə keç |

## Dövr ID-ləri (cari)

```
SELECT id, ay_adi, il, kvartal FROM period.donem ORDER BY il, ay;
```

11 = Yanvar 2026 (Q1), 12 = Fevral (Q1), 13 = Mart (Q1), 14 = Aprel (Q2)
