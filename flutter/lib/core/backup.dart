import 'dart:typed_data';

import 'hafalan.dart';
import 'logic.dart';
import 'plan.dart';
import 'quran_index.dart';
import 'xlsx.dart';

// Cadangan Excel: membuat, memeriksa, dan menggabungkan data. Formatnya sama dengan versi 4.2.

const _format = 'istiqomah-backup';
const _formatVersion = 4; // versi 2 menambah Agenda, versi 3 kategori, hitungan, dan keuangan, versi 4 jurnal, ayat, dan khatam
const appVersion = '7.0.1';
const _dayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min', 'Puasa']; // Puasa: hari puasa sunah
const _salatIds = ['subuh', 'dzuhur', 'ashar', 'maghrib', 'isya'];
const _date = 'yyyy-mm-dd';
const _amount = '#,##0.00;-#,##0.00;0.00';
const _blue = 'FF0000FF', _teal = 'FF0F6B78', _white = 'FFFFFFFF';
const _head = XStyle(bold: true, color: _white, fill: _teal);
// Nama di file memakai bahasa Indonesia supaya mudah dibaca di Excel.
const _txTypes = {'in': 'masuk', 'out': 'keluar', 'move': 'pindah', 'adjust': 'sesuaikan', 'debt': 'utang'};
const _wallets = {'cash': 'tunai', 'bank': 'bank', 'ewallet': 'digital', 'trading': 'trading', 'goal': 'target'};
const _debts = {'owe': 'utang', 'lend': 'piutang'};

typedef _Column = (String name, num width, String? format);
const _columns = <String, List<_Column>>{
  'Habit': [('id', 24, null), ('nama', 30, null), ('kelompok', 12, null), ('hari', 32, null), ('jam', 9, '@'), ('mulai', 13, _date), ('diarsipkan', 13, _date), ('target', 9, null), ('satuan', 12, null), ('langkah', 9, null), ('setelah', 24, null)],
  'Centang': [('tanggal', 13, _date), ('id_habit', 24, null), ('nama_habit', 30, null), ('kelompok', 12, null)],
  'Hitungan': [('tanggal', 13, _date), ('id_habit', 24, null), ('jumlah', 10, null)],
  'Kategori': [('id', 24, null), ('nama', 28, null), ('ikon', 12, null), ('warna', 8, null), ('sembunyi', 10, null)],
  'Udzur': [('tanggal', 13, _date)],
  'PnL': [('tanggal', 13, _date), ('jumlah', 16, _amount), ('catatan', 40, null)],
  'Agenda': [('id', 24, null), ('tanggal', 13, _date), ('judul', 40, null), ('jam', 9, '@'), ('selesai', 9, '@'), ('tempat', 28, null), ('teman', 32, null), ('hari', 24, null), ('sampai', 13, _date), ('ingatkan', 10, null)],
  'Tugas': [('id', 24, null), ('judul', 40, null), ('tenggat', 13, _date), ('jam', 9, '@'), ('kelompok', 14, null), ('penting', 9, null), ('langkah', 40, null), ('catatan', 50, null), ('ingatkan', 10, null), ('dibuat', 13, _date), ('selesai', 13, _date)],
  'Dompet': [('id', 24, null), ('nama', 28, null), ('jenis', 10, null), ('saldo_awal', 18, _amount), ('dibuat', 13, _date), ('pnl_awal', 14, _amount), ('target', 18, _amount), ('tenggat', 13, _date), ('arsip', 8, null)],
  'Transaksi': [('id', 24, null), ('tanggal', 13, _date), ('jenis', 12, null), ('jumlah', 18, _amount), ('dompet', 24, null), ('ke_dompet', 24, null), ('diterima', 18, _amount), ('kategori', 24, null), ('catatan', 36, null), ('id_utang', 24, null), ('arah', 8, null), ('bayar', 8, null), ('urutan', 18, '0')],
  'KategoriUang': [('id', 24, null), ('nama', 28, null), ('jenis', 10, null), ('ikon', 12, null), ('batas', 18, _amount), ('sembunyi', 10, null)],
  'Utang': [('id', 24, null), ('orang', 28, null), ('jenis', 10, null), ('jumlah', 18, _amount), ('tanggal', 13, _date), ('tenggat', 13, _date), ('catatan', 36, null)],
  'Jurnal': [('tanggal', 13, _date), ('suasana', 10, null), ('tulisan', 80, null)],
  'Ayat': [('surah', 8, null), ('ayat', 8, null), ('disimpan', 13, _date), ('catatan', 50, null)],
  'Qadha': [('jenis', 16, null), ('sisa', 9, null)],
  'Hafalan': [('id', 24, null), ('jenis', 10, null), ('surah', 8, null), ('halaman', 9, null), ('bagian', 8, null), ('dari_bagian', 12, null), ('ayat_awal', 11, '@'), ('ayat_akhir', 11, '@'), ('ditambah', 13, _date), ('tingkat', 8, null), ('ulang', 13, _date)],
  'Khatam': [('id', 24, null), ('mulai', 13, _date), ('tenggat', 13, _date), ('halaman_awal', 14, null), ('selesai', 13, _date)],
  'KhatamBaca': [('id_khatam', 24, null), ('tanggal', 13, _date), ('halaman', 10, null)],
};
const _newColumns = ['target', 'satuan', 'langkah']; // belum ada di sheet Habit sebelum versi 3
/// Kolom sejak 7.0. File yang lebih lama tidak punya kolom ini dan tetap terbaca.
const _laterColumns = {'Habit': ['setelah'], 'Agenda': ['selesai', 'tempat', 'teman', 'hari', 'sampai', 'ingatkan']};
const _taskReminders = {'auto': '', 'day': 'hari-h', 'off': 'tidak'};
const _guide = [
  'Cadangan Istiqomah',
  '',
  'File ini bisa dipulihkan lewat Pengaturan > Buka cadangan > Kembalikan data.',
  'Teks biru adalah data. Boleh diubah, asalkan formatnya tetap sama. Teks hitam adalah rumus atau keterangan.',
  'Jangan mengubah nama sheet, judul kolom, atau isi sheet Info.',
  '',
  'Info: versi format, waktu ekspor, dan mata uang.',
  'Habit: daftar habit. hari ditulis Sen,Sel,Rab,Kam,Jum,Sab,Min. jam ditulis HH:MM atau dikosongkan.',
  'Centang: satu baris untuk satu habit yang selesai pada satu tanggal.',
  'Udzur: satu baris untuk satu tanggal udzur.',
  'PnL: satu baris per tanggal. Untung ditulis positif, rugi ditulis negatif.',
  'Hitungan: jumlah untuk habit yang punya target, misalnya 5 dari 8 gelas.',
  'Kategori: kategori habit. Kolom kelompok di sheet Habit berisi id dari sini, atau salat.',
  'Dompet: jenisnya tunai, bank, digital, trading, atau target. pnl_awal adalah PnL yang sudah termasuk saldo awal dompet trading.',
  'Transaksi: jenisnya masuk, keluar, pindah, sesuaikan, atau utang. diterima adalah jumlah yang sampai di dompet tujuan.',
  'KategoriUang: kategori pemasukan dan pengeluaran beserta batas belanja per bulan. 0 berarti tanpa batas.',
  'Utang: uang yang kamu pinjam (utang) atau pinjamkan (piutang). Pembayarannya ada di sheet Transaksi.',
  'Jurnal: satu baris per tanggal. suasana diisi 1 (berat) sampai 5 (sangat baik), atau 0 jika tidak dipilih.',
  "Ayat: ayat Al-Qur'an yang disimpan beserta catatannya.",
  'Khatam dan KhatamBaca: target khatam, dan halaman terakhir yang dibaca pada setiap tanggal.',
  'Qadha: sisa salat dan puasa Ramadan yang perlu diganti. Hanya ada jika pernah diisi.',
  "Hafalan: surah atau bagian halaman yang dihafal. tingkat 0 sampai 4 menentukan jarak muraja'ah (1, 3, 7, 14, 30 hari). Hanya ada jika pernah diisi.",
  'Agenda: satu baris untuk satu jadwal. Tanggalnya boleh di masa depan. hari diisi jika berulang setiap pekan, misalnya Sen,Rab. ingatkan adalah menit sebelum mulai, atau -1 jika tidak diingatkan.',
  'Tugas: satu baris untuk satu tugas. langkah ditulis satu per baris, diawali [x] jika sudah. Hanya ada jika pernah diisi.',
  'Rekap: ringkasan otomatis. Tidak dibaca saat pemulihan. Ganti tahun di sel B1.',
  '',
  "Contoh baris Habit: ibadah-01 | Tilawah Al-Qur'an | ibadah | Sen,Sel,Rab,Kam,Jum,Sab,Min | 05:00 | 2026-12-01 | (kosong) | 1 | (kosong) | 1",
];

