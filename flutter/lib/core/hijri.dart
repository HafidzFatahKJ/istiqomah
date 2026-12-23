import 'hijri_table.dart';
import 'logic.dart';

// Kalender Hijriah (Umm al-Qura) dihitung di HP, tanpa internet.
// shift: koreksi hari dari pengguna, karena penetapan Kemenag bisa berbeda sehari.

const hijriMonths = ['Muharam', 'Safar', 'Rabiulawal', 'Rabiulakhir', 'Jumadilawal', 'Jumadilakhir', 'Rajab', 'Syakban', 'Ramadan', 'Syawal', 'Zulkaidah', 'Zulhijah'];

typedef Hijri = ({int day, int month, int year});

/// Hari pertama setiap bulan, dihitung dari 1-1-1970.
final _starts = () {
  final starts = [hijriFirstDay];
  for (final unit in hijriLengths.codeUnits) {
    starts.add(starts.last + 29 + unit - 48);
  }
  return starts;
}();

/// Tabelnya mencakup 1900 sampai 2119. Di luar itu dipakai bulan paling ujung.
Hijri toHijri(DateTime date, [int shift = 0]) {
  final day = (DateTime.utc(date.year, date.month, date.day + shift).millisecondsSinceEpoch / 86400000).floor();
  var low = 0, high = _starts.length - 1;
  while (low < high) {
    final middle = (low + high + 1) ~/ 2;
    _starts[middle] <= day ? low = middle : high = middle - 1;
  }
  return (day: day - _starts[low] + 1, month: low % 12 + 1, year: hijriFirstYear + low ~/ 12);
}

String hijriText(DateTime date, [int shift = 0]) {
  final (:day, :month, :year) = toHijri(date, shift);
  return '$day ${hijriMonths[month - 1]} $year H';
}

/// Tanggal Masehi dari hari pertama bulan Hijriah yang memuat tanggal ini.
DateTime hijriMonthStart(DateTime date, [int shift = 0]) => addDays(date, 1 - toHijri(date, shift).day);

/// Kotak kalender satu bulan Hijriah, mulai Senin. null = kotak kosong.
List<DateTime?> hijriCells(DateTime start, [int shift = 0]) {
  final month = toHijri(start, shift).month;
  return [...List.filled(start.weekday - 1, null), for (var day = start; toHijri(day, shift).month == month; day = addDays(day, 1)) day];
}

const _events = {
  '1-1': 'Tahun Baru Hijriah', '1-9': 'Tasua', '1-10': 'Asyura', '3-12': 'Maulid Nabi Muhammad', '7-27': 'Isra Mikraj', '8-15': 'Nisfu Syakban',
  '9-1': 'Awal Ramadan', '9-17': "Nuzululqur'an", '10-1': 'Idulfitri', '12-9': 'Arafah', '12-10': 'Iduladha', '12-11': 'Hari Tasyrik', '12-12': 'Hari Tasyrik', '12-13': 'Hari Tasyrik',
};

String? hijriEvent(DateTime date, [int shift = 0]) {
  final hijri = toHijri(date, shift);
  return _events['${hijri.month}-${hijri.day}'];
}

/// Keterangan puasa untuk satu tanggal, atau null.
({String kind, String text})? fasting(DateTime date, [int shift = 0]) {
  final (:day, :month, year: _) = toHijri(date, shift);
  if ((month == 10 && day == 1) || (month == 12 && day >= 10 && day <= 13)) return (kind: 'forbidden', text: 'Hari dilarang berpuasa');
  if (month == 9) return (kind: 'ramadan', text: 'Puasa Ramadan');
  final names = [
    if (month == 12 && day == 9) 'Arafah',
    if (month == 1 && day == 9) 'Tasua',
    if (month == 1 && day == 10) 'Asyura',
    if (day >= 13 && day <= 15) 'Ayyamul Bidh',
    if (date.weekday == DateTime.monday) 'Senin',
    if (date.weekday == DateTime.thursday) 'Kamis',
  ];
  return names.isEmpty ? null : (kind: 'sunnah', text: 'Puasa sunah: ${names.join(', ')}');
}

/// Hari libur bertanggal tetap, dipakai saat data resmi belum diunduh.
const _fixed = {'01-01': 'Tahun Baru Masehi', '05-01': 'Hari Buruh Internasional', '06-01': 'Hari Lahir Pancasila', '08-17': 'Hari Kemerdekaan RI', '12-25': 'Hari Raya Natal'};
String? fixedHoliday(DateTime date) => _fixed[dayKey(date).substring(5)];
