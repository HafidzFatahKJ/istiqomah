import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:istiqomah/core/xlsx.dart';

void main() {
  test('teks, tanggal, dan rumus terbaca sama setelah ditulis', () {
    const blue = XStyle(color: 'FF0000FF'), date = XStyle(color: 'FF0000FF', format: 'yyyy-mm-dd'), head = XStyle(bold: true, color: 'FFFFFFFF', fill: 'FF0F6B78');
    final bytes = writeXlsx([
      XSheet('Petunjuk', [110], [[const XCell('Cadangan <Istiqomah> & "uji"\nbaris dua', XStyle(bold: true, size: 14, wrap: true))]]),
      XSheet('PnL', [13, 16, 40], [
        [for (final h in ['tanggal', 'jumlah', 'catatan']) XCell(h, head)],
        [XCell(DateTime(2026, 12, 14), date), const XCell(-7.25, blue), const XCell('=1+1 😀 اللّٰه', blue)],
        [XCell(DateTime(2026, 2, 28), date), const XCell(12.5, blue), null],
      ], frozenRows: 1, columns: const [date, blue, blue]),
      XSheet('Rekap', [16, 16], [
        [const XCell('Tahun', XStyle()), const XCell(2026, blue)],
        [XCell(XFormula(r'DATE($B$1,12,1)', DateTime(2026, 12, 1)), const XStyle(format: 'mmm yyyy')), const XCell(XFormula(r'SUMIFS(PnL!$B:$B,PnL!$A:$A,">="&$A2,PnL!$A:$A,"<"&EDATE($A2,1))', -7.25), XStyle(format: '#,##0.00;-#,##0.00;-'))],
      ], frozenRows: 1, frozenColumns: 1),
    ]);
    final path = Platform.environment['XLSX_OUT'];
    if (path != null) File(path).writeAsBytesSync(bytes);
    final book = readXlsx(bytes);
    expect(book['Petunjuk']![0]![0], 'Cadangan <Istiqomah> & "uji"\nbaris dua');
    expect(book['PnL']![1], {0: toSerial(DateTime(2026, 12, 14)), 1: -7.25, 2: '=1+1 😀 اللّٰه'});
    expect(book['Rekap']![1]![1], -7.25);
  });

  test('cadangan dari versi 4.2 terbaca', () {
    final book = readXlsx(File('../docs/contoh-cadangan-istiqomah.xlsx').readAsBytesSync());
    expect(book['Info']![1], {0: 'format', 1: 'istiqomah-backup'});
    expect(book['Ayat']![1]!.values, containsAll([2, 255, 'Hafalkan pekan ini']));
    expect(book.length, 18);
  });
}