class BackupError implements Exception {
  const BackupError(this.message);
  final String message;
  @override
  String toString() => message;
}

String fileName(DateTime date) => 'istiqomah-cadangan-${dayKey(date)}-${pad2(date.hour)}${pad2(date.minute)}.xlsx';

/// Jumlah isi dan rentang tanggal, untuk layar Cadangan dan pratinjau.
Item summarize(Item data) {
  final log = data['log'] as Map;
  int size(String name) => switch (data[name]) { final Map<dynamic, dynamic> map => map.length, final List<dynamic> list => list.length, _ => 0 };
  final days = [
    for (final key in log.keys) if ((log[key] as List).isNotEmpty) key as String,
    ...(data['excused'] as Map).keys.cast<String>(),
    ...(data['pnl'] as Map).keys.cast<String>(),
  ]..sort();
  return {
    'habits': size('habits'),
    'checks': log.values.fold<int>(0, (sum, ids) => sum + (ids as List).length),
    for (final name in const ['excused', 'pnl', 'agenda', 'wallets', 'tx', 'journal', 'marks']) name: size(name),
    if (data['tasks'] != null) 'tasks': size('tasks'),
    'currency': data['currency'],
    'first': days.firstOrNull,
    'last': days.lastOrNull,
  };
}

String _isoLocal(DateTime date) {
  final offset = date.timeZoneOffset.inMinutes;
  return '${dayKey(date)}T${pad2(date.hour)}:${pad2(date.minute)}:${pad2(date.second)}${offset < 0 ? '-' : '+'}${pad2(offset.abs() ~/ 60)}:${pad2(offset.abs() % 60)}';
}

/// Teks kosong ditulis sebagai sel kosong.
Object? _filled(Object? value) => value == '' ? null : value;
DateTime? _day(Object? key) => key == null || key == '' ? null : fromKey(key as String);
List<MapEntry<String, dynamic>> _byKey(Object? map) => (map! as Map).cast<String, dynamic>().entries.toList()..sort((a, b) => a.key.compareTo(b.key));
String? _yes(Object? value) => value == true ? 'ya' : null;

