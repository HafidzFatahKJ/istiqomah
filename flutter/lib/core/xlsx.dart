import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Pembaca dan penulis .xlsx kecil: hanya yang dibutuhkan cadangan Istiqomah.
class XStyle {
  const XStyle({this.bold = false, this.size = 10, this.color, this.fill, this.format, this.wrap = false});
  final bool bold, wrap;
  final num size;
  final String? color, fill, format;

  XStyle copy({bool? bold, String? color, String? fill, String? format}) =>
      XStyle(bold: bold ?? this.bold, size: size, color: color ?? this.color, fill: fill ?? this.fill, format: format ?? this.format, wrap: wrap);

  @override
  bool operator ==(Object other) => other is XStyle && other._key == _key;
  @override
  int get hashCode => _key.hashCode;
  Object get _key => (bold, size, color, fill, format, wrap);
}

/// Rumus beserta hasilnya, supaya angka tetap terlihat di aplikasi yang tidak menghitung rumus.
class XFormula {
  const XFormula(this.text, this.result);
  final String text;
  final Object result;
}

class XCell {
  const XCell(this.value, this.style);
  final Object? value; // String, num, DateTime (tanggal), XFormula, atau null
  final XStyle style;
}

class XSheet {
  XSheet(this.name, this.widths, this.rows, {this.frozenRows = 0, this.frozenColumns = 0, List<XStyle>? columns}) : columns = columns ?? const [];
  final String name;
  final List<num> widths;
  final List<List<XCell?>> rows;
  final int frozenRows, frozenColumns;
  final List<XStyle> columns; // gaya untuk baris yang nanti ditambahkan pengguna
}

String columnName(int index) => index < 26 ? String.fromCharCode(65 + index) : columnName(index ~/ 26 - 1) + columnName(index % 26);

int toSerial(DateTime date) => DateTime.utc(date.year, date.month, date.day).difference(DateTime.utc(1899, 12, 30)).inDays;

/// Karakter kontrol tidak boleh ada di XML.
String _escape(String text) => const HtmlEscape(HtmlEscapeMode.element).convert(text.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\uFFFE\uFFFF]'), '')).replaceAll('\r', '&#13;');
String _attribute(String text) => const HtmlEscape(HtmlEscapeMode.attribute).convert(text);

Uint8List writeXlsx(List<XSheet> sheets) {
  final styles = <XStyle>[const XStyle()];
  int styleId(XStyle style) {
    final found = styles.indexOf(style);
    if (found >= 0) return found;
    styles.add(style);
    return styles.length - 1;
  }

  String cell(XCell item, String ref) {
    final s = styleId(item.style);
    final value = item.value;
    return switch (value) {
      null => '<c r="$ref" s="$s"/>',
      num() => '<c r="$ref" s="$s"><v>$value</v></c>',
      DateTime() => '<c r="$ref" s="$s"><v>${toSerial(value)}</v></c>',
      XFormula() => '<c r="$ref" s="$s"><f>${_escape(value.text)}</f><v>${value.result is DateTime ? toSerial(value.result as DateTime) : value.result}</v></c>',
      _ => '<c r="$ref" s="$s" t="inlineStr"><is><t xml:space="preserve">${_escape('$value')}</t></is></c>',
    };
  }

  const head = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';
  const main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  const office = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  const package = 'http://schemas.openxmlformats.org/package/2006';
  final files = <String, String>{};
  for (final (index, sheet) in sheets.indexed) {
    final xml = StringBuffer('$head<worksheet xmlns="$main"><sheetViews><sheetView workbookViewId="0"${index == 0 ? ' tabSelected="1"' : ''}>');
    final (x, y) = (sheet.frozenColumns, sheet.frozenRows);
    if (x > 0 || y > 0) {
      xml.write('<pane${x > 0 ? ' xSplit="$x"' : ''}${y > 0 ? ' ySplit="$y"' : ''} topLeftCell="${columnName(x)}${y + 1}" activePane="${x > 0 && y > 0 ? 'bottomRight' : y > 0 ? 'bottomLeft' : 'topRight'}" state="frozen"/>');
    }
    xml.write('</sheetView></sheetViews><cols>');
    for (final (i, width) in sheet.widths.indexed) {
      xml.write('<col min="${i + 1}" max="${i + 1}" width="$width" customWidth="1"${i < sheet.columns.length ? ' style="${styleId(sheet.columns[i])}"' : ''}/>');
    }
    xml.write('</cols><sheetData>');
    for (final (r, row) in sheet.rows.indexed) {
      if (row.isEmpty) continue;
      xml.write('<row r="${r + 1}">');
      for (final (c, item) in row.indexed) {
        if (item != null) xml.write(cell(item, '${columnName(c)}${r + 1}'));
      }
      xml.write('</row>');
    }
    xml.write('</sheetData></worksheet>');
    files['xl/worksheets/sheet${index + 1}.xml'] = '$xml';
  }

  final formats = {for (final style in styles) ?style.format}.toList();
  final fonts = StringBuffer(), fills = StringBuffer(), xfs = StringBuffer();
  for (final (i, style) in styles.indexed) {
    fonts.write('<font>${style.bold ? '<b/>' : ''}<sz val="${style.size}"/>${style.color == null ? '' : '<color rgb="${style.color}"/>'}<name val="Arial"/><family val="2"/></font>');
    fills.write(style.fill == null ? '<fill><patternFill patternType="none"/></fill>' : '<fill><patternFill patternType="solid"><fgColor rgb="${style.fill}"/><bgColor indexed="64"/></patternFill></fill>');
    final format = style.format == null ? 0 : 164 + formats.indexOf(style.format!);
    // Dua isian pertama sudah dipesan oleh Excel, jadi isian gaya dimulai dari 2.
    xfs.write('<xf numFmtId="$format" fontId="$i" fillId="${i + 2}" borderId="0" xfId="0" applyNumberFormat="1" applyFont="1" applyFill="1"${style.wrap ? ' applyAlignment="1"><alignment wrapText="1" vertical="top"/></xf>' : '/>'}');
  }
  files['xl/styles.xml'] = '$head<styleSheet xmlns="$main">'
      '${formats.isEmpty ? '' : '<numFmts count="${formats.length}">${[for (final (i, f) in formats.indexed) '<numFmt numFmtId="${164 + i}" formatCode="${_attribute(f)}"/>'].join()}</numFmts>'}'
      '<fonts count="${styles.length}">$fonts</fonts><fills count="${styles.length + 2}"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill>$fills</fills>'
      '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
      '<cellXfs count="${styles.length}">$xfs</cellXfs><cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>';
  files['xl/workbook.xml'] = '$head<workbook xmlns="$main" xmlns:r="$office"><bookViews><workbookView/></bookViews><sheets>${[for (final (i, s) in sheets.indexed) '<sheet name="${_attribute(s.name)}" sheetId="${i + 1}" r:id="rId${i + 1}"/>'].join()}</sheets><calcPr calcId="191029" fullCalcOnLoad="1"/></workbook>';
  files['xl/_rels/workbook.xml.rels'] = '$head<Relationships xmlns="$package/relationships">${[for (var i = 1; i <= sheets.length; i++) '<Relationship Id="rId$i" Type="$office/worksheet" Target="worksheets/sheet$i.xml"/>'].join()}<Relationship Id="rId${sheets.length + 1}" Type="$office/styles" Target="styles.xml"/></Relationships>';
  files['_rels/.rels'] = '$head<Relationships xmlns="$package/relationships"><Relationship Id="rId1" Type="$office/officeDocument" Target="xl/workbook.xml"/></Relationships>';
  const type = 'application/vnd.openxmlformats-officedocument.spreadsheetml';
  files['[Content_Types].xml'] = '$head<Types xmlns="$package/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="$type.sheet.main+xml"/><Override PartName="/xl/styles.xml" ContentType="$type.styles+xml"/>${[for (var i = 1; i <= sheets.length; i++) '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="$type.worksheet+xml"/>'].join()}</Types>';

  final archive = Archive();
  for (final name in ['[Content_Types].xml', ...files.keys.where((name) => name != '[Content_Types].xml')]) {
    archive.addFile(ArchiveFile.bytes(name, utf8.encode(files[name]!)));
  }
  return ZipEncoder().encodeBytes(archive);
}

