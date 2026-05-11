# TTM_TAM — Universal AI Analytical Agent

> Azərbaycan Respublikası Təhsil İnstitutu (ARTI) üçün hazırlanmış əmək haqqı və personal idarəetmə analitika platforması.
> **Stack:** R Shiny + PostgreSQL + Node.js + Claude API

---

## 📋 Layihə haqqında

TTM_TAM (Təmir-Tikinti Müəssisəsi — Tam Analitik Modul) — Təmir-Tikinti İdarəsinin əmək haqqı, personal və müqavilə məlumatlarını analiz edən universal AI agent sistemidir.

### Əsas komponentlər

| Komponent | Port | Texnologiya | Təyinat |
|---|---|---|---|
| **Offline_Agent** | 4570 | R Shiny | 58 hazır sorğu (5 kateqoriya), Excel/CSV/TSV ixrac |
| **Online_Agent** | 4571 | R Shiny + Claude API | Təbii dildə soruşma, AI-driven SQL yaradılması |
| **Launcher** | 3838 | R Shiny | Mərkəzi idarəetmə paneli |
| **TTM_TAM_Claude Backend** | 3001 | Node.js + Express | REST API |
| **TTM_TAM_Claude Frontend** | 5173 | React + Vite + Tailwind | Modern web UI |

### Əsas funksiyalar

**Offline_Agent (58 sorğu):**
- 💰 Maliyyə (20 sorğu): əmək haqqı statistikası, vergi hesabı, ödəmələr
- 👥 HR (10 sorğu): işçi profili, müqavilə tarixi, kateqoriya analizi
- 🕐 Tabel (10 sorğu): iş günləri, qaim/qiyabi, məzuniyyət
- ⚖️ Az qanunvericilik (8 sorğu): DSMF, vergi forma 102, dövlət hesabatları
- 👨‍💼 Klient sualları (10 sorğu): bank hesabları, qadın işçilər, kart paylanması

**Online_Agent:**
- Azərbaycan dilində sual qoyma
- Claude Sonnet 4.5 ilə SQL yaradılması
- 8 təhlükəsizlik filterı (yalnız oxuma sorğusu)
- Cost (xərc) hesablanması

---

## 🚀 Quraşdırma

Sənin əməliyyat sistemin üçün təlimat:

- 🖥️ **macOS:** [INSTALL_MAC.md](docs/INSTALL_MAC.md)
- 🪟 **Windows:** [INSTALL_WINDOWS.md](docs/INSTALL_WINDOWS.md)

Hər iki sənəd **çox detallı**, A-dan Z-ə addım-addım hazırlanıb. Heç bir proqramlaşdırma təcrübəsi tələb olunmur.

---

## ⚡ Tez başlatma (artıq quraşdırılmış sistem üçün)

### macOS:

```bash
# Offline_Agent
cd ~/Desktop/TTM_Claude_1/Offline_Agent
Rscript -e "shiny::runApp(port = 4570, launch.browser = TRUE)"

# Online_Agent (yeni Terminal pəncərəsi)
cd ~/Desktop/TTM_Claude_1/Online_Agent
Rscript -e "shiny::runApp(port = 4571, launch.browser = TRUE)"
```

### Windows (PowerShell):

```powershell
# Offline_Agent
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1\Offline_Agent
Rscript -e "shiny::runApp(appDir = getwd(), port = 4570, host = '127.0.0.1', launch.browser = TRUE)"

# Online_Agent (yeni PowerShell pəncərəsi)
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1\Online_Agent
Rscript -e "shiny::runApp(appDir = getwd(), port = 4571, host = '127.0.0.1', launch.browser = TRUE)"
```

Brauzerdə açıq saxla:
- 📊 http://127.0.0.1:4570 (Offline)
- 🤖 http://127.0.0.1:4571 (Online)

---

## 🗃️ Baza strukturu

PostgreSQL 17 baza adı: `TTM_TAM_Claude`

**Sxemalar:**
- `period` — Aylıq dövrlər
- `ref` — Referans cədvəlləri (vəzifə, iş məkanı, müqavilə tipi)
- `hr` — Personal məlumatları (işçi, müqavilə reyestri, tabel)
- `payroll` — Əmək haqqı və hesablanmalar
- `audit` — Audit jurnalı
- `api` — API qeydləri

**Əsas cədvəllər (təxmini həcm):**
- `hr.iscci` — 3,392 işçi
- `hr.reyestr` — 14,605 müqavilə
- `payroll.emek_haqqi` — 13,219 əmək haqqı qeydi
- `hr.tabel_aylik` — 13,264 tabel qeydi
- `period.donem` — 5 dövr (Yanvar — May 2026)

---

## 🔐 Mühit dəyişənləri (.env)

⚠️ **Vacib:** `.env` faylları GitHub-a YÜKLƏNMIR (təhlükəsizlik üçün). Hər kompüterdə əl ilə yaradılmalıdır.

