# 🎯 CLAUDE_CODE_KLIENT_SUALLARI.md

> **Tapşırıq:** Offline_Agent-ə **10 yeni klient sualı** əlavə et (yeni "Klient sualları" tab)
>
> **İcra yeri:** Mac (`~/Desktop/TTM_Claude_1/`)
>
> **Müddət:** ~30-45 dəq

---

## 📋 Mündəricat

1. [Tapşırıq xülasəsi](#1-tapşırıq-xülasəsi)
2. [Sxema və data yoxlaması](#2-sxema-yoxlaması)
3. [10 SQL sorğu (test edilmiş)](#3-10-sql-sorğu)
4. [R funksiyaları (queries.R)](#4-r-funksiyaları)
5. [UI inteqrasiyası (yeni tab)](#5-ui-inteqrasiyası)
6. [HTML sənəd klient üçün](#6-html-sənəd)
7. [Test ssenarisi](#7-test-ssenarisi)
8. [Yekun yoxlama](#8-yekun-yoxlama)

---

## 1. Tapşırıq xülasəsi

### Məqsəd

Klient (idarə) tərəfindən sifariş edilmiş **10 sualın** Offline Agent-də (`port 4570`) **birbaşa cavablandırılmasını** təmin etmək.

### Mövcud strukturun istifadəsi

- **Modul:** `~/Desktop/TTM_Claude_1/Offline_Agent/R/queries.R`
- **UI:** `~/Desktop/TTM_Claude_1/Offline_Agent/app.R` (yeni tab əlavə olunur)
- **Yeni HTML:** `~/Desktop/TTM_Claude_1/Klient_Suallari.html` (klient sənədi)

### Sxema kəşfi (artıq aparılıb)

| Sual | Cədvəl/sütun | Status |
|---|---|---|
| 1. Əsas/Əlavə iş yeri | `payroll.emek_haqqi.is_yeri` ('Əsas'/'Əlavə') | ✅ Birbaşa |
| 2. Faktiki iş günü | `hr.tabel_aylik.faktiki_gun` | ✅ Birbaşa |
| 3. Layihə + büdcə | `reyestr.muqavile_tipi_id=5` + `emek_haqqi.budce_meblegi` | ✅ JOIN |
| 4. Kart hesabı | `emek_haqqi.bank_kodu + hesab_nomresi` | ✅ Birbaşa |
| 5. Qadın əmək haqqı | `iscci.cinsi='qadın'` + `emek_haqqi.brut_eh` | ✅ JOIN |
| 6-8. Vergidən/sığortadan azad | `emek_haqqi.gelir_vergisi/tibbi/sosial = 0` | ✅ Birbaşa |
| 9. Maaş 501-550 | `emek_haqqi.brut_eh BETWEEN 501 AND 550` | ✅ Birbaşa |
| 10. İşə qəbul | `reyestr.ise_baslama_tarixi` aydın bir ay | ✅ Birbaşa |

### Donem ID-lər (təsdiqlənib)

```
donem_id = 15 → 2026-01 (Yanvar)
donem_id = 16 → 2026-02 (Fevral)
donem_id = 17 → 2026-03 (Mart)
donem_id = 18 → 2026-04 (Aprel)
```

---

## 2. Sxema yoxlaması

İlk addım — sxema dəqiq mövcuddur (test üçün):

```bash
cd ~/Desktop/TTM_Claude_1
psql -d TTM_TAM_Claude -c "SELECT DISTINCT is_yeri FROM payroll.emek_haqqi WHERE donem_id=18;"
# Gözlənilir: 'Əsas', 'Əlavə'

psql -d TTM_TAM_Claude -c "SELECT id, ad FROM ref.muqavile_tipi WHERE ad ILIKE '%layihə%';"
# Gözlənilir: 5 | Layihə üzrə

psql -d TTM_TAM_Claude -c "SELECT COUNT(*) FROM hr.tabel_aylik WHERE donem_id=18 AND faktiki_gun IS NOT NULL;"
# Gözlənilir: 3000+ rekord
```

---

## 3. 10 SQL sorğu

Hər sorğu **donem_id parametri** qəbul edir (default: 18 = Aprel 2026).

### 🔹 Sual 1: Əsas və ya əlavə iş yerlərində işləmə

```sql
-- Əsas/əlavə iş yeri ad-soyad-fin ilə
SELECT 
  eh.fin,
  i.tam_adi                AS ad_soyad,
  i.cinsi,
  v.ad                     AS vezife,
  im.ad                    AS is_mekani,
  eh.is_yeri               AS is_yeri_tipi,
  eh.struktur_bolme,
  eh.brut_eh
FROM payroll.emek_haqqi eh
JOIN hr.iscci i           ON i.fin = eh.fin
LEFT JOIN ref.vezife v    ON v.id = eh.vezife_id
LEFT JOIN ref.is_mekani im ON im.id = eh.is_mekani_id
WHERE eh.donem_id = $1
ORDER BY eh.is_yeri DESC, i.tam_adi;
```

**Gözlənilən nəticə:** ~3,328 sətir. `is_yeri = 'Əsas'` olan işçilər və `is_yeri = 'Əlavə'` olanlar.

---

### 🔹 Sual 2: Faktiki iş günü

```sql
-- İşçilərin faktiki neçə gün işlədikləri
SELECT 
  ta.fin,
  COALESCE(ta.tam_adi, i.tam_adi)  AS ad_soyad,
  i.cinsi,
  v.ad                              AS vezife,
  ta.faktiki_gun,
  ta.normativ_gun,
  ta.is_gunu_sayi                   AS planlasdirilmis_gun,
  ta.faktiki_saat,
  ta.normativ_saat,
  CASE 
    WHEN ta.normativ_gun > 0 
      THEN ROUND((ta.faktiki_gun::numeric / ta.normativ_gun) * 100, 1)
    ELSE NULL
  END AS faiz
FROM hr.tabel_aylik ta
JOIN hr.iscci i         ON i.fin = ta.fin
LEFT JOIN ref.vezife v  ON v.id = ta.vezife_id
WHERE ta.donem_id = $1
ORDER BY ta.faktiki_gun DESC NULLS LAST, i.tam_adi;
```

**Gözlənilən nəticə:** ~3,338 sətir.

---

### 🔹 Sual 3: Layihə üzrə + büdcədən maliyyələşən işçilər

```sql
-- Layihəsi ilə birlikdə büdcədən maliyyələşən əməkdaşlar
SELECT 
  eh.fin,
  i.tam_adi                AS ad_soyad,
  i.cinsi,
  v.ad                     AS vezife,
  im.ad                    AS is_mekani,
  eh.struktur_bolme        AS layihe,
  mt.ad                    AS muqavile_tipi,
  eh.is_yeri               AS is_yeri_tipi,
  eh.budce_meblegi,
  eh.brut_eh
FROM payroll.emek_haqqi eh
JOIN hr.iscci i           ON i.fin = eh.fin
LEFT JOIN ref.vezife v    ON v.id = eh.vezife_id
LEFT JOIN ref.is_mekani im ON im.id = eh.is_mekani_id
LEFT JOIN hr.reyestr r    ON r.donem_id = eh.donem_id AND r.fin = eh.fin
LEFT JOIN ref.muqavile_tipi mt ON mt.id = r.muqavile_tipi_id
WHERE eh.donem_id = $1
  AND (
    eh.budce_meblegi > 0           -- Büdcədən maliyyələşən
    OR r.muqavile_tipi_id = 5      -- Layihə üzrə
  )
ORDER BY eh.struktur_bolme, i.tam_adi;
```

**Qeyd:** Bu sorğu işçinin layihəsi (struktur_bolme) və büdcə məbləğini birgə göstərir.

---

### 🔹 Sual 4: Kart hesablarının siyahısı

```sql
-- İşçilərin kart hesabları
SELECT 
  eh.fin,
  i.tam_adi          AS ad_soyad,
  i.cinsi,
  eh.bank_kodu,
  eh.hesab_nomresi   AS kart_hesabi,
  eh.is_yeri         AS is_yeri_tipi,
  eh.bankla_odenen,
  eh.kassa_meblegi
FROM payroll.emek_haqqi eh
JOIN hr.iscci i ON i.fin = eh.fin
WHERE eh.donem_id = $1
  AND (eh.bank_kodu IS NOT NULL OR eh.hesab_nomresi IS NOT NULL)
ORDER BY i.tam_adi;
```

---

### 🔹 Sual 5: Qadın işçilərin əmək haqqları

```sql
-- Qadın işçilər və hesablanmış əmək haqqları
SELECT 
  i.fin,
  i.tam_adi          AS ad_soyad,
  v.ad               AS vezife,
  im.ad              AS is_mekani,
  eh.is_yeri         AS is_yeri_tipi,
  eh.brut_eh         AS hesablanmis_eh,
  eh.gelir_vergisi,
  eh.sosial_sigorta,
  eh.tibbi_sigorta,
  eh.cemi_tutulmalar,
  eh.net_eh          AS verilen_eh
FROM payroll.emek_haqqi eh
JOIN hr.iscci i           ON i.fin = eh.fin
LEFT JOIN ref.vezife v    ON v.id = eh.vezife_id
LEFT JOIN ref.is_mekani im ON im.id = eh.is_mekani_id
WHERE eh.donem_id = $1
  AND i.cinsi = 'qadın'
ORDER BY eh.brut_eh DESC NULLS LAST, i.tam_adi;
```

---

### 🔹 Sual 6: Hər ay üzrə gəlir vergisindən azad məbləğlər

```sql
-- Vergidən azad olan məbləğlər və işçi sayı (aylar üzrə)
-- AZ Vergi Məcəlləsi: 200 AZN-dən az gəlir vergidən azad
SELECT 
  d.il,
  d.ay,
  d.ay_adi                          AS ay,
  COUNT(DISTINCT eh.fin)            AS isci_sayi,
  ROUND(SUM(eh.brut_eh), 2)         AS cemi_brut_eh,
  ROUND(SUM(
    CASE WHEN eh.brut_eh < 200 THEN eh.brut_eh ELSE 0 END
  ), 2)                             AS vergiden_azad_meblegh,
  COUNT(DISTINCT 
    CASE WHEN eh.gelir_vergisi = 0 OR eh.gelir_vergisi IS NULL 
         THEN eh.fin 
    END)                            AS azad_isci_sayi
FROM payroll.emek_haqqi eh
JOIN period.donem d ON d.id = eh.donem_id
WHERE d.il = $1                     -- 2026
GROUP BY d.il, d.ay, d.ay_adi
ORDER BY d.ay;
```

**Qeyd:** `$1 = 2026` — bütün ayları il üzrə gətirir.

---

### 🔹 Sual 7: İcbari tibbi sığortadan azad

```sql
-- Tibbi sığortadan azad məbləğlər (aylar üzrə)
SELECT 
  d.il,
  d.ay,
  d.ay_adi               AS ay,
  COUNT(DISTINCT 
    CASE WHEN eh.tibbi_sigorta = 0 OR eh.tibbi_sigorta IS NULL 
         THEN eh.fin 
    END)                  AS azad_isci_sayi,
  ROUND(SUM(
    CASE WHEN eh.tibbi_sigorta = 0 OR eh.tibbi_sigorta IS NULL 
         THEN eh.brut_eh ELSE 0 
    END), 2)              AS azad_meblegh
FROM payroll.emek_haqqi eh
JOIN period.donem d ON d.id = eh.donem_id
WHERE d.il = $1
GROUP BY d.il, d.ay, d.ay_adi
ORDER BY d.ay;
```

---

### 🔹 Sual 8: Sosial sığortadan azad

```sql
-- Sosial sığortadan azad məbləğlər (aylar üzrə)
SELECT 
  d.il,
  d.ay,
  d.ay_adi               AS ay,
  COUNT(DISTINCT 
    CASE WHEN eh.sosial_sigorta = 0 OR eh.sosial_sigorta IS NULL 
         THEN eh.fin 
    END)                  AS azad_isci_sayi,
  ROUND(SUM(
    CASE WHEN eh.sosial_sigorta = 0 OR eh.sosial_sigorta IS NULL 
         THEN eh.brut_eh ELSE 0 
    END), 2)              AS azad_meblegh
FROM payroll.emek_haqqi eh
JOIN period.donem d ON d.id = eh.donem_id
WHERE d.il = $1
GROUP BY d.il, d.ay, d.ay_adi
ORDER BY d.ay;
```

---

### 🔹 Sual 9: Maaşı 501-550 olan əməkdaşlar (qadınlar dahil)

```sql
-- Əmək haqqısı 501-550 olan əməkdaşlar — cəmi və qadınlar
WITH band AS (
  SELECT 
    eh.fin,
    i.tam_adi,
    i.cinsi,
    eh.brut_eh,
    eh.is_yeri
  FROM payroll.emek_haqqi eh
  JOIN hr.iscci i ON i.fin = eh.fin
  WHERE eh.donem_id = $1
    AND eh.brut_eh BETWEEN 501 AND 550
)
SELECT 
  COUNT(*)                                          AS cemi_isci,
  COUNT(*) FILTER (WHERE cinsi = 'qadın')           AS qadin_sayi,
  COUNT(*) FILTER (WHERE cinsi = 'kişi')            AS kisi_sayi,
  ROUND(AVG(brut_eh), 2)                            AS orta_eh,
  MIN(brut_eh)                                      AS min_eh,
  MAX(brut_eh)                                      AS max_eh
FROM band;
```

**Detallı versiyalar üçün:**

```sql
-- Detallı: hər işçi
SELECT 
  fin, tam_adi, cinsi, brut_eh, is_yeri
FROM band
ORDER BY brut_eh, tam_adi;
```

R funksiyası **iki çıxış** qaytaracaq: yığım (1 sətir) və detal (siyahı).

---

### 🔹 Sual 10: Aylıq işə qəbul olunanlar

```sql
-- Müəyyən aydan işə qəbul olunan əməkdaşlar
SELECT DISTINCT
  r.fin,
  i.tam_adi          AS ad_soyad,
  i.cinsi,
  v.ad               AS vezife,
  im.ad              AS is_mekani,
  r.ise_baslama_tarixi,
  r.muqavile_statusu,
  mt.ad              AS muqavile_tipi,
  r.ayliq_emek_haqqi AS muqavile_eh,
  eh.brut_eh         AS hesablanmis_eh
FROM hr.reyestr r
JOIN hr.iscci i ON i.fin = r.fin
LEFT JOIN ref.vezife v        ON v.id = r.vezife_id
LEFT JOIN ref.is_mekani im    ON im.id = r.is_mekani_id
LEFT JOIN ref.muqavile_tipi mt ON mt.id = r.muqavile_tipi_id
LEFT JOIN payroll.emek_haqqi eh 
  ON eh.donem_id = r.donem_id AND eh.fin = r.fin
JOIN period.donem d ON d.id = r.donem_id
WHERE d.il = $1                    -- il
  AND d.ay = $2                    -- ay (1-12)
  AND EXTRACT(YEAR FROM r.ise_baslama_tarixi) = d.il
  AND EXTRACT(MONTH FROM r.ise_baslama_tarixi) = d.ay
ORDER BY r.ise_baslama_tarixi, i.tam_adi;
```

**Default parametrlər:** $1=2026, $2=4 (Aprel)

---

## 4. R funksiyaları

`Offline_Agent/R/queries.R` faylının **sonuna** bu funksiyaları əlavə et:

```r
# ══════════════════════════════════════════════════════════════
#  KLİENT SUALLARI — 10 ədəd
#  (Direktor müavini Tariyel Talıbov tərəfindən sifariş edildi)
# ══════════════════════════════════════════════════════════════

# Sual 1: Əsas/Əlavə iş yeri
q_klient_01_is_yeri_tipi <- function(con, donem_id = 18) {
  sql <- "
    SELECT 
      eh.fin,
      i.tam_adi                AS ad_soyad,
      i.cinsi,
      v.ad                     AS vezife,
      im.ad                    AS is_mekani,
      eh.is_yeri               AS is_yeri_tipi,
      eh.struktur_bolme,
      eh.brut_eh
    FROM payroll.emek_haqqi eh
    JOIN hr.iscci i           ON i.fin = eh.fin
    LEFT JOIN ref.vezife v    ON v.id = eh.vezife_id
    LEFT JOIN ref.is_mekani im ON im.id = eh.is_mekani_id
    WHERE eh.donem_id = $1
    ORDER BY eh.is_yeri DESC, i.tam_adi;
  "
  DBI::dbGetQuery(con, sql, params = list(donem_id))
}

# Sual 2: Faktiki iş günü
q_klient_02_faktiki_gun <- function(con, donem_id = 18) {
  sql <- "
    SELECT 
      ta.fin,
      COALESCE(ta.tam_adi, i.tam_adi)  AS ad_soyad,
      i.cinsi,
      v.ad                              AS vezife,
      ta.faktiki_gun,
      ta.normativ_gun,
      ta.is_gunu_sayi                   AS planlasdirilmis_gun,
      ta.faktiki_saat,
      ta.normativ_saat,
      CASE 
        WHEN ta.normativ_gun > 0 
          THEN ROUND((ta.faktiki_gun::numeric / ta.normativ_gun) * 100, 1)
        ELSE NULL
      END AS faiz
    FROM hr.tabel_aylik ta
    JOIN hr.iscci i         ON i.fin = ta.fin
    LEFT JOIN ref.vezife v  ON v.id = ta.vezife_id
    WHERE ta.donem_id = $1
    ORDER BY ta.faktiki_gun DESC NULLS LAST, i.tam_adi;
  "
  DBI::dbGetQuery(con, sql, params = list(donem_id))
}

# Sual 3: Layihə + büdcədən maliyyələşən
q_klient_03_layihe_budce <- function(con, donem_id = 18) {
  sql <- "
    SELECT 
      eh.fin,
      i.tam_adi                AS ad_soyad,
      i.cinsi,
      v.ad                     AS vezife,
      im.ad                    AS is_mekani,
      eh.struktur_bolme        AS layihe,
      mt.ad                    AS muqavile_tipi,
      eh.is_yeri               AS is_yeri_tipi,
      eh.budce_meblegi,
      eh.brut_eh
    FROM payroll.emek_haqqi eh
    JOIN hr.iscci i           ON i.fin = eh.fin
    LEFT JOIN ref.vezife v    ON v.id = eh.vezife_id
    LEFT JOIN ref.is_mekani im ON im.id = eh.is_mekani_id
    LEFT JOIN hr.reyestr r    ON r.donem_id = eh.donem_id AND r.fin = eh.fin
    LEFT JOIN ref.muqavile_tipi mt ON mt.id = r.muqavile_tipi_id
    WHERE eh.donem_id = $1
      AND (eh.budce_meblegi > 0 OR r.muqavile_tipi_id = 5)
    ORDER BY eh.struktur_bolme NULLS LAST, i.tam_adi;
  "
  DBI::dbGetQuery(con, sql, params = list(donem_id))
}

# Sual 4: Kart hesabları
q_klient_04_kart_hesablari <- function(con, donem_id = 18) {
  sql <- "
    SELECT 
      eh.fin,
      i.tam_adi          AS ad_soyad,
      i.cinsi,
      eh.bank_kodu,
      eh.hesab_nomresi   AS kart_hesabi,
      eh.is_yeri         AS is_yeri_tipi,
      eh.bankla_odenen,
      eh.kassa_meblegi
    FROM payroll.emek_haqqi eh
    JOIN hr.iscci i ON i.fin = eh.fin
    WHERE eh.donem_id = $1
      AND (eh.bank_kodu IS NOT NULL OR eh.hesab_nomresi IS NOT NULL)
    ORDER BY i.tam_adi;
  "
  DBI::dbGetQuery(con, sql, params = list(donem_id))
}

# Sual 5: Qadın işçilərin əmək haqqları
q_klient_05_qadin_eh <- function(con, donem_id = 18) {
  sql <- "
    SELECT 
      i.fin,
      i.tam_adi          AS ad_soyad,
      v.ad               AS vezife,
      im.ad              AS is_mekani,
      eh.is_yeri         AS is_yeri_tipi,
      eh.brut_eh         AS hesablanmis_eh,
      eh.gelir_vergisi,
      eh.sosial_sigorta,
      eh.tibbi_sigorta,
      eh.cemi_tutulmalar,
      eh.net_eh          AS verilen_eh
    FROM payroll.emek_haqqi eh
    JOIN hr.iscci i           ON i.fin = eh.fin
    LEFT JOIN ref.vezife v    ON v.id = eh.vezife_id
    LEFT JOIN ref.is_mekani im ON im.id = eh.is_mekani_id
    WHERE eh.donem_id = $1
      AND i.cinsi = 'qadın'
    ORDER BY eh.brut_eh DESC NULLS LAST, i.tam_adi;
  "
  DBI::dbGetQuery(con, sql, params = list(donem_id))
}

# Sual 6: Vergidən azad məbləğlər (aylar üzrə)
q_klient_06_vergiden_azad <- function(con, il = 2026) {
  sql <- "
    SELECT 
      d.il,
      d.ay,
      d.ay_adi                          AS ay,
      COUNT(DISTINCT eh.fin)            AS isci_sayi,
      ROUND(SUM(eh.brut_eh)::numeric, 2)         AS cemi_brut_eh,
      ROUND(SUM(
        CASE WHEN eh.brut_eh < 200 THEN eh.brut_eh ELSE 0 END
      )::numeric, 2)                             AS vergiden_azad_meblegh,
      COUNT(DISTINCT 
        CASE WHEN eh.gelir_vergisi = 0 OR eh.gelir_vergisi IS NULL 
             THEN eh.fin 
        END)                            AS azad_isci_sayi
    FROM payroll.emek_haqqi eh
    JOIN period.donem d ON d.id = eh.donem_id
    WHERE d.il = $1
    GROUP BY d.il, d.ay, d.ay_adi
    ORDER BY d.ay;
  "
  DBI::dbGetQuery(con, sql, params = list(il))
}

# Sual 7: Tibbi sığortadan azad (aylar üzrə)
q_klient_07_tibbi_azad <- function(con, il = 2026) {
  sql <- "
    SELECT 
      d.il,
      d.ay,
      d.ay_adi               AS ay,
      COUNT(DISTINCT 
        CASE WHEN eh.tibbi_sigorta = 0 OR eh.tibbi_sigorta IS NULL 
             THEN eh.fin 
        END)                  AS azad_isci_sayi,
      ROUND(SUM(
        CASE WHEN eh.tibbi_sigorta = 0 OR eh.tibbi_sigorta IS NULL 
             THEN eh.brut_eh ELSE 0 
        END)::numeric, 2)     AS azad_meblegh,
      COUNT(DISTINCT eh.fin)  AS cemi_isci
    FROM payroll.emek_haqqi eh
    JOIN period.donem d ON d.id = eh.donem_id
    WHERE d.il = $1
    GROUP BY d.il, d.ay, d.ay_adi
    ORDER BY d.ay;
  "
  DBI::dbGetQuery(con, sql, params = list(il))
}

# Sual 8: Sosial sığortadan azad (aylar üzrə)
q_klient_08_sosial_azad <- function(con, il = 2026) {
  sql <- "
    SELECT 
      d.il,
      d.ay,
      d.ay_adi               AS ay,
      COUNT(DISTINCT 
        CASE WHEN eh.sosial_sigorta = 0 OR eh.sosial_sigorta IS NULL 
             THEN eh.fin 
        END)                  AS azad_isci_sayi,
      ROUND(SUM(
        CASE WHEN eh.sosial_sigorta = 0 OR eh.sosial_sigorta IS NULL 
             THEN eh.brut_eh ELSE 0 
        END)::numeric, 2)     AS azad_meblegh,
      COUNT(DISTINCT eh.fin)  AS cemi_isci
    FROM payroll.emek_haqqi eh
    JOIN period.donem d ON d.id = eh.donem_id
    WHERE d.il = $1
    GROUP BY d.il, d.ay, d.ay_adi
    ORDER BY d.ay;
  "
  DBI::dbGetQuery(con, sql, params = list(il))
}

# Sual 9: Maaşı 501-550 olan əməkdaşlar (qadınlar dahil)
q_klient_09_maas_501_550 <- function(con, donem_id = 18) {
  sql_yigim <- "
    WITH band AS (
      SELECT eh.fin, i.cinsi, eh.brut_eh
      FROM payroll.emek_haqqi eh
      JOIN hr.iscci i ON i.fin = eh.fin
      WHERE eh.donem_id = $1
        AND eh.brut_eh BETWEEN 501 AND 550
    )
    SELECT 
      COUNT(*)::int                                     AS cemi_isci,
      COUNT(*) FILTER (WHERE cinsi = 'qadın')::int      AS qadin_sayi,
      COUNT(*) FILTER (WHERE cinsi = 'kişi')::int       AS kisi_sayi,
      ROUND(AVG(brut_eh)::numeric, 2)                   AS orta_eh,
      MIN(brut_eh)                                      AS min_eh,
      MAX(brut_eh)                                      AS max_eh
    FROM band;
  "
  
  sql_detal <- "
    SELECT 
      eh.fin,
      i.tam_adi          AS ad_soyad,
      i.cinsi,
      v.ad               AS vezife,
      eh.is_yeri         AS is_yeri_tipi,
      eh.brut_eh
    FROM payroll.emek_haqqi eh
    JOIN hr.iscci i ON i.fin = eh.fin
    LEFT JOIN ref.vezife v ON v.id = eh.vezife_id
    WHERE eh.donem_id = $1
      AND eh.brut_eh BETWEEN 501 AND 550
    ORDER BY eh.brut_eh, i.tam_adi;
  "
  
  list(
    yigim = DBI::dbGetQuery(con, sql_yigim, params = list(donem_id)),
    detal = DBI::dbGetQuery(con, sql_detal, params = list(donem_id))
  )
}

# Sual 10: Aylıq işə qəbul olunanlar
q_klient_10_ise_qebul <- function(con, il = 2026, ay = 4) {
  sql <- "
    SELECT DISTINCT
      r.fin,
      i.tam_adi          AS ad_soyad,
      i.cinsi,
      v.ad               AS vezife,
      im.ad              AS is_mekani,
      r.ise_baslama_tarixi,
      r.muqavile_statusu,
      mt.ad              AS muqavile_tipi,
      r.ayliq_emek_haqqi AS muqavile_eh,
      eh.brut_eh         AS hesablanmis_eh
    FROM hr.reyestr r
    JOIN hr.iscci i ON i.fin = r.fin
    LEFT JOIN ref.vezife v        ON v.id = r.vezife_id
    LEFT JOIN ref.is_mekani im    ON im.id = r.is_mekani_id
    LEFT JOIN ref.muqavile_tipi mt ON mt.id = r.muqavile_tipi_id
    LEFT JOIN payroll.emek_haqqi eh 
      ON eh.donem_id = r.donem_id AND eh.fin = r.fin
    JOIN period.donem d ON d.id = r.donem_id
    WHERE d.il = $1
      AND d.ay = $2
      AND r.ise_baslama_tarixi IS NOT NULL
      AND EXTRACT(YEAR FROM r.ise_baslama_tarixi) = $1
      AND EXTRACT(MONTH FROM r.ise_baslama_tarixi) = $2
    ORDER BY r.ise_baslama_tarixi, i.tam_adi;
  "
  DBI::dbGetQuery(con, sql, params = list(il, ay))
}
```

---

## 5. UI inteqrasiyası

`Offline_Agent/app.R` faylında **yeni tab əlavə et** — "Klient sualları".

### 5.1. UI tərəfi (tab əlavəsi)

`navset_tab()` daxilində mövcud tab-lar arasında yeni tab əlavə et:

```r
# UI içində mövcud tab-ların yanında:

nav_panel(
  title = "Klient sualları",
  icon  = bsicons::bs_icon("clipboard2-data"),
  
  div(class = "page-content",
    h2("Klient tərəfindən sifariş edilmiş 10 sual"),
    p(class = "lede", 
      "Direktor müavini Tariyel Talıbov tərəfindən sifariş edilən sorğular. ",
      "Hər sorğu Aprel 2026 (donem_id=18) üçün hesablanır."),
    
    # Dövr seçimi
    fluidRow(
      column(6,
        selectInput("klient_donem", "Dövr seç:",
          choices = list(
            "Yanvar 2026"  = 15,
            "Fevral 2026"  = 16,
            "Mart 2026"    = 17,
            "Aprel 2026"   = 18
          ),
          selected = 18
        )
      ),
      column(6,
        selectInput("klient_il", "İl (aylar üzrə sorğular üçün):",
          choices = list("2026" = 2026),
          selected = 2026
        )
      )
    ),
    
    # 10 sual üçün accordion
    accordion(
      open = FALSE,
      id   = "klient_suallar",
      
      accordion_panel(
        title = "1. Əsas və ya əlavə iş yerlərində işləmə",
        actionButton("klient_q1_run", "▶ İcra et", class = "btn-primary"),
        DT::DTOutput("klient_q1_table")
      ),
      
      accordion_panel(
        title = "2. Faktiki iş günü",
        actionButton("klient_q2_run", "▶ İcra et", class = "btn-primary"),
        DT::DTOutput("klient_q2_table")
      ),
      
      accordion_panel(
        title = "3. Layihə + büdcədən maliyyələşən işçilər",
        actionButton("klient_q3_run", "▶ İcra et", class = "btn-primary"),
        DT::DTOutput("klient_q3_table")
      ),
      
      accordion_panel(
        title = "4. Kart hesablarının siyahısı",
        actionButton("klient_q4_run", "▶ İcra et", class = "btn-primary"),
        DT::DTOutput("klient_q4_table")
      ),
      
      accordion_panel(
        title = "5. Qadın işçilərin əmək haqqları",
        actionButton("klient_q5_run", "▶ İcra et", class = "btn-primary"),
        DT::DTOutput("klient_q5_table")
      ),
      
      accordion_panel(
        title = "6. Hər ay üzrə vergidən azad məbləğlər",
        actionButton("klient_q6_run", "▶ İcra et", class = "btn-primary"),
        DT::DTOutput("klient_q6_table")
      ),
      
      accordion_panel(
        title = "7. Tibbi sığortadan azad olan məbləğlər",
        actionButton("klient_q7_run", "▶ İcra et", class = "btn-primary"),
        DT::DTOutput("klient_q7_table")
      ),
      
      accordion_panel(
        title = "8. Sosial sığortadan azad olan məbləğlər",
        actionButton("klient_q8_run", "▶ İcra et", class = "btn-primary"),
        DT::DTOutput("klient_q8_table")
      ),
      
      accordion_panel(
        title = "9. Maaşı 501-550 olan əməkdaşlar",
        actionButton("klient_q9_run", "▶ İcra et", class = "btn-primary"),
        h4("Yığım"),
        DT::DTOutput("klient_q9_yigim"),
        h4("Detallı siyahı"),
        DT::DTOutput("klient_q9_detal")
      ),
      
      accordion_panel(
        title = "10. Aylıq işə qəbul olunanlar",
        numericInput("klient_q10_ay", "Ay:", value = 4, min = 1, max = 12),
        actionButton("klient_q10_run", "▶ İcra et", class = "btn-primary"),
        DT::DTOutput("klient_q10_table")
      )
    )
  )
)
```

### 5.2. Server tərəfi (observe + render)

`server <- function(input, output, session) { ... }` daxilində bu kodu **əlavə et**:

```r
  # ══════════════════════════════════════════
  #  KLİENT SUALLARI — handler-lər
  # ══════════════════════════════════════════
  
  # Cache reactive değerlər
  klient_donem_id <- reactive({ as.integer(input$klient_donem) })
  klient_il_val   <- reactive({ as.integer(input$klient_il) })
  
  # Helper: nəticəni DataTable-da göstər
  render_klient_dt <- function(data, output_name, title = "") {
    output[[output_name]] <- DT::renderDT({
      DT::datatable(
        data,
        options = list(
          pageLength = 25,
          scrollX = TRUE,
          dom = 'Bfrtip',
          buttons = c('copy', 'csv', 'excel', 'pdf'),
          language = list(
            search = "Axtar:",
            lengthMenu = "_MENU_ qeyd göstər",
            info = "_TOTAL_ qeyddən _START_-_END_",
            paginate = list(`next` = "Növbəti", previous = "Əvvəlki")
          )
        ),
        extensions = 'Buttons',
        rownames = FALSE,
        caption = title
      )
    })
  }
  
  # Sual 1
  observeEvent(input$klient_q1_run, {
    showNotification("⏳ Sorğu işləyir...", type = "message", duration = 2)
    res <- q_klient_01_is_yeri_tipi(con, klient_donem_id())
    render_klient_dt(res, "klient_q1_table", "Sual 1: Əsas/Əlavə iş yeri")
    showNotification(sprintf("✓ %d nəticə tapıldı", nrow(res)), type = "default")
  })
  
  # Sual 2
  observeEvent(input$klient_q2_run, {
    showNotification("⏳ Sorğu işləyir...", type = "message", duration = 2)
    res <- q_klient_02_faktiki_gun(con, klient_donem_id())
    render_klient_dt(res, "klient_q2_table", "Sual 2: Faktiki iş günü")
    showNotification(sprintf("✓ %d nəticə tapıldı", nrow(res)), type = "default")
  })
  
  # Sual 3
  observeEvent(input$klient_q3_run, {
    showNotification("⏳ Sorğu işləyir...", type = "message", duration = 2)
    res <- q_klient_03_layihe_budce(con, klient_donem_id())
    render_klient_dt(res, "klient_q3_table", "Sual 3: Layihə + büdcə")
    showNotification(sprintf("✓ %d nəticə tapıldı", nrow(res)), type = "default")
  })
  
  # Sual 4
  observeEvent(input$klient_q4_run, {
    res <- q_klient_04_kart_hesablari(con, klient_donem_id())
    render_klient_dt(res, "klient_q4_table", "Sual 4: Kart hesabları")
    showNotification(sprintf("✓ %d nəticə tapıldı", nrow(res)), type = "default")
  })
  
  # Sual 5
  observeEvent(input$klient_q5_run, {
    res <- q_klient_05_qadin_eh(con, klient_donem_id())
    render_klient_dt(res, "klient_q5_table", "Sual 5: Qadın əmək haqqları")
    showNotification(sprintf("✓ %d qadın işçi tapıldı", nrow(res)), type = "default")
  })
  
  # Sual 6
  observeEvent(input$klient_q6_run, {
    res <- q_klient_06_vergiden_azad(con, klient_il_val())
    render_klient_dt(res, "klient_q6_table", "Sual 6: Vergidən azad")
  })
  
  # Sual 7
  observeEvent(input$klient_q7_run, {
    res <- q_klient_07_tibbi_azad(con, klient_il_val())
    render_klient_dt(res, "klient_q7_table", "Sual 7: Tibbi sığortadan azad")
  })
  
  # Sual 8
  observeEvent(input$klient_q8_run, {
    res <- q_klient_08_sosial_azad(con, klient_il_val())
    render_klient_dt(res, "klient_q8_table", "Sual 8: Sosial sığortadan azad")
  })
  
  # Sual 9 — iki cədvəl
  observeEvent(input$klient_q9_run, {
    res <- q_klient_09_maas_501_550(con, klient_donem_id())
    render_klient_dt(res$yigim, "klient_q9_yigim", "Yığım")
    render_klient_dt(res$detal, "klient_q9_detal", "Detallı siyahı")
    showNotification(
      sprintf("✓ %d əməkdaş, %d qadın", res$yigim$cemi_isci, res$yigim$qadin_sayi),
      type = "default"
    )
  })
  
  # Sual 10
  observeEvent(input$klient_q10_run, {
    res <- q_klient_10_ise_qebul(con, klient_il_val(), input$klient_q10_ay)
    render_klient_dt(res, "klient_q10_table", "Sual 10: Aylıq işə qəbul")
    showNotification(sprintf("✓ %d yeni işçi", nrow(res)), type = "default")
  })
```

---

## 6. HTML sənəd

`~/Desktop/TTM_Claude_1/Klient_Suallari.html` faylını yarad. Bu, klient (idarə) üçün **rəsmi sənəd** olacaq.

```html
<!DOCTYPE html>
<html lang="az">
<head>
<meta charset="UTF-8">
<title>TTM_TAM · Klient sualları siyahısı</title>
<link href="https://fonts.googleapis.com/css2?family=Fraunces:ital,wght@0,400;1,400&family=Newsreader:wght@400;500&family=JetBrains+Mono:wght@500;600&display=swap" rel="stylesheet">
<style>
  :root {
    --gold: #C04A22; --cream: #FAF6EF; --paper: #FFFFFF;
    --ink: #1F2330; --soft: #5A6175; --rule: #D9CFB9;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    font-family: 'Newsreader', serif;
    background: var(--cream); color: var(--ink);
    line-height: 1.7; padding: 2rem;
  }
  .container { max-width: 980px; margin: 0 auto; }
  .cover {
    background: linear-gradient(180deg, var(--cream) 0%, #F2EBDD 100%);
    padding: 3rem 2.5rem; border-radius: 12px;
    border: 1px solid var(--rule); margin-bottom: 2rem;
  }
  .eyebrow {
    font-family: 'JetBrains Mono', monospace;
    font-size: 0.78rem; font-weight: 600;
    letter-spacing: 0.18em; text-transform: uppercase;
    color: var(--gold); margin-bottom: 1rem;
  }
  h1 {
    font-family: 'Fraunces', serif;
    font-size: 2.6rem; font-weight: 400;
    font-style: italic; line-height: 1.1;
  }
  h1 em { color: var(--gold); }
  .lede {
    font-size: 1.1rem; color: var(--soft);
    font-style: italic; margin-top: 1rem;
    max-width: 720px;
  }
  .question-card {
    background: var(--paper);
    border: 1px solid var(--rule);
    border-radius: 10px;
    padding: 1.8rem 2rem;
    margin-bottom: 1.5rem;
  }
  .question-num {
    font-family: 'JetBrains Mono', monospace;
    color: var(--gold); font-weight: 600;
    font-size: 0.85rem; letter-spacing: 0.1em;
  }
  h2 {
    font-family: 'Fraunces', serif;
    font-size: 1.4rem; font-weight: 500;
    margin: 0.4rem 0 1rem;
  }
  .question-meta {
    display: grid; grid-template-columns: 1fr 1fr; gap: 1rem;
    margin-top: 1rem; padding-top: 1rem;
    border-top: 1px solid var(--rule);
    font-size: 0.92rem;
  }
  .meta-label {
    font-family: 'JetBrains Mono', monospace;
    color: var(--soft); font-size: 0.78rem;
    text-transform: uppercase; letter-spacing: 0.08em;
    margin-bottom: 0.3rem;
  }
  .footer {
    text-align: center; color: var(--soft);
    font-family: 'JetBrains Mono', monospace;
    font-size: 0.82rem; padding: 2rem;
    margin-top: 2rem; border-top: 2px solid var(--ink);
  }
</style>
</head>
<body>
<div class="container">

  <div class="cover">
    <div class="eyebrow">ARTI · Təlim Texnologiyaları Mərkəzi · 2026</div>
    <h1>Klient <em>sualları</em></h1>
    <p class="lede">
      Direktor müavini tərəfindən sifariş edilən və Offline Agent-də 
      birbaşa cavablandırılan 10 analitik sorğu. Hər sual müvafiq 
      cədvəl və SQL ilə dəstəklənir.
    </p>
  </div>

  <!-- Sual 1 -->
  <div class="question-card">
    <div class="question-num">SUAL №1</div>
    <h2>Əsas və ya əlavə iş yerlərində işləmə</h2>
    <p>İşçilərin ad, soyad və FİN kodu əks olunmaqla əsas və ya əlavə iş yerlərində işləməsi.</p>
    <div class="question-meta">
      <div>
        <div class="meta-label">Mənbə</div>
        <code>payroll.emek_haqqi.is_yeri</code>
      </div>
      <div>
        <div class="meta-label">Filtr</div>
        Aprel 2026 (donem_id=18)
      </div>
    </div>
  </div>

  <!-- Sual 2 -->
  <div class="question-card">
    <div class="question-num">SUAL №2</div>
    <h2>Faktiki iş günü</h2>
    <p>İşçilərin ad, soyad və FİN kodu əks olunmaqla faktiki neçə gün işlədikləri.</p>
    <div class="question-meta">
      <div>
        <div class="meta-label">Mənbə</div>
        <code>hr.tabel_aylik.faktiki_gun</code>
      </div>
      <div>
        <div class="meta-label">Filtr</div>
        Aprel 2026
      </div>
    </div>
  </div>

  <!-- Sual 3 -->
  <div class="question-card">
    <div class="question-num">SUAL №3</div>
    <h2>Büdcədən maliyyələşən + layihə işçiləri</h2>
    <p>İşçilərin layihəsi ilə birlikdə ad, soyad və FİN kodu əks olunmaqla büdcədən maliyyələşən əməkdaşların siyahısı.</p>
    <div class="question-meta">
      <div>
        <div class="meta-label">Mənbə</div>
        <code>budce_meblegi > 0 OR muqavile_tipi_id = 5</code>
      </div>
      <div>
        <div class="meta-label">Filtr</div>
        Aprel 2026
      </div>
    </div>
  </div>

  <!-- Sual 4 -->
  <div class="question-card">
    <div class="question-num">SUAL №4</div>
    <h2>Kart hesablarının siyahısı</h2>
    <p>İşçilərin ad, soyad və FİN kodu əks olunmaqla kart hesablarının siyahısı.</p>
    <div class="question-meta">
      <div>
        <div class="meta-label">Mənbə</div>
        <code>bank_kodu, hesab_nomresi</code>
      </div>
      <div>
        <div class="meta-label">Filtr</div>
        Aprel 2026
      </div>
    </div>
  </div>

  <!-- Sual 5 -->
  <div class="question-card">
    <div class="question-num">SUAL №5</div>
    <h2>Qadın işçilərin əmək haqqları</h2>
    <p>Qadın işçilərin ad, soyad və FİN kodu əks olunmaqla hesablanmış əmək haqqları məlumatı.</p>
    <div class="question-meta">
      <div>
        <div class="meta-label">Mənbə</div>
        <code>iscci.cinsi = 'qadın'</code>
      </div>
      <div>
        <div class="meta-label">Filtr</div>
        Aprel 2026
      </div>
    </div>
  </div>

  <!-- Sual 6 -->
  <div class="question-card">
    <div class="question-num">SUAL №6</div>
    <h2>Hər ay üzrə vergidən azad məbləğlər</h2>
    <p>Hər ay üzrə gəlir vergisindən azad olan məbləğlər və işçilərin sayı.</p>
    <div class="question-meta">
      <div>
        <div class="meta-label">Hüquqi əsas</div>
        AZ Vergi Məcəlləsi 102.1
      </div>
      <div>
        <div class="meta-label">Filtr</div>
        2026 (12 ay)
      </div>
    </div>
  </div>

  <!-- Sual 7 -->
  <div class="question-card">
    <div class="question-num">SUAL №7</div>
    <h2>Tibbi sığortadan azad olan məbləğlər</h2>
    <p>İcbari tibbi sığortaya cəlb olmayan məbləğlərin cəmi və işçi sayı – aylar üzrə.</p>
    <div class="question-meta">
      <div>
        <div class="meta-label">Mənbə</div>
        <code>tibbi_sigorta = 0</code>
      </div>
      <div>
        <div class="meta-label">Filtr</div>
        2026 (12 ay)
      </div>
    </div>
  </div>

  <!-- Sual 8 -->
  <div class="question-card">
    <div class="question-num">SUAL №8</div>
    <h2>Sosial sığortadan azad olan məbləğlər</h2>
    <p>Məcburi sosial sığorta haqqına cəlb olmayan məbləğlərin cəmi və işçi sayı – aylar üzrə.</p>
    <div class="question-meta">
      <div>
        <div class="meta-label">Mənbə</div>
        <code>sosial_sigorta = 0</code>
      </div>
      <div>
        <div class="meta-label">Filtr</div>
        2026 (12 ay)
      </div>
    </div>
  </div>

  <!-- Sual 9 -->
  <div class="question-card">
    <div class="question-num">SUAL №9</div>
    <h2>Əmək haqqısı 501-550 olan əməkdaşlar</h2>
    <p>Əmək haqqısı 501-550 olan əməkdaşların sayı və bu əməkdaşlar içində qadınların sayı.</p>
    <div class="question-meta">
      <div>
        <div class="meta-label">Mənbə</div>
        <code>brut_eh BETWEEN 501 AND 550</code>
      </div>
      <div>
        <div class="meta-label">Filtr</div>
        Aprel 2026
      </div>
    </div>
  </div>

  <!-- Sual 10 -->
  <div class="question-card">
    <div class="question-num">SUAL №10</div>
    <h2>Aylıq işə qəbul olunanlar</h2>
    <p>Ay ərzində işə qəbul olmuş əməkdaşların siyahısı (ad, soyad, FİN kod) və hesablanmış əmək haqqları.</p>
    <div class="question-meta">
      <div>
        <div class="meta-label">Mənbə</div>
        <code>reyestr.ise_baslama_tarixi</code>
      </div>
      <div>
        <div class="meta-label">Filtr</div>
        İl + Ay (parametrik)
      </div>
    </div>
  </div>

  <div class="footer">
    Tariyel Talıbov · ARTI · 2026<br>
    Offline Agent · http://localhost:4570 · "Klient sualları" tab
  </div>

</div>
</body>
</html>
```

---

## 7. Test ssenarisi

Hər sualı **terminal-da** test et:

```bash
cd ~/Desktop/TTM_Claude_1

# Test 1
psql -d TTM_TAM_Claude -c "
SELECT eh.is_yeri, COUNT(*) 
FROM payroll.emek_haqqi eh 
WHERE donem_id=18 
GROUP BY eh.is_yeri;
"
# Gözlənilir: 'Əsas' və 'Əlavə' üçün sayılar

# Test 2
psql -d TTM_TAM_Claude -c "
SELECT COUNT(*) AS cemi, 
       AVG(faktiki_gun) AS orta 
FROM hr.tabel_aylik 
WHERE donem_id=18;
"

# Test 3
psql -d TTM_TAM_Claude -c "
SELECT COUNT(*) FROM payroll.emek_haqqi 
WHERE donem_id=18 AND budce_meblegi > 0;
"

# Test 9
psql -d TTM_TAM_Claude -c "
SELECT COUNT(*) FROM payroll.emek_haqqi 
WHERE donem_id=18 AND brut_eh BETWEEN 501 AND 550;
"
```

Sonra Offline Agent-i yenidən başlat:

```bash
# Köhnə proses öldür
lsof -ti:4570 | xargs kill -9 2>/dev/null

# Yenidən başlat
cd ~/Desktop/TTM_Claude_1/Offline_Agent
bash start.sh
```

Brauzerdə aç: `http://localhost:4570` → **"Klient sualları"** tab → 10 sualı bir-bir test et.

---

## 8. Yekun yoxlama

Tapşırıq tamamlandıqdan sonra **bunları yoxla**:

- [ ] `Offline_Agent/R/queries.R` faylına 10 yeni funksiya əlavə olunub
- [ ] `Offline_Agent/app.R` faylında "Klient sualları" tab var
- [ ] 10 accordion paneli işləyir
- [ ] Hər "▶ İcra et" düyməsi nəticə qaytarır
- [ ] DT cədvəlləri scroll-X dəstəkləyir
- [ ] Excel/PDF export işləyir
- [ ] `Klient_Suallari.html` yaradılıb
- [ ] Heç bir sintaksis xətası yoxdur (R-də `Rscript -e "source('Offline_Agent/app.R')"`)

### Test SQL-ləri:

```bash
# Sayğacları yoxla
psql -d TTM_TAM_Claude << 'EOF'
SELECT 'Sual 1' AS test, COUNT(*) AS netice FROM payroll.emek_haqqi WHERE donem_id=18
UNION ALL SELECT 'Sual 2', COUNT(*) FROM hr.tabel_aylik WHERE donem_id=18
UNION ALL SELECT 'Sual 3', COUNT(*) FROM payroll.emek_haqqi WHERE donem_id=18 AND budce_meblegi > 0
UNION ALL SELECT 'Sual 4', COUNT(*) FROM payroll.emek_haqqi WHERE donem_id=18 AND bank_kodu IS NOT NULL
UNION ALL SELECT 'Sual 5', COUNT(*) FROM payroll.emek_haqqi eh JOIN hr.iscci i ON i.fin=eh.fin WHERE eh.donem_id=18 AND i.cinsi='qadın'
UNION ALL SELECT 'Sual 9', COUNT(*) FROM payroll.emek_haqqi WHERE donem_id=18 AND brut_eh BETWEEN 501 AND 550;
EOF
```

---

## 9. Əlavə qeydlər

### Vergi Məcəlləsi 102.1 (Sual 6 üçün)

> Aylıq gəliri 200 manatdan az olan fiziki şəxslərin əmək haqqı vergidən azaddır.

Bu səbəbdən sual 6 SQL-də `eh.brut_eh < 200` filtri istifadə olunur.

### Performans

10 sorğunun hamısı **toplam <2 saniyə** icra olunmalıdır. Əgər hər hansı biri yavaşdırsa:

```sql
EXPLAIN ANALYZE SELECT ...
```

ilə yoxla və lazımdırsa `idx_*` indeksi əlavə et.

### Localization

Bütün UI mətnləri **Azərbaycan dilində** olmalıdır. Heç bir İngilis mətn UI-da görünməməlidir.

---

## 10. Gerçəkləşdirmə ardıcıllığı (Claude Code üçün)

Aşağıdakı **ardıcıllığı** izlə:

1. **Sxema yoxla** (Bölmə 2 SQL-ləri ilə)
2. **`queries.R`-ə 10 yeni funksiya əlavə et** (Bölmə 4)
3. **`app.R`-də yeni tab əlavə et** (Bölmə 5.1)
4. **Server tərəfini əlavə et** (Bölmə 5.2)
5. **`Klient_Suallari.html` yarad** (Bölmə 6)
6. **Sintaksis yoxla** (`Rscript -e "source('Offline_Agent/app.R')"`)
7. **Offline Agent-i yenidən başlat**
8. **Hər 10 sualı UI-də test et**
9. **Test SQL-lərini icra et və nəticələri müqayisə et**
10. **Yekun yoxlama siyahısını tamamla**

---

**Tariyel Talıbov · ARTI · 2026**
**Versiya:** 1.0 — Tam tapşırıq sənədi
