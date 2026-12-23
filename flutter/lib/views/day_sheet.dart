import 'package:flutter/widgets.dart';

import '../core/explain.dart';
import '../core/finance.dart';
import '../core/hijri.dart';
import '../core/logic.dart';
import '../core/online.dart';
import '../core/plan.dart';
import '../core/text.dart';
import '../forms/journal_form.dart';
import '../forms/pnl_form.dart';
import '../forms/task_form.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';
import 'calendar.dart';
import 'tasks.dart';

/// Lembar satu tanggal dari kalender. Tanggalnya bisa berganti setelah agenda dipindah ke hari lain.
Future<void> openDay(BuildContext context, ValueNotifier<String> day, {required Open open}) => openSheet(
      context,
      head: ValueListenableBuilder(
        valueListenable: day,
        builder: (context, key, _) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          H2(dateText(fromKey(key), 'EEEE, d MMMM y')),
          Soft('Sekitar ${hijriText(fromKey(key), StoreScope.of(context).settings['hijriShift'] as int)}'),
        ]),
      ),
      child: ValueListenableBuilder(valueListenable: day, builder: (context, key, _) => _DayDetail(key, open: open, onMoved: (key) => day.value = key)),
    );

class _DayDetail extends StatelessWidget {
  const _DayDetail(this.day, {required this.open, required this.onMoved});
  final String day;
  final Open open;
  final void Function(String day) onMoved;

  static Widget _h3(String text, [Color? color]) => Semantics(header: true, child: Text(text, style: type(weight: 700, height: 1.4, color: color)));

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors, info = dayInfo(store, fromKey(day));
    final today = store.today, future = day.compareTo(today) > 0;
    final planned = [for (final habit in store.list('habits')) if (isPlanned(habit, info.date)) habit];
    bool isDone(Item habit) => checked(store.log, day, habit['id']);
    final done = planned.where(isDone).length, cash = flow(store.tx, day);
    final pnl = store.map('pnl')[day] as Item?, journal = store.map('journal')[day] as Item?, schedule = store.schedule[day] as Item?;

    final hidden = store.settings['hideTasks'] == true, tasks = hidden ? const <Item>[] : tasksOn(store.data, day, today);

    Widget note(String title, String text, Color mark) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: Color.lerp(colors.card, mark, 0.13), borderRadius: BorderRadius.circular(12)),
          child: Stacked(gap: 4, [_h3(title, mark), Text(text)]),
        );
    Widget part(String title, List<Widget> texts, String button, VoidCallback onTap) => Row(spacing: 12, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_h3(title), ...texts])),
          Btn(button, alt: true, onTap: onTap),
        ]);

    return Stacked(gap: 18, [
      if (info.holiday case final holiday?) note(holiday['name'] as String, explainHoliday(holiday['name'] as String, leave: holiday['leave'] == true), colors.down),
      if (info.event case final event?) note(event, islamicDays[event] ?? '', colors.tone(5)),
      if (info.fast case final fast?) note(fast.text, fastingNotes[fast.kind]!, fast.kind == 'forbidden' ? colors.down : colors.accent),
      Stacked(gap: 8, [
        Ends(_h3('Habit'), future || planned.isEmpty ? const SizedBox() : Soft('$done dari ${planned.length} selesai')),
        if (store.map('excused')[day] == true) const Soft('Sedang berhalangan. Salat dan ibadah tidak dihitung.'),
        if (planned.isEmpty)
          const Soft('Belum ada habit pada tanggal ini.')
        else if (future)
          Soft('${planned.length} habit dijadwalkan. Bisa dicentang setelah harinya tiba.')
        else ...[
          Bar(done / planned.length),
          Columns(min: 140, runGap: 8, [
            for (final habit in planned) _habit(habit, isDone(habit), habitCount(habit, store.data, day), isDue(habit, info.date, store.map('excused')), colors),
          ]),
          Btn(day == today ? 'Buka Hari ini' : 'Lengkapi habit', alt: true, onTap: () {
            Navigator.of(context).pop();
            open('today', info.date);
          }),
        ],
      ]),
      if (!future) ...[
        if (store.settings['hideMoney'] != true) Stacked(gap: 8, [
          _h3('Uang'),
          if (cash.income != 0 || cash.spent != 0)
            Text.rich(TextSpan(text: 'Masuk ', children: [TextSpan(text: rupiah(cash.income), style: type(color: colors.up)), TextSpan(text: ', keluar ${rupiah(cash.spent)}')]))
          else
            const Soft('Tidak ada uang masuk atau keluar.'),
        ]),
        if (store.settings['hideMoney'] != true && store.settings['hidePnl'] != true) part('PnL', [
          if (pnl == null)
            const Soft('Belum dicatat')
          else ...[
            if (pnl['amount'] as num case final amount)
              Text('${amount > 0 ? 'Untung' : (amount < 0 ? 'Rugi' : 'Impas')} ${moneyText(amount, store.currency)} ${store.currency}', style: type(color: colors.sign(amount))),
            if (((pnl['note'] ?? '') as String).isNotEmpty) Soft(pnl['note'] as String),
          ],
        ], pnl == null ? 'Catat' : 'Ubah', () => openPnl(context, day)),
        part('Jurnal', [
          if (journal == null)
            const Soft('Belum ditulis')
          else
            Text((journal['text'] as String).isNotEmpty || journal['mood'] == 0 ? journal['text'] as String : moods[(journal['mood'] as int) - 1].$1),
        ], journal == null ? 'Tulis' : 'Ubah', () => openJournal(context, day)),
      ],
      Stacked(gap: 8, [
        Row(spacing: 12, children: [
          Expanded(child: _h3(hidden ? 'Jadwal' : 'Jadwal dan tugas')),
          Btn('+ Tambah', alt: true, onTap: () async {
            if (await openNewPlan(context, day) case final moved?) onMoved(moved);
          }),
        ]),
        if (info.agenda.isEmpty && tasks.isEmpty)
          const Soft('Belum ada yang ditulis.')
        else
          Rows([for (final item in info.agenda) AgendaRow(item, day: info.date, onMoved: onMoved), for (final task in tasks) TaskRow(task, key: ValueKey(task['id']))]),
      ]),
      if (schedule != null)
        Stacked(gap: 8, [
          _h3('Jadwal salat ${cityName(store.online['city'] as Item)}'),
          Columns(gap: 24, runGap: 6, [
            for (final name in scheduleTimes) Ends(Text('${name[0].toUpperCase()}${name.substring(1)}'), Text(schedule[name] as String)),
          ]),
        ]),
    ]);
  }

  Widget _habit(Item habit, bool done, num count, bool due, Palette colors) {
    final target = (habit['target'] ?? 1) as num, title = '${habit['title']}${target > 1 ? ' ($count/$target)' : ''}';
    return Semantics(
      label: '$title, ${done ? 'selesai' : (due ? 'belum' : 'tidak dihitung')}',
      excludeSemantics: true,
      child: Row(spacing: 8, children: [CheckMark(on: done, size: 20), Expanded(child: Text(title, style: type(color: done ? null : colors.soft)))]),
    );
  }
}
