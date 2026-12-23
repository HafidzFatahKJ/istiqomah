import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/plan.dart';
import '../core/text.dart';
import '../forms/city_picker.dart';
import '../store.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/page.dart';
import '../ui/widgets.dart';

/// Form habit. Jika pengingatnya belum aktif, penyebabnya ditulis di pesan singkat.
Future<void> openHabit(BuildContext context, [Item? habit]) async {
  final store = StoreScope.read(context);
  Future<bool>? task;
  await openSheet(
    context,
    title: habit == null ? 'Habit baru' : (habit['group'] == 'salat' ? 'Salat ${habit['title']}' : 'Ubah habit'),
    child: _HabitForm(habit, onDone: (value) => task = value),
  );
  if (task != null && !await task!.catchError((_) => false)) store.offerUndo('Habit tersimpan, tetapi pengingat belum aktif. Izinkan notifikasi untuk Istiqomah di pengaturan Android.');
}

String habitDays(List<dynamic> days) {
  final week = days.cast<int>().where((day) => day != fastDay).toList()..sort();
  return [if (week.length == 7) 'Setiap hari' else if (week.isNotEmpty) week.map((day) => dayNames[day - 1]).join(', '), if (days.contains(fastDay)) 'hari puasa sunah'].join(' dan ');
}

class HabitsView extends StatelessWidget {
  const HabitsView({super.key, required this.open});
  final Open open;

  static String _detail(Item habit, bool auto) {
    final time = (habit['time'] ?? '') as String, target = (habit['target'] ?? 1) as num;
    if (habit['group'] == 'salat') return auto ? 'Pengingat otomatis' : (time.isEmpty ? 'Tanpa pengingat' : 'Diingatkan $time');
    return [if (target > 1) '$target ${habit['unit'] ?? ''}'.trim(), habitDays(habit['days'] as List), if (afterText(habit).isNotEmpty) afterText(habit), if (time.isNotEmpty) time].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors;
    final auto = store.settings['autoSalat'] == true && store.schedule.isNotEmpty;
    final titles = {for (final habit in store.active) habit['title']};
    return PageBody([
      BackHead('Habit', parent: 'Lainnya', onBack: () => open('more'), end: Btn('Tambah', onTap: () => openHabit(context))),
      for (final group in store.groups)
        if ((
          (group['habits'] as List).cast<Item>(),
          [for (final idea in ideas) if (group['hidden'] != true && idea['group'] == group['id'] && !titles.contains(idea['title'])) idea],
        )
            case (final habits, final left) when habits.isNotEmpty || left.isNotEmpty)
          AppCard([
            Head(group['name'] as String, icon: group['icon'] as String, tone: colors.tone(group['tone'] as num)),
            if (group['id'] == 'salat') Soft(auto ? 'Jam pengingat mengikuti jadwal salat kotamu.' : 'Ketuk untuk mengisi jam pengingat, atau pilih kota supaya jamnya terisi sendiri.', small: true),
            if (habits.isNotEmpty) Rows([for (final habit in habits) ItemRow(habit['title'] as String, sub: _detail(habit, auto), onTap: () => openHabit(context, habit))]),
            if (group['id'] == 'salat' && store.online['city'] == null) Btn('Pilih kota', alt: true, onTap: () => openCity(context)),
            if (left.isNotEmpty)
              Fold(
                key: ValueKey('ide ${group['id']}'),
                open: habits.isEmpty,
                arrow: true,
                head: FoldTitle('Ide habit (${left.length})'),
                child: Wrap(spacing: 8, runSpacing: 8, children: [for (final idea in left) AppChip('+ ${idea['title']}', label: 'Tambah ${idea['title']}', onTap: () => store.addIdea(idea))]),
              ),
          ]),
      AppCard([
        Rows([ItemRow('Kategori habit', onTap: () => open('categories')), ItemRow('Suara pengingat', onTap: () => open('sounds'))]),
      ]),
    ]);
  }
}

class _HabitForm extends StatefulWidget {
  const _HabitForm(this.habit, {required this.onDone});
  final Item? habit;
  final void Function(Future<bool> task) onDone;
  @override
  State<_HabitForm> createState() => _HabitFormState();
}

class _HabitFormState extends State<_HabitForm> {
  static const _units = ['kali', 'menit', 'halaman', 'gelas', 'langkah'];
  late final store = StoreScope.read(context);
  late final habit = widget.habit ?? const <String, dynamic>{};
  late final isNew = widget.habit == null, salat = habit['group'] == 'salat';
  late var counted = ((habit['target'] ?? 1) as num) > 1;
  late var group = (habit['group'] ?? 'ibadah') as String, time = (habit['time'] ?? '') as String, after = (habit['after'] ?? '') as String;
  late final days = {...((habit['days'] ?? everyDay) as List).cast<int>()};
  late final title = TextEditingController(text: (habit['title'] ?? '') as String);
  late final TextEditingController target, unit, step;
  var missing = false;

