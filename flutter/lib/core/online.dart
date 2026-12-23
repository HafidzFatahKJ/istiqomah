import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'logic.dart';
import 'plan.dart';

// Data dari internet: diunduh otomatis saat tersambung, lalu disimpan supaya tetap bisa dipakai tanpa internet.
// Yang dikirim hanya kode kota, bulan, dan tahun. Data pribadi tidak pernah dikirim.

const _myQuran = 'https://api.myquran.com/v2';
const _holidays = 'https://tanggalmerah.upset.dev/api/holidays';
const salatTimes = ['subuh', 'dzuhur', 'ashar', 'maghrib', 'isya'];
const scheduleTimes = ['imsak', 'subuh', 'terbit', 'dhuha', 'dzuhur', 'ashar', 'maghrib', 'isya'];

typedef GetJson = Future<dynamic> Function(String url);

Future<List<int>> getBytes(String url, {Duration limit = const Duration(seconds: 20)}) async {
  final client = HttpClient()..connectionTimeout = limit;
  try {
    return await () async {
      final response = await (await client.getUrl(Uri.parse(url))).close();
      if (response.statusCode != 200) throw HttpException('${response.statusCode} $url');
      return [for (final part in await response.toList()) ...part];
    }().timeout(limit);
  } finally {
    client.close(force: true);
  }
}

Future<dynamic> getJson(String url) async => jsonDecode(utf8.decode(await getBytes(url, limit: const Duration(seconds: 15))));

Item emptyCache() => {'city': null, 'schedule': <String, dynamic>{}, 'holidays': <String, dynamic>{}, 'updated': null};

bool _isDay(Object? key) => key is String && RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(key);
bool _isTime(Object? time) => time is String && RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(time);

/// Rupiah untuk 1 USD, dari data bank sentral.
Future<Item> fetchRate([GetJson get = getJson]) async {
  final data = await get('https://api.frankfurter.dev/v1/latest?base=USD&symbols=IDR');
  final value = data['rates']?['IDR'];
  if (value is! num || value <= 1000) throw const FormatException('Kurs kosong');
  return {'value': jsRound(value), 'date': _isDay(data['date']) ? data['date'] : ''};
}

/// Semua kota di Indonesia. Pencarian dilakukan di HP.
Future<List<Item>> fetchCities([GetJson get = getJson]) async =>
    [for (final city in (await get('$_myQuran/sholat/kota/semua'))['data'] as List) {'id': '${city['id']}', 'name': '${city['lokasi']}'}];

/// Jadwal Kemenag satu bulan: { '2026-12-14': { subuh: '04:10', ... } }. Baris yang tidak lengkap dibuang.
Future<Item> fetchSchedule(String city, int year, int month, [GetJson get = getJson]) async {
  final data = (await get('$_myQuran/sholat/jadwal/${Uri.encodeComponent(city)}/$year/$month'))['data'];
  final days = <String, dynamic>{
    for (final row in (data?['jadwal'] ?? const []) as List)
      if (_isDay(row['date']) && scheduleTimes.every((name) => _isTime(row[name]))) row['date'] as String: {for (final name in scheduleTimes) name: row[name]},
  };
  if (days.isEmpty) throw const FormatException('Jadwal kosong');
  return days;
}

/// Hari libur nasional dan cuti bersama: { '2026-12-25': { name, leave } }.
Future<Item> fetchHolidays(int year, [GetJson get = getJson]) async => {
      for (final day in ((await get('$_holidays?year=$year'))['data'] ?? const []) as List)
        if (_isDay(day['date']) && '${day['name'] ?? ''}'.isNotEmpty) day['date'] as String: {'name': '${day['name']}', 'leave': day['type'] == 'leave'},
    };

