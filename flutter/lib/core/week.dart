import 'logic.dart';

/// Rekap satu pekan, Ahad sampai Sabtu.
class Week {
  Week(this.start, this.rates, this.counts, this.before);
  final DateTime start;
  final List<double?> rates; // tujuh hari, null = tidak ada yang dihitung

  /// Setiap habit dengan jumlah selesai dan jumlah seharusnya, salat termasuk.
  final List<({Item habit, int done, int due})> counts;
  final double? before; // rata-rata pekan sebelumnya

  DateTime get end => addDays(start, 6);
  int get done => counts.fold(0, (sum, item) => sum + item.done);
  int get due => counts.fold(0, (sum, item) => sum + item.due);
  double? get average => _average(rates);

  static double part(({Item habit, int done, int due}) item) => item.done / item.due;
  ({Item habit, int done, int due})? _top(bool salat) {
    final items = [for (final item in counts) if ((item.habit['group'] == 'salat') == salat && item.done > 0) item];
    return items.isEmpty ? null : items.reduce((a, b) => part(b) > part(a) ? b : a);
  }

  /// Salat dan habit yang paling terjaga. Kosong jika belum ada yang selesai.
  ({Item habit, int done, int due})? get salat => _top(true);
  ({Item habit, int done, int due})? get habit => _top(false);

  /// Yang paling sering terlewat, hanya jika minimal dua kali.
  ({Item habit, int done, int due})? get weak {
    final items = [for (final item in counts) if (item.due - item.done >= 2) item];
    return items.isEmpty ? null : items.reduce((a, b) => part(b) < part(a) ? b : a);
  }

  /// Satu saran yang bisa langsung dikerjakan.
  String get advice {
    final item = weak;
    if (item == null) return 'Pekan yang terjaga. Pertahankan dulu sebelum menambah habit baru.';
    final title = item.habit['title'], target = (item.habit['target'] ?? 1) as num, missed = '$title terlewat ${item.due - item.done} kali.';
    if (item.habit['id'] == 'subuh') return '$missed Pekan ini, coba tidur lebih awal dan nyalakan suara azan Subuh.';
    if (item.habit['group'] == 'salat') return '$missed Pekan ini, coba berhenti dari kegiatan 5 menit sebelum azan.';
    if (target > 1) return '$missed Targetnya sekarang ${'$target ${item.habit['unit'] ?? ''}'.trim()}. Coba kecilkan sampai terasa ringan.';
    if (((item.habit['time'] ?? '') as String).isEmpty) return '$missed Beri jam pengingat supaya punya tempat di harimu.';
    return '$missed Coba pindahkan jamnya ke waktu yang lebih longgar.';
  }
}

double? _average(Iterable<double?> rates) {
  final known = rates.nonNulls;
  return known.isEmpty ? null : known.reduce((a, b) => a + b) / known.length;
}

/// Ahad awal pekan terakhir yang sudah selesai.
DateTime lastWeek(DateTime today) => addDays(DateTime(today.year, today.month, today.day), -(today.weekday % 7) - 7);

/// null jika tidak ada yang dihitung pada pekan itu.
Week? weekOf(Item data, DateTime start) {
  final log = data['log'] as Item, excused = data['excused'] as Item;
  final days = [for (var i = 0; i < 7; i++) addDays(start, i)];
  final counts = <({Item habit, int done, int due})>[];
  for (final habit in (data['habits'] as List).cast<Item>()) {
    var done = 0, due = 0;
    for (final day in days) {
      final ok = checked(log, dayKey(day), habit['id']);
      if (ok) done++;
      if (ok || isDue(habit, day, excused)) due++;
    }
    if (due > 0) counts.add((habit: habit, done: done, due: due));
  }
  if (counts.isEmpty) return null;
  return Week(start, [for (final day in days) dayRate(data, day)], counts, _average([for (final day in days) dayRate(data, addDays(day, -7))]));
}
