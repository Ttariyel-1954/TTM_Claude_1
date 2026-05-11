# 🎯 CLAUDE_CODE_AZN_SILMEK.md

> **Tapşırıq:** Bütün layihədən **AZN, manat, ₼** simvollarını silmək
>
> **Vacib:** Rəqəmlər qalır, yalnız pul vahidi silinir
>
> **İcra yeri:** Mac (`~/Desktop/TTM_Claude_1/`)
>
> **Müddət:** ~15-20 dəq

---

## 📋 Tapşırıq xülasəsi

Klient (direktor müavini Tariyel Talıbov) tələb edib ki, hesabatlarda və göstəricilərdə **AZN simvolu olmasın**. Səbəb:

- ARTI dövlət təşkilatıdır, hesabatlar **rəsmi sənədlərdir**
- Pul vahidi rəsmi olaraq **manat** olsa da, sənədlərdə **rəqəm-mətnə yapışan AZN** estetik problemdir
- Excel-Word-PDF-də ayrıca sütun üçün uyğun deyil

**Misallar:**

```
AVVƏL                          SONRA
1,405,752 AZN          →       1,405,752
500 manat              →       500
brut: 850.00 AZN       →       brut: 850.00
"Cəmi: 12,345 AZN"     →       "Cəmi: 12,345"
₼ 1,200                →       1,200
"200 manatdan az"      →       "200-dən az"
```

---

## 🔍 Mərhələ 1 — Layihədə bütün AZN istinadlarını tap

```bash
cd ~/Desktop/TTM_Claude_1

# Bütün AZN, manat, ₼ istinadlarını tap (kod fayllarında)
echo "=== AZN ==="
grep -rn "AZN" \
  --include="*.R" \
  --include="*.r" \
  --include="*.html" \
  --include="*.md" \
  --include="*.js" \
  --include="*.jsx" \
  --include="*.tsx" \
  --include="*.py" \
  --include="*.sql" \
  --exclude-dir=node_modules \
  --exclude-dir=.git \
  . | head -50

echo ""
echo "=== manat ==="
grep -rn "manat" \
  --include="*.R" \
  --include="*.r" \
  --include="*.html" \
  --include="*.md" \
  --include="*.js" \
  --include="*.jsx" \
  --exclude-dir=node_modules \
  --exclude-dir=.git \
  . | head -50

echo ""
echo "=== ₼ ==="
grep -rn "₼" \
  --include="*.R" \
  --include="*.html" \
  --include="*.md" \
  --include="*.js" \
  --exclude-dir=node_modules \
  --exclude-dir=.git \
  . | head -50

echo ""
echo "=== Cəmi yerlər ==="
grep -rl "AZN\|manat\|₼" \
  --include="*.R" \
  --include="*.r" \
  --include="*.html" \
  --include="*.md" \
  --include="*.js" \
  --include="*.jsx" \
  --include="*.py" \
  --include="*.sql" \
  --exclude-dir=node_modules \
  --exclude-dir=.git \
  . | sort -u
```

Bu sayəsində **bütün fayllar** görünür.

---

## 🛠 Mərhələ 2 — Avtomatik silmə (R fayllar)

```bash
cd ~/Desktop/TTM_Claude_1

# R fayllarında AZN simvolunu sil
find . -type f \( -name "*.R" -o -name "*.r" \) \
  -not -path "./node_modules/*" \
  -not -path "./.git/*" \
  -not -path "*/node_modules/*" | while read f; do
    # 1. " AZN" (boşluqla) sil
    sed -i.bak 's/ AZN//g' "$f"
    # 2. "AZN" (boşluqsuz, məsələn "1234AZN") sil
    sed -i.bak 's/AZN//g' "$f"
    # 3. " manat" sil
    sed -i.bak 's/ manat//g' "$f"
    # 4. "manat" sil  
    sed -i.bak 's/manat//g' "$f"
    # 5. "₼" sil
    sed -i.bak 's/₼//g' "$f"
    # Yedək sil
    rm -f "${f}.bak"
done

echo "✓ R faylları yeniləndi"
```

---

## 🛠 Mərhələ 3 — HTML və MD fayllar

