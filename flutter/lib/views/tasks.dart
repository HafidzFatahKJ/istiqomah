import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/plan.dart';
import '../core/text.dart';
import '../forms/agenda_form.dart';
import '../forms/task_form.dart';
import '../ui/look.dart';
import '../ui/months.dart';
import '../ui/page.dart';
import '../ui/pixel.dart';
import '../ui/widgets.dart';
import 'calendar.dart';

/// Satu tugas: kotaknya mencentang, namanya membuka rincian.
class TaskRow extends StatelessWidget {
  const TaskRow(this.task, {super.key, this.due = true});
  final Item task;
  final bool due; // tanpa tenggat jika judul kelompoknya sudah menyebut harinya
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors, late = isLate(task, store.today), time = (task['time'] ?? '') as String;
    final (:done, :all) = stepsOf(task);
    final star = task['star'] == true && !isDone(task); // bintangnya menggantikan panah
    return Row(children: [
      CheckBox(task['title'] as String, on: isDone(task), onTap: () => store.toggleTask(task['id'] as String)),
      Expanded(
        child: ItemRow(
          task['title'] as String,
          sub: [if (due || late) dueText(task, store.today) else time, (task['group'] ?? '') as String, if (all > 0) '$done dari $all langkah'].where((part) => part.isNotEmpty).join(', '),
          subTone: late ? colors.down : null,
          bold: false,
          faded: isDone(task),
          arrow: !star,
          onTap: () => openTaskDetail(context, task),
        ),
      ),
      if (star) Semantics(label: 'Penting', child: PixelIcon('bintang', size: 18, color: colors.gold)),
    ]);
  }
}

/// Satu jadwal pada tanggal tertentu, dengan jamnya di kiri.
class AgendaRow extends StatelessWidget {
  const AgendaRow(this.item, {super.key, required this.day, this.onMoved});
  final Item item;
  final DateTime day;
  final void Function(String day)? onMoved;
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), look = Look.of(context), key = dayKey(day), time = (item['time'] ?? '') as String, end = (item['end'] ?? '') as String;
    final started = time.isNotEmpty && !atTime(key, time).isAfter(store.now), over = started && !atTime(key, end.compareTo(time) > 0 ? end : time).add(end.isEmpty ? const Duration(hours: 1) : Duration.zero).isAfter(store.now);
    final now = started && !over && key == store.today;
    return ItemRow(
      item['title'] as String,
      sub: [if (now) 'Sedang berlangsung', if (end.isNotEmpty) 'Sampai $end', (item['place'] ?? '') as String, if (friendsOf(item).isNotEmpty) 'Bersama ${friendsOf(item).join(', ')}'].where((part) => part.isNotEmpty).join(', '),
      subLines: 2,
      bold: false,
      faded: over,
      lead: SizedBox(width: 48 * look.zoom.clamp(1, 1.4), child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(time.isEmpty ? 'Seharian' : time, style: type(weight: 700, color: now ? look.colors.accent : null)))),
      onTap: () async {
        final moved = await openAgendaDetail(context, item, day);
        if (moved != null) onMoved?.call(moved);
      },
    );
  }
}

/// Panel di Hari ini: jadwal, lalu tugas yang terlewat dan yang jatuh tempo.
class DayPlan extends StatelessWidget {
  const DayPlan(this.date, {super.key, required this.open});
  final DateTime date;
  final Open open;
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), key = dayKey(date), hidden = store.settings['hideTasks'] == true;
    final agenda = agendaOn(store.data, date), tasks = hidden ? const <Item>[] : tasksOn(store.data, key, store.today);
    return AppCard([
      Head(hidden ? 'Jadwal' : 'Jadwal dan tugas', end: LinkBtn('Tambah', onTap: () => openNewPlan(context, key))),
      if (agenda.isEmpty && tasks.isEmpty)
        Soft(hidden ? 'Belum ada jadwal untuk ${key == store.today ? 'hari ini' : 'tanggal ini'}.' : 'Tulis kuliah, rapat, janji, atau tenggat supaya tidak terlupa.')
      else
        Rows([for (final item in agenda) AgendaRow(item, day: date), for (final task in tasks) TaskRow(task, key: ValueKey(task['id']))]),
    ]);
  }
}

/// Semua tugas menurut tenggatnya.
class TasksView extends StatefulWidget {
  const TasksView({super.key, required this.open});
  final Open open;
  @override
  State<TasksView> createState() => _TasksViewState();
}

