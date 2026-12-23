import 'finance.dart';
import 'logic.dart';
import 'online.dart';
import 'plan.dart';

// Menyusun daftar pengingat untuk Android. Bentuknya sama dengan yang dibaca Reminders.java.

const sounds = [('adzan', 'Adzan'), ('lonceng', 'Lonceng'), ('hp', 'Suara bawaan HP'), ('senyap', 'Tanpa suara')];

/// Suara untuk satu habit, 'agenda', atau 'utang'. Bawaannya adzan untuk salat dan lonceng untuk yang lain.
Item soundOf(Item settings, String id, [String? group]) {
  final chosen = settings['byId'][id] ?? (group == 'salat' ? 'adzan' : 'lonceng');
  final all = [...sounds, for (final file in settings['files'] as List) (file['id'] as String, file['name'] as String)];
  final (sound, name) = all.firstWhere((item) => item.$1 == chosen, orElse: () => sounds[1]);
  return {'sound': sound, 'soundName': name};
}

Item buildReminders(Item data, Item online, DateTime now) {
  final settings = data['settings'] as Item, chosen = settings['sounds'] as Item;
  final active = [for (final habit in data['habits'] as List) if (((habit['archived'] ?? '') as String).isEmpty) habit as Item];
  Item sound(Item habit) => soundOf(chosen, habit['id'] as String, habit['group'] as String);
  final times = upcomingSalat(online['schedule'] as Item, now, 60);
  final salat = settings['autoSalat'] == true ? times : const <({String id, DateTime at})>[];
  final items = <Item>[];
  for (final (:id, :at) in salat) {
    final habit = active.where((entry) => entry['id'] == id).firstOrNull;
    if (habit == null) continue;
    items.add({
      'id': id,
      'at': at.millisecondsSinceEpoch,
      'title': 'Waktu salat ${habit['title']}',
      'body': 'Pukul ${pad2(at.hour)}.${pad2(at.minute)}, ${cityName(online['city'] as Item)}',
      'action': 'Sudah salat',
      ...sound(habit),
    });
  }
  if (settings['matsuratRemind'] == true) {
    for (final (:id, :at) in times) {
      if (id != 'subuh' && id != 'ashar') continue;
      final part = id == 'subuh' ? 'pagi' : 'petang';
      items.add({
        'id': 'matsurat-$part',
        'at': at.add(const Duration(minutes: 15)).millisecondsSinceEpoch,
        'title': "Waktunya Al-Ma'tsurat $part",
        'body': 'Ketuk untuk membuka bacaannya.',
        'action': 'Sudah dibaca',
        'page': 'dzikir',
        ...soundOf(chosen, 'matsurat'),
      });
    }
  }
  for (final habit in active) {
    final prayer = habit['group'] == 'salat';
    final time = (habit['time'] ?? '') as String;
    // Jam salat yang diisi manual dipakai lagi jika jadwal otomatis kosong.
    final days = [for (final day in habit['days'] as List) if (day != fastDay) '$day']; // hari puasa sunah tidak tetap, jadi tanpa jam
    if (time.isEmpty || days.isEmpty || (salat.isNotEmpty && prayer)) continue;
    final [hour, minute] = time.split(':').map(int.parse).toList();
    items.add({
      'id': habit['id'],
      'days': days,
      'hour': hour,
      'minute': minute,
      'title': prayer ? 'Waktu salat ${habit['title']}' : habit['title'],
      'body': prayer ? 'Pukul ${time.replaceFirst(':', '.')}' : 'Saatnya dikerjakan.',
      'action': prayer ? 'Sudah salat' : 'Sudah dikerjakan',
      ...sound(habit),
    });
  }
  for (final item in data['agenda'] as List) {
    final place = (item['place'] ?? '') as String;
    for (final at in agendaAlarms(item as Item, now)) {
      items.add({
        'id': 'agenda-${item['id']}',
        'at': at.millisecondsSinceEpoch,
        'title': item['title'],
        'body': item['remind'] == null ? 'Agenda pukul ${(item['time'] as String).replaceFirst(':', '.')}' : '${item['remind'] == 1440 ? 'Besok pukul' : 'Pukul'} ${hoursText(item).replaceAll(':', '.')}${place.isEmpty ? '' : ', di $place'}',
        'action': 'Selesai',
        ...soundOf(chosen, 'agenda'),
      });
    }
  }
  final tasks = settings['hideTasks'] == true ? const <Item>[] : openTasks(data);
  for (final task in tasks) {
    final time = (task['time'] ?? '') as String;
    for (final at in taskAlarms(task, now)) {
      items.add({
        'id': 'tugas-${task['id']}',
        'at': at.millisecondsSinceEpoch,
        'title': task['title'],
        'body': 'Tenggatnya ${dayKey(at) == task['due'] ? 'hari ini' : 'besok'}${time.isEmpty ? '' : ' pukul ${time.replaceFirst(':', '.')}'}.',
        'action': 'Selesai',
        'page': 'tasks',
        ...soundOf(chosen, 'tugas'),
      });
    }
  }
  final open = [if (settings['hideMoney'] != true) for (final debt in data['debts'] as List) if (debtState(debt as Item, data['tx'] as Item).left > 0) debt];
  for (final debt in open) {
    final due = (debt['due'] ?? '') as String;
    if (due.isEmpty) continue;
    final at = atTime(due, '09:00');
    if (!at.isAfter(now)) continue;
    items.add({
      'id': 'utang-${debt['id']}',
      'at': at.millisecondsSinceEpoch,
      'title': debt['kind'] == 'owe' ? 'Jatuh tempo utang ke ${debt['person']}' : 'Jatuh tempo piutang dari ${debt['person']}',
      'body': 'Buka Keuangan untuk mencatat pembayarannya.',
      'action': 'Sudah dibaca',
      ...soundOf(chosen, 'utang'),
    });
  }
  return {
    'items': items,
    'keep': [
      for (final habit in active) habit['id'],
      if (settings['matsuratRemind'] == true) ...['matsurat-pagi', 'matsurat-petang'],
      for (final item in data['agenda'] as List) 'agenda-${item['id']}',
      for (final task in tasks) 'tugas-${task['id']}',
      for (final debt in open) 'utang-${debt['id']}',
    ],
    'sticky': settings['sticky'],
  };
}

