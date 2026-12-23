import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';

/// Mencentang banyak habit sekaligus. [early] berarti ada salat yang belum masuk waktunya, jadi tidak ikut.
Future<void> openCheckAll(BuildContext context, List<Item> habits, String day, {required bool early}) =>
    openSheet(context, title: 'Centang sekaligus', child: _CheckForm(habits, day, early));

class _CheckForm extends StatefulWidget {
  const _CheckForm(this.habits, this.day, this.early);
  final List<Item> habits;
  final String day;
  final bool early;
  @override
  State<_CheckForm> createState() => _CheckFormState();
}

class _CheckFormState extends State<_CheckForm> {
  late final _ids = {for (final habit in widget.habits) habit['id'] as String};
  late final _skip = {...?StoreScope.read(context).settings['bulkSkip'] as List?}.cast<String>(); // yang terakhir kali tidak ikut dicentang
  late final _picked = _ids.difference(_skip);

  void _save() {
    final store = StoreScope.read(context);
    store.set('bulkSkip', [..._skip.difference(_ids), ..._ids.difference(_picked)]);
    store.checkAll([for (final habit in widget.habits) if (_picked.contains(habit['id'])) habit], widget.day);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final all = _picked.length == _ids.length;
    return Stacked([
      const Text('Kosongkan yang belum kamu kerjakan. Pilihan ini diingat untuk hari berikutnya.'),
      if (widget.early) const Soft('Salat yang belum masuk waktunya tidak ikut.'),
      Stacked(gap: 0, [
        LinkBtn(all ? 'Kosongkan semua' : 'Pilih semua', onTap: () => setState(() => all ? _picked.clear() : _picked.addAll(_ids))),
        // Hanya daftarnya yang bergulir, supaya tombolnya selalu terlihat.
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.48),
          child: SingleChildScrollView(
            child: Stacked(gap: 0, [
              for (final habit in widget.habits)
                CheckItem(
                  habit['title'] as String,
                  on: _picked.contains(habit['id']),
                  subs: [if ((habit['target'] ?? 1) as num > 1) 'Langsung penuh ${habit['target']} ${habit['unit'] ?? ''}'.trim()],
                  onTap: () => setState(() => _picked.remove(habit['id']) ? null : _picked.add(habit['id'] as String)),
                ),
            ]),
          ),
        ),
      ]),
      Btn(_picked.isEmpty ? 'Pilih habit dulu' : 'Centang ${_picked.length} habit', onTap: _picked.isEmpty ? null : _save),
    ]);
  }
}
