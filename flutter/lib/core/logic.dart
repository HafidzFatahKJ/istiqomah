import 'dart:math';

import 'hijri.dart';

/// Perhitungan murni tanpa Flutter, supaya mudah dites. Bentuk datanya sama dengan versi 4.2.
typedef Item = Map<String, dynamic>;

String pad2(int value) => '$value'.padLeft(2, '0');
String dayKey(DateTime date) => '${'${date.year}'.padLeft(4, '0')}-${pad2(date.month)}-${pad2(date.day)}';
DateTime fromKey(String key) => DateTime(int.parse(key.substring(0, 4)), int.parse(key.substring(5, 7)), int.parse(key.substring(8, 10)));
DateTime addDays(DateTime date, int count) => DateTime(date.year, date.month, date.day + count);
int daysBetween(String from, String to) => DateTime.parse('${to}T00:00Z').difference(DateTime.parse('${from}T00:00Z')).inDays;
DateTime atTime(String key, String time) => fromKey(key).copyWith(hour: int.parse(time.substring(0, 2)), minute: int.parse(time.substring(3, 5)));

/// Pembulatan seperti JavaScript: angka tengah selalu ke atas.
num jsRound(num value) => (value + 0.5).floorToDouble().clean;
num cents(num value) => (jsRound(value * 100) / 100).clean;

extension Clean on num {
  /// 500.0 menjadi 500, supaya JSON-nya sama dengan versi 4.2.
  num get clean => this is int || !isFinite || this != truncateToDouble() || abs() > 9e15 ? this : toInt();
}

/// Urutan yang setara tetap seperti semula. List.sort milik Dart tidak menjaminnya.
List<T> sorted<T>(Iterable<T> items, int Function(T a, T b) compare) {
  final list = items.indexed.toList()
    ..sort((a, b) {
      final order = compare(a.$2, b.$2);
      return order != 0 ? order : a.$1 - b.$1;
    });
  return [for (final (_, item) in list) item];
}

bool checked(Map<String, dynamic> log, String key, Object? id) => (log[key] as List?)?.contains(id) ?? false;

/// Apakah habit dijadwalkan pada tanggal ini.
/// Jenis qadha yang dicatat, beserta namanya.
const qadhaNames = {'subuh': 'Subuh', 'dzuhur': 'Dzuhur', 'ashar': 'Ashar', 'maghrib': 'Maghrib', 'isya': 'Isya', 'puasa': 'Puasa Ramadan'};

/// Hari 8 di daftar hari habit berarti hari puasa sunah menurut kalender Hijriah.
const fastDay = 8;

/// Koreksi tanggal Hijriah dari pengaturan, dipakai untuk hari puasa sunah. Diisi oleh Store.
var hijriShift = 0;

bool isPlanned(Item habit, DateTime date, [String? day]) {
  final key = day ?? dayKey(date);
  final archived = habit['archived'] as String? ?? '';
  return key.compareTo(habit['created'] as String) >= 0 && (archived.isEmpty || key.compareTo(archived) < 0) && _onDay(habit['days'] as List, date);
}

bool _onDay(List days, DateTime date) => days.contains(date.weekday) || (days.contains(fastDay) && fasting(date, hijriShift)?.kind == 'sunnah');

const _paused = ['salat', 'ibadah'];

/// Apakah habit ikut dihitung. Saat udzur, salat dan ibadah tidak dihitung sehingga hari beruntun tidak putus.
bool isDue(Item habit, DateTime date, Map<String, dynamic> excused, [String? day]) {
  final key = day ?? dayKey(date);
  return isPlanned(habit, date, key) && (!_paused.contains(habit['group']) || excused[key] != true);
}

/// Bagian habit yang selesai pada satu hari (0 sampai 1), atau null jika tidak ada yang dihitung.
double? dayRate(Item data, DateTime date) {
  final key = dayKey(date);
  final due = [for (final habit in data['habits'] as List) if (isDue(habit as Item, date, data['excused'] as Item, key)) habit];
  if (due.isEmpty) return null;
  return due.where((habit) => checked(data['log'] as Item, key, habit['id'])).length / due.length;
}

/// Hari libur dan udzur tidak memutus hari beruntun. Hari ini yang belum dicentang juga belum.
int streak(Item habit, Item data, DateTime today) {
  var count = 0;
  for (var day = today; dayKey(day).compareTo(habit['created'] as String) >= 0; day = addDays(day, -1)) {
    final key = dayKey(day);
    if (checked(data['log'] as Item, key, habit['id'])) {
      count++;
    } else if (!identical(day, today) && isDue(habit, day, data['excused'] as Item, key)) {
      break;
    }
  }
  return count;
}

/// Kekuatan habit 0 sampai 100, seperti Loop Habit Tracker: setiap hari yang dijalani menambah,
/// hari terlewat mengurangi sedikit tanpa mengulang dari nol. Hari libur dan udzur dilewati.
/// Hitungan sebagian ikut dinilai sebagian. Hari ini yang belum selesai belum mengurangi.
int strength(Item habit, Item data, DateTime today) {
  const keep = 0.948; // 0,5 pangkat 1/13: tanpa latihan, kekuatan tinggal separuh setelah 13 hari
  final log = data['log'] as Item, excused = data['excused'] as Item, target = (habit['target'] ?? 1) as num, last = dayKey(today);
  var score = 0.0;
  for (var day = fromKey(habit['created'] as String); dayKey(day).compareTo(last) <= 0; day = addDays(day, 1)) {
    final key = dayKey(day), done = checked(log, key, habit['id']);
    if (!done && !isDue(habit, day, excused, key)) continue;
    final part = done ? 1.0 : min(1.0, habitCount(habit, data, key) / target);
    if (key == last && part < 1) continue;
    score = score * keep + part * (1 - keep);
  }
  return (score * 100).round();
}