/// Membuat isi file .xlsx.
Uint8List writeBackup(Item data, DateTime date) {
  final sheets = <XSheet>[
    XSheet('Petunjuk', const [110], [
      for (final (i, line) in _guide.indexed)
        if (line.isEmpty) const [] else [XCell(line, i == 0 ? const XStyle(bold: true, size: 14, color: _teal, wrap: true) : const XStyle(wrap: true))],
    ]),
  ];
  void table(String name, List<_Column> columns, Iterable<List<Object?>> rows, {String? color = _blue}) {
    final styles = [for (final (_, _, format) in columns) XStyle(color: color, format: format)];
    sheets.add(XSheet(
      name,
      [for (final (_, width, _) in columns) width],
      [
        [for (final (title, _, _) in columns) XCell(title, _head)],
        for (final row in rows) [for (final (i, value) in row.indexed) value == null ? null : XCell(value, styles[i])],
      ],
      frozenRows: 1,
      columns: styles,
    ));
  }

  void sheet(String name, Iterable<List<Object?>> rows) => table(name, _columns[name]!, rows);
  List<Item> items(String name) => (data[name] as List).cast<Item>();

  table('Info', const [('kunci', 20, null), ('nilai', 30, null)], [
    ['format', _format],
    ['versi_format', _formatVersion],
    ['versi_aplikasi', appVersion],
    ['diekspor_pada', _isoLocal(date)],
    ['mata_uang', data['currency']],
  ], color: null);
  final habits = items('habits');
  String dayList(Item habit) => habit['days'] == null ? '' :  ((habit['days'] as List).cast<num>().toList()..sort()).map((day) => _dayNames[day.toInt() - 1]).join(',');
  sheet('Habit', [
    for (final habit in habits)
      [habit['id'], habit['title'], habit['group'], dayList(habit), _filled(habit['time']), _day(habit['created']), _day(habit['archived']), habit['target'] ?? 1, _filled(habit['unit']), habit['step'] ?? 1, _filled(habit['after'])],
  ]);
  final byId = {for (final habit in habits) habit['id']: habit};
  final checks = [
    for (final MapEntry(:key, :value) in _byKey(data['log']))
      for (final id in value as List)
        if (byId[id] case final habit?) (key, habit),
  ];
  sheet('Centang', [for (final (key, habit) in checks) [_day(key), habit['id'], habit['title'], habit['group']]]);
  sheet('Hitungan', [
    for (final MapEntry(:key, :value) in _byKey(data['counts']))
      for (final count in (value as Map).entries)
        if (byId.containsKey(count.key)) [_day(key), count.key, count.value],
  ]);
  sheet('Kategori', [for (final item in items('categories')) [item['id'], item['name'], item['icon'], item['tone'], _yes(item['hidden'])]]);
  sheet('Udzur', [for (final item in _byKey(data['excused'])) [_day(item.key)]]);
  sheet('PnL', [for (final MapEntry(:key, :value) in _byKey(data['pnl'])) [_day(key), value['amount'], _filled(value['note'])]]);
  sheet('Agenda', [for (final item in items('agenda')) [item['id'], _day(item['date']), item['title'], _filled(item['time']), _filled(item['end']), _filled(item['place']), _filled(friendsOf(item).join(', ')), _filled(dayList(item)), _day(item['until']), item['remind']]]);
  if (data['tasks'] != null) {
    sheet('Tugas', [
      for (final item in items('tasks'))
        [
          item['id'], item['title'], _day(item['due']), _filled(item['time']), _filled(item['group']), _yes(item['star']),
          _filled([for (final step in ((item['steps'] ?? const <dynamic>[]) as List)) '[${step['done'] == true ? 'x' : ' '}] ${step['text']}'].join('\n')),
          _filled(item['note']), _filled(_taskReminders[item['remind'] ?? 'auto']), _day(item['created']), _day(item['done']),
        ],
    ]);
  }
  sheet('Dompet', [
    for (final item in items('wallets'))
      [item['id'], item['name'], _wallets[item['kind']], item['start'], _day(item['created']), item['counted'], item['target'], _day(item['due']), _yes(item['archived'])],
  ]);
  final tx = sorted((data['tx'] as Item).entries, (a, b) {
    final order = (a.value['date'] as String).compareTo(b.value['date'] as String);
    return order != 0 ? order : (a.value['at'] as num).compareTo(b.value['at'] as num);
  });
  sheet('Transaksi', [
    for (final MapEntry(key: id, value: item) in tx)
      [id, _day(item['date']), _txTypes[item['type']], item['amount'], _filled(item['wallet']), item['to'], item['received'], item['category'], _filled(item['note']), item['debt'], item['dir'], _yes(item['pay']), item['at']],
  ]);
  sheet('KategoriUang', [for (final item in items('moneyCats')) [item['id'], item['name'], _txTypes[item['type']], item['icon'], item['limit'], _yes(item['hidden'])]]);
  sheet('Utang', [for (final item in items('debts')) [item['id'], item['person'], _debts[item['kind']], item['amount'], _day(item['date']), _day(item['due']), _filled(item['note'])]]);
  sheet('Jurnal', [for (final MapEntry(:key, :value) in _byKey(data['journal'])) [_day(key), value['mood'], _filled(value['text'])]]);
  sheet('Ayat', [for (final item in items('marks')) [item['surah'], item['ayat'], _day(item['date']), _filled(item['note'])]]);
  if (data['hafalan'] != null) {
    sheet('Hafalan', [
      for (final item in items('hafalan'))
        [item['id'], item['kind'] == 'surah' ? 'surah' : 'halaman', item['surah'], item['page'], item['part'], item['parts'], item['from'], item['to'], _day(item['added']), item['step'], _day(item['due'])],
    ]);
  }
  if (data['qadha'] != null) sheet('Qadha', [for (final MapEntry(:key, :value) in ((data['qadha'] ?? const <String, dynamic>{}) as Map).entries) [qadhaNames[key], value]]);
  sheet('Khatam', [for (final item in items('khatams')) [item['id'], _day(item['start']), _day(item['due']), item['from'], _day(item['end'])]]);
  sheet('KhatamBaca', [
    for (final item in items('khatams'))
      for (final MapEntry(:key, :value) in _byKey(item['log'])) [item['id'], _day(key), value],
  ]);
  sheets.add(_recap(data, date.year, checks, tx));
  return writeXlsx(sheets);
}

