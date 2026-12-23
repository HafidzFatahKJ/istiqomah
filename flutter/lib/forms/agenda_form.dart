import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/plan.dart';
import '../core/text.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';

const needPermission = 'Tersimpan, tetapi pengingat belum aktif. Izinkan notifikasi untuk Istiqomah di pengaturan Android.';

/// Form jadwal. Mengembalikan tanggalnya, atau null jika batal, dihapus, atau berulang.
Future<String?> openAgenda(BuildContext context, Item item) async {
  final store = StoreScope.read(context);
  Future<bool>? task;
  String? day;
  await openSheet(
    context,
    title: item['id'] == null ? 'Jadwal baru' : 'Ubah jadwal',
    child: _AgendaForm(item, (saving, date) {
      task = saving;
      day = date;
    }),
  );
  if (task != null && !await task!.catchError((_) => false) && day != null) store.offerUndo(needPermission);
  return day;
}

class _AgendaForm extends StatefulWidget {
  const _AgendaForm(this.item, this.onDone);
  final Item item;
  final void Function(Future<bool> task, String? day) onDone;
  @override
  State<_AgendaForm> createState() => _AgendaFormState();
}

class _AgendaFormState extends State<_AgendaForm> {
  late final id = widget.item['id'] as String?;
  String _of(String name) => (widget.item[name] ?? '') as String;
  late final title = TextEditingController(text: _of('title')), place = TextEditingController(text: _of('place')), friends = TextEditingController(text: friendsOf(widget.item).join(', '));
  late var date = widget.item['date'] as String, time = _of('time'), end = _of('end'), until = _of('until');
  late final days = {...((widget.item['days'] ?? const <dynamic>[]) as List).cast<int>()};
  // Jadwal lama tidak punya isian pengingat, dan selalu diingatkan tepat waktu.
  late var remind = (widget.item['remind'] ?? (id == null ? 30 : 0)) as int;
  var missing = false;

  @override
  void dispose() {
    for (final text in [title, place, friends]) {
      text.dispose();
    }
    super.dispose();
  }

  List<String> get _names => [for (final name in friends.text.split(',')) if (name.trim().isNotEmpty) name.trim()];

  void _save() {
    if (title.text.trim().isEmpty) return setState(() => missing = true);
    // Jadwal pekanan dimulai pada hari pertama yang dipilih.
    final item = <String, dynamic>{
      'id': id, 'date': date, 'title': title.text.trim(), 'time': time, 'end': time.isEmpty ? '' : end, 'place': place.text.trim(), 'friends': _names, //
      'days': days.toList()..sort(), 'until': days.isEmpty || until.compareTo(date) < 0 ? '' : until, 'remind': remind,
    };
    if (nextDay({...item, 'until': ''}, fromKey(date)) case final first?) item['date'] = dayKey(first);
    final task = StoreScope.read(context).saveAgenda(item);
    Navigator.of(context).pop();
    widget.onDone(task, days.isEmpty ? item['date'] as String : null);
  }

