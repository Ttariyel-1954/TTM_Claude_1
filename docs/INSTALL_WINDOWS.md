# 🚀 Windows Bootstrap Sistemini GitHub-a yerləşdirmə təlimatı

> **Bu sənəd Tariyel üçündür** — Mac-də mövcud TTM_Claude_1 layihəsinə Windows bootstrap əlavə etmək.

---

## 📋 Nə əldə edirsiniz?

Bu addımları icra etdikdən sonra GitHub repo-da **Windows-uyğun, dayanıqlı** sistem olacaq:

- ✅ `scripts/bootstrap-windows.ps1` — yeni Windows-da tam quraşdırma
- ✅ `scripts/check-windows.ps1` — diaqnoz
- ✅ `scripts/import_all-windows.ps1` — bütün ayları import
- ✅ `scripts/update-windows.ps1` — yenilə
- ✅ `start/start_launcher.bat` — Launcher Windows-də
- ✅ `start/start_offline.bat` — Offline Agent Windows-də
- ✅ `start/start_online.bat` — Online AI Windows-də
- ✅ `templates/cross_platform.R` — R cross-platform helpers
- ✅ `docs/SETUP_WINDOWS.md` — klient üçün ətraflı təlimat
- ✅ `docs/QUICK_START.md` — 1 səhifəlik xülasə

---

## 🛠 Quraşdırma — Mac-də (sizin tərəfiniz)

### Mərhələ 1 — Faylları açın

ZIP fayllarını `~/Desktop/TTM_Claude_1/` qovluğuna açın. Aşağıdakı strukturu yaradın:

```
~/Desktop/TTM_Claude_1/
├── scripts/
│   ├── bootstrap-windows.ps1   ← YENİ
│   ├── check-windows.ps1       ← YENİ
│   ├── import_all-windows.ps1  ← YENİ
│   ├── update-windows.ps1      ← YENİ
│   └── (mövcud Mac scriptləri saxlanılır)
│
├── start/                      ← YENİ qovluq
│   ├── start_launcher.bat      ← YENİ
│   ├── start_offline.bat       ← YENİ
│   └── start_online.bat        ← YENİ
│
├── docs/                       ← YENİ qovluq
│   ├── SETUP_WINDOWS.md        ← YENİ
│   └── QUICK_START.md          ← YENİ
│
├── templates/
│   └── cross_platform.R        ← YENİ
│
└── (qalan mövcud fayllar)
```

### Mərhələ 2 — Avtomatik kopyalama (Mac terminal)

```bash
cd ~/Desktop/TTM_Claude_1

# Yeni qovluqlar
mkdir -p scripts start docs templates

# Faylları zip-dən kopyala (öncə zip-i Downloads-a açın)
cp ~/Downloads/win_bootstrap/scripts/*.ps1   scripts/
cp ~/Downloads/win_bootstrap/start/*.bat     start/
cp ~/Downloads/win_bootstrap/docs/*.md       docs/
cp ~/Downloads/win_bootstrap/templates/cross_platform.R templates/

# Yoxla
ls scripts/
ls start/
ls docs/
ls templates/
```

### Mərhələ 3 — README yenilə

`README.md` faylını yenilə ki, hər iki platformanı qeyd etsin. Aşağıdakı bölməni README başlığından sonra əlavə edin:

```markdown
## 🚀 Sürətli başlanğıc

### 🍎 macOS

bash <(curl -fsSL https://raw.githubusercontent.com/Ttariyel-1954/TTM_Claude_1/main/scripts/bootstrap-mac.sh)

### 🪟 Windows

PowerShell-i Administrator olaraq açın:

powershell -Command "iwr https://raw.githubusercontent.com/Ttariyel-1954/TTM_Claude_1/main/scripts/install-windows.ps1 | iex"

YAXUD klonladıqdan sonra:

cd $HOME\Desktop\TTM_Claude_1
.\scripts\bootstrap-windows.ps1
```

### Mərhələ 4 — Git commit + push

```bash
cd ~/Desktop/TTM_Claude_1

git add scripts/ start/ docs/ templates/
git add README.md
git status

git commit -m "Add Windows support: bootstrap, scripts, start.bat, cross-platform helpers

- scripts/bootstrap-windows.ps1: full automated install via Chocolatey
- scripts/check-windows.ps1: system status diagnosis
- scripts/import_all-windows.ps1: batch import all months
- scripts/update-windows.ps1: git pull + package updates
- start/start_*.bat: Windows launchers for Launcher, Offline, Online
- templates/cross_platform.R: R helpers for Windows + Mac
- docs/SETUP_WINDOWS.md: comprehensive Windows guide
- docs/QUICK_START.md: 1-page client reference

Now system runs identically on Mac and Windows.
Client can install from scratch with single PowerShell command."

git push
```

---

## ✅ Nəticə yoxlama

GitHub-da: https://github.com/Ttariyel-1954/TTM_Claude_1

Görəcəksiniz:

- ✅ `scripts/` qovluğu — 4 yeni `.ps1` fayl
- ✅ `start/` qovluğu — 3 `.bat` fayl
- ✅ `docs/` qovluğu — Windows təlimatları
- ✅ `templates/cross_platform.R` — cross-platform helpers
- ✅ Yenilənmiş README

---

## 🎯 Sonra klient üçün təlimat

Klient kompüterinə **bunu göndərin**:

> Salam! TTM sistemini Windows kompüterinizdə qurmaq üçün:
> 
> 1. PowerShell-i **Administrator** olaraq açın
> 2. Bu sənədə baxın: https://github.com/Ttariyel-1954/TTM_Claude_1/blob/main/docs/QUICK_START.md
> 3. 6 sadə addımı izləyin (~30-60 dəq)
> 
> Hər şey avtomatik quraşdırılacaq. Yalnız Excel faylları və API açarı manual lazımdır.

---

## 📊 Niyə bu sistem dayanıqlıdır?

| Prinsip | Tətbiq |
|---|---|
| **Idempotent** | Eyni script bir neçə dəfə işlədilsə də problem yaratmır |
| **Self-healing** | Skript çatmayan paketləri özü tapıb quraşdırır |
| **Cross-platform** | Mac və Windows üçün ayrı script, eyni davranış |
| **Diagnostik** | `check.sh/ps1` problemi göstərir |
| **Avtomatik recovery** | Köhnə proses öldürülür, port boşaldılır |
| **Versiya idarəsi** | Hər dəyişiklik git-də qeyd olunur |
| **Sıfır manual addım** | Hər şey scriptdə avtomatlaşdırılıb |

---

## 🆘 Klient sual verərsə

Klient deyə bilər:

| Sual | Cavab |
|---|---|
| "PowerShell nədir?" | Windows-də `cmd.exe` kimi bir terminal proqramıdır |
| "Administrator nədir?" | Sağ klik → "Run as Administrator" |
| "Chocolatey nədir?" | Brew-un Windows ekvivalenti — paket meneceri |
| "Niyə uzun çəkir?" | İlk dəfədir — sonra dəqiqələr çəkəcək |
| "Hansı paketlər yüklənir?" | Git, R, Node.js, Python, PostgreSQL — texniki ehtiyac |
| ".env nədir?" | API açarınızı saxlayan gizli fayl |

---

**Hazırdır! GitHub repo-nuz indi tam Windows-uyğundur. 🚀**

**Tariyel Talıbov · ARTI · 2026**
