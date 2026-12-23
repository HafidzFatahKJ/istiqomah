import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/plan.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';
import 'agenda_form.dart';

/// Form tugas. Hanya nama yang wajib diisi. [item] kosong untuk tugas baru, atau berisi tenggat awalnya.
Future<void> openTask(BuildContext context, [Item item = const {}]) async {
  final store = StoreScope.read(context);
  Future<bool>? task;
  await openSheet(context, title: item['id'] == null ? 'Tugas baru' : 'Ubah tugas', child: _TaskForm(item, (value) => task = value));
  if (task != null && !await task!.catchError((_) => false)) store.offerUndo(needPermission);
}

/// Menambah dari layar yang memuat keduanya. Mengembalikan tanggal jadwalnya.
Future<String?> openNewPlan(BuildContext context, String day) async {
  final store = StoreScope.read(context);
  if (store.settings['hideTasks'] == true) return openAgenda(context, {'date': day});
  var kind = '';
  await openSheet(
    context,
    title: 'Tambah',
    child: Builder(builder: (context) {
      void go(String value) {
        kind = value;
        Navigator.of(context).pop();
      }

      return Rows([
        ItemRow('Tugas', sub: 'Punya tenggat dan dicentang jika selesai', lead: const IconBadge('centang'), onTap: () => go('task')),
        ItemRow('Jadwal', sub: 'Punya jam, misalnya kuliah, rapat, atau janji dengan teman', lead: const IconBadge('kalender'), onTap: () => go('agenda')),
      ]);
    }),
  );
  if (!context.mounted || kind.isEmpty) return null;
  if (kind == 'agenda') return openAgenda(context, {'date': day});
  await openTask(context, {'due': day});
  return null;
}

class _TaskForm extends StatefulWidget {
  const _TaskForm(this.item, this.onDone);
  final Item item;
  final void Function(Future<bool> task) onDone;
  @override
  State<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<_TaskForm> {
  late final item = widget.item, isNew = item['id'] == null;
  String _of(String name) => (item[name] ?? '') as String;
  late final title = TextEditingController(text: _of('title')), note = TextEditingController(text: _of('note')), own = TextEditingController(), step = TextEditingController();
  late var due = _of('due'), time = _of('time'), group = _of('group'), remind = (item['remind'] ?? 'auto') as String, star = item['star'] == true;
  late final steps = [for (final step in ((item['steps'] ?? const <dynamic>[]) as List).cast<Item>()) {...step}];
  var missing = false, writing = false; // writing: menulis kelompok sendiri

  @override
  void dispose() {
    for (final text in [title, note, own, step]) {
      text.dispose();
    }
    super.dispose();
  }

  void _addStep() {
    if (step.text.trim().isEmpty) return;
    setState(() => steps.add({'text': step.text.trim(), 'done': false}));
    step.clear();
  }

  void _save() {
    if (title.text.trim().isEmpty) return setState(() => missing = true);
    _addStep(); // langkah yang sudah diketik tetapi belum ditambahkan
    widget.onDone(StoreScope.read(context).saveTask({
      'id': item['id'], 'title': title.text.trim(), 'due': due, 'time': due.isEmpty ? '' : time, 'group': writing ? own.text.trim() : group, //
      'star': star, 'steps': steps, 'note': note.text.trim(), 'remind': remind,
    }));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.read(context), today = store.today, tomorrow = dayKey(addDays(store.now, 1));
    void setDue(String value) => setState(() => due = value);
    return Stacked(gap: 18, [
      Field(
        'Nama tugas',
        problem: missing ? 'Nama belum diisi.' : null,
        child: TextBox(title, max: 120, onChanged: (_) {
          if (missing) setState(() => missing = false);
        }),
      ),
      Stacked(gap: 8, [
        DateField('Tenggat', value: due, optional: true, onChanged: setDue),
        Wrap(spacing: 8, runSpacing: 8, children: [
          AppChip('Hari ini', on: due == today, onTap: () => setDue(today)),
          AppChip('Besok', on: due == tomorrow, onTap: () => setDue(tomorrow)),
        ]),
      ]),
      if (due.isNotEmpty) TimeField('Jam', value: time, onChanged: (value) => setState(() => time = value)),
      Fold(
        arrow: true,
        open: !isNew,
        head: const FoldTitle('Kelompok, langkah, dan lainnya'),
        child: Stacked(gap: 18, [
          Field(
            'Kelompok',
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final name in store.groupNames)
                AppChip(name, on: !writing && group == name, onTap: () => setState(() {
                      group = !writing && group == name ? '' : name;
                      writing = false;
                    })),
              AppChip('Tulis sendiri', on: writing, onTap: () => setState(() => writing = !writing)),
            ]),
          ),
          if (writing) Field('Nama kelompok', child: TextBox(own, max: 24)),
          Field(
            'Langkah',
            extra: 'boleh kosong',
            hint: steps.isEmpty ? 'Pecah tugas besar menjadi bagian kecil.' : null,
            child: Stacked(gap: 8, [
              for (final (i, item) in steps.indexed)
                Row(spacing: 8, children: [Expanded(child: Text(item['text'] as String)), StepBtn('×', label: 'Hapus ${item['text']}', onTap: () => setState(() => steps.removeAt(i)))]),
              Row(spacing: 8, children: [Expanded(child: TextBox(step, max: 80, onSubmit: _addStep)), StepBtn('+', label: 'Tambah langkah', onTap: _addStep)]),
            ]),
          ),
          Field('Catatan', extra: 'boleh kosong', child: TextBox(note, max: 500, lines: 2)),
          Rows([
            SwitchItem('Penting', sub: 'Ditulis lebih dulu di antara tugas dengan tenggat yang sama', on: star, onTap: () => setState(() => star = !star)),
            PickRow('Ingatkan', taskReminders, value: remind, onPick: (value) => setState(() => remind = value)),
          ]),
        ]),
      ),
      ButtonRow([
        Btn('Simpan', onTap: _save),
        if (!isNew)
          Btn('Hapus', bad: true, onTap: () {
            store.removeTask(item['id'] as String);
            Navigator.of(context).pop();
          }),
      ]),
    ]);
  }
}

