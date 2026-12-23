import 'logic.dart';
import 'text.dart';

// Tugas punya tenggat dan bisa dicentang. Jadwal (nama lamanya agenda) punya jam dan bisa berulang setiap pekan.

const taskGroups = ['Kuliah', 'Kerja', 'Rumah', 'Pribadi'];

/// Pengingat tugas: 'auto' sehari sebelum dan pada harinya, 'day' pada harinya saja, 'off' tidak diingatkan.
const taskReminders = [('auto', 'Sehari sebelum dan pada harinya'), ('day', 'Pada harinya saja'), ('off', 'Tidak diingatkan')];

/// Menit sebelum jadwal mulai. -1 berarti tidak diingatkan.
const agendaReminders = [(0, 'Tepat waktu'), (10, '10 menit sebelum'), (30, '30 menit sebelum'), (60, '1 jam sebelum'), (1440, 'Sehari sebelum'), (-1, 'Tidak diingatkan')];

String _text(Item item, String name) => (item[name] ?? '') as String;
List<int> _days(Item item) => ((item['days'] ?? const <dynamic>[]) as List).cast<int>();
bool repeats(Item item) => _days(item).isNotEmpty;
List<String> friendsOf(Item item) => ((item['friends'] ?? const <dynamic>[]) as List).cast<String>();

/// Apakah jadwal ini ada pada tanggal tersebut.
bool isOn(Item item, DateTime date) {
  final key = dayKey(date), first = item['date'] as String, last = _text(item, 'until');
  if (!repeats(item)) return key == first;
  return key.compareTo(first) >= 0 && (last.isEmpty || key.compareTo(last) <= 0) && _days(item).contains(date.weekday);
}

int _byTime(Item a, Item b) => _text(a, 'time').compareTo(_text(b, 'time'));

/// Jadwal satu hari, yang tanpa jam lebih dulu.
List<Item> agendaOn(Item data, DateTime date) => sorted([for (final item in (data['agenda'] as List).cast<Item>()) if (isOn(item, date)) item], _byTime);

/// Tanggal terdekat jadwal ini, mulai dari [from]. Null jika sudah lewat semua.
DateTime? nextDay(Item item, DateTime from) {
  final first = fromKey(item['date'] as String), start = first.isAfter(from) ? first : fromKey(dayKey(from));
  for (var i = 0; i < (repeats(item) ? 7 : 1); i++) {
    if (isOn(item, addDays(start, i))) return addDays(start, i);
  }
  return null;
}

/// Tugas belum ada sampai pertama kali dibuat.
List<Item> tasksOf(Item data) => ((data['tasks'] ?? const <dynamic>[]) as List).cast<Item>();
bool isDone(Item task) => _text(task, 'done').isNotEmpty;

/// Yang paling dekat tenggatnya lebih dulu, lalu yang penting. Tanpa tenggat di belakang.
int compareTasks(Item a, Item b) {
  String or(String text, String empty) => text.isEmpty ? empty : text;
  String key(Item item) => '${or(_text(item, 'due'), '9')} ${item['star'] == true ? 0 : 1} ${or(_text(item, 'time'), '99')}';
  return key(a).compareTo(key(b));
}

List<Item> openTasks(Item data) => sorted([for (final task in tasksOf(data)) if (!isDone(task)) task], compareTasks);

/// Tugas untuk layar Hari ini: yang terlewat, yang jatuh tempo hari itu, dan yang diselesaikan hari itu.
/// Yang terlewat hanya ikut di hari ini, bukan di tanggal lain.
List<Item> tasksOn(Item data, String day, String today) => sorted([
      for (final task in tasksOf(data))
        if (isDone(task) ? task['done'] == day : _text(task, 'due') == day || (day == today && _text(task, 'due').isNotEmpty && _text(task, 'due').compareTo(today) < 0)) task,
    ], (a, b) => isDone(a) == isDone(b) ? compareTasks(a, b) : (isDone(a) ? 1 : -1));

bool isLate(Item task, String today) => !isDone(task) && _text(task, 'due').isNotEmpty && _text(task, 'due').compareTo(today) < 0;

