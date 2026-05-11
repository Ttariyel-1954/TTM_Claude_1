# 🎯 CLAUDE_CODE_KLIENT_SUALLARI_V2.md

> **Tapşırıq:** Mövcud `Offline_Agent/R/klient_suallari.R` faylını **tam əvəz et**
>
> **Yeni xüsusiyyətlər:**
> - 3 tab hər sual üçün: 📋 Cədvəl · 💻 SQL · 📈 Qrafik
> - 10 sualın hər biri üçün interaktiv Plotly qrafik
> - SQL kodu görünür (kopyalanıla bilər)
> - Excel/CSV/PDF/Print export
> - AZN simvolu yoxdur
>
> **İcra yeri:** Mac (`~/Desktop/TTM_Claude_1/`)
>
> **Müddət:** ~10-15 dəq

---

## 📋 İcra ardıcıllığı

### ADDIM 1 — Köhnə faylı yedəklə

```bash
cd ~/Desktop/TTM_Claude_1/Offline_Agent

# Köhnə faylı saxla (geri qayıtmaq lazım gəlsə)
cp R/klient_suallari.R R/klient_suallari.R.backup_$(date +%Y%m%d_%H%M)

ls -la R/klient_suallari.R*
```

### ADDIM 2 — Yeni faylı yerləşdir

`R/klient_suallari.R` faylını **tamamilə əvəz et**. Yeni məzmun aşağıdakı bölmədədir.

⚠ **Vacib:** `Offline_Agent/app.R`-də heç bir dəyişiklik **lazım deyil** — `klient_tab_ui()` və `klient_tab_server()` funksiya adları eynidir.

### ADDIM 3 — Kitabxanaları yoxla

Yeni qrafiklər üçün `plotly` lazımdır (artıq olmalıdır):

```bash
Rscript -e "
pkgs <- c('plotly', 'DT', 'shiny', 'bslib')
missing <- pkgs[!pkgs %in% installed.packages()[,'Package']]
if (length(missing) > 0) {
  install.packages(missing, repos='https://cloud.r-project.org')
} else {
  cat('✓ Bütün kitabxanalar hazırdır\n')
}
"
```

### ADDIM 4 — Sintaksis yoxla

```bash
cd ~/Desktop/TTM_Claude_1/Offline_Agent
Rscript -e "source('R/klient_suallari.R'); cat('✓ klient_suallari.R sintaksisi düzgündür\n')"
```

Əgər xəta varsa → faylı yoxla.

### ADDIM 5 — Offline Agent yenidən başlat

```bash
# Köhnə proses öldür
lsof -ti:4570 | xargs kill -9 2>/dev/null

# Yenidən başlat
cd ~/Desktop/TTM_Claude_1/Offline_Agent
bash start.sh
```

Brauzerdə aç: `http://localhost:4570` → "🧾 Klient sualları" tab.

---

## 🎨 Yeni dizayn

### Hər sual üçün UI

```
┌─────────────────────────────────────────────────────────┐
│ ▼ 1. Əsas və ya əlavə iş yerlərində işləmə             │
│                                                         │
│   [▶ İcra et]  ✓ 3,328 işçi qeydi                      │
│                                                         │
│   ┌─ 📋 Cədvəl ─┬─ 💻 SQL ─┬─ 📈 Qrafik ─┐            │
│   │                                                    │
│   │ FİN | Ad Soyad | İş yeri | Brut    [Excel][PDF]  │
│   │ ABC123  Əliyev  Əsas    850                       │
│   │ DEF456  Quliyev Əlavə   1200                      │
│   │ ...                                                 │
│   └────────────────────────────────────────────────────┘
└─────────────────────────────────────────────────────────┘
```

### 📈 Qrafik tipləri

| Sual | Qrafik |
|---|---|
| 1. Əsas/Əlavə | 🥧 Pie chart (Əsas vs Əlavə nisbəti) |
| 2. Faktiki gün | 📊 Histogram (gün paylanması) |
| 3. Layihə+büdcə | 📊 Top 15 layihə (horizontal bar) |
| 4. Kart hesabları | 🍩 Donut chart (kart var/yox) |
| 5. Qadın əmək haqqı | 📊 Histogram (paylanma) |
| 6. Vergidən azad | 📈 Line chart (aylıq trend) |
| 7. Tibbi azad | 📈 Line + bar (məbləğ + sayı) |
| 8. Sosial azad | 📈 Line + bar (məbləğ + sayı) |
| 9. Maaş 501-550 | 📊 Bar chart (qadın/kişi) |
| 10. İşə qəbul | 📊 Bar chart (gün üzrə) |

