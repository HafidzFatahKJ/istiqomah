import 'dart:math';

import 'logic.dart';
import 'quran_index.dart';

const pages = 604;
const verseCount = 6236;

String arabic(int number) => '$number'.replaceAllMapped(RegExp(r'\d'), (digit) => String.fromCharCode(0x660 + int.parse(digit[0]!)));
String surahName(int surah) => surahs[surah - 1].latin;
String verseName(int surah, int ayat) => 'QS ${surahName(surah)}: $ayat';

/// Ayat ke-n dari seluruh Al-Qur'an, mulai dari 0.
(int, int) verseAt(int index) {
  var surah = 0, rest = index;
  while (rest >= surahs[surah].count) {
    rest -= surahs[surah++].count;
  }
  return (surah + 1, rest + 1);
}

/// Ayat acak yang tetap sama sepanjang hari, dan tidak berulang sebelum semua ayat terpilih.
(int, int) dailyVerse(DateTime date) {
  final day = DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/ 86400000;
  return verseAt((day * 3877 + 1441) % verseCount); // 3877 tidak punya faktor yang sama dengan 6236
}

(int, int)? nextVerse(int surah, int ayat) => ayat < surahs[surah - 1].count ? (surah, ayat + 1) : surah < 114 ? (surah + 1, 1) : null;

int juzOf(int surah, int ayat) => juzStarts.lastIndexWhere((start) => start.$1 < surah || (start.$1 == surah && start.$2 <= ayat)) + 1;

const _marks = {'a': 'āáàâäãå', 'i': 'īíìîï', 'u': 'ūúùûü', 'e': 'ēéèêë', 'o': 'ōóòôöõ', 'd': 'ḍḏ', 'h': 'ḥḫ', 's': 'ṣšś', 't': 'ṭṯ', 'z': 'ẓžż', 'g': 'ġğ', 'n': 'ñ', 'c': 'ç'};
final _plain = {
  for (final MapEntry(:key, :value) in _marks.entries)
    for (final rune in value.runes) String.fromCharCode(rune): key,
};
const _pairs = {'sh': 's', 'sy': 's', 'ts': 's', 'th': 't'};

/// Menyamakan ejaan yang sering berbeda, misalnya Al Baqoroh, Al-Baqarah, dan albaqarah.
String _simple(String text) => text
    .toLowerCase()
    .split('')
    .map((char) => _plain[char] ?? char)
    .join()
    .replaceAll(RegExp('[^a-z0-9]'), '')
    .replaceAllMapped(RegExp('sh|sy|ts|th|dz|dh|zh'), (pair) => _pairs[pair[0]] ?? 'z')
    .replaceAll('q', 'k')
    .replaceAll('o', 'a')
    .replaceAllMapped(RegExp(r'([a-z])\1+'), (same) => same[1]!);

List<int> _search(String value) {
  final key = _simple(value);
  if (key.isEmpty) return const [];
  final isNumber = RegExp(r'^\d+$').hasMatch(key);
  bool matches(Surah item) {
    final latin = _simple(item.latin);
    return latin.contains(key) || (key.length > 4 && key.startsWith(latin)) || _simple(item.arti).contains(key);
  }

  final found = [for (final (i, item) in surahs.indexed) if ('${i + 1}' == key || (!isNumber && matches(item))) i + 1];
  int exact(int surah) => _simple(surahs[surah - 1].latin) == key ? 0 : 1;
  return sorted(found, (a, b) => exact(a) - exact(b));
}

/// Mencari surah dari nama, nomor, atau arti. '2:255' dan 'yasin 5' langsung menunjuk ayatnya (0 = tidak disebut).
List<({int surah, int ayat})> findSurah(String query) {
  final text = query.trim();
  if (text.isEmpty) return [for (var i = 1; i <= 114; i++) (surah: i, ayat: 0)];
  final match = RegExp(r'^(.*?)(?:[\s:]+(\d+))?$').firstMatch(text);
  final verse = int.tryParse(match?[2] ?? '');
  if (verse != null) {
    final exact = [
      for (final surah in _search(match![1]!))
        if (verse >= 1 && verse <= surahs[surah - 1].count) (surah: surah, ayat: verse),
    ];
    if (exact.isNotEmpty) return exact;
  }
  return [for (final surah in _search(text)) (surah: surah, ayat: 0)];
}

typedef KhatamState = ({int page, int goal, int todo, int read, int left, bool late, bool done, int percent});

/// Khatam: { start, due, from, log: { '2026-12-14': halaman terakhir } }.
KhatamState khatamState(Item khatam, String today) {
  final log = khatam['log'] as Map;
  final from = (khatam['from'] as num).toInt();
  int at(String key) => (log[key] as num).toInt();
  final days = log.keys.cast<String>().where((key) => key.compareTo(today) <= 0).toList()..sort();
  final page = days.isEmpty ? from : at(days.last);
  final before = days.where((key) => key.compareTo(today) < 0);
  final base = before.isEmpty ? from : at(before.last); // halaman saat hari ini dimulai
  final due = khatam['due'] as String;
  final left = max(1, daysBetween(today, due) + 1); // termasuk hari ini
  final goal = min(pages, base + ((pages - base) / left).ceil());
  return (
    page: page,
    goal: goal,
    todo: max(0, goal - page),
    read: max(0, page - base),
    left: left,
    late: due.compareTo(today) < 0 && page < pages,
    done: page >= pages,
    percent: (page / pages * 100).round(),
  );
}

String khatamDue(String today, int length) => dayKey(addDays(fromKey(today), length - 1));

/// Membuang tanda HTML dan merapikan tanda hubung yang rusak di data tafsir, lalu membaginya per paragraf.
List<String> tafsirText(String text) => [
      for (final part in text.replaceAll(RegExp('<[^>]+>'), '').replaceAllMapped(RegExp(r'(\p{L})”(?=\p{L})', unicode: true), (match) => '${match[1]} - ').split(RegExp(r'\n+')))
        if (part.trim().isNotEmpty) part.trim(),
    ];