/// 'Hari ini, 23:59', 'Besok', 'Terlewat 2 hari', atau 'Sab, 26 Des'.
String dueText(Item task, String today) {
  final due = _text(task, 'due'), time = _text(task, 'time');
  if (due.isEmpty) return 'Tanpa tenggat';
  final days = daysBetween(today, due);
  final name = days < 0 ? 'Terlewat ${-days} hari' : days == 0 ? 'Hari ini' : days == 1 ? 'Besok' : dateText(fromKey(due), days < 330 ? 'EEE, d MMM' : 'd MMM y');
  return time.isEmpty || days < 0 ? name : '$name, $time';
}

({int done, int all}) stepsOf(Item task) {
  final steps = ((task['steps'] ?? const <dynamic>[]) as List).cast<Item>();
  return (done: steps.where((step) => step['done'] == true).length, all: steps.length);
}

/// '08:00 sampai 09:40' atau '08:00'. Kosong jika jamnya tidak diisi.
String hoursText(Item item) => [_text(item, 'time'), _text(item, 'end')].where((part) => part.isNotEmpty).join(' sampai ');

String daysText(Item item) => (_days(item).toList()..sort()).map((day) => dateText(DateTime(2024, 1, day), 'EEEE')).join(', '); // 1 Januari 2024 hari Senin

/// Pengingat yang akan datang untuk satu jadwal. Jadwal lama tanpa isian diingatkan tepat waktu, seperti sebelumnya.
Iterable<DateTime> agendaAlarms(Item item, DateTime now, [int days = 60]) sync* {
  final time = _text(item, 'time'), before = (item['remind'] ?? 0) as int;
  if (time.isEmpty || before < 0) return;
  DateTime at(DateTime day) => atTime(dayKey(day), time).subtract(Duration(minutes: before));
  if (!repeats(item)) {
    final only = at(fromKey(item['date'] as String));
    if (only.isAfter(now)) yield only;
    return;
  }
  for (var i = 0; i < days; i++) {
    final day = addDays(now, i);
    if (isOn(item, day) && at(day).isAfter(now)) yield at(day);
  }
}

/// Pengingat yang akan datang untuk satu tugas: malam sebelumnya pukul 19.00, dan pagi harinya pukul 07.00.
Iterable<DateTime> taskAlarms(Item task, DateTime now) sync* {
  final due = _text(task, 'due'), time = _text(task, 'time'), kind = task['remind'] ?? 'auto';
  if (due.isEmpty || isDone(task) || kind == 'off') return;
  final morning = atTime(due, '07:00'), early = time.isEmpty ? morning : atTime(due, time).subtract(const Duration(hours: 1));
  for (final at in [if (kind == 'auto') atTime(dayKey(addDays(fromKey(due), -1)), '19:00'), early.isBefore(morning) ? early : morning]) {
    if (at.isAfter(now)) yield at;
  }
}

/// Teks undangan untuk dikirim lewat WhatsApp atau aplikasi lain.
String inviteText(Item item, DateTime day) => [
      item['title'] as String,
      repeats(item) ? 'Setiap ${daysText(item)}, mulai ${dateText(day, 'd MMMM y')}' : dateText(day, 'EEEE, d MMMM y'),
      if (hoursText(item).isNotEmpty) 'Pukul ${hoursText(item)}',
      if (_text(item, 'place').isNotEmpty) 'Tempat: ${item['place']}',
      if (friendsOf(item).isNotEmpty) 'Bersama: ${friendsOf(item).join(', ')}',
    ].join('\n');

const _icsDays = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

/// File kalender (RFC 5545) yang bisa dibuka Google Kalender dan kalender lain. Jamnya mengikuti jam setempat penerima.
String icsText(Item item, DateTime day, DateTime now) {
  String plain(String text) => text.replaceAllMapped(RegExp(r'[\\;,]'), (match) => '\\${match[0]}').replaceAll('\n', r'\n');
  String date(DateTime at) => dayKey(at).replaceAll('-', '');
  String stamp(DateTime at) => '${date(at)}T${pad2(at.hour)}${pad2(at.minute)}00';
  final time = _text(item, 'time'), end = _text(item, 'end'), until = _text(item, 'until');
  final start = time.isEmpty ? day : atTime(dayKey(day), time);
  var finish = end.isEmpty ? start.add(const Duration(hours: 1)) : atTime(dayKey(day), end);
  if (!finish.isAfter(start)) finish = addDays(finish, 1).copyWith(hour: finish.hour, minute: finish.minute); // selesai lewat tengah malam
  final lines = [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Istiqomah//ID',
    'BEGIN:VEVENT',
    'UID:${item['id']}@istiqomah',
    'DTSTAMP:${stamp(now.toUtc())}Z',
    if (time.isEmpty) ...['DTSTART;VALUE=DATE:${date(day)}', 'DTEND;VALUE=DATE:${date(addDays(day, 1))}'] else ...['DTSTART:${stamp(start)}', 'DTEND:${stamp(finish)}'],
    if (repeats(item)) 'RRULE:FREQ=WEEKLY;BYDAY=${_days(item).map((day) => _icsDays[day - 1]).join(',')}${until.isEmpty ? '' : ';UNTIL=${until.replaceAll('-', '')}${time.isEmpty ? '' : 'T235959'}'}',
    'SUMMARY:${plain(item['title'] as String)}',
    if (_text(item, 'place').isNotEmpty) 'LOCATION:${plain(item['place'] as String)}',
    if (friendsOf(item).isNotEmpty) 'DESCRIPTION:${plain('Bersama: ${friendsOf(item).join(', ')}')}',
    'END:VEVENT',
    'END:VCALENDAR',
  ];
  return '${lines.map(_fold).join('\r\n')}\r\n';
}

