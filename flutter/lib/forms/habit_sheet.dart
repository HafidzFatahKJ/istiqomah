import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/plan.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';
import '../views/habits.dart';

/// Rincian satu habit, lalu form ubahnya jika diminta.
Future<void> openHabitDetail(BuildContext context, Item habit, String day) async {
  var edit = false;
  await openSheet(context, title: habit['title'] as String, child: _Detail(habit, day, onEdit: () => edit = true));
  if (edit && context.mounted) unawaited(openHabit(context, habit));
}

class _Detail extends StatelessWidget {
  const _Detail(this.habit, this.day, {required this.onEdit});
  final Item habit;
  final String day;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors, today = fromKey(store.today), id = habit['id'];
    final target = (habit['target'] ?? 1) as num, step = (habit['step'] ?? 1) as num, count = habitCount(habit, store.data, day), unit = (habit['unit'] ?? '') as String;
    final last = [for (var i = 29; i >= 0; i--) addDays(today, -i)];
    bool due(DateTime date) => isDue(habit, date, store.map('excused'));
    bool done(DateTime date) => checked(store.log, dayKey(date), id);
    final counted = last.where(due), kept = counted.where(done).length;
    return Stacked([
      if (target > 1)
        Row(spacing: 8, children: [
          Expanded(child: RowText('$count dari $target $unit'.trim(), subs: [day == store.today ? 'Hari ini' : 'Pada tanggal ini'], bold: true)),
          StepBtn('−', label: 'Kurangi $step', onTap: count == 0 ? null : () => store.addCount(habit, day, count - step)),
          StepBtn('+', label: 'Tambah $step', onTap: () => store.addCount(habit, day, count + step)),
        ]),
      Columns(min: 90, [
        Figure('Hari beruntun', '${streak(habit, store.data, today)}'),
        Figure('Paling lama', '${bestStreak(habit, store.data, today)} hari'),
        Figure('30 hari terakhir', '$kept dari ${counted.length}'),
        Figure('Kekuatan', '${strength(habit, store.data, today)}%'),
      ]),
      Semantics(
        label: 'Riwayat 30 hari, $kept dari ${counted.length} kali selesai',
        child: Stacked(gap: 6, [
          for (var row = 0; row < 3; row++)
            Row(spacing: 6, children: [
              for (final date in last.sublist(row * 10, row * 10 + 10))
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: done(date) ? colors.accent : (due(date) ? colors.line : null),
                        border: done(date) || due(date) ? null : Border.all(color: colors.line),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                ),
            ]),
        ]),
      ),
      const Soft('Biru berarti selesai, abu-abu terlewat, dan kotak kosong tidak dijadwalkan. Kekuatan naik setiap kali dikerjakan dan turun perlahan saat terlewat.', small: true),
      Rows([
        ItemRow('Jadwal', end: habitDays(habit['days'] as List), endStyle: type()),
        if (afterText(habit).isNotEmpty) ItemRow('Setelah apa', end: afterText(habit), endStyle: type()),
        ItemRow('Pengingat', end: ((habit['time'] ?? '') as String).isEmpty ? 'Tidak ada' : habit['time'] as String, endStyle: type()),
      ]),
      Btn('Ubah habit', alt: true, onTap: () {
        onEdit();
        Navigator.of(context).pop();
      }),
    ]);
  }
}
