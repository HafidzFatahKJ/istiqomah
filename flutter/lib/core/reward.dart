import 'dart:math';

import 'logic.dart';

/// Poin: 10 untuk setiap habit atau ibadah yang selesai, 100 untuk setiap khatam.
int points(Item data) =>
    (data['log'] as Item).values.fold<int>(0, (sum, ids) => sum + (ids as List).length * 10) +
    (data['khatams'] as List).where((item) => item['end'] != null).length * 100;

/// Level naik makin lama makin jauh: level n dicapai di 100 × (n-1)² poin.
int level(int points) => sqrt(points / 100).floor() + 1;
int levelStart(int level) => 100 * (level - 1) * (level - 1);

/// Bangunan di pemandangan menurut level: (level mulai, yang bertambah).
const mosqueStages = [(1, 'musala kecil'), (3, 'kubah'), (5, 'menara pertama'), (8, 'menara kedua'), (12, 'taman'), (16, 'air mancur')];
int mosqueStage(Item data) {
  final now = level(points(data));
  return mosqueStages.where((stage) => stage.$1 <= now).length;
}

/// Hari beruntun terpanjang yang berisi minimal satu habit selesai.
int bestRun(Item data) {
  final days = [for (final MapEntry(:key, :value) in (data['log'] as Item).entries) if ((value as List).isNotEmpty) key]..sort();
  var best = 0, run = 0;
  String? last;
  for (final day in days) {
    run = last != null && daysBetween(last, day) == 1 ? run + 1 : 1;
    best = max(best, run);
    last = day;
  }
  return best;
}

/// Lencana: (ikon, nama, syarat, sudah didapat).
List<({String icon, String name, String rule, bool won})> badges(Item data) {
  final run = bestRun(data), qadha = (data['qadha'] ?? const <String, dynamic>{}) as Item;
  return [
    (icon: 'rumah', name: 'Pintu', rule: 'Selesaikan habit pertama', won: run >= 1),
    (icon: 'lentera', name: 'Lentera', rule: '7 hari beruntun', won: run >= 7),
    (icon: 'kubah', name: 'Kubah', rule: '30 hari beruntun', won: run >= 30),
    (icon: 'bintang', name: 'Menara', rule: '100 hari beruntun', won: run >= 100),
    (icon: 'buku', name: 'Khatam', rule: "Khatam Al-Qur'an", won: (data['khatams'] as List).any((item) => item['end'] != null)),
    (icon: 'target', name: 'Hafiz', rule: 'Catat hafalan pertama', won: (data['hafalan'] as List?)?.isNotEmpty ?? false),
    (icon: 'dinar', name: 'Lunas', rule: 'Lunasi semua qadha salat', won: qadha.isNotEmpty && qadha.values.every((left) => left == 0)),
  ];
}
