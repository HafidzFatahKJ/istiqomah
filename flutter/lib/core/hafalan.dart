import 'logic.dart';
import 'quran.dart';
import 'quran_index.dart';

// Muraja'ah hafalan. Satu hafalan: surah utuh, satu halaman, atau potongan 1/2 atau 1/4 halaman.
// { id, kind: surah|page, surah, page, part, parts, from: 's:a', to: 's:a', added, step, due }

/// Jarak mengulang dalam hari. Lancar naik satu tingkat, Perlu ulang kembali ke awal.
const reviewGaps = [1, 3, 7, 14, 30];

/// Yang perlu diulang hari ini: paling lama tertunda lebih dulu, paling banyak [limit]. Sisanya menunggu giliran.
List<Item> dueToday(List<dynamic> hafalan, String today, int limit) => sorted(
      hafalan.cast<Item>().where((item) => (item['due'] as String).compareTo(today) <= 0),
      (a, b) => switch ((a['due'] as String).compareTo(b['due'] as String)) { 0 => (a['added'] as String).compareTo(b['added'] as String), final order => order },
    ).take(limit).toList();

/// Hafalan setelah diulang hari ini.
Item reviewed(Item item, {required bool fluent, required String today}) {
  final step = fluent ? (((item['step'] ?? 0) as int) + 1).clamp(0, reviewGaps.length - 1) : 0;
  return {...item, 'step': step, 'due': dayKey(addDays(fromKey(today), fluent ? reviewGaps[step] : 1))};
}

String hafalanName(Item item) => item['kind'] == 'surah'
    ? 'QS ${surahName(item['surah'] as int)}'
    : 'Halaman ${item['page']}${(item['parts'] as int) > 1 ? ', bagian ${item['part']} dari ${item['parts']}' : ''}';

/// Misalnya "Al-Baqarah 146–150", atau "Al-Baqarah 286 – Ali 'Imran 3" jika melewati batas surah.
String ayatRange(Item item) {
  final [fs, fa] = (item['from'] as String).split(':').map(int.parse).toList();
  final [ts, ta] = (item['to'] as String).split(':').map(int.parse).toList();
  if (fs != ts) return '${surahName(fs)} $fa – ${surahName(ts)} $ta';
  return fa == ta ? '${surahName(fs)} $fa' : '${surahName(fs)} $fa–$ta';
}

/// Ayat awal dan akhir satu bagian halaman. [lines] adalah baris halaman: [[[surah, ayat, teks], ...], ...],
/// dengan baris kepala surah dan basmalah yang dilewati.
/// Ayat dibagi rata menurut urutannya, karena batas 1/4 halaman di mushaf tidak tercatat di data.
({String from, String to}) pagePart(List<List<dynamic>> lines, int part, int parts) {
  final verses = <String>[];
  for (final [surah as int, ayat as int, _] in lines.expand((line) => line).whereType<List<dynamic>>().where((part) => part.length == 3)) {
    final id = '$surah:$ayat';
    if (verses.isEmpty || verses.last != id) verses.add(id);
  }
  final size = verses.length / parts;
  final first = ((part - 1) * size).floor(), last = (part * size).ceil() - 1;
  return (from: verses[first.clamp(0, verses.length - 1)], to: verses[last.clamp(first, verses.length - 1)]);
}

/// Halaman tempat hafalan dimulai, untuk tombol baca.
int hafalanPage(Item item) => item['kind'] == 'surah' ? surahs[(item['surah'] as int) - 1].page : item['page'] as int;
