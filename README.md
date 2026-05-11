# TTM_TAM_Claude

> **Təlim Texnologiyaları Mərkəzi (ARTI)** — Buxalteriya analitik sistemi
> 
> **Versiya:** v1.0 (Stable, Production)
> **Dövrlər:** Yanvar–Aprel 2026 (4 ay, donem_id 15–18)
> **Platforma:** macOS + Windows

---

## 📦 Sistem komponentləri

| Komponent | Texnologiya | Port | Təyinatı |
|---|---|---|---|
| **🚀 Launcher** | R Shiny | 3138 | Mərkəzi idarəetmə paneli |
| **📊 TTM_TAM Dashboard** | React + Node.js + PostgreSQL | 5173 | Əsas baza idarəetmə paneli |
| **📈 Offline Agent** | R Shiny | 4570 | **50 hazır sorğu** + analitika |
| **🤖 Online Agent** | R Shiny + Claude API | 4571 | AI analitik agent (təbii dildə sual) |
| **📄 Hesabatlar** | R + DOCX/PDF | – | DSMF, Vergi 102, ƏM 70 və s. |

---

## 🎯 Sual sistemi (50 sorğu)

| Kateqoriya | Sayı | Mövzular |
|---|---|---|
| 💰 **Maliyyə** | 20 | Əmək haqqı, vergi, DSMF, sığorta, net |
| 👥 **HR** | – | İşçi statistikası, profil |
| 🕐 **Tabel** | – | İş günləri, saatlar |
| ⚖ **Az qanunvericilik** | 8 | DSMF, Vergi Məcəlləsi |
| 🧾 **Klient sualları** | **10** | Direktor müavini sifarişi |

### Klient sualları (Q41–Q50)

1. Q41 — Əsas və ya əlavə iş yerlərində işləmə
2. Q42 — Faktiki iş günü
3. Q43 — Layihə + büdcədən maliyyələşən işçilər
4. Q44 — Kart hesablarının siyahısı
5. Q45 — Qadın işçilərin əmək haqqları
6. Q46 — Vergidən azad məbləğlər (aylar üzrə)
7. Q47 — Tibbi sığortadan azad məbləğlər
8. Q48 — Sosial sığortadan azad məbləğlər
9. Q49 — Maaşı 501-550 olan əməkdaşlar
10. Q50 — Aylıq işə qəbul olunanlar

Hər sual üçün: 📋 Cədvəl · 📈 Qrafik · 💻 SQL kod + 📊 Excel/CSV/TSV ixrac (bütün sətirlər).

---

## 🚀 Sürətli başlanğıc

### macOS

```bash
git clone https://github.com/Ttariyel-1954/TTM_Claude_1.git ~/Desktop/TTM_Claude_1
cd ~/Desktop/TTM_Claude_1
bash scripts/bootstrap.sh
```

### Windows

```powershell
# PowerShell-i Administrator kimi aç
git clone https://github.com/Ttariyel-1954/TTM_Claude_1.git C:\Users\$env:USERNAME\Desktop\TTM_Claude_1
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1
.\scripts\bootstrap-windows.ps1
```

Detallı təlimat üçün: [`docs/SETUP_WINDOWS.md`](docs/SETUP_WINDOWS.md) və [`INSTALL_WINDOWS_BOOTSTRAP.md`](INSTALL_WINDOWS_BOOTSTRAP.md).

---

## 📂 Layihə strukturu

```
TTM_Claude_1/
├── Launcher/              # Mərkəzi idarəetmə paneli (R Shiny)
├── Offline_Agent/         # 50 sorğu analitika (R Shiny)
│   ├── R/
│   │   ├── queries.R      # Bütün 50 sual (QUERIES list)
│   │   ├── ui_helpers.R   # Sidebar (sticky kateqoriyalar)
│   │   ├── server_helpers.R # DT cədvəl konfiqurasiyası
│   │   ├── charts.R       # Plotly qrafiklər
│   │   ├── theme.R        # Tema və CSS
│   │   └── db.R           # PostgreSQL bağlantı
│   └── app.R              # Əsas Shiny tətbiqi
├── Online_Agent/          # AI analitik agent (Claude API)
├── TTM_TAM_Claude/        # React Dashboard + Node.js backend
├── Hesabatlar/            # DOCX/PDF hesabat şablonları
├── Excel_Fayllar/         # Aylıq Excel fayl giriş yeri (gitignored)
├── docs/                  # Sənədləşmə
├── scripts/               # Bootstrap + idarəetmə skriptləri
│   ├── bootstrap.sh                # macOS quraşdırma
│   ├── bootstrap-windows.ps1       # Windows quraşdırma
│   ├── import_all.sh / .ps1        # Bütün dövrləri import
│   ├── update.sh / .ps1            # Yenilə
│   ├── check.sh / .ps1             # Sağlamlıq yoxlaması
│   └── backup.sh                   # Yedəkləmə
├── start/                 # Tətbiq başlatma skriptləri
│   ├── start_launcher.bat
│   ├── start_offline.bat
│   └── start_online.bat
├── templates/             # Konfiqurasiya şablonları
└── README.md
```

---

## 🔧 Tələblər

