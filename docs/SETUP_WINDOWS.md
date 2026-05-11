# 🪟 Windows-da TTM_TAM_Claude Quraşdırma Bələdçisi

> Yeni Windows kompüterinə tam funksional sistem qurmaq üçün addım-addım təlimat.
> Tələb olunan vaxt: **30-60 dəqiqə** (ilk dəfə)

---

## 📋 Sistem tələbləri

| Element | Minimum |
|---|---|
| 🖥 Əməliyyat sistemi | Windows 10 (64-bit) və ya Windows 11 |
| 💾 RAM | 8 GB (16 GB tövsiyə olunur) |
| 💿 Disk | 5 GB azad yer |
| 🌐 İnternet | Aktiv (paketlər yüklənir) |
| 👤 Hesab | Administrator icazəsi |

---

## 🚀 ADDIM 1 — PowerShell-i Administrator açın

1. **Start** menyusu açın
2. **PowerShell** axtarın
3. **Sağ klik** → **Run as Administrator**
4. UAC pəncərəsində **Yes** basın

⚠ **Vacib:** Bunu mütləq Administrator olaraq açın, yoxsa quraşdırma uğursuz olacaq.

---

## 🚀 ADDIM 2 — İcazə ayarı (PowerShell-də)

PowerShell-də bunu yazın:

```powershell
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force
```

Sonra **Enter** basın. Heç bir cavab gəlməyəcək — bu normaldir.

---

## 🚀 ADDIM 3 — Layihəni klonla

PowerShell-də:

```powershell
cd $HOME\Desktop
git clone https://github.com/Ttariyel-1954/TTM_Claude_1.git
```

⚠ Əgər **`git: command not found`** xətası gəlirsə → Git hələ quraşdırılmayıb. Növbəti addımı keçin (bootstrap script Git-i özü quraşdırır).

Bu halda manual yükləyin:
1. Brauzerdə açın: https://github.com/Ttariyel-1954/TTM_Claude_1
2. **Code → Download ZIP** basın
3. Yüklənən ZIP-i `C:\Users\<sizin ad>\Desktop\` qovluğuna açın
4. Qovluq adı `TTM_Claude_1` olmalıdır (yox `TTM_Claude_1-main`)
5. Lazımdırsa adını dəyişin

---

## 🚀 ADDIM 4 — Bootstrap işə sal

PowerShell-də:

```powershell
cd $HOME\Desktop\TTM_Claude_1
.\scripts\bootstrap-windows.ps1
```

Bu skript **avtomatik** edir:

| ✅ | Mərhələ | Müddət |
|---|---|---|
| 1 | Chocolatey paket meneceri quraşdırma | 1-2 dəq |
| 2 | Git, Node.js 20, Python 3.13, R 4.5 | 5-10 dəq |
| 3 | PostgreSQL 17 (parol: `postgres`) | 3-5 dəq |
| 4 | RTools (R kompilyator) | 2-3 dəq |
| 5 | Database `TTM_TAM_Claude` yaradılır | 5 san |
| 6 | SQL sxema icrası (11 fayl) | 10 san |
| 7 | npm install (backend + frontend) | 5-10 dəq |
| 8 | R paketləri (14 ədəd) | 5-15 dəq |
| 9 | Python paketləri | 1-2 dəq |
| 10 | .env şablonları kopyalanır | 1 san |

**Cəmi vaxt:** ~30-60 dəq (ilk dəfə)

---

## 🔑 ADDIM 5 — API açarınızı əlavə edin

Bootstrap bitdikdən sonra:

```powershell
notepad $HOME\Desktop\TTM_Claude_1\Online_Agent\.env
```

Açılan faylda **bu sətri tapın və açarınızı yazın**:

```
ANTHROPIC_API_KEY=sk-ant-api03-XXXXX-PLACE-YOUR-KEY-HERE
```

→

```
ANTHROPIC_API_KEY=sk-ant-api03-əsl-açarınız
```

**Save** (Ctrl+S) və bağlayın.

🔑 **Açar yoxdursa:** https://console.anthropic.com/settings/keys

---

## 📁 ADDIM 6 — Excel fayllarını köçürün

Bootstrap **boş Excel qovluqları** yaradıb:

```
C:\Users\<sizin ad>\Desktop\TTM_Claude_1\Excel_Fayllar\
├── Yanvar\    ← buraya 3 fayl köçürün
├── Fevral\    ← buraya 3 fayl köçürün
├── Mart\      ← buraya 3 fayl köçürün
└── Aprel\     ← buraya 3 fayl köçürün
```

**Hər ay üçün 3 fayl** lazımdır:

1. `Reyestr <Ay>.xlsx` (müqavilələr)
2. `Tabel <Ay>.xlsx` (tabel)
3. `Əmək haqqı hesablanması <ay>.xlsx`

Faylların adları **dəqiq olduğu kimi** olmalıdır (boşluq, böyük/kiçik hərflər önəmlidir).

### Köçürmə yolları:

- **USB stick** ilə köçür
- **Email-lə** özünüzə göndərin
- **OneDrive / Google Drive** istifadə edin

---

## 📥 ADDIM 7 — Məlumatları bazaya import

PowerShell-də:

```powershell
cd $HOME\Desktop\TTM_Claude_1
.\scripts\import_all-windows.ps1
```

Bu, **bütün dolu olan** ay qovluqlarını avtomatik tapır və bazaya yükləyir.

Hər ay üçün:
- Excel oxunur
- CSV-yə çevrilir
- PostgreSQL-ə yüklənir

**Cəmi vaxt:** 4 ay üçün ~5-10 dəq.

---

## 🎛 ADDIM 8 — Mərkəzi paneli açın

İki yol:

### Yol A: Double-click ilə

`C:\Users\<sizin ad>\Desktop\TTM_Claude_1\start\start_launcher.bat` faylını **iki dəfə klik**.

### Yol B: PowerShell-dən

```powershell
& "$HOME\Desktop\TTM_Claude_1\start\start_launcher.bat"
```

Brauzer **http://localhost:3838** açılır.

---

## 🌐 Tətbiq URL-ləri

| Tətbiq | URL | Necə açılır |
|---|---|---|
| 🎛 Launcher (mərkəzi panel) | http://localhost:3838 | `start\start_launcher.bat` |
| 📊 Offline Agent | http://localhost:4570 | Launcher-dən və ya `start\start_offline.bat` |
| 🤖 Online AI Agent | http://localhost:4571 | Launcher-dən və ya `start\start_online.bat` |
| 🌐 Dashboard | http://localhost:5173 | Launcher-dən |

---

## ✅ Yoxlama

Quraşdırma uğurludur, əgər:

```powershell
.\scripts\check-windows.ps1
```

Aşağıdakı bütün maddələr **yaşıl ✓** olarsa:

- ✅ Chocolatey, Git, Node, Python, R, PostgreSQL
- ✅ PostgreSQL servisi aktiv
- ✅ Database `TTM_TAM_Claude` mövcuddur
- ✅ Cədvəllər doludur (3328 işçi və s.)
- ✅ .env fayllar mövcuddur
- ✅ node_modules mövcuddur
- ✅ R paketləri quraşdırılıb

---

## 🆘 Mümkün problemlər

### Problem 1: `git: command not found`

**Həll:** Bootstrap scripti yenidən işə salın. Git özü quraşdırılır.

### Problem 2: PowerShell `Execution Policy` xətası

```
File cannot be loaded because running scripts is disabled
```

**Həll:**
```powershell
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force
```

### Problem 3: PostgreSQL servisi başlamır

**Həll:**
```powershell
Get-Service | Where-Object { $_.Name -like "postgresql*" } | Start-Service
```

### Problem 4: Port 4570/4571 məşğul

**Həll:**
```powershell
Get-NetTCPConnection -LocalPort 4570 -ErrorAction SilentlyContinue | 
  Select-Object -ExpandProperty OwningProcess | 
  ForEach-Object { Stop-Process -Id $_ -Force }