/// Baris kalender paling panjang 75 byte. Sambungannya diawali spasi.
String _fold(String line) {
  final out = StringBuffer();
  var size = 0;
  for (final rune in line.runes) {
    final bytes = rune < 0x80 ? 1 : rune < 0x800 ? 2 : rune < 0x10000 ? 3 : 4;
    if (size + bytes > 73) {
      out.write('\r\n ');
      size = 1;
    }
    out.writeCharCode(rune);
    size += bytes;
  }
  return '$out';
}

// --- Setelah apa, dan bangkit lagi ---

/// Kejadian harian yang bisa dijadikan patokan habit, beserta bagian harinya.
const anchors = {
  'bangun tidur': 'pagi', 'Subuh': 'pagi', 'sarapan': 'pagi', 'Dzuhur': 'siang', 'makan siang': 'siang', 'Ashar': 'sore',
  'pulang kuliah atau kerja': 'sore', 'Maghrib': 'malam', 'makan malam': 'malam', 'Isya': 'malam', 'sebelum tidur': 'malam',
};

/// 'Setelah Subuh', atau 'Sebelum tidur' apa adanya. Kosong jika tidak diatur.
String afterText(Item habit) => switch (_text(habit, 'after')) { '' => '', final text when text.toLowerCase().startsWith('sebelum') => '${text[0].toUpperCase()}${text.substring(1)}', final text => 'Setelah $text' };

/// Berapa kali berturut-turut habit terlewat sampai kemarin. Hari libur dan udzur dilewati.
int missedRun(Item habit, Item data, DateTime today) {
  var count = 0;
  for (var i = 1; i <= 14; i++) {
    final day = addDays(today, -i), key = dayKey(day);
    if (key.compareTo(habit['created'] as String) < 0 || checked(data['log'] as Item, key, habit['id'])) break;
    if (isDue(habit, day, data['excused'] as Item, key)) count++;
  }
  return count;
}

/// Hari beruntun terpanjang yang pernah dicapai satu habit.
int bestStreak(Item habit, Item data, DateTime today) {
  var best = 0, run = 0;
  final created = habit['created'] as String;
  for (var day = fromKey(created); !day.isAfter(today); day = addDays(day, 1)) {
    final key = dayKey(day);
    if (checked(data['log'] as Item, key, habit['id'])) {
      if (++run > best) best = run;
    } else if (key != dayKey(today) && isDue(habit, day, data['excused'] as Item, key)) {
      run = 0;
    }
  }
  return best;
}

/// Habit untuk diajak bangkit lagi: yang terlewat 2 kali atau lebih, dijadwalkan hari ini, dan pernah dikerjakan.
/// Salat tidak ikut, karena salat bukan pilihan untuk dikecilkan.
Item? comeback(Item data, DateTime now) {
  final log = data['log'] as Item, today = dayKey(now), done = {for (final ids in log.values) ...ids as List};
  Item? best;
  var most = 1;
  for (final habit in (data['habits'] as List).cast<Item>()) {
    if (habit['group'] == 'salat' || !isDue(habit, now, data['excused'] as Item) || checked(log, today, habit['id']) || !done.contains(habit['id'])) continue;
    final run = missedRun(habit, data, now);
    if (run > most) (best, most) = (habit, run);
  }
  return best;
}
