import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/pixel.dart';
import '../ui/widgets.dart';

/// [list] berisi 'categories' untuk habit, atau 'moneyCats' untuk uang. [type] dipakai kategori uang baru: 'in' atau 'out'.
Future<void> openCategory(BuildContext context, String list, {Item? item, String? type}) =>
    openSheet(context, title: item == null ? 'Kategori baru' : 'Ubah kategori', child: _CategoryForm(list, item ?? const {}, type));

class _CategoryForm extends StatefulWidget {
  const _CategoryForm(this.list, this.item, this.type);
  final String list;
  final Item item;
  final String? type;
  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  late final item = widget.item;
  late final name = TextEditingController(text: (item['name'] ?? '') as String);
  late var icon = (item['icon'] ?? 'bintang') as String;
  late var tone = (item['tone'] ?? 1) as num;
  late var hidden = (item['hidden'] ?? false) as bool;
  late num? limit = item['limit'] == 0 ? null : item['limit'] as num?;
  late final kind = (item['type'] ?? widget.type) as String?;
  late final icons = {?item['icon'] as String?, ...categoryIcons}; // ikon lama tetap bisa dipilih
  var missing = false;
  bool get habit => widget.list == 'categories';

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  void _save() {
    if (name.text.trim().isEmpty) return setState(() => missing = true);
    StoreScope.read(context).saveItem(widget.list, {
      'id': item['id'],
      'name': name.text.trim(),
      'icon': icon,
      'hidden': hidden,
      if (habit) 'tone': tone else ...{'type': kind, 'limit': limit ?? 0},
    });
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors;
    Widget part(String title, List<Widget> boxes) => Stacked(gap: 8, [Text(title, style: type(weight: 650)), Columns(boxes, min: 48, gap: 8, runGap: 8)]);
    return Stacked(gap: 18, [
      Field(
        'Nama',
        problem: missing ? 'Nama belum diisi.' : null,
        child: TextBox(name, max: 30, onChanged: (_) {
          if (missing) setState(() => missing = false);
        }),
      ),
      if (!habit && kind == 'out') MoneyField('Batas belanja per bulan', value: limit, optional: true, hint: 'Kosongkan jika tidak perlu batas.', onChanged: (value) => limit = value),
      part('Ikon', [
        for (final choice in icons) PickBox(on: icon == choice, label: 'Ikon $choice', onTap: () => setState(() => icon = choice), child: PixelIcon(choice, color: habit ? colors.tone(tone) : colors.accent)),
      ]),
      if (habit)
        part('Warna', [
          for (var number = 1; number <= 8; number++)
            PickBox(
              on: tone == number,
              label: 'Warna $number',
              onTap: () => setState(() => tone = number),
              child: Container(width: 24, height: 24, decoration: BoxDecoration(color: colors.tone(number), shape: BoxShape.circle)),
            ),
        ]),
      // Ibadah harus selalu ada, karena aturan berhalangan memakainya.
      if (item['id'] != null && !(habit && item['id'] == 'ibadah'))
        SwitchItem('Sembunyikan kategori ini', on: hidden, sub: habit ? 'Habit yang sudah ada tetap tampil.' : 'Catatan lama tetap ada.', onTap: () => setState(() => hidden = !hidden)),
      Btn('Simpan', onTap: _save),
    ]);
  }
}