```

### Problem 5: R paketlər kompilyasiya olmur

**Həll:** RTools quraşdırın:
```powershell
choco install rtools -y
```

### Problem 6: `Rscript: command not found`

**Həll:** R-i quraşdırın və PATH yenilə:
```powershell
choco install r.project -y
refreshenv
```

### Problem 7: npm xəta verir

**Həll:**
```powershell
choco install nodejs-lts -y
refreshenv
```

### Problem 8: .bat fayllar açılmır

**Həll:** Sağ klik → **Run as Administrator**

---

## 🔄 Yenilənmə (sonrakı dəfələr)

Layihədə dəyişiklik olduqda:

```powershell
cd $HOME\Desktop\TTM_Claude_1
.\scripts\update-windows.ps1
```

Bu, GitHub-dan ən son versiyanı çəkir və paketləri yeniləyir.

---

## 📊 Yeni ay üçün məlumat əlavə etmək

Məsələn May 2026 məlumatlarını yükləmək:

```
1. C:\Users\<sizin ad>\Desktop\TTM_Claude_1\Excel_Fayllar\May\ qovluğu yarat
2. 3 Excel faylı qovluğa qoy
3. PowerShell:
   cd $HOME\Desktop\TTM_Claude_1
   .\scripts\import_all-windows.ps1
```

Bu, yalnız **yeni və dolu olan** ay qovluqlarını işə salır.

---

## 💾 Sistem yedəyi (gələcək Mac-a köçürmək üçün)

PowerShell-də:

```powershell
# 1. Database yedəyi
$env:PGPASSWORD = "postgres"
$timestamp = Get-Date -Format "yyyyMMdd_HHmm"
& pg_dump -U postgres TTM_TAM_Claude > "$HOME\Desktop\ttm_db_$timestamp.sql"

# 2. .env fayllarının yedəyi
Compress-Archive -Path `
  "$HOME\Desktop\TTM_Claude_1\Online_Agent\.env",`
  "$HOME\Desktop\TTM_Claude_1\TTM_TAM_Claude\.env",`
  "$HOME\Desktop\TTM_Claude_1\TTM_TAM_Claude\backend\.env" `
  -DestinationPath "$HOME\Desktop\ttm_env_$timestamp.zip"

# 3. Excel arxivi
Compress-Archive -Path "$HOME\Desktop\TTM_Claude_1\Excel_Fayllar\*" `
  -DestinationPath "$HOME\Desktop\ttm_excel_$timestamp.zip"
```

Yaradılan 3 faylı USB-ə köçürün.

---

## 📞 Texniki dəstək

Problem olarsa:
1. `check-windows.ps1` icra edin və nəticəni göndərin
2. GitHub: https://github.com/Ttariyel-1954/TTM_Claude_1/issues

---

## 📚 Sənədlər

| Sənəd | Məzmun |
|---|---|
| `README.md` | Əsas xülasə |
| `SETUP_WINDOWS.md` | Bu sənəd |
| `QUICK_START.md` | Sürətli istinad |
| `Onlayn_suallar.html` | 30 sanballı AI sualı |
| `Suallar.html` | 40 hazır sorğu |

---

**Tariyel Talıbov · ARTI · 2026**