XSheet _recap(Item data, int year, List<(String, Item)> checks, List<MapEntry<String, dynamic>> tx) {
  const titles = ['bulan', 'salat selesai', 'ibadah selesai', 'habit lain selesai', 'hari udzur', 'hari untung', 'hari rugi', 'total PnL', 'pemasukan', 'pengeluaran'];
  XStyle style(int column, {bool bold = false}) => XStyle(bold: bold, format: column >= 7 ? '#,##0.00;-#,##0.00;-' : null);
  final rows = <List<XCell?>>[
    [const XCell('Tahun', XStyle()), XCell(year, const XStyle(color: _blue)), const XCell('ubah sel biru untuk melihat tahun lain', XStyle())],
    const [],
    [for (final title in titles) XCell(title, _head)],
  ];
  final totals = List<num>.filled(9, 0);
  for (var month = 1; month <= 12; month++) {
    final r = month + 3, prefix = '$year-${pad2(month)}';
    String within(String column) => '$column,">="&\$A$r,$column,"<"&EDATE(\$A$r,1)';
    final centang = within(r'Centang!$A:$A'), udzur = within(r'Udzur!$A:$A'), pnl = within(r'PnL!$A:$A'), transaksi = within(r'Transaksi!$B:$B');
    final groups = [for (final (key, habit) in checks) if (key.startsWith(prefix)) habit['group']];
    final amounts = [for (final MapEntry(:key, :value) in (data['pnl'] as Item).entries) if (key.startsWith(prefix)) value['amount'] as num];
    num sum(String type) => tx.map((entry) => entry.value).where((item) => item['type'] == type && (item['date'] as String).startsWith(prefix)).fold(0, (sum, item) => sum + (item['amount'] as num));
    // Hasil ikut disimpan supaya angka terlihat di aplikasi yang tidak menghitung rumus.
    final cells = <(String, num)>[
      ('COUNTIFS($centang,Centang!\$D:\$D,"salat")', groups.where((group) => group == 'salat').length),
      ('COUNTIFS($centang,Centang!\$D:\$D,"ibadah")', groups.where((group) => group == 'ibadah').length),
      ('COUNTIFS($centang,Centang!\$D:\$D,"<>salat",Centang!\$D:\$D,"<>ibadah")', groups.where((group) => group != 'salat' && group != 'ibadah').length),
      ('COUNTIFS($udzur)', (data['excused'] as Item).keys.where((key) => key.startsWith(prefix)).length),
      ('COUNTIFS($pnl,PnL!\$B:\$B,">0")', amounts.where((amount) => amount > 0).length),
      ('COUNTIFS($pnl,PnL!\$B:\$B,"<0")', amounts.where((amount) => amount < 0).length),
      ('SUMIFS(PnL!\$B:\$B,$pnl)', amounts.fold(0, (sum, amount) => sum + amount)),
      for (final type in const ['in', 'out']) ('SUMIFS(Transaksi!\$D:\$D,$transaksi,Transaksi!\$C:\$C,"${_txTypes[type]}")', sum(type)),
    ];
    for (final (i, (_, result)) in cells.indexed) {
      totals[i] += result;
    }
    rows.add([
      XCell(XFormula('DATE(\$B\$1,$month,1)', DateTime(year, month)), const XStyle(format: 'mmm yyyy')),
      for (final (i, (formula, result)) in cells.indexed) XCell(XFormula(formula, result), style(i + 1)),
    ]);
  }
  rows.add([
    const XCell('Total', XStyle(bold: true)),
    for (final (i, result) in totals.indexed) XCell(XFormula('SUM(${columnName(i + 1)}4:${columnName(i + 1)}15)', result), style(i + 1, bold: true)),
  ]);
  return XSheet('Rekap', List.filled(10, 16), rows, frozenRows: 3, frozenColumns: 1);
}

/// Satu baris sheet beserta cara membacanya. Setiap kesalahan menyebut nama sheet dan nomor baris.
class _Row {
  _Row(this.sheet, this.line, this._cells, this._at, this._limit);
  final String sheet, _limit;
  final int line;
  final Map<int, Object> _cells;
  final Map<String, int> _at;

  Never fail(String message) => throw BackupError('Sheet $sheet baris $line: $message');