/// Rincian tugas: langkahnya bisa langsung dicentang.
Future<void> openTaskDetail(BuildContext context, Item task) async {
  var edit = false;
  await openSheet(context, title: task['title'] as String, child: _Detail(task['id'] as String, onEdit: () => edit = true));
  if (edit && context.mounted) await openTask(context, task);
}

class _Detail extends StatelessWidget {
  const _Detail(this.id, {required this.onEdit});
  final String id;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), task = store.tasks.where((item) => item['id'] == id).firstOrNull;
    if (task == null) return const SizedBox();
    final steps = ((task['steps'] ?? const <dynamic>[]) as List).cast<Item>(), note = (task['note'] ?? '') as String, group = (task['group'] ?? '') as String;
    final (:done, :all) = stepsOf(task);
    final tomorrow = dayKey(addDays(store.now, 1)), finished = isDone(task);
    void close([void Function()? then]) {
      Navigator.of(context).pop();
      then?.call();
    }

    return Stacked([
      Rows([
        ItemRow('Tenggat', end: dueText(task, store.today), endStyle: type(color: isLate(task, store.today) ? Look.of(context).colors.down : null)),
        if (group.isNotEmpty) ItemRow('Kelompok', end: group, endStyle: type()),
      ]),
      if (note.isNotEmpty) Text(note),
      if (steps.isNotEmpty) ...[
        Bar(done / all),
        Rows([for (final (i, step) in steps.indexed) CheckItem(step['text'] as String, on: step['done'] == true, onTap: () => store.toggleStep(task, i))]),
      ],
      Btn(finished ? 'Belum selesai' : 'Tandai selesai', alt: finished, onTap: () => close(() => store.toggleTask(id))),
      ButtonRow([
        if (!finished && task['due'] != tomorrow) Btn('Pindah ke besok', alt: true, onTap: () => close(() => store.moveTasks([task], tomorrow))),
        Btn('Ubah', alt: true, onTap: () => close(onEdit)),
      ]),
    ]);
  }
}