/// Habit yang hari ini tidak perlu diingatkan lagi: sudah selesai, atau sedang berhalangan.
Item settledToday(Item data, DateTime now) {
  final day = dayKey(now);
  final log = data['log'] as Item, excused = data['excused'] as Item;
  return {
    'day': day,
    'ids': [
      for (final habit in (data['habits'] as List).cast<Item>())
        if (checked(log, day, habit['id']) || (isPlanned(habit, now) && !isDue(habit, now, excused))) habit['id'],
      for (final task in tasksOf(data)) if (task['done'] == day) 'tugas-${task['id']}',
    ],
  };
}

/// Menandai selesai dari tombol di notifikasi dan dari widget. Widget menyebut hitungannya, 0 berarti dibatalkan.
/// Agenda tidak punya centang, jadi dilewati.
void applyDone(Item data, List<dynamic> done) {
  final log = data['log'] as Item;
  for (final item in done) {
    final day = item['day'] as String, id = item['id'] as String, count = item['count'] as num?;
    if (id.startsWith('tugas-')) {
      final task = tasksOf(data).where((task) => 'tugas-${task['id']}' == id).firstOrNull;
      // Notifikasi H-1 ditekan hari ini atau besoknya, jadi harinya mengikuti notifikasinya.
      if (task != null) task['done'] = count == 0 ? null : day;
      continue;
    }
    if (count != null) {
      final habit = (data['habits'] as List).cast<Item>().where((habit) => habit['id'] == id).firstOrNull;
      if (habit != null) setCount(habit, data, day, count);
      continue;
    }
    if ((data['habits'] as List).any((habit) => habit['id'] == item['id']) && !checked(log, day, item['id'])) {
      log[day] = [...?log[day] as List?, item['id']];
    }
  }
}

const _salatNames = {'subuh': 'Subuh', 'dzuhur': 'Dzuhur', 'ashar': 'Ashar', 'maghrib': 'Maghrib', 'isya': 'Isya'};

/// Isi widget untuk 14 hari, supaya tetap benar walau aplikasi tidak dibuka. Keuangan tidak pernah ditampilkan.
Item widgetData(Item data, Item schedule, DateTime now) {
  final log = data['log'] as Item, excused = data['excused'] as Item;
  final days = <String, dynamic>{};
  for (var i = 0; i < 14; i++) {
    final date = addDays(now, i), key = dayKey(date);
    final due = [for (final habit in (data['habits'] as List).cast<Item>()) if (isDue(habit, date, excused)) habit['id']];
    days[key] = [due.where((id) => checked(log, key, id)).length, due.length];
  }
  return {
    'salat': [for (final (:id, :at) in upcomingSalat(schedule, now, 14)) [at.millisecondsSinceEpoch, '${_salatNames[id]} ${pad2(at.hour)}:${pad2(at.minute)}']],
    'days': days,
  };
}

/// Isi widget beserta daftarnya, supaya bisa dicentang tanpa membuka aplikasi. Jika aplikasi dikunci, namanya tidak ikut.
/// Satu baris: [id, nama, hitungan, target, langkah, keterangan, boleh dicentang sejak, jenis].
/// Jenis: s salat, h habit, t tugas, j jadwal.
Item widgetPlan(Item data, Item schedule, DateTime now) {
  final settings = data['settings'] as Item, excused = data['excused'] as Item, tasks = settings['hideTasks'] != true;
  final rows = <String, dynamic>{}, today = dayKey(now);
  for (var i = 0; settings['lock'] != true && i < 7; i++) {
    final date = addDays(now, i), key = dayKey(date);
    List<Object?> habit(Item item) {
      final salat = item['group'] == 'salat', time = salat ? (schedule[key]?[item['id']] as String?) : null;
      final target = (item['target'] ?? 1) as num, unit = (item['unit'] ?? '') as String;
      return [item['id'], item['title'], habitCount(item, data, key), target, item['step'] ?? 1, salat ? time ?? '' : target > 1 ? unit : afterText(item).isNotEmpty ? afterText(item) : item['time'] ?? '', time == null ? 0 : atTime(key, time).millisecondsSinceEpoch, salat ? 's' : 'h'];
    }

    final due = [for (final item in (data['habits'] as List).cast<Item>()) if (isDue(item, date, excused)) item];
    rows[key] = [
      for (final item in due) if (item['group'] == 'salat') habit(item),
      for (final item in due) if (item['group'] != 'salat') habit(item),
      if (tasks) ...[
        for (final item in agendaOn(data, date)) ['agenda-${item['id']}', item['title'], 0, 0, 0, [hoursText(item), (item['place'] ?? '') as String].where((part) => part.isNotEmpty).join(', '), 0, 'j'],
        for (final task in tasksOn(data, key, i == 0 ? today : key)) ['tugas-${task['id']}', task['title'], isDone(task) ? 1 : 0, 1, 1, dueText(task, key), 0, 't'],
      ],
    ];
  }
  return {...widgetData(data, schedule, now), 'rows': rows, 'tasks': tasks};
}