  Object value(String column) {
    final raw = _at[column] == null ? null : _cells[_at[column]];
    return raw is String ? raw.trim() : raw ?? '';
  }

  /// Excel bisa menyimpan tanggal dan jam sebagai angka hari sejak 30-12-1899.
  static DateTime _serial(num value) => DateTime.utc(1899, 12, 30).add(Duration(minutes: jsRound(value * 1440).toInt()));

  String date(String column, {bool future = false}) {
    final raw = value(column);
    final key = raw is num && raw.abs() < 3e6 ? dayKey(_serial(raw)) : '$raw';
    final parsed = RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(key) ? DateTime.tryParse('${key}T00:00Z') : null;
    if (parsed == null || dayKey(parsed) != key) fail('$column tidak terbaca. Tulis seperti 2026-12-14.');
    if (key.compareTo(_limit) > 0 && !future) fail('$column tidak boleh setelah hari ini.');
    return key;
  }

  String optionalDate(String column) => value(column) == '' ? '' : date(column, future: true);

  String time([String column = 'jam']) {
    final raw = value(column);
    final text = raw is num && raw.abs() < 3e6 ? '${pad2(_serial(raw).hour)}:${pad2(_serial(raw).minute)}' : '$raw';
    if (text.isNotEmpty && !RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(text)) fail('$column tidak terbaca. Tulis seperti 04:15.');
    return text;
  }

  String text(String column, int max, {bool required = true}) {
    final result = '${value(column)}';
    if ((required && result.isEmpty) || result.length > max) fail('$column harus ${required ? '1 sampai' : 'paling banyak'} $max huruf.');
    return result;
  }

  num number(String column, {num min = 0, num max = 1e13, num? empty}) {
    final raw = value(column);
    if (raw == '' && empty != null) return empty;
    final result = raw is num ? raw : num.tryParse('$raw');
    if (result == null || !(result >= min && result <= max)) fail('$column tidak terbaca. Isi dengan angka.');
    return cents(result);
  }

  int whole(String column, {num min = 0, num max = 1e13, num? empty}) {
    final result = number(column, min: min, max: max, empty: empty);
    return result is int ? result : fail('$column harus bilangan bulat.');
  }

  String option(String column, Map<String, String> names) =>
      names.entries.where((entry) => entry.value == value(column)).firstOrNull?.key ?? fail('$column harus salah satu dari ${names.values.join(', ')}.');

  bool flag(String column) => value(column) == 'ya';

  String unique(Set<String> seen, String id) => id.isNotEmpty && seen.add(id) ? id : fail('id kosong atau dipakai dua kali.');

  String known(String column, Set<String> list, String other) {
    final id = '${value(column)}';
    return list.contains(id) ? id : fail('$column ${id.isEmpty ? 'kosong' : id} tidak ada di sheet $other.');
  }
}

