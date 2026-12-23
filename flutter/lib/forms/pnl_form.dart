import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/text.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';

Future<void> openPnl(BuildContext context, String day) => openSheet(context, title: 'PnL ${dateText(fromKey(day), 'EEEE, d MMMM')}', child: _PnlForm(day));

class _PnlForm extends StatefulWidget {
  const _PnlForm(this.day);
  final String day;
  @override
  State<_PnlForm> createState() => _PnlFormState();
}

class _PnlFormState extends State<_PnlForm> {
  late final store = StoreScope.read(context);
  late final saved = store.map('pnl')[widget.day] as Item?;
  late var loss = ((saved?['amount'] ?? 0) as num) < 0;
  late num? size = (saved?['amount'] as num?)?.abs();
  late final note = TextEditingController(text: (saved?['note'] ?? '') as String);

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  void _close(void Function() change) {
    change();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors, trading = store.trading;
    return Stacked(gap: 18, [
      Segment(const [(false, 'Untung'), (true, 'Rugi')], value: loss, color: loss ? colors.down : colors.up, onPick: (value) => setState(() => loss = value)),
      MoneyField('Total hari itu', value: size, currency: store.currency, big: true, hint: 'Isi tanpa tanda minus. Impas diisi 0.', onChanged: (value) => setState(() => size = value)),
      Field('Catatan', extra: 'boleh kosong', child: TextBox(note, max: 200)),
      if (trading != null)
        Soft(
          widget.day.compareTo(trading['created'] as String) >= 0 ? 'Saldo ${trading['name']} ikut berubah.' : 'Saldo ${trading['name']} tidak berubah, karena dompetnya dibuat setelah tanggal ini.',
          small: true,
        ),
      ButtonRow([
        Btn('Simpan', onTap: size == null ? null : () => _close(() => store.savePnl(widget.day, loss && size != 0 ? -size! : size!, note.text))),
        if (saved != null) Btn('Hapus', bad: true, onTap: () => _close(() => store.removePnl(widget.day))),
      ]),
    ]);
  }
}