  void _remove() {
    final task = StoreScope.read(context).removeAgenda(id!);
    Navigator.of(context).pop();
    widget.onDone(task, null);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.read(context), known = {for (final item in store.list('agenda').reversed) ...friendsOf(item)}.difference(_names.toSet()).take(6);
    return Stacked(gap: 18, [
      Field(
        'Nama jadwal',
        problem: missing ? 'Nama belum diisi.' : null,
        child: TextBox(title, max: 80, hint: 'Misalnya kuliah, rapat, atau futsal', onChanged: (_) {
          if (missing) setState(() => missing = false);
        }),
      ),
      DateField('Tanggal', value: date, onChanged: (value) => setState(() => date = value)),
      Columns(runGap: 18, [
        TimeField('Mulai', value: time, onChanged: (value) => setState(() => time = value)),
        if (time.isNotEmpty) TimeField('Selesai', value: end, onChanged: (value) => setState(() => end = value)),
      ]),
      Field('Ulangi setiap pekan', hint: days.isEmpty ? 'Kosongkan jika hanya sekali.' : null, child: DayPick(days, onTap: (day) => setState(() => days.remove(day) ? null : days.add(day)))),
      if (days.isNotEmpty) DateField('Sampai tanggal', value: until, first: date, optional: true, onChanged: (value) => setState(() => until = value)),
      Fold(
        arrow: true,
        open: id != null && (_of('place').isNotEmpty || friendsOf(widget.item).isNotEmpty),
        head: const FoldTitle('Tempat, teman, dan pengingat'),
        child: Stacked(gap: 18, [
          Field('Tempat', extra: 'boleh kosong', child: TextBox(place)),
          Field(
            'Bersama siapa',
            extra: 'boleh kosong',
            hint: 'Pisahkan nama dengan koma.',
            child: TextBox(friends, max: 200, onChanged: (_) => setState(() {})),
          ),
          if (known.isNotEmpty)
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final name in known) AppChip('+ $name', label: 'Tambah $name', onTap: () => setState(() => friends.text = [..._names, name].join(', '))),
            ]),
          PickRow('Ingatkan', agendaReminders, value: remind, onPick: (value) => setState(() => remind = value)),
          if (time.isEmpty) const Soft('Pengingat berjalan jika jam mulainya diisi.', small: true),
        ]),
      ),
      ButtonRow([Btn('Simpan', onTap: _save), if (id != null) Btn('Hapus', bad: true, onTap: _remove)]),
    ]);
  }
}

/// Rincian jadwal pada satu tanggal, dengan tombol untuk mengajak teman. Mengembalikan tanggal barunya jika dipindah.
Future<String?> openAgendaDetail(BuildContext context, Item item, DateTime day) async {
  var edit = false;
  await openSheet(context, title: item['title'] as String, child: _Detail(item, day, onEdit: () => edit = true));
  return edit && context.mounted ? openAgenda(context, item) : null;
}

class _Detail extends StatefulWidget {
  const _Detail(this.item, this.day, {required this.onEdit});
  final Item item;
  final DateTime day;
  final VoidCallback onEdit;
  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  var problem = '';

  Future<void> _share() async {
    final text = await StoreScope.read(context).shareAgenda(widget.item, widget.day);
    if (mounted) setState(() => problem = text);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item, remind = agendaReminders.where((kind) => kind.$1 == (item['remind'] ?? 0)).firstOrNull?.$2 ?? 'Tepat waktu', until = (item['until'] ?? '') as String;
    return Stacked([
      Rows([
        ItemRow('Tanggal', end: dateText(widget.day, 'EEEE, d MMM y'), endStyle: type()),
        ItemRow('Jam', end: hoursText(item).isEmpty ? 'Seharian' : hoursText(item), endStyle: type()),
        if (repeats(item)) ItemRow('Setiap pekan', sub: '${daysText(item)}${until.isEmpty ? '' : ', sampai ${dateText(fromKey(until), 'd MMM y')}'}'),
        if (((item['place'] ?? '') as String).isNotEmpty) ItemRow('Tempat', sub: item['place'] as String),
        if (friendsOf(item).isNotEmpty) ItemRow('Bersama', sub: friendsOf(item).join(', ')),
        if (((item['time'] ?? '') as String).isNotEmpty) ItemRow('Pengingat', end: remind, endStyle: type()),
      ]),
      if (problem.isNotEmpty) Problem(problem),
      ButtonRow([
        Btn('Bagikan ke teman', onTap: _share),
        Btn('Ubah', alt: true, onTap: () {
          widget.onEdit();
          Navigator.of(context).pop();
        }),
      ]),
      const Soft('Terkirim sebagai pesan dan file kalender, misalnya lewat WhatsApp.', small: true),
    ]);
  }
}