### 💻 SQL tab

Tünd arxa fonda kod görünür (JetBrains Mono font), kopyala düyməsi ilə.

---

## 📄 YENİ FAYL: R/klient_suallari.R

⚠ **AŞAĞIDAKI MƏZMUNU TAMAMI İLƏ KOPYALAYIN VƏ FAYLA YAPIŞDIRIN.**

(Tam fayl ayrıca verildi — `klient_suallari.R`)

---

## 🧪 Test ssenarisi

Offline Agent açıldıqda:

1. **Klient sualları** tabına keç
2. **Dövr seçimi:** Aprel 2026 (donem_id=18)
3. Hər sual üçün:
   - Accordion açıq → **▶ İcra et**
   - **📋 Cədvəl** tabında nəticə görünür
   - **💻 SQL** tabında kod görünür
   - **📈 Qrafik** tabında interaktiv diaqram

### Gözlənilən nəticələr

| Sual | Gözləniləcək say |
|---|---|
| 1. Əsas/Əlavə | ~3,328 sətir |
| 2. Faktiki gün | ~3,338 sətir |
| 3. Layihə+büdcə | Büdcədən + layihə üzrə |
| 4. Kart hesabları | ~3,000+ sətir |
| 5. Qadın əmək haqqı | ~1,800-2,000 qadın |
| 6. Vergidən azad | 4 sətir (4 ay) |
| 7. Tibbi azad | 4 sətir |
| 8. Sosial azad | 4 sətir |
| 9. Maaş 501-550 | Yığım + detal |
| 10. İşə qəbul | Aprel-də işə qəbul olunanlar |

---

## ✅ Yekun yoxlama

- [ ] `R/klient_suallari.R` faylı tam əvəz edildi
- [ ] Sintaksis xətası yoxdur
- [ ] `app.R`-də dəyişiklik etməyə ehtiyac olmadı
- [ ] Offline Agent açılır
- [ ] "Klient sualları" tab var
- [ ] Hər sualın 3 tab-ı var (Cədvəl/SQL/Qrafik)
- [ ] Qrafiklər interaktiv (Plotly)
- [ ] SQL kodu görünür
- [ ] Excel/CSV export işləyir
- [ ] AZN simvolu heç yerdə yoxdur

---

## 🆘 Tipik problemlər

### Problem: "could not find function plot_ly"

**Həll:**
```bash
Rscript -e "install.packages('plotly')"
```

### Problem: Qrafik boş görünür

**Səbəb:** Sorğu nəticəsi boşdur.

**Həll:** Əvvəlcə **▶ İcra et** düyməsini basın, sonra Qrafik tabına keçin.

### Problem: "navset_card_tab not found"

**Səbəb:** bslib kitabxanası köhnədir.

**Həll:**
```bash
Rscript -e "install.packages('bslib', repos='https://cloud.r-project.org')"
```

### Problem: Qrafiklərdə Azərbaycan hərfləri görünmür

**Səbəb:** Şrift problemi.

**Həll:** plotly avtomatik fallback şrift istifadə edir, problem olmamalıdır.

---

## 📝 Müəllif qeydi

Bu V2.0 versiyası mövcud `klient_suallari.R` (V1.0 — 241 sətir) yerinə **tam yenisini** quraşdırır:

| Köhnə (V1.0) | Yeni (V2.0) |
|---|---|
| Sadə accordion + DT cədvəl | Accordion + 3 tab |
| Yalnız cədvəl | Cədvəl + SQL + Qrafik |
| Sayğac yoxdur | Hər sualın yanında nəticə sayı |
| Export yox | Excel/CSV/PDF/Print export |
| 241 sətir | ~700 sətir (qrafiklər ilə) |

---

**Tariyel Talıbov · ARTI · 2026**
**Versiya:** 2.0 — Tam UX yeniləməsi
