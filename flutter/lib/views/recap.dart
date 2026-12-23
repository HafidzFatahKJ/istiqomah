import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/reward.dart';
import '../core/text.dart';
import '../ui/look.dart';
import '../ui/months.dart';
import '../ui/page.dart';
import '../ui/pixel.dart';
import '../ui/widgets.dart';

class RecapView extends StatefulWidget {
  const RecapView({super.key, required this.open});
  final Open open;
  @override
  State<RecapView> createState() => _RecapViewState();
}

class _RecapViewState extends State<RecapView> {
  late var month = DateTime(StoreScope.read(context).now.year, StoreScope.read(context).now.month);

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors, today = store.today, end = fromKey(today), data = store.data;
    final (:average, :perfect) = monthSummary(data, month, end);
    final before = monthSummary(data, DateTime(month.year, month.month - 1), end).average;
    final change = average == null || before == null ? null : jsRound(average * 100) - jsRound(before * 100);
    Widget? cell(DateTime? date) {
      if (date == null) return null;
      final key = dayKey(date), past = key.compareTo(today) <= 0, rate = past ? dayRate(data, date) : null;
      final excused = past && store.map('excused')[key] == true, full = !excused && rate == 1;
      final percent = rate == null ? '' : '${jsRound(rate * 100)}%';
      return DayBox(
        // Hari 100% menjadi ubin bintang.
        main: full
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFFFFF3CF), borderRadius: BorderRadius.circular(6)),
                child: Text('${date.day}', style: type(color: const Color(0xFF1C2350))),
              )
            : Text('${date.day}'),
        full: full,
        under: full ? const PixelArt('tile', repeat: ImageRepeat.repeat, fit: BoxFit.none, scale: 16 / 48) : null,
        small: excused ? 'udzur' : (rate != null && rate < 1 ? percent : ''),
        tight: excused,
        today: key == today,
        color: excused
            ? colors.off
            : rate == null
                ? null
                : (rate > 0.7 ? colors.high : (rate > 0.4 ? colors.mid : null)),
        label: '${dateText(date, 'd MMMM')}, ${excused ? 'berhalangan' : (rate == null ? 'tidak ada catatan' : '$percent selesai')}',
        onTap: rate == null && !excused ? null : () => widget.open('today', date),
      );
    }

    return PageBody([
      BackHead('Rekap habit', parent: 'Lainnya', onBack: () => widget.open('more')),
      AppCard([
        MonthNav(month, onMonth: (value) => setState(() => month = value)),
        if (average != null)
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            BigNumber(jsRound(average * 100), (value) => '$value%'),
            Text('rata-rata habit selesai, $perfect hari penuh'),
            if (change != null)
              Text(
                change > 0 ? 'Naik $change poin dari bulan lalu' : (change < 0 ? 'Turun ${-change} poin dari bulan lalu' : 'Sama seperti bulan lalu'),
                style: type(size: 13, color: change > 0 ? colors.up : colors.soft),
              ),
          ]),
        MonthGrid([for (final date in monthCells(month)) cell(date)]),
        const Soft('Ada yang lupa dicentang? Ketuk tanggalnya untuk melengkapi.', small: true),
      ]),
      AppCard([
        Rows([
          ItemRow('Rekap pekan lalu', sub: 'Bisa dibagikan sebagai gambar', lead: const IconBadge('kalender'), onTap: () => widget.open('week')),
          ItemRow('Kemajuan tiap habit', lead: const IconBadge('grafik'), onTap: () => widget.open('progress')),
          ItemRow('Level dan lencana', lead: const IconBadge('bintang'), end: 'Level ${level(points(data))}', onTap: () => widget.open('badges')),
        ]),
      ]),
    ]);
  }
}

/// Kemajuan setiap habit dalam satu bulan.
class ProgressView extends StatefulWidget {
  const ProgressView({super.key, required this.open});
  final Open open;
  @override
  State<ProgressView> createState() => _ProgressViewState();
}

class _ProgressViewState extends State<ProgressView> {
  late var month = DateTime(StoreScope.read(context).now.year, StoreScope.read(context).now.month);

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), data = store.data, end = fromKey(store.today);
    final groups = [
      for (final group in store.groups)
        (
          group['name'] as String,
          [
            for (final habit in store.list('habits'))
              if (habit['group'] == group['id'] && habit['archived'] != habit['created'])
                if (monthCount(habit, data, month, end) case final count when count.due > 0) (habit, count),
          ],
        ),
    ].where((group) => group.$2.isNotEmpty);

    return PageBody([
      BackHead('Kemajuan habit', parent: 'Rekap habit', onBack: () => widget.open('recap')),
      AppCard([MonthNav(month, onMonth: (value) => setState(() => month = value))]),
      for (final (name, habits) in groups)
        AppCard([
          H2(name),
          Stacked(gap: 14, [
            for (final (habit, count) in habits)
              Stacked(gap: 6, [
                Ends(Text(habit['title'] as String), Text('${count.done}/${count.due}')),
                Bar(count.done / count.due),
                if (((habit['archived'] ?? '') as String).isEmpty)
                  Soft(['Kekuatan ${strength(habit, data, end)}%', if (streak(habit, data, end) case final days when days > 0) '$days hari beruntun'].join(', '), small: true),
              ]),
          ]),
        ]),
      if (groups.isEmpty) const AppCard([Text('Belum ada catatan pada bulan ini.')]),
    ]);
  }
}

/// Level dari poin habit dan ibadah, dan lencana pencapaian.
class BadgesView extends StatelessWidget {
  const BadgesView({super.key, required this.open});
  final Open open;
  @override
  Widget build(BuildContext context) {
    final data = StoreScope.of(context).data, score = points(data), now = level(score);
    final next = mosqueStages.where((stage) => stage.$1 > now).firstOrNull, from = levelStart(now), to = levelStart(now + 1), all = badges(data);
    return PageBody([
      BackHead('Level dan lencana', parent: 'Rekap habit', onBack: () => open('recap')),
      AppCard([
        Head('Level $now', end: Text('$score poin', style: strong)),
        Bar((score - from) / (to - from)),
        Text('${to - score} poin lagi ke level ${now + 1}.'),
        Text(next == null ? 'Masjidmu sudah lengkap.' : 'Masjidmu bertambah ${next.$2} di level ${next.$1}.'),
        const Soft('Setiap habit atau ibadah selesai bernilai 10 poin, khatam 100 poin.', small: true),
      ]),
      AppCard([
        Head('Lencana', end: Text('${all.where((badge) => badge.won).length} dari ${all.length}', style: strong)),
        Rows([
          for (final badge in all)
            Opacity(opacity: badge.won ? 1 : 0.55, child: ItemRow(badge.name, sub: badge.rule, lead: IconBadge(badge.icon), end: badge.won ? 'Didapat' : 'Belum')),
        ]),
      ]),
    ]);
  }
}