### Bütün platformalar
- **PostgreSQL 17** (database: `TTM_TAM_Claude`)
- **R 4.4+** (paketlər: `shiny`, `bslib`, `DT`, `plotly`, `openxlsx`, `RPostgres`, `DBI`)
- **Node.js 20+** (Dashboard üçün)
- **Python 3.12+** (data pipeline üçün)
- **Git** (klon və yeniləmə üçün)

### Windows-da əlavə
- **PowerShell 7+** (icraçı siyasəti `RemoteSigned` olmalıdır)
- **Chocolatey** (paket meneceri — bootstrap avtomatik quraşdırır)

---

## 📥 Yeni dövr import (Excel → PostgreSQL)

Hər ay 3 Excel fayl gəlir:
- `01-Reyestr.xlsx` (işçi reyestri)
- `02-Hesablama.xlsx` (əmək haqqı)
- `03-Tabel.xlsx` (iş günləri)

### Avtomatik import

Launcher-də (port 3138):
1. **📥 Yeni dövr import** klik
2. Ay seç (məs. May)
3. ▶ İmport başlat — pipeline avtomatik işləyir

### Manual import

```bash
# macOS
cd ~/Desktop/TTM_Claude_1
python3 TTM_TAM_Claude/pipeline/python/orchestrator.py --year 2026 --month 5
```

```powershell
# Windows
cd C:\Users\$env:USERNAME\Desktop\TTM_Claude_1
python TTM_TAM_Claude\pipeline\python\orchestrator.py --year 2026 --month 5
```

---

## 🔑 Konfiqurasiya

### `.env` faylları (gitignored — manual yaradılmalı)

`templates/` qovluğunda nümunələr var:

```bash
# Online Agent üçün Claude API açarı
cp templates/Online_Agent.env.example Online_Agent/.env
# Sonra .env-i redaktə edin və ANTHROPIC_API_KEY əlavə edin

# Backend üçün PostgreSQL parametrləri
cp templates/backend.env.example TTM_TAM_Claude/backend/.env
```

### PostgreSQL parametrləri

| Platform | İstifadəçi | Parol |
|---|---|---|
| macOS (Homebrew) | `royatalibova` (sistem user) | (boş) |
| Windows | `postgres` | `postgres` |

Database adı hər iki platformada: **`TTM_TAM_Claude`**

---

## 📊 Database strukturu

| Sxema | Cədvəl | Təyinatı |
|---|---|---|
| `hr` | `iscci` | İşçi reyestri (FİN, ad, cinsi, doğum tarixi) |
| `hr` | `reyestr` | Müqavilə qeydləri (donem üzrə) |
| `hr` | `tabel_aylik` | Aylıq tabel (faktiki gün, normativ gün) |
| `hr` | `tabel_gunluk` | Günlük tabel |
| `payroll` | `emek_haqqi` | Əmək haqqı (brut, net, vergilər, sığortalar) |
| `period` | `donem` | Dövrlər (id 15–18 = Yanvar–Aprel 2026) |
| `ref` | `vezife` | 129 vəzifə |
| `ref` | `is_mekani` | 14 iş məkanı |
| `ref` | `muqavile_tipi` | 5 müqavilə tipi |
| `ref` | `sened_tipi` | 6 sənəd tipi |

---

## 🆕 Son dəyişikliklər

### v1.0 (May 2026) — Production stable

- ✅ **10 klient sualı** mövcud `QUERIES` sisteminə inteqrasiya
- ✅ **Excel ixrac** server-side (bütün sətirlər, bütün 50 sual üçün)
- ✅ **Sidebar sticky** kateqoriya başlıqları (ümumi scroll)
- ✅ **Cross-platform Launcher** (macOS + Windows tam dəstək)
- ✅ **Windows Bootstrap** sistemi (Chocolatey əsasında)
- ✅ Bütün **AZN simvolu** silindi (ARTI rəsmi tələbi)
- ✅ **Plotly qrafiklər** klient sualları üçün

---

## 🛠 Texniki dəstək

| Problem | Həll |
|---|---|
| Klient sualları görünmür | Brauzerdə **Cmd+Shift+R** (hard refresh) |
| Excel boşdur | Sorğu icra edildimi? **▶ İcra et** klik et |
| PostgreSQL bağlanmır | `pg_isready` (Mac) və ya `Get-Service postgresql*` (Win) |
| Port 4570 məşğuldur | `lsof -ti:4570 \| xargs kill -9` (Mac) |
| Bootstrap işləmir | İcraçı siyasəti: `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser -Force` |

---

## 👤 Müəllif

**Tariyel Talıbov** — Direktor müavini  
Qiymətləndirmə, Təhlil və Monitorinq Şöbəsi  
**ARTI** — Azerbaycan Respublikası Təhsil İnstitutu

📧 ttariyel@gmail.com  
🌐 [ttariyel.tech](https://ttariyel.tech)  
💻 [@Ttariyel-1954](https://github.com/Ttariyel-1954)

---

## 📜 Lisenziya

Bu layihə daxili istifadə üçündür. Bütün hüquqlar ARTI-yə məxsusdur.

---

**Son yenilənmə:** May 2026  
**Versiya:** v1.0 (Stable)