Iterable<DateTime> _monthUntil(DateTime month, DateTime today) sync* {
  final limit = dayKey(today);
  for (var day = month; day.month == month.month && dayKey(day).compareTo(limit) <= 0; day = addDays(day, 1)) {
    yield day;
  }
}

/// Jumlah selesai dan jumlah seharusnya untuk satu habit dalam satu bulan, sampai hari ini.
({int done, int due}) monthCount(Item habit, Item data, DateTime month, DateTime today) {
  var done = 0, due = 0;
  for (final day in _monthUntil(month, today)) {
    final isDone = checked(data['log'] as Item, dayKey(day), habit['id']);
    if (isDone) done++;
    if (isDone || isDue(habit, day, data['excused'] as Item)) due++;
  }
  return (done: done, due: due);
}

/// Ringkasan PnL untuk awalan tanggal, misalnya '2026-12'.
({num total, int up, int down}) pnlSummary(Map<String, dynamic> pnl, String prefix) {
  final amounts = [for (final MapEntry(:key, :value) in pnl.entries) if (key.startsWith(prefix)) value['amount'] as num];
  return (total: cents(amounts.fold<num>(0, (sum, amount) => sum + amount)), up: amounts.where((a) => a > 0).length, down: amounts.where((a) => a < 0).length);
}

/// Kotak kalender satu bulan, mulai Senin. null = kotak kosong.
List<DateTime?> monthCells(DateTime month) {
  final total = DateTime(month.year, month.month + 1, 0).day;
  return [...List.filled(month.weekday - 1, null), for (var i = 0; i < total; i++) addDays(month, i)];
}

final _amount = RegExp(r'^(.*?)(?:([.,])(\d{1,2}))?$');
final _grouped = RegExp(r'^\d{1,3}([.,])\d{3}(?:\1\d{3})*$');

/// Membaca angka yang diketik, misalnya '7,25', '7.25', atau '1.250,50'. Hasilnya null jika tidak valid.
/// Pemisah terakhir yang diikuti 1 atau 2 angka dianggap desimal.
num? parseAmount(String text, String currency) {
  final match = _amount.firstMatch(text.trim());
  if (match == null) return null;
  final whole = match[1]!, mark = match[2], decimals = match[3];
  final grouped = _grouped.firstMatch(whole);
  if (!RegExp(r'^\d+$').hasMatch(whole) && (grouped == null || grouped[1] == mark)) return null;
  if (decimals != null && currency == 'IDR') return null;
  final value = double.parse('${whole.replaceAll(RegExp('[.,]'), '')}.${decimals ?? 0}');
  return value <= 1e12 ? value.clean : null;
}

/// Langit pemandangan mengikuti jam HP. Hanya hiasan, bukan penanda waktu salat.
String skyAt(DateTime date) {
  final hour = date.hour + date.minute / 60;
  return hour < 4 || hour >= 19 ? 'isya' : hour < 6 ? 'subuh' : hour < 15 ? 'dzuhur' : hour < 17.5 ? 'ashar' : 'maghrib';
}

/// Ringkasan satu bulan: rata-rata selesai (0 sampai 1) atau null, dan jumlah hari yang selesai semua.
({double? average, int perfect}) monthSummary(Item data, DateTime month, DateTime today) {
  final rates = [for (final day in _monthUntil(month, today)) ?dayRate(data, day)];
  return (average: rates.isEmpty ? null : rates.fold(0.0, (sum, rate) => sum + rate) / rates.length, perfect: rates.where((rate) => rate == 1).length);
}

/// Hitungan habit pada satu hari. Habit yang sudah selesai minimal sebesar targetnya.
num habitCount(Item habit, Item data, String key) {
  final count = (data['counts'][key]?[habit['id']] ?? 0) as num;
  final target = (habit['target'] ?? 1) as num;
  return checked(data['log'] as Item, key, habit['id']) && target > count ? target : count;
}

/// Mengubah hitungan habit, lalu menyesuaikan tanda selesainya.
void setCount(Item habit, Item data, String key, num value) {
  final count = value < 0 ? 0 : value;
  final target = (habit['target'] ?? 1) as num;
  final id = habit['id'] as String;
  if (target > 1) {
    final day = <String, dynamic>{...?data['counts'][key] as Map?, id: count};
    if (count == 0) day.remove(id);
    if (day.isEmpty) {
      (data['counts'] as Map).remove(key);
    } else {
      data['counts'][key] = day;
    }
  }
  data['log'][key] = [for (final item in (data['log'][key] ?? const []) as List) if (item != id) item, if (count >= target) id];
}

/// Suasana hati sebagai cuaca, dari berat sampai sangat baik: nama, ikon, warna.
const moods = [('Berat', 'hujan', 2), ('Kurang', 'awan', 3), ('Biasa', 'cerah', 1), ('Baik', 'surya', 5), ('Sangat baik', 'bintang', 7)];