```bash
cd ~/Desktop/TTM_Claude_1

find . -type f \( -name "*.html" -o -name "*.md" \) \
  -not -path "./node_modules/*" \
  -not -path "./.git/*" \
  -not -name "CLAUDE_CODE_AZN_SILMEK.md" | while read f; do
    sed -i.bak 's/ AZN//g; s/AZN//g; s/ manat//g; s/manat//g; s/₼//g' "$f"
    rm -f "${f}.bak"
done

echo "✓ HTML/MD faylları yeniləndi"
```

---

## 🛠 Mərhələ 4 — JS/JSX/TSX (Frontend)

```bash
cd ~/Desktop/TTM_Claude_1

find . -type f \( -name "*.js" -o -name "*.jsx" -o -name "*.tsx" \) \
  -not -path "*/node_modules/*" \
  -not -path "./.git/*" | while read f; do
    sed -i.bak 's/ AZN//g; s/AZN//g; s/ manat//g; s/manat//g; s/₼//g' "$f"
    rm -f "${f}.bak"
done

echo "✓ Frontend faylları yeniləndi"
```

---

## 🛠 Mərhələ 5 — SQL və Python

```bash
cd ~/Desktop/TTM_Claude_1

find . -type f \( -name "*.sql" -o -name "*.py" \) \
  -not -path "./node_modules/*" \
  -not -path "./.git/*" | while read f; do
    sed -i.bak 's/ AZN//g; s/AZN//g; s/ manat//g; s/manat//g; s/₼//g' "$f"
    rm -f "${f}.bak"
done

echo "✓ SQL/Python faylları yeniləndi"
```

---

## ⚠ Mərhələ 6 — Diqqətli yoxlama

Avtomatik silmə bəzən **gözlənilməz nəticə** verə bilər. Yoxla:

```bash
cd ~/Desktop/TTM_Claude_1

# Mənfi misal: əgər "AZN" sözü kontekstdə vacib idisə
# Məs: "AZN ölkə kodu" — bu sənaye şərh ola bilər
grep -rn "AZN\|manat\|₼" \
  --include="*.R" \
  --include="*.html" \
  --include="*.md" \
  --include="*.js" \
  --include="*.py" \
  --include="*.sql" \
  --exclude-dir=node_modules \
  --exclude-dir=.git \
  --exclude="CLAUDE_CODE_AZN_SILMEK.md" \
  .
```

Əgər bu çıxış **boşdursa** → uğurla silindi.

Əgər nəsə qaldısa → manual yoxla (məs. dəyişən adında `azn_meblegi` kimi).

---

## 🛡 Mərhələ 7 — Sintaksis yoxlanması

AZN silindikdən sonra **kod hələ də işləyir mi?**

```bash
cd ~/Desktop/TTM_Claude_1

# R sintaksis yoxla
echo "── Offline Agent ──"
Rscript -e "
tryCatch({
  source('Offline_Agent/app.R')
  cat('✓ Offline Agent OK\n')
}, error = function(e) {
  cat('✗ Xəta:', e\$message, '\n')
})
" 2>&1 | head -20

echo "── Online Agent ──"
Rscript -e "
tryCatch({
  source('Online_Agent/app.R')
  cat('✓ Online Agent OK\n')
}, error = function(e) {
  cat('✗ Xəta:', e\$message, '\n')
})
" 2>&1 | head -20

echo "── Launcher ──"
Rscript -e "
tryCatch({
  source('Launcher/app.R')
  cat('✓ Launcher OK\n')
}, error = function(e) {
  cat('✗ Xəta:', e\$message, '\n')
})
" 2>&1 | head -20
```

⚠ Heç bir xəta olmamalıdır.

---

## 🔧 Mərhələ 8 — DT cədvəllərində format düzəlişi

R-də DT cədvəllərində bəzi sütunlar bu formatda göstərilir:

```r
formatCurrency(.,
  columns = c("brut_eh", "net_eh"),
  currency = "AZN",
  digits = 2)
```

Bunları **dəyişdir**:

```r
formatRound(.,
  columns = c("brut_eh", "net_eh"),
  digits = 2)
```

`formatCurrency` → `formatRound` (`currency` parametri silinir).

