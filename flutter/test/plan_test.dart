import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:istiqomah/core/backup.dart';
import 'package:istiqomah/core/logic.dart';
import 'package:istiqomah/core/online.dart';
import 'package:istiqomah/core/plan.dart';
import 'package:istiqomah/core/reminders.dart';
import 'package:istiqomah/store.dart';

import 'fake_phone.dart';

void main() {
  final now = DateTime(2026, 12, 14, 14, 37); // Senin
  late FakePhone phone;
  Future<Store> open([Item data = const {}]) async {
    phone = FakePhone()..saved['rutin-pips'] = jsonEncode({'settings': {'onboarded': true}, ...data});
    final store = Store(phone, clock: () => now, get: (_) async => throw const SocketException('mati'));
    await store.load();
    return store;
  }

  List<Item> alarms(Store store, String id) => [for (final item in buildReminders(store.data, emptyCache(), now)['items'] as List) if ((item['id'] as String).startsWith(id)) item as Item];
  DateTime at(Item item) => DateTime.fromMillisecondsSinceEpoch(item['at'] as int);

  test('jadwal pekanan: hari, batas akhir, dan pengingat sebelum mulai', () async {
    final store = await open();
    await store.saveAgenda({'id': null, 'title': 'Basis Data', 'date': '2026-12-15', 'time': '08:00', 'end': '09:40', 'place': 'Lab 2', 'days': [2, 4], 'until': '2026-12-24', 'remind': 30, 'friends': ['Budi', 'Ani']});
    final item = store.list('agenda').single;
    expect([for (var i = 0; i < 14; i++) if (isOn(item, addDays(now, i))) dayKey(addDays(now, i))], ['2026-12-15', '2026-12-17', '2026-12-22', '2026-12-24']);
    expect(alarms(store, 'agenda-').map(at), [for (final day in [15, 17, 22, 24]) DateTime(2026, 12, day, 7, 30)]);
    expect(alarms(store, 'agenda-').first['body'], 'Pukul 08.00 sampai 09.40, di Lab 2');
    expect(nextDay(item, DateTime(2026, 12, 18)), DateTime(2026, 12, 22));
    expect(nextDay(item, DateTime(2026, 12, 25)), null);
    // Sekali saja, sehari sebelumnya, dan tanpa pengingat.
    await store.saveAgenda({'id': null, 'title': 'Kajian', 'date': '2026-12-20', 'time': '16:00', 'remind': 1440});
    expect(at(alarms(store, 'agenda-').last), DateTime(2026, 12, 19, 16));
    expect(alarms(store, 'agenda-').last['body'], 'Besok pukul 16.00');
    await store.saveAgenda({'id': item['id'], 'remind': -1});
    expect(alarms(store, 'agenda-'), hasLength(1));
  });

  test('undangan dan file kalender', () async {
    final store = await open();
    final item = {'id': 'x', 'title': 'Futsal; tim A', 'date': '2026-12-18', 'time': '19:30', 'end': '21:00', 'place': 'GOR Merdeka', 'friends': ['Budi'], 'days': [5], 'until': '2026-12-31'};
    expect(await store.shareAgenda(item, DateTime(2026, 12, 18)), '');
    expect(phone.calls.last, 'bagikan Futsal-tim-A.ics');
    expect(phone.sharedText, 'Futsal; tim A\nSetiap Jumat, mulai 18 Desember 2026\nPukul 19:30 sampai 21:00\nTempat: GOR Merdeka\nBersama: Budi');
    final ics = utf8.decode(phone.shared!);
    expect(ics, contains('DTSTART:20261218T193000\r\nDTEND:20261218T210000\r\nRRULE:FREQ=WEEKLY;BYDAY=FR;UNTIL=20261231T235959\r\nSUMMARY:Futsal\\; tim A\r\n'));
    // Lewat tengah malam, tanpa jam, dan judul panjang.
    expect(icsText({...item, 'end': '00:30'}, DateTime(2026, 12, 31), now), contains('DTEND:20270101T003000'));
    expect(icsText({'id': 'y', 'title': 'Libur', 'date': '2026-12-31'}, DateTime(2026, 12, 31), now), contains('DTSTART;VALUE=DATE:20261231\r\nDTEND;VALUE=DATE:20270101'));
    final long = icsText({'id': 'z', 'title': 'Pengajian é ' * 12, 'date': '2026-12-31'}, DateTime(2026, 12, 31), now);
    expect(long.split('\r\n').every((line) => utf8.encode(line).length <= 75), true);
    expect(long.replaceAll('\r\n ', ''), contains('SUMMARY:${'Pengajian é ' * 12}'));
  });

  test('tugas: urutan, tenggat, pengingat, tombol selesai, pindah, dan batalkan', () async {
    final store = await open();
    expect(store.snapshot().containsKey('tasks'), false); // belum dipakai, jadi data lama tetap sama
    Future<void> add(String title, [Item more = const {}]) => store.saveTask({'id': null, 'title': title, 'due': '', 'time': '', 'group': '', 'star': false, 'steps': <dynamic>[], 'note': '', 'remind': 'auto', ...more});
    await add('Beli buku');
    await add('Laporan', {'due': '2026-12-16', 'time': '23:59', 'group': 'Skripsi'});
    await add('Bayar kos', {'due': '2026-12-12'});
    await add('Presentasi', {'due': '2026-12-16', 'star': true});
    await add('Kuis', {'due': '2026-12-14', 'time': '20:00', 'remind': 'day'});
    expect([for (final task in openTasks(store.data)) task['title']], ['Bayar kos', 'Kuis', 'Presentasi', 'Laporan', 'Beli buku']);
    expect([for (final task in tasksOn(store.data, store.today, store.today)) task['title']], ['Bayar kos', 'Kuis']);
    expect([for (final task in tasksOn(store.data, '2026-12-16', store.today)) task['title']], ['Presentasi', 'Laporan']);
    expect([for (final task in openTasks(store.data)) dueText(task, store.today)], ['Terlewat 2 hari', 'Hari ini, 20:00', 'Rab, 16 Des', 'Rab, 16 Des, 23:59', 'Tanpa tenggat']);
    expect(store.groupNames, ['Kuliah', 'Kerja', 'Rumah', 'Pribadi', 'Skripsi']);

    final report = store.tasks[1], id = 'tugas-${report['id']}';
    expect(alarms(store, id).map(at), [DateTime(2026, 12, 15, 19), DateTime(2026, 12, 16, 7)]);
    expect(alarms(store, 'tugas-'), hasLength(4)); // Laporan dan Presentasi. Kuis pagi tadi sudah lewat.
    phone.done = [{'id': id, 'day': '2026-12-14'}];
    await store.collectDone();
    expect(report['done'], '2026-12-14');
    expect(alarms(store, id), isEmpty);
    expect(settledToday(store.data, now)['ids'], contains(id));
    // Dari widget: dibatalkan lagi, dan hitungan habit.
    phone.done = [{'id': id, 'day': '2026-12-14', 'count': 0}];
    await store.collectDone();
    expect(report['done'], null);

    store.moveTasks([store.tasks[2], store.tasks[4]], '2026-12-15');
    expect(store.toast!.text, '2 tugas dipindah ke Selasa.');
    store.toast!.undo!();
    expect([store.tasks[2]['due'], store.tasks[4]['due']], ['2026-12-12', '2026-12-14']);
    store.removeTask(report['id'] as String);
    expect(store.tasks, hasLength(4));
    store.toast!.undo!();
    expect(store.tasks[1]['title'], 'Laporan');
    store.setHidden('hideTasks', true);
    expect(alarms(store, 'tugas-'), isEmpty);
  });

  test('cadangan memuat tugas, jadwal pekanan, dan patokan habit', () async {
    final store = await open();
    store.addIdea({'group': 'sehat', 'title': 'Jalan', 'days': [1], 'after': 'makan malam'});
    await store.saveAgenda({'id': null, 'title': 'Kelas', 'date': '2026-12-15', 'time': '08:00', 'end': '09:40', 'place': 'Lab 2', 'friends': ['Budi', 'Ani'], 'days': [2, 4], 'until': '2026-12-24', 'remind': 30});
    await store.saveAgenda({'id': null, 'title': 'Lama', 'date': '2026-12-15', 'time': ''});
    await store.saveTask({'id': null, 'title': 'Laporan', 'due': '2026-12-16', 'time': '23:59', 'group': 'Kuliah', 'star': true, 'steps': [{'text': 'Bab [1]', 'done': true}, {'text': 'Bab 2', 'done': false}], 'note': 'Format IEEE\nmaks. 5 halaman', 'remind': 'day'});
    final file = readBackup(writeBackup(store.snapshot(), now), now).data;
    expect(file['agenda'], store.data['agenda']);
    expect(file['tasks'], store.data['tasks']);
    expect((file['habits'] as List).last['after'], 'makan malam');
    expect(summarize(file)['tasks'], 1);
    final other = await open();
    await other.restore(file, replace: false);
    expect(other.tasks.single['title'], 'Laporan');
  });

  test('widget: baris hari ini, dicentang, dan nama disembunyikan saat dikunci', () async {
    final store = await open();
    store.addIdea({'group': 'sehat', 'title': 'Minum air', 'days': everyDay, 'target': 8, 'unit': 'gelas', 'step': 1});
    await store.saveTask({'id': null, 'title': 'Laporan', 'due': '2026-12-14', 'time': '', 'steps': <dynamic>[]});
    final schedule = {'2026-12-14': {'subuh': '04:00', 'terbit': '05:20', 'dzuhur': '11:50', 'ashar': '15:10', 'maghrib': '18:00', 'isya': '19:10'}};
    List<dynamic> rows() => widgetPlan(store.data, schedule, now)['rows']['2026-12-14'] as List;
    expect(rows().map((row) => row[7]).join(), 'sssssht');
    expect(rows()[2].sublist(1), ['Ashar', 0, 1, 1, '15:10', DateTime(2026, 12, 14, 15, 10).millisecondsSinceEpoch, 's']);
    final water = rows()[5] as List;
    expect(water.sublist(1), ['Minum air', 0, 8, 1, 'gelas', 0, 'h']);
    phone.done = [{'id': water[0], 'day': '2026-12-14', 'count': 1}, {'id': water[0], 'day': '2026-12-14', 'count': 8}];
    await store.collectDone();
    expect(checked(store.log, store.today, water[0]), true);
    store.settings['lock'] = true;
    expect(widgetPlan(store.data, schedule, now)['rows'], isEmpty);
  });

  test('bangkit lagi: hanya habit yang pernah jalan dan terlewat dua kali atau lebih', () {
    Item habit(String id, String group) => {'id': id, 'title': id, 'group': group, 'days': everyDay, 'created': '2026-12-01', 'archived': null};
    final data = <String, dynamic>{'habits': [habit('subuh', 'salat'), habit('lari', 'sehat'), habit('baca', 'belajar'), habit('baru', 'sehat')], 'excused': <String, dynamic>{}, 'log': <String, dynamic>{'2026-12-10': ['lari', 'subuh'], '2026-12-13': ['baca']}};
    expect(missedRun(data['habits'][1] as Item, data, now), 3);
    expect(comeback(data, now)?['id'], 'lari');
    data['log']['2026-12-14'] = ['lari'];
    expect(comeback(data, now), null);
    expect(partOf({'title': 'x', 'time': '', 'after': 'makan malam'}, null), 'malam');
  });
}
