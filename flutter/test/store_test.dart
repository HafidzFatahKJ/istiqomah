import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istiqomah/core/backup.dart';
import 'package:istiqomah/core/hafalan.dart';
import 'package:istiqomah/core/reward.dart';
import 'package:istiqomah/core/online.dart';
import 'package:istiqomah/core/week.dart';
import 'package:istiqomah/core/hijri.dart';
import 'package:istiqomah/core/logic.dart';
import 'package:istiqomah/core/reminders.dart';
import 'package:istiqomah/store.dart';

import 'fake_phone.dart';

void main() {
  var time = DateTime(2026, 12, 14, 14, 37);
  late FakePhone phone;
  Future<Store> open([Item? data]) async {
    if (data != null) phone.saved['rutin-pips'] = jsonEncode(data);
    final store = Store(phone, clock: () => time, get: (_) async => throw const SocketException('mati'));
    addTearDown(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20)); // pekerjaan di latar belakang selesai dulu
      store.dispose();
    });
    await store.load();
    return store;
  }

  setUp(() {
    time = DateTime(2026, 12, 14, 14, 37);
    phone = FakePhone();
  });
  final sets = (jsonDecode(File('test/samples/hasil-4.2.json').readAsStringSync())['sets'] as List).cast<Item>();

  test('data 4.2 terbuka tanpa berubah, dan tersimpan kembali sama', () async {
    for (final set in sets) {
      final old = {'version': 3, ...set['data'] as Item, 'settings': {'onboarded': true, 'mode': 'online', 'backupMark': set['hash'], 'theme': 'dark', 'hijriShift': -1}};
      final before = jsonEncode(set['data']);
      final store = await open(old);
      expect(jsonEncode(store.snapshot()), before);
      expect(store.settings['theme'], 'dark');
      expect(store.settings.containsKey('mode'), false);
      expect(store.settings['tasbih']['target'], 33); // pengaturan yang belum ada memakai bawaan
      expect(store.backupDue, false); // sidik 4.2 dikenali, jadi tidak dianggap ada data baru
      await store.flush();
      final written = jsonDecode(phone.saved['rutin-pips']!) as Item;
      expect(jsonEncode({for (final name in dataNames) name: written[name]}), before);
    }
  });

  test('pemakaian pertama dan data versi 1', () async {
    final fresh = await open();
    expect(fresh.settings['onboarded'], false);
    expect([for (final habit in fresh.active) habit['id']], ['subuh', 'dzuhur', 'ashar', 'maghrib', 'isya']);
    fresh.finishSetup([for (final idea in ideas) if (const ["Tilawah Al-Qur'an", 'Dzikir pagi', 'Minum air putih', 'Catat pengeluaran'].contains(idea['title'])) idea]);
    expect(fresh.active.length, 9);
    expect({for (final habit in fresh.active) habit['id']}.length, 9);
    expect(fresh.groups.firstWhere((group) => group['id'] == 'uang')['habits'], hasLength(1));

    phone = FakePhone();
    final first = await open({'version': 1, 'habits': [{'id': 'x', 'title': 'Lari', 'days': [1], 'time': '', 'created': '2026-01-01', 'archived': null}], 'log': {'2026-01-05': ['x']}});
    expect(first.settings['onboarded'], true);
    expect(first.active.length, 6);
    expect(first.active.last['group'], 'sehat');
    expect(first.log['2026-01-05'], ['x']);
  });

  test('keuangan: dompet, transaksi, batas, utang, dan batalkan', () async {
    final store = await open();
    final cash = store.addWallet(name: 'Tunai', kind: 'cash', start: 100000);
    store.savePnl(store.today, 12.5, ' bagus ');
    expect(store.map('pnl')[store.today], {'amount': 12.5, 'note': 'bagus'});
    final trade = store.addWallet(name: 'Trading', kind: 'trading', start: 500);
    expect(store.saldo[trade], 500);
    store.savePnl(store.today, 20, '');
    expect(store.saldo[trade], 507.5);

    store.list('moneyCats').firstWhere((item) => item['id'] == 'makan')['limit'] = 50000;
    store.saveTx({'type': 'out', 'date': store.today, 'amount': 45000, 'wallet': cash, 'category': 'makan'});
    expect(store.toast!.text, contains('tinggal Rp5.000'));
    store.saveTx({'type': 'out', 'date': store.today, 'amount': 10000, 'wallet': cash, 'category': 'makan'});
    expect(store.toast!.text, contains('terlewati Rp5.000'));
    expect(store.saldo[cash], 45000);
    store.correctBalance(cash, 50000);
    expect(store.saldo[cash], 50000);

    final debt = store.saveDebt({'person': 'Budi', 'kind': 'owe', 'amount': 20000, 'date': store.today, 'due': '2027-01-10', 'note': ''}, cash);
    expect(store.saldo[cash], 70000);
    store.payDebt(store.list('debts').single, amount: 5000, wallet: cash, date: store.today);
    expect(store.saldo[cash], 65000);
    store.removeDebt(debt);
    expect(store.saldo[cash], 50000);
    store.toast!.undo!();
    expect(store.saldo[cash], 65000);
    expect(store.list('debts').single['id'], debt);

    store.removeWallet(cash); // pernah dipakai, jadi diarsipkan
    expect(store.list('wallets').first['archived'], true);
    store.toast!.undo!();
    expect(store.openWallets.length, 2);
    store.removeWallet(trade);
    expect(store.list('wallets').length, 1);
    store.toast!.undo!();
    expect([for (final wallet in store.list('wallets')) wallet['id']], [cash, trade]);
  });

  test("habit, khatam, ayat, dzikir, jurnal, dan batalkan", () async {
    final store = await open();
    await store.saveHabit({'id': null, 'title': 'Dzikir pagi', 'group': 'ibadah', 'days': everyDay, 'time': '', 'target': 3, 'unit': 'kali', 'step': 1});
    final habit = store.active.last;
    expect(habit['id'], isNotNull);
    store.addCount(habit, store.today, 2);
    expect(checked(store.log, store.today, habit['id']), false);
    store.finishHabit('Dzikir pagi');
    expect(checked(store.log, store.today, habit['id']), true);
    store.toast!.undo!();
    expect(checked(store.log, store.today, habit['id']), false);
    await store.archiveHabit(habit['id'] as String);
    expect(store.active.length, 5);
    store.toast!.undo!();
    expect(store.active.length, 6);

    store.startKhatam('2027-01-12', 0);
    store.readTo(20);
    store.readTo(604);
    expect(store.khatam, null);
    store.toast!.undo!();
    expect(store.khatam!['log'][store.today], 20);

    store.saveMark(2, 255, ' hafalkan ');
    store.saveMark(1, 1);
    expect([for (final item in store.list('marks')) item['id']], ['1:1', '2:255']);
    store.removeMark('2:255');
    store.toast!.undo!();
    expect(store.list('marks').last['note'], 'hafalkan');

    store.countDzikir('a', 5);
    expect(store.dzikirCounts, {'a': 5});
    store.saveJournal(store.today, 4, ' Alhamdulillah ');
    store.removeJournal(store.today);
    store.toast!.undo!();
    expect(store.map('journal')[store.today], {'mood': 4, 'text': 'Alhamdulillah'});
    time = DateTime(2026, 12, 15, 0, 1);
    store.tick();
    expect(store.dzikirCounts, isEmpty);
  });

  test('cadangan: ganti semua, gabungkan, batalkan, dan pengingat mencadangkan', () async {
    final store = await open({'version': 3, ...sets[0]['data'] as Item, 'settings': {'onboarded': true}});
    final before = jsonEncode(store.snapshot());
    expect(store.backupDue, true);
    store.snoozeBackup();
    expect(store.backupDue, false);
    store.set('snoozeUntil', '');
    store.markBackedUp();
    expect(store.backupDue, false);
    time = DateTime(2026, 12, 29);
    store.tick();
    expect(store.backupDue, false); // belum ada data baru
    store.savePnl('2026-12-29', 1, '');
    expect(store.backupDue, true);
    store.removePnl('2026-12-29');
    expect(jsonEncode(store.snapshot()), before);

    final file = readBackup(writeBackup(sets[1]['data'] as Item, time), time).data;
    await store.restore(file, replace: true);
    expect(store.snapshot()['tx'], file['tx']);
    expect(store.canUndoRestore, true);
    await store.undoRestore();
    expect(jsonEncode(store.snapshot()), before);
    expect(phone.saved.containsKey('istiqomah-sebelum-pulih'), false);
    expect(jsonDecode(phone.saved['rutin-pips']!)['tx'], sets[0]['data']['tx']);
  });

  test('kunci, pengingat, tombol notifikasi, dan simpanan penuh', () async {
    phone.done = [{'id': 'subuh', 'day': '2026-12-14'}];
    final store = await open({'version': 3, ...sets[2]['data'] as Item, 'log': <String, dynamic>{}, 'settings': {'lock': true, 'onboarded': true}});
    expect(store.log['2026-12-14'], ['subuh']);
    expect(store.locked, true);
    phone.answer = 'no';
    await store.unlock();
    expect(store.locked, true);
    phone.answer = 'ok';
    await store.unlock();
    expect(store.locked, false);
    store.guard(visible: false);
    time = time.add(const Duration(seconds: 59));
    store.guard(visible: true);
    expect(store.locked, false);
    phone.answer = 'no';
    store.guard(visible: false);
    time = time.add(const Duration(seconds: 61));
    store.guard(visible: true);
    expect(store.locked, true);

    await Future.wait([store.scheduleReminders(), store.saveAgenda({'id': null, 'title': 'Kajian', 'date': '2027-01-02', 'time': '09:00'})]);
    expect(phone.plans.last['items'].map((item) => item['title']), contains('Kajian'));
    phone.full = true;
    store.toggle('dzuhur', store.today);
    await store.flush();
    expect(store.saveFailed, true);
    phone.full = false;
    store.toggle('ashar', store.today);
    await store.flush();
    expect(store.saveFailed, false);
    expect(phone.skips.last['ids'], containsAll(['subuh', 'dzuhur', 'ashar']));
  });

  test('tanpa internet data lama tetap dipakai', () async {
    final store = await open();
    store.online = {...store.online, 'city': {'id': '1', 'name': 'KOTA A'}, 'schedule': {'2026-12-14': {'subuh': '04:10', 'dzuhur': '11:45', 'ashar': '15:10', 'maghrib': '17:58', 'isya': '19:13'}}};
    expect(store.nextText, 'Ashar 15:10, 33 menit lagi');
    await store.sync(force: true);
    expect(store.syncError, contains('jadwal salat'));
    expect(store.nextText, isNotEmpty);
    expect(store.syncing, false);
  });

  test('5.1: puasa sunah, pengingat Al-Ma\'tsurat, dan qadha ikut tercadang', () async {
    final store = await open({'version': 3, ...sets[2]['data'] as Item, 'settings': {'onboarded': true}});
    // Hari puasa sunah mengikuti kalender Hijriah, termasuk koreksi tanggalnya.
    store.addIdea({'group': 'ibadah', 'title': 'Puasa sunah', 'days': [fastDay], 'time': '03:30'});
    final fast = store.list('habits').last;
    for (var i = 0; i < 30; i++) {
      final day = addDays(time, i);
      expect(isPlanned(fast, day), fasting(day)?.kind == 'sunnah', reason: dayKey(day));
    }
    store.set('hijriShift', 1);
    expect(isPlanned(fast, DateTime(2026, 12, 15)), fasting(DateTime(2026, 12, 15), 1)?.kind == 'sunnah');
    store.set('hijriShift', 0);

    final online = {'schedule': {'2026-12-15': {'subuh': '04:00', 'dzuhur': '11:50', 'ashar': '15:10', 'maghrib': '18:00', 'isya': '19:10'}}};
    final plan = buildReminders({...store.data, 'settings': {...store.settings, 'matsuratRemind': true}}, online, time);
    final items = (plan['items'] as List).cast<Item>();
    expect([for (final item in items) if (item['page'] == 'dzikir') (item['id'], item['at'])], [('matsurat-pagi', DateTime(2026, 12, 15, 4, 15).millisecondsSinceEpoch), ('matsurat-petang', DateTime(2026, 12, 15, 15, 25).millisecondsSinceEpoch)]);
    expect(items.where((item) => item['id'] == fast['id']), isEmpty); // tanpa hari pekan, jamnya tidak dipasang
    expect(buildReminders(store.data, online, time)['items'].where((item) => item['page'] == 'dzikir'), isEmpty);

    expect(store.data['qadha'], isNull); // belum dipakai, jadi data lama tetap sama
    store.setQadha('subuh', 3);
    store.setQadha('puasa', 2);
    store.setQadha('subuh', 2);
    expect(store.toast?.text, 'Qadha Subuh tinggal 2.');
    store.toast!.undo!();
    expect(store.qadha['subuh'], 3);

    final file = readBackup(writeBackup(store.snapshot(), time), time).data;
    expect(file['qadha'], {'subuh': 3, 'puasa': 2});
    expect(file['habits'].last['days'], [fastDay]);
    expect(readBackup(writeBackup(sets[1]['data'] as Item, time), time).data.containsKey('qadha'), false); // tanpa qadha, file sama seperti 5.0
    await store.restore(file, replace: true);
    expect(store.qadha, {'subuh': 3, 'puasa': 2});
    await store.undoRestore();
    expect(store.qadha, {'subuh': 3, 'puasa': 2});
  });

  test('kekuatan habit naik pelan, turun sedikit saat terlewat, dan hari ini belum mengurangi', () {
    final today = DateTime(2026, 12, 14);
    final habit = <String, dynamic>{'id': 'h', 'days': [1, 2, 3, 4, 5, 6, 7], 'created': '2026-11-01', 'group': 'sehat'};
    Item data(Set<int> missed) => {
          'log': {for (var i = 1; i <= 43; i++) if (!missed.contains(i)) dayKey(addDays(DateTime(2026, 10, 31), i)): ['h']},
          'excused': <String, dynamic>{},
          'counts': <String, dynamic>{},
        };
    final full = strength(habit, data({}), today), once = strength(habit, data({40}), today);
    expect(full, greaterThan(85));
    expect(once, inInclusiveRange(full - 8, full - 2)); // satu hari terlewat tidak mengulang dari nol
    expect(strength(habit, data({44}), today), full); // hari ini (ke-44) belum dicentang: belum mengurangi
    expect(strength(habit, data({43}), today), lessThan(full));
    expect(strength({...habit, 'created': '2026-12-14'}, data({}), today), 0);
  });

  test("muraja'ah: bagian halaman, jarak memanjang, batas harian, dan cadangan", () async {
    final page2 = (jsonDecode(File('assets/quran/page/2.json').readAsStringSync()) as List).cast<List<dynamic>>(); // Al-Baqarah 1-5
    expect(pagePart(page2, 1, 1), (from: '2:1', to: '2:5'));
    expect(pagePart(page2, 1, 2), (from: '2:1', to: '2:3'));
    expect(pagePart(page2, 2, 2), (from: '2:3', to: '2:5'));
    expect(pagePart(page2, 4, 4), (from: '2:4', to: '2:5'));

    final store = await open({'version': 3, ...sets[2]['data'] as Item, 'settings': {'onboarded': true}});
    expect(store.data['hafalan'], isNull);
    store.addHafalan({'kind': 'surah', 'surah': 112, 'page': null, 'part': 1, 'parts': 1, 'from': '112:1', 'to': '112:4'});
    store.addHafalan({'kind': 'page', 'surah': null, 'page': 2, 'part': 2, 'parts': 4, 'from': '2:2', 'to': '2:3'});
    expect(dueToday(store.hafalan, store.today, 5), isEmpty); // baru dihafal: diulang besok
    expect(hafalanName(store.hafalan.last), 'Halaman 2, bagian 2 dari 4');
    expect(ayatRange(store.hafalan.last), 'Al-Baqarah 2–3');

    time = DateTime(2026, 12, 15, 8);
    store.tick();
    expect(dueToday(store.hafalan, store.today, 1).map(hafalanName), ['QS Al-Ikhlas']); // batas 1: sisanya menunggu
    final id = store.hafalan.first['id'] as String;
    for (final (fluent, gap) in [(true, 3), (true, 7), (false, 1), (true, 3)]) {
      store.reviewHafalan(id, fluent: fluent);
      expect(store.hafalan.first['due'], dayKey(addDays(time, gap)));
    }
    for (var i = 0; i < 6; i++) {
      store.reviewHafalan(id, fluent: true);
    }
    expect(store.hafalan.first['due'], dayKey(addDays(time, 30))); // paling jauh 30 hari
    store.toast!.undo!();
    expect(store.hafalan.first['step'], 4);

    final file = readBackup(writeBackup(store.snapshot(), time), time).data;
    expect(file['hafalan'], store.hafalan);
    expect(mergeBackup(store.snapshot(), file)['hafalan'], store.hafalan);
    expect(readBackup(writeBackup(sets[1]['data'] as Item, time), time).data.containsKey('hafalan'), false);
  });

  test('langit dan bagian hari mengikuti jadwal kota', () {
    final day = <String, dynamic>{'subuh': '04:10', 'terbit': '05:30', 'dzuhur': '11:45', 'ashar': '15:10', 'maghrib': '17:58', 'isya': '19:13'};
    String at(int hour, int minute) => skyOf({'2026-12-14': day}, DateTime(2026, 12, 14, hour, minute));
    expect([at(4, 9), at(4, 10), at(5, 30), at(15, 9), at(15, 10), at(17, 58), at(19, 13)], ['isya', 'subuh', 'dzuhur', 'dzuhur', 'ashar', 'maghrib', 'isya']);
    expect(skyOf({}, DateTime(2026, 12, 14, 12)), 'dzuhur');
    expect([for (final time in ['03:30', '11:45', '15:10', '17:58', '23:00']) partAt(time, day)], ['pagi', 'siang', 'sore', 'malam', 'malam']);
    expect([partOf({'title': 'Dzikir petang'}, day), partOf({'title': 'Dzikir petang', 'time': '08:00'}, day), partOf({'title': 'Sedekah', 'time': ''}, day)], ['sore', 'pagi', '']);
  });

  test('rekap pekan: Ahad sampai Sabtu, yang terjaga, dan saran', () {
    expect(dayKey(lastWeek(DateTime(2026, 12, 20, 9))), '2026-12-13'); // hari Ahad: pekan yang baru selesai
    expect(dayKey(lastWeek(DateTime(2026, 12, 19, 9))), '2026-12-06'); // hari Sabtu: pekan sebelumnya
    Item habit(String id, String group, [String time = '']) => {'id': id, 'title': id, 'group': group, 'days': [1, 2, 3, 4, 5, 6, 7], 'time': time, 'archived': null, 'created': '2026-12-13', 'target': 1};
    final data = <String, dynamic>{
      'habits': [habit('subuh', 'salat'), habit('isya', 'salat'), habit('Baca', 'belajar'), habit('Lari', 'sehat')],
      'excused': <String, dynamic>{}, 'counts': <String, dynamic>{},
      'log': {for (var d = 13; d <= 19; d++) '2026-12-$d': ['subuh', if (d > 14) 'isya', if (d < 18) 'Baca', if (d == 13) 'Lari']},
    };
    final week = weekOf(data, DateTime(2026, 12, 13))!;
    expect((week.done, week.due), (18, 28));
    expect((week.salat!.habit['id'], week.habit!.habit['id'], week.weak!.habit['id']), ('subuh', 'Baca', 'Lari'));
    expect(week.advice, 'Lari terlewat 6 kali. Beri jam pengingat supaya punya tempat di harimu.');
    data['log'] = {for (var d = 13; d <= 19; d++) '2026-12-$d': ['isya', 'Baca', 'Lari']};
    expect(weekOf(data, DateTime(2026, 12, 13))!.advice, startsWith('subuh terlewat 7 kali. Pekan ini, coba tidur'));
    expect((week.before, weekOf(data, DateTime(2026, 11, 29))), (null, null));
  });

  test('poin, level, dan lencana', () {
    final data = <String, dynamic>{
      'log': {for (var d = 1; d <= 7; d++) '2026-12-0$d': ['a', 'b'], '2026-12-09': ['a'], '2026-12-10': <dynamic>[]},
      'khatams': [{'end': '2026-12-10'}, {'end': null}],
      'qadha': {'subuh': 0},
    };
    expect(points(data), 15 * 10 + 100);
    expect(level(points(data)), 2);
    expect((level(0), level(99), level(100), level(400)), (1, 1, 2, 3));
    expect(bestRun(data), 7);
    expect({for (final b in badges(data)) if (b.won) b.name}, {'Pintu', 'Lentera', 'Khatam', 'Lunas'});
  });

  test('cadangan rusak ditolak dengan pesan yang jelas', () {
    expect(() => readBackup(File('pubspec.yaml').readAsBytesSync(), time), throwsA(isA<BackupError>()));
    final broken = copyOf(sets[0]['data'] as Item);
    (broken['pnl'] as Item)['2027-05-05'] = {'amount': 1, 'note': ''};
    expect(() => readBackup(writeBackup(broken, time), time), throwsA(isA<BackupError>().having((e) => e.message, 'pesan', matches(r'^Sheet PnL baris \d+: tanggal tidak boleh setelah hari ini\.$'))));
  });
}