```bash
cd ~/Desktop/TTM_Claude_1

# DT formatCurrency-ları formatRound-a dəyişdir
find . -type f \( -name "*.R" -o -name "*.r" \) \
  -not -path "*/node_modules/*" | while read f; do
    if grep -q "formatCurrency" "$f"; then
      # currency = "AZN" parametrini sil
      sed -i.bak 's/currency = "AZN", *//g' "$f"
      # Lazımdırsa formatCurrency formatRound-a dəyiş
      # (lakin bu davranışı dəyişdirir, ehtiyatlı olun)
      rm -f "${f}.bak"
      echo "✓ $f düzəldildi"
    fi
done
```

---

## 🔧 Mərhələ 9 — Offline_Agent UI-də

Offline_Agent-də sütun başlıqlarında AZN ola bilər:

```bash
cd ~/Desktop/TTM_Claude_1/Offline_Agent

# UI-də sütun başlıqlarını yoxla
grep -rn "AZN\|manat" R/ app.R

# Misal düzəlişlər:
# "Brut əmək haqqı (AZN)"  →  "Brut əmək haqqı"
# "Maaş, manat"            →  "Maaş"
# "Cəmi (AZN)"             →  "Cəmi"
```

Manual olaraq UI label-ları yoxla və düzəlt.

---

## 🔧 Mərhələ 10 — Hesabatlar (PDF/HTML)

```bash
cd ~/Desktop/TTM_Claude_1/Hesabatlar

# Bütün şablon-larda yoxla
grep -rn "AZN\|manat" R/ templates/ 2>/dev/null

# DSMF Forma 1, Vergi 102, ƏM 70 və s. üçün manual yoxla
```

⚠ Bu **rəsmi sənədlərdir** — ehtiyatlı olun. Bəzi rəsmi formalarda "manat" sütun başlığında ola bilər və **silinməməlidir**.

**Aşağıdakı yerlər toxunmamalıdır:**

| Yer | Səbəb |
|---|---|
| Vergi Məcəlləsi mətnləri | Rəsmi qanunvericilik |
| DSMF Forma şablonu | Hökumət şablonudur |
| "AZN" ölkə kodu (ISO 4217) | Texniki istinad |

---

## 📊 Yekun

Tapşırıq tamamlandıqdan sonra:

- [ ] R fayllarında AZN/manat/₼ silindi
- [ ] HTML fayllarında silindi  
- [ ] MD fayllarında silindi
- [ ] JS/JSX/TSX fayllarında silindi
- [ ] SQL/Python fayllarında silindi
- [ ] DT formatCurrency düzəldildi
- [ ] R sintaksisi pozulmadı (Offline, Online, Launcher hələ də işləyir)
- [ ] Manual yoxlama edildi (qanun istinadları toxunmadı)

---

## 🚀 İcra ardıcıllığı

```bash
# 1. Yedək
cp -r ~/Desktop/TTM_Claude_1 ~/Desktop/TTM_Claude_1.backup_$(date +%Y%m%d_%H%M)

# 2. Mərhələ 1: Tap
# (yuxarıdakı grep əmrləri)

# 3. Mərhələləri 2-5: Avtomatik silmə
# (yuxarıdakı sed əmrləri)

# 4. Mərhələ 6: Yoxla
# (boş çıxış olmalıdır)

# 5. Mərhələ 7: Sintaksis yoxla

# 6. Mərhələ 8-9: Manual yoxla

# 7. Mərhələ 10: Hesabatları manual yoxla

# 8. Test et — Offline Agent-i aç
cd ~/Desktop/TTM_Claude_1/Offline_Agent
bash start.sh

# Brauzerdə http://localhost:4570 — sütunlarda AZN olmamalıdır
```

---

## ⚠ Vacib qeydlər

1. **Yedəkləyin** layihəni (yuxarıdakı `cp -r` əmri)
2. **Manual yoxlama edin** silindikdən sonra
3. **Bəzi rəsmi şablonlar** (DSMF, Vergi 102) toxunulmamalıdır
4. **Sintaksis pozulmadığını** mütləq yoxlayın

---

**Tariyel Talıbov · ARTI · 2026**
**Versiya:** 1.0 — AZN simvolunu silmək üçün tam tapşırıq
