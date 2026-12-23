import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istiqomah/core/backup.dart';
import 'package:istiqomah/core/explain.dart';
import 'package:istiqomah/core/finance.dart';
import 'package:istiqomah/core/hijri.dart';
import 'package:istiqomah/core/logic.dart';
import 'package:istiqomah/core/online.dart';
import 'package:istiqomah/core/qibla.dart';
import 'package:istiqomah/core/quran.dart';
import 'package:istiqomah/core/reminders.dart';
import 'package:istiqomah/core/text.dart';
import 'package:istiqomah/core/xlsx.dart';
import 'package:istiqomah/store.dart';
import 'package:istiqomah/ui/pixel.dart';

/// Setiap hasil dibandingkan dengan hasil kode JavaScript versi 4.2 untuk masukan yang sama (tool/contoh.mjs).
void main() {
  final old = jsonDecode(File('test/samples/hasil-4.2.json').readAsStringSync()) as Item;
  final now = DateTime.parse(old['now'] as String);
  final today = dayKey(now);
  final sets = (old['sets'] as List).cast<Item>();
  Object? plain(Object? value) => jsonDecode(jsonEncode(value));
  String local(DateTime date) => '${dayKey(date)}T${pad2(date.hour)}:${pad2(date.minute)}';

  test('habit: bagian selesai, hari beruntun, rekap bulan, dan hitungan', () {
    for (final set in sets) {
      final data = set['data'] as Item, habits = (data['habits'] as List).cast<Item>();
      final month = DateTime(2026, 11);
      expect([for (var back = 0; back < 90; back++) dayRate(data, addDays(now, -back))], set['rates']);
      expect([for (final habit in habits) streak(habit, data, now)], set['streaks']);
      expect([for (final habit in habits) monthCount(habit, data, month, now)].map((c) => {'done': c.done, 'due': c.due}).toList(), set['months']);
      expect([for (final habit in habits) habitCount(habit, data, dayKey(addDays(now, -3)))], set['counts']);
      final summary = monthSummary(data, month, now);
      expect(summary.average, closeTo(set['monthSummary']['average'] as num, 1e-12));
      expect(summary.perfect, set['monthSummary']['perfect']);
      final pnl = pnlSummary(data['pnl'] as Item, '2026-11');
      expect({'total': pnl.total, 'up': pnl.up, 'down': pnl.down}, set['pnl']);
      final changed = copyOf({'log': data['log'], 'counts': data['counts']});
      for (final [at, key, value] in (set['changes'] as List).cast<List<dynamic>>()) {
        setCount(habits[at as int], changed, key as String, value as num);
      }
      expect(changed, set['changed']);
    }
  });

  test('keuangan: saldo, total, arus, utang, riwayat, target, dan zakat', () {
    for (final set in sets) {
      final data = set['data'] as Item, tx = data['tx'] as Item;
      expect(balances(data), set['balances']);
      for (final (i, rate) in [0, 16250].indexed) {
        final result = wealth(data, rate);
        expect(result.total, closeTo(set['wealth'][i]['total'] as num, 1e-6));
        expect(result.partial, set['wealth'][i]['partial']);
      }
      final result = flow(tx, '2026-12');
      expect({'in': result.income, 'out': result.spent, 'byCategory': result.byCategory}, set['flow']);
      expect([for (final debt in data['debts'] as List) debtState(debt as Item, tx)].map((d) => {'paid': d.paid, 'left': d.left, 'part': d.part}).toList(), set['debts']);
      expect([for (final (day, items) in byDay(tx, (_) => true, 60)) [day, items]], set['days']);
    }
    for (final [goal, saved, want] in (old['goals'] as List).cast<List<dynamic>>()) {
      final got = goalState(goal as Item, saved as num, today);
      expect({'left': got.left, 'part': got.part, 'perMonth': got.perMonth, 'late': got.late}, want);
    }
    for (final [money, receivable, debts, gold, want] in (old['zakat'] as List).cast<List<dynamic>>()) {
      final got = zakat(money: money as num, receivable: receivable as num, debts: debts as num, gold: gold as num);
      expect({'net': got.net, 'nisab': got.nisab, 'due': got.due, 'reached': got.reached}, want);
    }
  });

  test('angka dan tanggal ditulis sama', () {
    for (final [text, currency, want] in (old['amounts'] as List).cast<List<dynamic>>()) {
      expect(parseAmount(text as String, currency as String), want, reason: '"$text" $currency');
    }
    for (final [value, two, none, rounded] in (old['numbers'] as List).cast<List<dynamic>>()) {
      expect(numberText(value as num, 2), two);
      if (value == value.truncate()) expect(numberText(value), none);
      expect(jsRound(value), rounded);
    }
    const patterns = ['d MMMM', 'd MMM y', 'MMMM y', 'MMM y', 'EEEE, d MMMM', 'EEEE, d MMMM y', 'EEEE, d MMM', 'EEE, d MMM'];
    for (final row in (old['dates'] as List).cast<List<dynamic>>()) {
      expect([for (final pattern in patterns) dateText(fromKey(row[0] as String), pattern)], row.sublist(1));
    }
  });

  test('kalender Hijriah, hari besar, puasa, dan hari libur', () {
    final days = old['hijri'] as List;
    for (var i = 0, date = DateTime(1990); i < days.length; i++, date = addDays(date, 1)) {
      final (:day, :month, :year) = toHijri(date);
      if (year * 10000 + month * 100 + day != days[i]) fail('${dayKey(date)}: $year-$month-$day, seharusnya ${days[i]}');
    }
    expect(hijriText(now, -1), old['hijriText']);
    final islamic = [
      for (var i = 0; i < 800; i++)
        for (final shift in [-1, 0, 2])
          [
            hijriEvent(DateTime(2026, 1, 1 + i), shift),
            switch (fasting(DateTime(2026, 1, 1 + i), shift)) { null => null, final rule => {'kind': rule.kind, 'text': rule.text} },
          ],
    ];
    expect(islamic, old['islamic']);
    for (var add = 0; add < 4; add++) {
      expect([for (final date in hijriCells(hijriMonthStart(addDays(now, add * 31), 1), 1)) date == null ? null : dayKey(date)], old['cells'][add]);
    }
    for (final (i, month) in [2, 5, 8].indexed) {
      expect([for (final date in monthCells(DateTime(2026, month))) date == null ? null : dayKey(date)], old['monthCells'][i]);
    }
    for (final [name, leave, text] in (old['holidays'] as List).cast<List<dynamic>>()) {
      expect(explainHoliday(name as String, leave: leave as bool), text);
    }
  });

  test('pengingat, widget, dan jadwal salat', () {
    final schedule = old['schedule'] as Item;
    for (final set in sets) {
      final data = {...set['data'] as Item, 'settings': set['settings']};
      expect(plain(buildReminders(data, old['online'] as Item, now)), set['reminders']);
      expect(plain(settledToday(data, now)), set['settled']);
      expect(plain(widgetData(data, schedule, now)), set['widget']);
    }
    for (final [hour, minute, id, time, minutes, at] in (old['next'] as List).cast<List<dynamic>>()) {
      final next = nextSalat(schedule, DateTime(2026, 12, 14, hour as int, minute as int, 30))!;
      expect([next.id, next.time, next.minutes, local(next.at)], [id, time, minutes, at]);
    }
    for (final [name, want] in (old['cities'] as List).cast<List<dynamic>>()) {
      expect(cityName({'name': name}), want);
    }
  });

  test('PnL ringkas di kotak kalender', () {
    for (final [value, want] in (old['short'] as List).cast<List<dynamic>>()) {
      expect(shortMoney(value as num), want, reason: '$value');
    }
  });

  test("Al-Qur'an, khatam, dan kiblat", () {
    for (final [query, want] in (old['searches'] as List).cast<List<dynamic>>()) {
      expect([for (final found in findSurah(query as String)) [found.surah, found.ayat]], want, reason: '"$query"');
    }
    expect([for (var i = 0; i < 400; i++) if (dailyVerse(addDays(now, i)) case (final surah, final ayat)) [surah, ayat]], old['daily']);
    expect([for (var i = 0; i < verseCount; i++) if (verseAt(i) case (final surah, final ayat)) juzOf(surah, ayat)], old['juz']);
    expect(khatamDue(today, 60), old['khatamDue']);
    for (final set in sets) {
      final states = [for (final item in set['data']['khatams'] as List) khatamState(item as Item, today)];
      expect([for (final s in states) {'page': s.page, 'goal': s.goal, 'todo': s.todo, 'read': s.read, 'left': s.left, 'late': s.late, 'done': s.done, 'percent': s.percent}], set['khatam']);
    }
    for (final [lat, lon, angle, distance, turn, name] in (old['qibla'] as List).cast<List<dynamic>>()) {
      final got = qiblaAngle((lat as num).toDouble(), (lon as num).toDouble());
      expect(got, closeTo(angle as num, 1e-9));
      expect(distanceTo(lat.toDouble(), lon.toDouble()), closeTo(distance as num, 1e-6));
      expect(turnTo(350, got), closeTo(turn as num, 1e-9));
      expect(compassName(got), name);
    }
  });

  // Pemandangan digambar ulang di 5.3. Pintu, ubin, dan awan tetap, hanya hijau toska dan cokelatnya menjadi biru di 5.4.
  test('gambar pixel sama sampai setiap titiknya', () {
    const before = {0x17609e: 0x0f6b78, 0x7fb8e8: 0x4fb9b5, 0x2f62a8: 0x8a4a26, 0x1f4684: 0x63301a};
    for (final row in (old['arts'] as List).cast<List<dynamic>>().where((row) => row[0] != 'scene')) {
      final art = drawArt(row[0] as String, row.length > 2 ? row[1] as String : '', row.length > 3 ? row[2] as int : 0);
      expect(art.pixels.fold(0, (sum, color) => (sum * 31 + (before[color] ?? color)).toSigned(32)), row.last, reason: '$row');
    }
  });

  test('cadangan: 5.0 membaca file 4.2 tanpa perbedaan, dan sidik datanya sama', () {
    for (final (i, set) in sets.indexed) {
      final data = set['data'] as Item;
      final bytes = File('test/samples/cadangan-${i + 1}.xlsx').readAsBytesSync();
      final from42 = readBackup(bytes, now).data;
      final written = writeBackup(data, now);
      File('build/cadangan-5.0-${i + 1}.xlsx').writeAsBytesSync(written); // diperiksa juga oleh tool/periksa.mjs
      expect(readXlsx(written)['Rekap'], readXlsx(bytes)['Rekap']); // rekap dan totalnya
      final again = readBackup(written, now).data;
      for (final name in dataNames) {
        expect(again[name], from42[name], reason: name);
      }
      expect(markOf(copyOf(data)), set['hash']);
      expect(plain(summarize(data)), set['summary']);
      expect(plain(mergeBackup(data, set['file'] as Item)), set['merged']);
    }
  });
}