/// Memeriksa seluruh file. Melempar BackupError pada kesalahan pertama, jadi tidak ada data yang setengah terbaca.
({Item data, String exportedAt}) readBackup(Uint8List bytes, DateTime today) {
  const foreign = BackupError('File ini bukan cadangan Istiqomah. Pilih file yang namanya diawali istiqomah-cadangan.');
  final Map<String, Map<int, Map<int, Object>>> book;
  try {
    book = readXlsx(bytes);
  } catch (_) {
    throw foreign;
  }
  final info = {for (final row in book['Info']?.values ?? const <Map<int, Object>>[]) '${row[0] ?? ''}'.trim(): row[1]};
  if (info['format'] != _format) throw foreign;
  final version = num.tryParse('${info['versi_format']}');
  if (version == null || version > _formatVersion) throw const BackupError('File ini dibuat oleh versi Istiqomah yang lebih baru. Perbarui aplikasi lalu coba lagi.');
  final currency = info['mata_uang'];
  if (currency is! String || !const ['USD', 'IDR', 'USC'].contains(currency)) throw const BackupError('Sheet Info: mata_uang harus USD, IDR, atau USC.');

  final limit = dayKey(today);
  void each(String name, void Function(_Row row) read) {
    final sheet = book[name];
    if (sheet == null) throw BackupError('Sheet $name tidak ditemukan di file ini.');
    final at = {for (final MapEntry(:key, :value) in (sheet[0] ?? const <int, Object>{}).entries) '$value'.trim(): key};
    final columns = [for (final (column, _, _) in _columns[name]!) if (version >= 3 || name != 'Habit' || !_newColumns.contains(column)) if (at.containsKey(column) || !(_laterColumns[name] ?? const []).contains(column)) column];
    for (final column in columns) {
      if (!at.containsKey(column)) throw BackupError('Sheet $name: kolom $column tidak ditemukan.');
    }
    for (final line in sheet.keys.where((line) => line > 0).toList()..sort()) {
      final row = _Row(name, line + 1, sheet[line]!, at, limit);
      if (columns.any((column) => row.value(column) != '')) read(row);
    }
  }

  List<int> weekdays(_Row row) {
    final days = {for (final name in '${row.value('hari')}'.split(',')) if (name.isNotEmpty) _dayNames.indexOf(name.trim()) + 1};
    if (days.contains(0)) row.fail('hari tidak terbaca. Tulis seperti Sen,Kam.');
    return days.toList()..sort();
  }

  final habits = <dynamic>[], agenda = <dynamic>[];
  final log = <String, dynamic>{}, excused = <String, dynamic>{}, pnl = <String, dynamic>{};
  final data = <String, dynamic>{'habits': habits, 'log': log, 'excused': excused, 'pnl': pnl, 'currency': currency, 'agenda': agenda};
  final ids = <String>{};
  var groups = {'ibadah', 'sehat'};
  if (version >= 3) {
    groups = {};
    final categories = data['categories'] = <dynamic>[];
    each('Kategori', (row) => categories.add({'id': row.unique(groups, row.text('id', 60)), 'name': row.text('nama', 30), 'icon': row.text('ikon', 20), 'tone': row.number('warna', min: 1, max: 8), 'hidden': row.flag('sembunyi')}));
    if (!groups.contains('ibadah')) throw const BackupError('Sheet Kategori: baris ibadah tidak ditemukan.');
  }
  each('Habit', (row) {
    final id = '${row.value('id')}', title = '${row.value('nama')}', group = '${row.value('kelompok')}';
    if (id.isEmpty) row.fail('id kosong.');
    if (ids.contains(id)) row.fail('id $id dipakai dua kali.');
    if (title.isEmpty || title.length > 60) row.fail('nama harus 1 sampai 60 huruf.');
    final salat = _salatIds.contains(id);
    if (!(salat ? group == 'salat' : groups.contains(group))) row.fail('kelompok tidak sesuai. Isi dengan salat atau id dari sheet Kategori.');
    final days = weekdays(row);
    if (days.isEmpty) row.fail('hari tidak terbaca. Tulis seperti Sen,Kam.');
    final created = row.date('mulai');
    final archived = row.value('diarsipkan') == '' ? null : row.date('diarsipkan');
    if (archived != null && archived.compareTo(created) < 0) row.fail('diarsipkan tidak boleh sebelum mulai.');
    if (archived != null && salat) row.fail('salat 5 waktu tidak bisa diarsipkan.');
    ids.add(id);
    final target = row.number('target', min: 1, max: 100000, empty: 1);
    habits.add(<String, dynamic>{
      'id': id,
      'title': title,
      'group': group,
      'days': days,
      'time': row.time(),
      'created': created,
      'archived': archived,
      if (target > 1) ...{'target': target, 'unit': row.text('satuan', 12, required: false), 'step': row.number('langkah', min: 1, max: target, empty: 1)},
      if (row.value('setelah') != '') 'after': row.text('setelah', 40),
    });
  });
  for (final id in _salatIds) {
    if (!ids.contains(id)) throw BackupError('Sheet Habit: baris $id tidak ditemukan.');
  }
  each('Centang', (row) {
    final key = row.date('tanggal'), id = row.known('id_habit', ids, 'Habit');
    final done = log.putIfAbsent(key, () => <dynamic>[]) as List;
    if (!done.contains(id)) done.add(id);
  });
  each('Udzur', (row) => excused[row.date('tanggal')] = true);
  each('PnL', (row) {
    final key = row.date('tanggal');
    if (pnl.containsKey(key)) row.fail('tanggal $key dipakai dua kali.');
    final raw = row.value('jumlah');
    num? amount = raw is num ? raw : null;
    if (raw is String) {
      final match = RegExp(r'^([-−+]?)(.*)$').firstMatch(raw);
      final size = match == null ? null : parseAmount(match[2]!, currency);
      if (size != null) amount = match![1]!.isEmpty || match[1] == '+' ? size : -size;
    }
    if (amount == null || amount.abs() > 1e12) row.fail('jumlah tidak terbaca. Isi dengan angka.');
    final note = '${row.value('catatan')}';
    if (note.length > 200) row.fail('catatan maksimal 200 huruf.');
    pnl[key] = <String, dynamic>{'amount': cents(amount), 'note': note};
  });
  // File versi 1 belum punya agenda.
  final agendaIds = <String>{};
  if (version >= 2) {
    each('Agenda', (row) {
      final id = row.unique(agendaIds, '${row.value('id')}'), title = '${row.value('judul')}';
      if (title.isEmpty || title.length > 80) row.fail('judul harus 1 sampai 80 huruf.');
      agenda.add(<String, dynamic>{'id': id, 'date': row.date('tanggal', future: true), 'title': title,
        'time': row.time(),
        if (row.value('selesai') != '') 'end': row.time('selesai'),
        if (row.value('tempat') != '') 'place': row.text('tempat', 80),
        if (row.value('teman') != '') 'friends': [for (final name in row.text('teman', 400).split(',')) if (name.trim().isNotEmpty) name.trim()],
        if (weekdays(row) case final days when days.isNotEmpty && !days.contains(fastDay)) 'days': days,
        if (row.value('sampai') != '') 'until': row.date('sampai', future: true),
        if (row.value('ingatkan') != '') 'remind': row.whole('ingatkan', min: -1, max: 1440),
      });
    });
  }
  if (version >= 3) _readMoney(data, each, ids);
  if (version >= 4) _readFaith(data, each);
  if (book['Hafalan'] != null) {
    final hafalan = data['hafalan'] = <dynamic>[], seen = <String>{};
    each('Hafalan', (row) {
      final surah = row.value('jenis') == 'surah';
      String verse(String column) => RegExp(r'^\d{1,3}:\d{1,3}$').hasMatch('${row.value(column)}') ? '${row.value(column)}' : row.fail('$column harus seperti 2:255.');
      hafalan.add(<String, dynamic>{
        'id': row.unique(seen, row.text('id', 60)),
        'kind': row.option('jenis', const {'surah': 'surah', 'page': 'halaman'}),
        'surah': surah ? row.whole('surah', min: 1, max: 114) : null,
        'page': surah ? null : row.whole('halaman', min: 1, max: 604),
        'part': row.whole('bagian', min: 1, max: 4, empty: 1),
        'parts': row.whole('dari_bagian', min: 1, max: 4, empty: 1),
        'from': verse('ayat_awal'),
        'to': verse('ayat_akhir'),
        'added': row.date('ditambah'),
        'step': row.whole('tingkat', max: reviewGaps.length - 1, empty: 0),
        'due': row.date('ulang', future: true),
      });
    });
  }
  if (book['Tugas'] != null) {
    final tasks = data['tasks'] = <dynamic>[], seen = <String>{};
    each('Tugas', (row) {
      tasks.add(<String, dynamic>{
        'id': row.unique(seen, row.text('id', 60)),
        'title': row.text('judul', 80),
        'due': row.optionalDate('tenggat'),
        'time': row.time(),
        'group': row.text('kelompok', 30, required: false),
        'star': row.flag('penting'),
        'steps': [
          for (final line in row.text('langkah', 5000, required: false).split('\n'))
            if (line.replaceFirst(RegExp(r'^\s*\[[ x]?\]'), '').trim() case final text when text.isNotEmpty) <String, dynamic>{'text': text, 'done': line.trimLeft().startsWith('[x]')},
        ],
        'note': row.text('catatan', 2000, required: false),
        'remind': row.option('ingatkan', _taskReminders),
        'created': row.date('dibuat'),
        'done': row.value('selesai') == '' ? null : row.date('selesai'),
      });
    });
  }
  // Sheet Qadha baru ada sejak 5.1, jadi file lama tanpa sheet ini tetap terbaca.
  if (book['Qadha'] != null) {
    final qadha = data['qadha'] = <String, dynamic>{};
    each('Qadha', (row) => qadha[row.option('jenis', qadhaNames)] = row.whole('sisa', max: 100000, empty: 0));
  }
  return (data: data, exportedAt: '${info['diekspor_pada'] ?? ''}');
}