class _TasksViewState extends State<TasksView> {
  var group = ''; // kelompok yang dipilih, kosong berarti semua

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), today = store.today, tomorrow = dayKey(addDays(store.now, 1)), week = dayKey(addDays(store.now, 7));
    final used = {for (final task in store.tasks) if (((task['group'] ?? '') as String).isNotEmpty) task['group'] as String}, chosen = used.contains(group) ? group : '';
    bool shown(Item task) => chosen.isEmpty || task['group'] == chosen;
    final tasks = openTasks(store.data).where(shown).toList(), done = sorted([for (final task in store.tasks) if (isDone(task) && shown(task)) task], (a, b) => (b['done'] as String).compareTo(a['done'] as String));
    String part(Item task) => switch ((task['due'] ?? '') as String) {
          '' => 'Tanpa tenggat',
          final due when due.compareTo(today) < 0 => 'Terlewat',
          final due when due == today => 'Hari ini',
          final due when due == tomorrow => 'Besok',
          final due when due.compareTo(week) <= 0 => '7 hari ke depan',
          _ => 'Nanti',
        };
    return PageBody([
      TabHead('Jadwal', planTabs(store), current: 'tasks', open: widget.open),
      if (used.length > 1)
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final name in ['', ...used]) AppChip(name.isEmpty ? 'Semua' : name, on: chosen == name, onPage: true, onTap: () => setState(() => group = name)),
        ]),
      if (tasks.isEmpty)
        AppCard([
          H2(store.tasks.isEmpty ? 'Belum ada tugas' : 'Semua tugas selesai'),
          Soft(store.tasks.isEmpty ? 'Tulis tugas kuliah, kerja, atau rumah beserta tenggatnya. Kamu diingatkan sehari sebelum dan pada harinya.' : 'Tidak ada yang menunggu. Nikmati waktumu.'),
          Btn('Tulis tugas', alt: store.tasks.isNotEmpty, onTap: () => openTask(context)),
        ]),
      for (final name in const ['Terlewat', 'Hari ini', 'Besok', '7 hari ke depan', 'Nanti', 'Tanpa tenggat'])
        if ([for (final task in tasks) if (part(task) == name) task] case final items when items.isNotEmpty)
          AppCard([
            Head(name, end: name == 'Terlewat' && items.length > 1 ? LinkBtn('Pindah ke hari ini', onTap: () => store.moveTasks(items, today)) : null),
            Rows([for (final task in items) TaskRow(task, key: ValueKey(task['id']), due: const ['7 hari ke depan', 'Nanti'].contains(name))]),
          ]),
      if (done.isNotEmpty)
        AppCard([
          Fold(
            arrow: true,
            head: FoldTitle('Selesai (${done.length})'),
            child: Rows([for (final task in done.take(50)) TaskRow(task, key: ValueKey(task['id']))]),
          ),
        ]),
    ]);
  }
}

/// Satu pekan: jadwal dan tenggat setiap hari.
class DaysView extends StatefulWidget {
  const DaysView({super.key, required this.open});
  final Open open;
  @override
  State<DaysView> createState() => _DaysViewState();
}

class _DaysViewState extends State<DaysView> {
  var week = 0; // 0 = pekan ini

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), look = Look.of(context), colors = look.colors, now = fromKey(store.today), hidden = store.settings['hideTasks'] == true;
    final monday = addDays(now, 1 - now.weekday + week * 7), sunday = addDays(monday, 6);
    Widget row(DateTime date) {
      final key = dayKey(date), info = dayInfo(store, date), today = key == store.today;
      final tasks = hidden ? const <Item>[] : [for (final task in openTasks(store.data)) if (task['due'] == key) task];
      final event = [?info.holiday?['name'] as String?, ?info.event].join(', ');
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
          Tap(
            onTap: () => openNewPlan(context, key),
            label: 'Tambah pada ${dateText(date, 'EEEE, d MMMM')}',
            child: Container(
              width: 48,
              constraints: const BoxConstraints(minHeight: 52),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: today ? colors.accent : null, borderRadius: BorderRadius.circular(12)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(dateText(date, 'EEE'), maxLines: 1, style: type(size: 12 * look.cap, weight: 600, height: 1.2, color: today ? colors.onAccent : colors.soft)),
                Text('${date.day}', style: type(size: 17 * look.cap, weight: 750, height: 1.3, color: today ? colors.onAccent : (date.weekday == DateTime.sunday || info.holiday != null ? colors.down : null))),
              ]),
            ),
          ),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                if (event.isNotEmpty) Text(event, style: type(size: 13, color: info.holiday != null ? colors.down : colors.soft)),
                for (final item in info.agenda) AgendaRow(item, day: date),
                for (final task in tasks) TaskRow(task, key: ValueKey(task['id']), due: false),
                if (event.isEmpty && info.agenda.isEmpty && tasks.isEmpty) const Soft('Kosong', small: true),
              ]),
            ),
          ),
        ]),
      );
    }

    return PageBody([
      TabHead('Jadwal', planTabs(store), current: 'days', open: widget.open),
      AppCard([
        MonthHead(
          '${dateText(monday, monday.month == sunday.month ? 'd' : 'd MMM')} sampai ${dateText(sunday, 'd MMM')}',
          sub: week == 0 ? 'Pekan ini' : (week == 1 ? 'Pekan depan' : (week == -1 ? 'Pekan lalu' : dateText(sunday, 'y'))),
          unit: 'Pekan',
          onBack: () => setState(() => week--),
          onNext: () => setState(() => week++),
        ),
        Rows([for (var i = 0; i < 7; i++) row(addDays(monday, i))]),
      ]),
      const Soft('Ketuk tanggalnya untuk menambah.', small: true),
      if (week != 0) Btn('Kembali ke pekan ini', alt: true, onPage: true, onTap: () => setState(() => week = 0)),
    ]);
  }
}
