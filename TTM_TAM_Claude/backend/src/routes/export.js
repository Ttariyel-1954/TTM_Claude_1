/**
 * /api/export - Excel hesabatlarının export-u (ExcelJS)
 */
import { Router } from 'express';
import ExcelJS from 'exceljs';
import { query, queryOne } from '../config/database.js';

const router = Router();

// Köməkçi: gözəl başlıq stili
function styleHeader(row) {
  row.font = { name: 'Calibri', size: 13, bold: true, color: { argb: 'FFFFFFFF' } };
  row.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF0A2540' } };
  row.alignment = { vertical: 'middle', horizontal: 'center', wrapText: true };
  row.height = 28;
}

// Pul format
const AZN_FMT = '#,##0.00';

// ─── Aylıq əmək haqqı export ───
router.get('/payroll/:donem_id', async (req, res, next) => {
  try {
    const donem = await queryOne(`SELECT * FROM period.donem WHERE id = $1`, [req.params.donem_id]);
    if (!donem) return res.status(404).json({ error: 'Dövr tapılmadı' });

    const rows = await query(`
      SELECT eh.fin, i.tam_adi, v.ad AS vezife, im.ad AS struktur_bolme,
             eh.tarif_emek_haqqi, eh.is_gunu_sayi, eh.isledigi_gun,
             eh.brut_eh, eh.gelir_vergisi, eh.sosial_sigorta, eh.tibbi_sigorta,
             eh.cemi_tutulmalar, eh.net_eh, eh.bank_kodu, eh.hesab_nomresi
      FROM payroll.emek_haqqi eh
      LEFT JOIN hr.iscci i      ON i.fin = eh.fin
      LEFT JOIN ref.vezife v    ON v.id = eh.vezife_id
      LEFT JOIN ref.is_mekani im ON im.id = eh.is_mekani_id
      WHERE eh.donem_id = $1
      ORDER BY i.tam_adi
    `, [req.params.donem_id]);

    const wb = new ExcelJS.Workbook();
    wb.creator = 'TTM_TAM_Claude';
    wb.created = new Date();

    const ws = wb.addWorksheet(`${donem.ay_adi} ${donem.il}`);

    // Başlıq sətri
    ws.mergeCells('A1:O1');
    const title = ws.getCell('A1');
    title.value = `Əmək Haqqı Hesabatı — ${donem.ay_adi} ${donem.il}`;
    title.font = { name: 'Cambria', size: 18, bold: true, color: { argb: 'FF0A2540' } };
    title.alignment = { horizontal: 'center', vertical: 'middle' };
    ws.getRow(1).height = 36;

    // Sütun başlıqları
    ws.columns = [
      { header: 'FİN',                key: 'fin',              width: 10 },
      { header: 'Tam adı',            key: 'tam_adi',          width: 30 },
      { header: 'Vəzifə',             key: 'vezife',           width: 25 },
      { header: 'Struktur bölmə',     key: 'struktur_bolme',   width: 35 },
      { header: 'Tarif EH',           key: 'tarif_emek_haqqi', width: 14, style: { numFmt: AZN_FMT } },
      { header: 'İş günü',            key: 'is_gunu_sayi',     width: 10 },
      { header: 'İşlədiyi gün',       key: 'isledigi_gun',     width: 12 },
      { header: 'Brüt EH',            key: 'brut_eh',          width: 14, style: { numFmt: AZN_FMT } },
      { header: 'Gəlir vergisi',      key: 'gelir_vergisi',    width: 14, style: { numFmt: AZN_FMT } },
      { header: 'Sosial sığorta',     key: 'sosial_sigorta',   width: 14, style: { numFmt: AZN_FMT } },
      { header: 'Tibbi sığorta',      key: 'tibbi_sigorta',    width: 14, style: { numFmt: AZN_FMT } },
      { header: 'Cəmi tutulma',       key: 'cemi_tutulmalar',  width: 14, style: { numFmt: AZN_FMT } },
      { header: 'Net EH',             key: 'net_eh',           width: 14, style: { numFmt: AZN_FMT } },
      { header: 'Bank kodu',          key: 'bank_kodu',        width: 12 },
      { header: 'Hesab nömrəsi',      key: 'hesab_nomresi',    width: 24 },
    ];

    // Başlıq sətrini ikinci sətrə yerləşdir
    ws.spliceRows(1, 0, []); // boş sətir
    styleHeader(ws.getRow(2));

    rows.forEach(r => ws.addRow(r));

    // Yekun
    const tRow = ws.addRow({ tam_adi: 'YEKUN' });
    tRow.font = { bold: true, size: 13 };
    tRow.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFFAF7F2' } };
    ['brut_eh', 'gelir_vergisi', 'sosial_sigorta', 'tibbi_sigorta', 'cemi_tutulmalar', 'net_eh']
      .forEach(k => tRow.getCell(k).value = { formula: `SUM(${ws.getColumn(k).letter}3:${ws.getColumn(k).letter}${ws.rowCount - 1})` });

    // Çərçivə
    ws.eachRow((r) => r.eachCell((c) => c.border = {
      top:    { style: 'thin', color: { argb: 'FFE5E5E5' } },
      left:   { style: 'thin', color: { argb: 'FFE5E5E5' } },
      bottom: { style: 'thin', color: { argb: 'FFE5E5E5' } },
      right:  { style: 'thin', color: { argb: 'FFE5E5E5' } },
    }));

    res.setHeader('Content-Type', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    res.setHeader('Content-Disposition',
      `attachment; filename="emek_haqqi_${donem.il}_${String(donem.ay).padStart(2,'0')}.xlsx"`);
    await wb.xlsx.write(res);
    res.end();
  } catch (e) { next(e); }
});

// ─── Kvartal hesabatı export ───
router.get('/quarterly/:il/:kvartal', async (req, res, next) => {
  try {
    const { il, kvartal } = req.params;
    const xulase = await queryOne(`
      SELECT * FROM analytics.v_kvartal_hesabati WHERE il = $1 AND kvartal = $2
    `, [il, kvartal]);

    const aylar = await query(`
      SELECT * FROM analytics.v_ayliq_emek_haqqi
      WHERE il = $1 AND kvartal = $2 ORDER BY ay
    `, [il, kvartal]);

    const wb = new ExcelJS.Workbook();
    const ws = wb.addWorksheet(`Q${kvartal} ${il}`);

    ws.mergeCells('A1:H1');
    ws.getCell('A1').value = `Kvartal Hesabatı — Q${kvartal}/${il}`;
    ws.getCell('A1').font = { name: 'Cambria', size: 20, bold: true, color: { argb: 'FF0A2540' } };
    ws.getCell('A1').alignment = { horizontal: 'center' };
    ws.getRow(1).height = 40;

    ws.addRow([]);
    ws.addRow(['Ay', 'İşçi sayı', 'Brüt', 'Net', 'Vergi', 'Sosial', 'Tibbi', 'Cəmi tutulma']);
    styleHeader(ws.getRow(3));

    aylar.forEach(a => ws.addRow([
      a.ay_adi, a.iscci_sayi,
      Number(a.umumi_brut), Number(a.umumi_net),
      Number(a.umumi_vergi), Number(a.umumi_sosial),
      Number(a.umumi_tibbi), Number(a.umumi_tutulmalar),
    ]));

    if (xulase) {
      ws.addRow([]);
      const tot = ws.addRow([
        'KVARTAL CƏMİ', xulase.unik_iscci_sayi,
        Number(xulase.kvartal_brut), Number(xulase.kvartal_net),
        Number(xulase.kvartal_vergi), Number(xulase.kvartal_sosial),
        Number(xulase.kvartal_tibbi), Number(xulase.kvartal_tutulmalar),
      ]);
      tot.font = { bold: true, size: 13 };
      tot.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFFAF7F2' } };
    }

    [3, 4, 5, 6, 7, 8].forEach(i => ws.getColumn(i).numFmt = AZN_FMT);
    ws.columns.forEach(c => c.width = 18);

    res.setHeader('Content-Type', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    res.setHeader('Content-Disposition', `attachment; filename="kvartal_${il}_Q${kvartal}.xlsx"`);
    await wb.xlsx.write(res);
    res.end();
  } catch (e) { next(e); }
});

// ─── İşçi siyahısı export ───
router.get('/employees', async (req, res, next) => {
  try {
    const rows = await query(`SELECT * FROM analytics.v_iscci_xulasesi ORDER BY tam_adi`);
    const wb = new ExcelJS.Workbook();
    const ws = wb.addWorksheet('İşçilər');
    ws.columns = [
      { header: 'FİN',                  key: 'fin',                    width: 12 },
      { header: 'Tam adı',              key: 'tam_adi',                width: 32 },
      { header: 'Cinsi',                key: 'cinsi',                  width: 10 },
      { header: 'Doğum tarixi',         key: 'dogum_tarixi',           width: 14 },
      { header: 'Yaş',                  key: 'yas',                    width: 8 },
      { header: 'Aktiv dövr sayı',      key: 'aktiv_donem_sayi',       width: 14 },
      { header: 'İlk işə başlama',      key: 'ilk_ise_baslama',        width: 16 },
      { header: 'Müqavilə sayı',        key: 'muqavile_sayi',          width: 14 },
    ];
    styleHeader(ws.getRow(1));
    rows.forEach(r => ws.addRow(r));

    res.setHeader('Content-Type', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    res.setHeader('Content-Disposition', `attachment; filename="iscciler.xlsx"`);
    await wb.xlsx.write(res);
    res.end();
  } catch (e) { next(e); }
});

export default router;