typedef _Each = void Function(String name, void Function(_Row row) read);

void _readMoney(Item data, _Each each, Set<String> habits) {
  final walletIds = <String>{}, cats = <String>{}, debtIds = <String>{}, txIds = <String>{};
  final counts = data['counts'] = <String, dynamic>{};
  final wallets = data['wallets'] = <dynamic>[];
  final tx = data['tx'] = <String, dynamic>{};
  final moneyCats = data['moneyCats'] = <dynamic>[];
  final debts = data['debts'] = <dynamic>[];
  each('Hitungan', (row) {
    final id = row.known('id_habit', habits, 'Habit');
    (counts.putIfAbsent(row.date('tanggal'), () => <String, dynamic>{}) as Map)[id] = row.number('jumlah', min: 1, max: 100000);
  });
  each('Dompet', (row) {
    final kind = row.option('jenis', _wallets);
    wallets.add(<String, dynamic>{
      'id': row.unique(walletIds, row.text('id', 60)),
      'name': row.text('nama', 40),
      'kind': kind,
      'start': row.number('saldo_awal', min: -1e13),
      'created': row.date('dibuat'),
      'archived': row.flag('arsip'),
      if (kind == 'trading') 'counted': row.number('pnl_awal', min: -1e13, empty: 0),
      if (kind == 'goal') ...{'target': row.number('target', min: 1), 'due': row.optionalDate('tenggat')},
    });
  });
  each('KategoriUang', (row) {
    moneyCats.add(<String, dynamic>{
      'id': row.unique(cats, row.text('id', 60)),
      'name': row.text('nama', 40),
      'type': row.option('jenis', const {'in': 'masuk', 'out': 'keluar'}),
      'icon': row.text('ikon', 20),
      'limit': row.number('batas', empty: 0),
      'hidden': row.flag('sembunyi'),
    });
  });
  each('Utang', (row) {
    debts.add(<String, dynamic>{
      'id': row.unique(debtIds, row.text('id', 60)),
      'person': row.text('orang', 40),
      'kind': row.option('jenis', _debts),
      'amount': row.number('jumlah', min: 0.01),
      'date': row.date('tanggal'),
      'due': row.optionalDate('tenggat'),
      'note': row.text('catatan', 200, required: false),
    });
  });
  each('Transaksi', (row) {
    final type = row.option('jenis', _txTypes);
    final id = row.unique(txIds, row.text('id', 60));
    tx[id] = <String, dynamic>{
      'type': type,
      'date': row.date('tanggal'),
      'amount': row.number('jumlah', min: type == 'adjust' ? -1e13 : 0.01),
      'wallet': type == 'debt' && row.value('dompet') == '' ? '' : row.known('dompet', walletIds, 'Dompet'),
      'note': row.text('catatan', 200, required: false),
      'at': row.number('urutan', empty: 0),
      if (type == 'in' || type == 'out') 'category': row.known('kategori', cats, 'KategoriUang'),
      if (type == 'move') ...{'to': row.known('ke_dompet', walletIds, 'Dompet'), 'received': row.number('diterima', min: 0.01)},
      if (type == 'debt') ...{'debt': row.known('id_utang', debtIds, 'Utang'), 'dir': row.number('arah', min: -1, max: 1) < 0 ? -1 : 1, 'pay': row.flag('bayar')},
    };
  });
}