  @override
  void initState() {
    super.initState();
    // Diisi dari habit yang tersimpan, sebelum pilihan jumlahnya bisa berganti.
    target = TextEditingController(text: '${counted ? habit['target'] : 8}');
    unit = TextEditingController(text: counted ? (habit['unit'] ?? '') as String : 'kali');
    step = TextEditingController(text: '${counted ? habit['step'] ?? 1 : 1}');
  }

  int get _target => int.tryParse(target.text) ?? 0;
  int get _step => int.tryParse(step.text) ?? 0;
  bool get _badCount => counted && !(_target >= 2 && _target <= 100000 && _step >= 1 && _step <= _target);

  @override
  void dispose() {
    for (final text in [title, target, unit, step]) {
      text.dispose();
    }
    super.dispose();
  }

  void _finish(Future<bool> task) {
    widget.onDone(task);
    Navigator.of(context).pop();
  }

  void _save() {
    if (title.text.trim().isEmpty) return setState(() => missing = true);
    _finish(store.saveHabit({
      'id': habit['id'],
      'title': title.text.trim(),
      'group': group,
      'days': days.toList()..sort(),
      'time': time,
      if (after.isNotEmpty || habit['after'] != null) 'after': after,
      if (!salat) ...counted ? {'target': _target, 'unit': unit.text.trim(), 'step': _step} : {'target': 1, 'unit': '', 'step': 1},
    }));
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), colors = look.colors;
    Widget part(String name, Widget child) => Stacked(gap: 8, [Text(name, style: type(weight: 650)), child]);
    void changed([String? _]) => setState(() => missing = false);
    return Stacked(gap: 18, [
      if (!salat) ...[
        Field('Nama', problem: missing ? 'Nama belum diisi.' : null, child: TextBox(title, onChanged: changed)),
        part(
          'Kategori',
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final item in store.list('categories'))
              if (item['hidden'] != true || item['id'] == habit['group'])
                AppChip(item['name'] as String, icon: item['icon'] as String, tone: colors.tone(item['tone'] as num), on: group == item['id'], onTap: () => setState(() => group = item['id'] as String)),
          ]),
        ),
        part('Cara selesai', Segment(const [(false, 'Sekali centang'), (true, 'Dengan jumlah')], value: counted, onPick: (value) => setState(() => counted = value))),
        if (counted) ...[
          Columns(runGap: 16, [
            Field('Target per hari', child: TextBox(target, whole: true, max: 6, onChanged: changed)),
            Field('Satuan', child: TextBox(unit, max: 12, onChanged: changed)),
            Field('Sekali ketuk +', child: TextBox(step, whole: true, max: 6, onChanged: changed)),
          ]),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final name in _units) AppChip(name, on: unit.text.trim() == name, onTap: () => setState(() => unit.text = name))]),
          if (_badCount) const Problem('Target minimal 2, dan tambahannya tidak boleh lebih besar dari target.', small: true),
        ],
        part(
          'Hari',
          Stacked(gap: 6, [
            DayPick(days, onTap: (day) => setState(() => days.remove(day) ? null : days.add(day))),
            Align(alignment: Alignment.centerLeft, child: AppChip('Hari puasa sunah', on: days.contains(fastDay), onTap: () => setState(() => days.contains(fastDay) ? days.remove(fastDay) : days.add(fastDay)))),
            if (days.contains(fastDay)) const Soft('Senin, Kamis, Ayyamul Bidh, Arafah, Tasua, dan Asyura menurut kalender Hijriah. Jam pengingat hanya berlaku untuk hari pekan yang dipilih.', small: true),
            if (days.isEmpty) const Problem('Pilih minimal satu hari.', small: true) else if (!isNew) const Soft('Perubahan hari juga berlaku untuk rekap bulan lalu.', small: true),
          ]),
        ),
      ],
      if (!salat)
        Stacked(gap: 4, [
          Rows([PickRow('Setelah apa', [('', 'Tidak diatur'), for (final name in anchors.keys) (name, afterText({'after': name}))], value: after, hint: 'Habit lebih mudah diingat jika menempel pada kebiasaan yang sudah ada.', onPick: (value) => setState(() => after = value))]),
          const Soft('Misalnya baca buku setelah Isya. Habitnya ikut pindah ke bagian hari itu.', small: true),
        ]),
      TimeField('Jam pengingat', value: time, onChanged: (value) => setState(() => time = value)),
      ButtonRow([
        Btn('Simpan', onTap: days.isEmpty || _badCount ? null : _save),
        if (!isNew && !salat) Btn('Hapus', bad: true, onTap: () => _finish(store.archiveHabit(habit['id'] as String))),
      ]),
    ]);
  }
}