/// Isi setiap sheet: baris (mulai 0) ke kolom (mulai 0) ke nilai. Tanggal terbaca sebagai angka hari Excel.
Map<String, Map<int, Map<int, Object>>> readXlsx(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  XmlDocument? open(String path) {
    final file = archive.findFile(path);
    return file == null ? null : XmlDocument.parse(utf8.decode(file.content as List<int>));
  }

  // Teks fonetik (rPh) bukan bagian dari isi sel.
  String textOf(XmlElement item) => item.descendantElements.where((e) => e.localName == 't' && e.parentElement?.localName != 'rPh').map((e) => e.innerText).join();
  final shared = [for (final item in open('xl/sharedStrings.xml')?.rootElement.childElements.where((e) => e.localName == 'si') ?? const <XmlElement>[]) textOf(item)];
  final book = open('xl/workbook.xml');
  final links = open('xl/_rels/workbook.xml.rels');
  if (book == null || links == null) throw const FormatException('bukan file Excel');
  final targets = {for (final link in links.rootElement.childElements) link.getAttribute('Id'): link.getAttribute('Target')!};
  final result = <String, Map<int, Map<int, Object>>>{};
  for (final sheet in book.descendantElements.where((e) => e.localName == 'sheet')) {
    final id = sheet.attributes.firstWhere((a) => a.localName == 'id').value;
    final target = targets[id]!;
    final rows = result[sheet.getAttribute('name')!] = {};
    final page = open(target.startsWith('/') ? target.substring(1) : 'xl/$target');
    var r = -1;
    for (final row in page?.descendantElements.where((e) => e.localName == 'row') ?? const <XmlElement>[]) {
      r = int.tryParse(row.getAttribute('r') ?? '')?.let((n) => n - 1) ?? r + 1;
      var c = -1;
      for (final cell in row.childElements.where((e) => e.localName == 'c')) {
        final ref = cell.getAttribute('r');
        c = ref == null ? c + 1 : ref.codeUnits.takeWhile((u) => u >= 65).fold(0, (sum, u) => sum * 26 + u - 64) - 1;
        final raw = cell.childElements.where((e) => e.localName == 'v').firstOrNull?.innerText;
        final Object? value = switch (cell.getAttribute('t')) {
          's' => raw == null ? null : shared[int.parse(raw)],
          'inlineStr' => textOf(cell),
          'str' || 'e' => raw,
          'b' => raw == '1',
          _ => raw == null ? null : num.tryParse(raw),
        };
        if (value != null) (rows[r] ??= {})[c] = value;
      }
    }
  }
  return result;
}

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);
}