void _readFaith(Item data, _Each each) {
  final markIds = <String>{}, khatamIds = <String>{};
  final journal = data['journal'] = <String, dynamic>{};
  final marks = data['marks'] = <dynamic>[];
  final khatams = data['khatams'] = <dynamic>[];
  each('Jurnal', (row) {
    final key = row.date('tanggal');
    if (journal.containsKey(key)) row.fail('tanggal $key dipakai dua kali.');
    journal[key] = <String, dynamic>{'mood': row.whole('suasana', max: 5, empty: 0), 'text': row.text('tulisan', 5000, required: false)};
  });
  each('Ayat', (row) {
    final surah = row.whole('surah', min: 1, max: 114);
    final ayat = row.whole('ayat', min: 1, max: surahs[surah - 1].count);
    marks.add(<String, dynamic>{'id': row.unique(markIds, '$surah:$ayat'), 'surah': surah, 'ayat': ayat, 'date': row.date('disimpan'), 'note': row.text('catatan', 1000, required: false)});
  });
  each('Khatam', (row) {
    khatams.add(<String, dynamic>{
      'id': row.unique(khatamIds, row.text('id', 60)),
      'start': row.date('mulai'),
      'due': row.date('tenggat', future: true),
      'from': row.whole('halaman_awal', max: 603, empty: 0),
      'log': <String, dynamic>{},
      'end': row.value('selesai') == '' ? null : row.date('selesai'),
    });
  });
  each('KhatamBaca', (row) {
    final id = '${row.value('id_khatam')}';
    final khatam = khatams.where((item) => item['id'] == id).firstOrNull ?? row.fail('id_khatam tidak ada di sheet Khatam.');
    khatam['log'][row.date('tanggal')] = row.whole('halaman', max: 604);
  });
}

/// Menggabungkan file ke data HP. Jika ada yang sama, versi HP dipertahankan.
Item mergeBackup(Item phone, Item file) {
  List<Item> list(Item data, String name) => ((data[name] ?? const <dynamic>[]) as List).cast<Item>();
  Item map(Item data, String name) => (data[name] ?? <String, dynamic>{}) as Item;
  bool hasPnl(Item data) => map(data, 'pnl').isNotEmpty || list(data, 'wallets').any((wallet) => wallet['kind'] == 'trading');
  if (hasPnl(phone) && hasPnl(file) && phone['currency'] != file['currency']) {
    throw BackupError('Mata uang berbeda: HP memakai ${phone['currency']}, file memakai ${file['currency']}. Samakan dulu, atau pilih Ganti semua.');
  }
  bool own(String name, Object? id) => list(phone, name).any((item) => item['id'] == id);
  List<Item> union(String name) => [...list(phone, name), for (final item in list(file, name)) if (!own(name, item['id'])) item];
  Item spread(String name) => {...map(file, name), ...map(phone, name)};
  final fromFile = {for (final habit in list(file, 'habits')) habit['id']: habit};
  final log = {...map(phone, 'log')};
  map(file, 'log').forEach((key, ids) => log[key] = <dynamic>{...?log[key] as List?, ...ids as List}.toList());
  final counts = {...map(phone, 'counts')};
  map(file, 'counts').forEach((key, day) => counts[key] = <String, dynamic>{...day as Map<String, dynamic>, ...?counts[key] as Map<String, dynamic>?});
  // PnL hanya boleh masuk ke satu dompet Trading, jadi yang dari file diarsipkan jika HP sudah punya.
  final hasTrading = list(phone, 'wallets').any((wallet) => wallet['kind'] == 'trading' && wallet['archived'] != true);
  // Hanya satu target khatam yang berjalan.
  final hasKhatam = list(phone, 'khatams').any((item) => item['end'] == null);
  String lastRead(Item khatam) => ((khatam['log'] as Map).keys.cast<String>().toList()..sort()).lastOrNull ?? khatam['start'] as String;
  String earliest(String a, String? b) => b != null && b.compareTo(a) < 0 ? b : a;
  return {
    'counts': counts,
    'categories': union('categories'),
    'wallets': [for (final wallet in union('wallets')) hasTrading && wallet['kind'] == 'trading' && !own('wallets', wallet['id']) ? {...wallet, 'archived': true} : wallet],
    'tx': spread('tx'),
    'moneyCats': union('moneyCats'),
    'debts': union('debts'),
    'journal': spread('journal'),
    'marks': union('marks'),
    'khatams': [for (final item in union('khatams')) hasKhatam && item['end'] == null && !own('khatams', item['id']) ? {...item, 'end': lastRead(item)} : item],
    'habits': [
      // Tanggal mulai memakai yang paling awal, supaya riwayat dari file ikut dihitung.
      for (final habit in list(phone, 'habits')) {...habit, 'created': earliest(habit['created'] as String, fromFile[habit['id']]?['created'] as String?)},
      for (final habit in list(file, 'habits')) if (!own('habits', habit['id'])) habit,
    ],
    'log': log,
    'excused': spread('excused'),
    'pnl': spread('pnl'),
    'currency': hasPnl(phone) ? phone['currency'] : file['currency'],
    'agenda': union('agenda'),
    if (phone['qadha'] != null || file['qadha'] != null) 'qadha': spread('qadha'),
    if (phone['hafalan'] != null || file['hafalan'] != null) 'hafalan': union('hafalan'),
    if (phone['tasks'] != null || file['tasks'] != null) 'tasks': union('tasks'),
  };
}