Hər tətbiq üçün ayrı `.env`:

```
Offline_Agent/.env          — DB parametrləri
Online_Agent/.env            — DB + ANTHROPIC_API_KEY
TTM_TAM_Claude/backend/.env  — DB parametrləri
```

Şablonlar: `*.env.example` faylları layihədə var.

**Mac və Windows arasında əsas fərq:**

| Parametr | macOS | Windows |
|---|---|---|
| `DB_USER` | `whoami` çıxışı (məs: `royatalibova`) | `postgres` |
| `DB_PASSWORD` | (boş — trust auth) | `TTM2026` (PostgreSQL quraşdırarkən təyin etdiyin parol) |

---

## 🛠️ Texniki tələblər

| Komponent | Minimum | Tövsiyə |
|---|---|---|
| OS | macOS 12+ / Windows 10+ | macOS 14+ / Windows 11 |
| RAM | 4 GB | 8 GB |
| Disk | 2 GB boş yer | 5 GB |
| Git | 2.40+ | 2.50+ |
| R | 4.3+ | 4.4.3 |
| Node.js | 18+ | 20 LTS |
| PostgreSQL | 16+ | 17 |
| İnternet | Online_Agent üçün lazımdır | — |

---

## 📁 Layihə strukturu

```
TTM_Claude_1/
├── Offline_Agent/          # R Shiny offline analitika (58 sorğu)
│   ├── app.R
│   ├── R/                  # Modullar (db, charts, queries, theme...)
│   ├── www/                # CSS, JS
│   └── .env                # ⚠ GitHub-da yox
├── Online_Agent/           # R Shiny + Claude API
│   ├── app.R
│   ├── R/                  # SQL safety, NL2SQL, pricing...
│   └── .env                # ⚠ GitHub-da yox
├── Launcher/               # Mərkəzi idarəetmə paneli
│   └── app.R
├── TTM_TAM_Claude/         # Modern web tətbiq (React + Node.js)
│   ├── backend/            # Express API
│   ├── frontend/           # React + Vite
│   ├── pipeline/           # ETL pipeline (Python + R)
│   └── sql/                # Sxema və başlanğıc məlumatlar
├── Hesabatlar/             # PDF hesabat yaradıcısı (DSMF, Forma 102...)
├── Excel_Fayllar/          # Nümunə fayllar
├── docs/                   # Sənədlər
│   ├── INSTALL_MAC.md
│   ├── INSTALL_WINDOWS.md
│   └── archive/            # Köhnə tapşırıq sənədləri
├── scripts/                # Köməkçi skriptlər
├── start/                  # Windows .bat başladıcılar
├── templates/              # Şablonlar (.env.example, və s.)
├── web/                    # Statik HTML demolar
├── README.md               # Bu fayl
├── CLAUDE.md               # AI üçün təlimatlar
├── .gitignore
├── .gitattributes
├── bootstrap.sh            # macOS/Linux quraşdırma
└── bootstrap.ps1           # Windows quraşdırma
```

---

## 🔄 Mac və Windows arasında köçürmə

Layihə **cross-platform**-dur. Bir kompüterdə dəyişiklik etdikdən sonra başqasına köçürmək:

```bash
# Mac və ya Windows-da
git add .
git commit -m "Açıqlayıcı mesaj"
git push origin main

# Digər kompüterdə
cd ~/Desktop/TTM_Claude_1  # və ya Windows-da uyğun yol
git pull origin main
```

⚠️ **`.env` faylları köçürülmür** — hər kompüterdə əl ilə yaradılır (təhlükəsizlik üçün).

---

## 🆘 Problem həlli

- macOS problemləri: [INSTALL_MAC.md → Hissə 6](docs/INSTALL_MAC.md#hissə-6--problem-həlli-faq)
- Windows problemləri: [INSTALL_WINDOWS.md → Hissə 6](docs/INSTALL_WINDOWS.md#hissə-6--problem-həlli-faq)

---

## 📞 Əlaqə

**Müəllif:** Tariyel Talibov (Talıbov Tariyel İsmayıl oğlu)
**Vəzifə:** Departament Direktor Müavini — Qiymətləndirmə, Təhlil və Monitorinq Departamenti
**Müəssisə:** Azərbaycan Respublikası Təhsil İnstitutu (ARTI)
**GitHub:** [@Ttariyel-1954](https://github.com/Ttariyel-1954)
**Şəxsi sayt:** [ttariyel.tech](https://ttariyel.tech)

---

## 📜 Lisenziya

Bu layihə şəxsi və klientə təhvil üçündür. Bütün hüquqlar saxlanılır.

© 2026 Tariyel Talibov, ARTI

---

**Versiya:** 1.0
**Son yenilənmə:** 11 May 2026
**Stack:** R 4.4.3 + Node.js 20 + PostgreSQL 17 + Claude Sonnet 4.5