/// Melengkapi simpanan: jadwal bulan ini dan 2 bulan berikutnya, serta hari libur.
/// Bagian yang gagal dilewati dan data lama tetap dipakai. force mengunduh ulang jadwal dan hari libur.
Future<({Item cache, List<String> failed})> refreshCache(Item cache, DateTime today, {bool force = false, bool rate = false, GetJson get = getJson}) async {
  final next = (jsonDecode(jsonEncode(cache)) as Item)..remove('verses'); // sebelum versi 4.1 ayat harian diunduh
  final schedule = next['schedule'] as Item, holidays = next['holidays'] as Item;
  final failed = <String>[];
  Future<void> attempt(String name, Future<void> Function() task) async {
    try {
      await task();
    } catch (_) {
      if (!failed.contains(name)) failed.add(name);
    }
  }

  final jobs = <Future<void>>[];
  if (cache['city'] != null) {
    for (var step = 0; step < 3; step++) {
      final month = DateTime(today.year, today.month + step);
      if (force || schedule[dayKey(month)] == null) {
        jobs.add(attempt('jadwal salat', () async => schedule.addAll(await fetchSchedule(cache['city']['id'] as String, month.year, month.month, get))));
      }
    }
  }
  for (final year in [today.year, today.year + 1]) {
    // Tahun yang masih kosong dicoba lagi, karena libur resmi diumumkan menjelang akhir tahun.
    if (force || ((holidays['$year'] ?? const <String, dynamic>{}) as Map).isEmpty) {
      jobs.add(attempt('hari libur', () async {
        final days = await fetchHolidays(year, get);
        if (days.isNotEmpty) holidays['$year'] = days;
      }));
    }
  }
  if (rate && (force || next['rate']?['day'] != dayKey(today))) {
    jobs.add(attempt('kurs', () async => next['rate'] = {...await fetchRate(get), 'day': dayKey(today)}));
  }
  await Future.wait(jobs);
  final oldest = dayKey(DateTime(today.year, today.month - 1));
  schedule.removeWhere((key, _) => key.compareTo(oldest) < 0);
  return (cache: next, failed: failed);
}

/// Langit menurut jadwal kota. Tanpa jadwal, ditebak dari jam.
String skyOf(Item schedule, DateTime now) {
  final key = dayKey(now), day = schedule[key] as Item?;
  if (day == null) return skyAt(now);
  bool past(String id) => day[id] != null && !now.isBefore(atTime(key, day[id] as String));
  return past('isya') || !past('subuh') ? 'isya' : past('maghrib') ? 'maghrib' : past('ashar') ? 'ashar' : past('terbit') || past('dzuhur') ? 'dzuhur' : 'subuh';
}

/// Bagian hari untuk mengelompokkan habit. Kosong berarti bisa kapan saja.
const dayParts = [('pagi', 'Pagi'), ('siang', 'Siang'), ('sore', 'Sore'), ('malam', 'Malam'), ('', 'Kapan saja')];
const _usual = {'Dzikir pagi': 'pagi', 'Salat Dhuha': 'pagi', 'Salat Tahajud': 'pagi', 'Tulis 3 prioritas hari ini': 'pagi', 'Dzikir petang': 'sore', 'Tidur lebih awal': 'malam', 'Tulis rasa syukur': 'malam'};

String partAt(String time, Item? day) {
  bool before(String id, String usual) => time.compareTo((day?[id] ?? usual) as String) < 0;
  return before('dzuhur', '12:00') ? 'pagi' : before('ashar', '15:15') ? 'siang' : before('maghrib', '18:00') ? 'sore' : 'malam';
}

/// Menurut jam pengingatnya. Tanpa jam, habit yang waktunya sudah lazim tetap ditaruh di tempatnya.
String partOf(Item habit, Item? day) => switch (habit['time']) {
      final String time when time.isNotEmpty => partAt(time, day),
      _ => anchors[habit['after']] ?? _usual[habit['title']] ?? '',
    };

/// Salat berikutnya menurut jadwal tersimpan, atau null.
({String id, String time, DateTime at, int minutes})? nextSalat(Item schedule, DateTime now) {
  for (final day in [now, addDays(now, 1)]) {
    final key = dayKey(day);
    for (final id in salatTimes) {
      final time = schedule[key]?[id] as String?;
      if (time == null) continue;
      final at = atTime(key, time);
      if (at.isAfter(now)) return (id: id, time: time, at: at, minutes: (at.difference(now).inMilliseconds / 60000).ceil());
    }
  }
  return null;
}

/// Waktu salat yang akan datang untuk pengingat.
List<({String id, DateTime at})> upcomingSalat(Item schedule, DateTime now, [int days = 30]) {
  final first = dayKey(now), limit = dayKey(addDays(now, days));
  final keys = schedule.keys.where((key) => key.compareTo(first) >= 0 && key.compareTo(limit) < 0).toList()..sort();
  return [
    for (final key in keys)
      for (final id in salatTimes)
        if (atTime(key, schedule[key][id] as String) case final at when at.isAfter(now)) (id: id, at: at),
  ];
}

/// 'KOTA BANDUNG' menjadi 'Kota Bandung'.
String cityName(Item city) =>
    (city['name'] as String).toLowerCase().replaceAllMapped(RegExp(r'(^|[\s.(\-])\p{L}', unicode: true), (match) => match[0]!.toUpperCase());

String? lastScheduled(Item schedule) => schedule.isEmpty ? null : (schedule.keys.toList()..sort()).last;
