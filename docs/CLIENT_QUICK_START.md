# ⚡ TTM_TAM_Claude — Klient Təlimatı

> **1 səhifədə hər şey** · ARTI · 2026

---

## 🎯 İlk dəfə (Windows-da quraşdırma)

### 1️⃣ PowerShell Administrator açın

Start menyusu → "PowerShell" → sağ klik → **Run as Administrator**

### 2️⃣ Bu 4 əmri ardıcıl icra edin

```powershell
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force

cd $HOME\Desktop

git clone https://github.com/Ttariyel-1954/TTM_Claude_1.git

cd TTM_Claude_1

.\scripts\bootstrap-windows.ps1
```

⏳ **30-60 dəq gözləyin** (paketlər yüklənir).

### 3️⃣ API açarınızı yazın

```powershell
notepad $HOME\Desktop\TTM_Claude_1\Online_Agent\.env
```

`ANTHROPIC_API_KEY=...` sətrini açarınızla yeniləyin → **Save**

### 4️⃣ Excel faylları köçürün

`C:\Users\<ad>\Desktop\TTM_Claude_1\Excel_Fayllar\` qovluğu altında:
- **Yanvar\\** → 3 fayl
- **Fevral\\** → 3 fayl
- **Mart\\** → 3 fayl
- **Aprel\\** → 3 fayl

### 5️⃣ Bazaya import

```powershell
cd $HOME\Desktop\TTM_Claude_1
.\scripts\import_all-windows.ps1
```

### 6️⃣ Mərkəzi paneli aç

```
Desktop\TTM_Claude_1\start\start_launcher.bat
```

**iki dəfə klik** edin. Brauzer http://localhost:3838 açılır.

---

## 🔄 Hər gün istifadə

| Nə? | Necə? |
|---|---|
| **Mərkəzi paneli aç** | `start\start_launcher.bat` (iki dəfə klik) |
| **Offline Agent aç** | Launcher-də → 📊 Offline → ▶ Başla |
| **Online AI aç** | Launcher-də → 🤖 Online → ▶ Başla |
| **Dashboard aç** | Launcher-də → 🌐 Dashboard → ▶ Başla |
| **Status yoxla** | PowerShell: `.\scripts\check-windows.ps1` |
| **Yeni ay import** | Excel köçür → `.\scripts\import_all-windows.ps1` |
| **Yenilə** | PowerShell: `.\scripts\update-windows.ps1` |

---

## 🌐 URL-lər

- **Launcher** (Mərkəzi panel): http://localhost:3838
- **Offline Agent** (analitik): http://localhost:4570
- **Online AI Agent**: http://localhost:4571
- **Dashboard**: http://localhost:5173

---

## 🆘 Problem olduqda

| Problem | Həll |
|---|---|
| Bir tətbiq açılmır | Launcher-də → ⏹ Dayan → ▶ Başla |
| PostgreSQL söndü | PowerShell admin → `Get-Service postgresql* \| Start-Service` |
| Port məşğul | Launcher-də → ⏹ → ▶ Başla |
| Hər şey çökür | Bütün BAT faylları bağla → `start_launcher.bat` aç |

---

## 📞 Dəstək

Problem olarsa, terminal pəncərəsindəki **xətanın şəklini** göndərin.

---

**Hazırdır! Yaxşı işlər! 🚀**
