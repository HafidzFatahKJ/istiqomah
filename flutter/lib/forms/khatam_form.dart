import 'package:flutter/widgets.dart';

import '../core/quran.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';

Future<void> openKhatam(BuildContext context) => openSheet(context, title: StoreScope.read(context).khatam == null ? 'Target khatam' : 'Ubah target khatam', child: const _KhatamForm());

class _KhatamForm extends StatefulWidget {
  const _KhatamForm();
  @override
  State<_KhatamForm> createState() => _KhatamFormState();
}

class _KhatamFormState extends State<_KhatamForm> {
  late final store = StoreScope.read(context), today = store.today, current = store.khatam;
  late String due = switch (current?['due']) { final String old when old.compareTo(today) >= 0 => old, _ => khatamDue(today, 30) };
  final from = TextEditingController(text: '0');
  int get start => (int.tryParse(from.text) ?? 0).clamp(0, pages - 1);

  @override
  void dispose() {
    from.dispose();
    super.dispose();
  }

  void _save() {
    current == null ? store.startKhatam(due, start) : store.changeKhatam({'due': due});
    Navigator.of(context).pop();
  }

  void _remove() {
    Navigator.of(context).pop();
    store.removeKhatam(current!['id'] as String);
  }

  @override
  Widget build(BuildContext context) {
    final plan = khatamState({'log': <String, dynamic>{}, 'from': start, ...?current, 'due': due}, today);
    return Stacked(gap: 18, [
      ChipGroup('Selesai dalam', [
        for (final length in const [30, 60, 90, 180])
          if (khatamDue(today, length) case final date) AppChip('$length hari', on: due == date, onTap: () => setState(() => due = date)),
      ]),
      DateField('Tanggal selesai', value: due, first: today, onChanged: (value) => setState(() => due = value)),
      if (current == null) Field('Halaman yang sudah dibaca', hint: 'Isi 0 jika mulai dari awal.', child: TextBox(from, whole: true, max: 3, onChanged: (_) => setState(() {}))),
      Text('Sekitar ${((pages - plan.page) / plan.left).ceil()} halaman setiap hari.', style: strong),
      ButtonRow([Btn('Simpan', onTap: _save), if (current != null) Btn('Hapus', bad: true, onTap: _remove)]),
    ]);
  }
}
