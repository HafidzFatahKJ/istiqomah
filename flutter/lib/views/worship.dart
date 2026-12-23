import 'package:flutter/widgets.dart';

import '../core/explain.dart';
import '../core/hafalan.dart';
import '../core/hijri.dart';
import '../core/logic.dart';
import '../core/online.dart';
import '../core/quran.dart';
import '../core/text.dart';
import '../forms/city_picker.dart';
import '../ui/look.dart';
import '../ui/page.dart';
import '../ui/widgets.dart';
import 'today.dart';

class WorshipView extends StatelessWidget {
  const WorshipView({super.key, required this.open});
  final Open open;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors;
    final now = store.now, today = store.today, shift = store.settings['hijriShift'] as int;
    final schedule = store.schedule[today] as Item?, next = nextSalat(store.schedule, now), city = store.online['city'] as Item?;
    final habits = [for (final habit in store.list('habits')) if (habit['group'] == 'ibadah' && isPlanned(habit, now)) habit];
    final fast = fasting(now, shift);
    final todo = store.khatam == null ? 0 : khatamState(store.khatam!, today).todo;
    final last = store.settings['quran']['last'] as Item?;
    final review = dueToday(store.hafalan, today, store.settings['murajaah'] as int).length;
    final owed = qadhaNames.keys.fold<int>(0, (sum, id) => sum + ((store.qadha[id] ?? 0) as int));
    final menu = [
      ('quran', "Al-Qur'an", todo > 0 ? 'Target hari ini tinggal $todo halaman' : (last != null ? 'Terakhir ${verseName(last['surah'] as int, last['ayat'] as int)}' : 'Per ayat atau per halaman'), 'buku'),
      ('dzikir', 'Dzikir dan tasbih', "Al-Ma'tsurat, wirid usai salat, dan tasbih", 'tasbih'),
      ('bacaan', 'Bacaan', 'Tahlil, Yasin, Asmaul Husna, doa harian, imsakiyah', 'lentera'),
      ('hafalan', "Muraja'ah hafalan", review > 0 ? '$review bagian perlu diulang hari ini' : 'Catat hafalan dan jadwal mengulangnya', 'target'),
      ('qibla', 'Arah kiblat', 'Kompas dan arah dari tempatmu', 'kiblat'),
      ('qadha', 'Qadha', owed > 0 ? '$owed salat atau puasa perlu diganti' : 'Salat dan puasa yang perlu diganti', 'kalender'),
    ];
    // Puasa dan hari besar dalam 30 hari ke depan, paling banyak 5. Puasa Ramadan cukup ditandai hari pertamanya.
    final upcoming = [
      for (var i = 1; i <= 30; i++)
        if (addDays(now, i) case final date) (date, hijriEvent(date, shift) ?? '', switch (fasting(date, shift)) { (kind: 'sunnah', :final text) => text, _ => '' }),
    ].where((day) => day.$2.isNotEmpty || day.$3.isNotEmpty).take(5);

    Widget time(String name) {
      final on = next != null && next.id == name && dayKey(next.at) == today, tone = on ? colors.accent : null;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: on ? colors.tint : null, borderRadius: BorderRadius.circular(10)),
        child: Row(spacing: 8, children: [
          Expanded(child: Text('${name[0].toUpperCase()}${name.substring(1)}', style: type(weight: on ? 700 : 400, color: tone))),
          Text(schedule![name] as String, style: type(weight: 650, color: tone)),
        ]),
      );
    }

    return PageBody([
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const H1('Ibadah'), Soft('Sekitar ${hijriText(now, shift)}')]),
      AppCard([
        Head('Jadwal salat${city == null ? '' : ' ${cityName(city)}'}', end: city == null ? null : LinkBtn('Ganti kota', onTap: () => openCity(context))),
        if (schedule != null) ...[
          if (store.nextText.isNotEmpty) Text(store.nextText, style: strong),
          Columns([for (final name in scheduleTimes) time(name)], gap: 16, runGap: 4),
        ] else if (city == null) ...[
          const Soft('Pilih kotamu supaya jam salat muncul di sini.'),
          Btn('Pilih kota', onTap: () => openCity(context)),
        ] else
          Soft(store.syncing ? 'Sedang mengunduh jadwal.' : (store.connected ? 'Jadwal hari ini belum tersedia. Coba perbarui di Lainnya.' : 'Sambungkan internet untuk mengunduh jadwal hari ini.')),
      ]),
      AppCard([
        Rows([for (final (id, name, detail, icon) in menu) ItemRow(name, sub: detail, lead: IconBadge(icon), onTap: () => id == 'qadha' ? openSheet(context, title: 'Qadha', child: const _Qadha()) : open(id))]),
      ]),
      if (fast != null) AppCard([H2(fast.text), Text(fastingNotes[fast.kind]!)]),
      AppCard([
        Head('Ibadah hari ini', end: LinkBtn('Atur', onTap: () => open('habits'))),
        if (store.map('excused')[today] == true) const Soft('Sedang berhalangan. Ibadah hari ini tidak dihitung.'),
        if (habits.isEmpty) const Soft('Belum ada habit ibadah untuk hari ini.') else Rows([for (final habit in habits) HabitRow(habit, day: today)]),
      ]),
      if (upcoming.isNotEmpty)
        AppCard([
          const H2('Yang akan datang'),
          Rows([
            for (final (date, event, fast) in upcoming) ItemRow(event.isEmpty ? fast : event, sub: event.isEmpty ? '' : fast, end: dateText(date, 'EEE, d MMM')),
          ]),
          const Soft('Tanggalnya perkiraan. Ikuti pengumuman Kemenag.', small: true),
        ]),
    ]);
  }
}

/// Hitungan salat dan puasa yang perlu diganti.
class _Qadha extends StatelessWidget {
  const _Qadha();
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Stacked([
      const Soft('Salat dan puasa Ramadan yang terlewat dan perlu diganti. Ketuk − setiap kali sudah diganti.'),
      Rows([
        for (final MapEntry(key: id, value: name) in qadhaNames.entries)
          if (((store.qadha[id] ?? 0) as int) case final left)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(spacing: 8, children: [
                Expanded(child: Text(name)),
                StepBtn('−', label: 'Sudah mengganti satu $name', onTap: left == 0 ? null : () => store.setQadha(id, left - 1)),
                SizedBox(width: 44, child: Text('$left', textAlign: TextAlign.center, style: strong)),
                StepBtn('+', label: 'Tambah satu $name yang perlu diganti', onTap: () => store.setQadha(id, left + 1)),
              ]),
            ),
      ]),
    ]);
  }
}
