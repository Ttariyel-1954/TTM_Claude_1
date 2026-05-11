# TTM_Claude — Offline Analitik Agent

Tam offline işləyən, **R Shiny** əsaslı analitik dashboard.
ARTI-nin Təhsil Texnologiyaları Mərkəzinin (TTM) HR / əmək haqqı bazası
üçün **40 hazır sorğu** (20 maliyyə + 20 HR/analitika), interaktiv cədvəl,
qrafik və SQL kodu nümayişi.

---

## Tələblər

| Komponent | Versiya |
|---|---|
| macOS / Linux | hər hansı |
| PostgreSQL    | 16+ (lokal `TTM_Claude` bazası) |
| R             | 4.4+ |
| R paketləri   | shiny, bslib, DT, plotly, DBI, RPostgres, htmltools |

R paketləri yüklənməyibsə:

```r
install.packages(c("shiny","bslib","DT","plotly","DBI","RPostgres","htmltools"))
```

---

## İşə salmaq

```bash
cd ~/Desktop/TTM_claude/agents/offline
./start.sh
```

Brauzerdə avtomatik açılacaq: <http://localhost:4567>

Fərqli port istəyirsiniz? `TTM_PORT=8080 ./start.sh`

Manual işə salma:

```bash
Rscript -e "shiny::runApp('app.R', port=4567, launch.browser=TRUE)"
```

---

## Qoşulma parametrləri

`R/db.R` faylındakı `DB_CONFIG` siyahısı:

```r
dbname = "TTM_Claude"
host   = "localhost"
port   = 5432
user   = "royatalibova"
```

Lokal `psql` qoşulması parolsuz işləyir (`pg_hba.conf` → `trust`/`peer`).

---

## Fayl strukturu

```
agents/offline/
├── app.R                  # Əsas Shiny tətbiqi (UI + server)
├── R/
│   ├── db.R               # DB qoşulma + db_summary
│   ├── queries.R          # 40 sorğu metadatası
│   ├── charts.R           # Plotly chart factory
│   ├── theme.R            # bslib editorial tema
│   ├── ui_helpers.R       # Header, sidebar, query header
│   └── server_helpers.R   # DT builder, KPI kartları, format
├── www/
│   ├── styles.css         # Editorial CSS (krem fon, mis vurğu)
│   └── logo.svg
├── start.sh               # Launcher
└── README.md
```

---

## Sorğu kateqoriyaları

### 💰 Maliyyə (Q01-Q20)
Ümumi statistika, vəzifə üzrə əmək haqqı, cinsiyyət paylanması, bank
ödənişləri, top 20 maaşlı, vergi yükü, borclar, məhkəmə tutulmaları,
mükafatlar, xəstəlik müavinətləri, və s.

### 👥 HR / Analitika (Q21-Q40)
Yaş paylanması, vəzifə paylanması, top məktəblər, müqavilə statusu,
işə qəbul trendi, işdən çıxma, müqavilə bitmələri, tabel saatları,
status kodları, **işçi profili (drill-down)**.

`Q40 — İşçinin tam profili` — sidebardan FİN seçərək həmin işçinin
HR + maaş + tabel mənzərəsini görə bilərsiniz.

---

## URL bookmarking

Hər sorğunun unikal URL-i var:

```
http://localhost:4567/?q=q01_umumi_eh_stat
http://localhost:4567/?q=q40_iscci_profil
```

---

## Texniki qeydlər

- **Dil və lokallaşdırma:** UTF-8, Asia/Baku, azərbaycan formatlaşdırması
  (1 234,56  ·  03.05.2026)
- **Dizayn:** krem fon + lacivərd sidebar + mis vurğu, Fraunces / Newsreader
  / JetBrains Mono qoşqu Google Fonts CDN-dən
- **Performance:** sorğular 0.1-2 saniyə (indeksli)
- **Bağlantı:** istifadəçi sessiyası bağlandıqda DB connection avtomatik
  bağlanır (`onStop`)

---

## Xətaları araşdırmaq

```bash
# DB qoşulma testi
psql -d TTM_Claude -c "SELECT COUNT(*) FROM hr.iscci;"

# R paketlərinin yoxlanması
Rscript -e 'for (p in c("shiny","bslib","DT","plotly","DBI","RPostgres"))
  cat(sprintf("%-12s %s\n", p, requireNamespace(p, quietly=TRUE)))'

# Tək sorğunun sınanması
psql -d TTM_Claude -f - <<'EOF'
SELECT COUNT(*) AS isci_sayi FROM payroll.emek_haqqi;
EOF
```
