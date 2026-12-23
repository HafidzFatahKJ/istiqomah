import 'package:flutter/widgets.dart';

import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';

/// Isian cepat dompet pertama. Dompet dibuat untuk setiap baris yang dipilih, saldonya boleh 0.
class WalletStarter extends StatefulWidget {
  const WalletStarter({super.key, required this.onDone, this.button = 'Buat dompet'});
  final VoidCallback onDone;
  final String button;
  @override
  State<WalletStarter> createState() => _WalletStarterState();
}

class _WalletStarterState extends State<WalletStarter> {
  static const _rows = [('cash', 'Uang tunai'), ('bank', 'Rekening bank'), ('ewallet', 'Dompet digital'), ('trading', 'Akun trading')];
  final chosen = {'cash'};
  final start = <String, num?>{};

  void _create() {
    final store = StoreScope.read(context);
    for (final (kind, name) in _rows) {
      if (chosen.contains(kind)) store.addWallet(kind: kind, name: name, start: start[kind] ?? 0);
    }
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) => Stacked([
        for (final (kind, name) in _rows)
          Stacked(gap: 0, [
            CheckItem(
              name,
              bold: true,
              on: chosen.contains(kind),
              subs: [if (kind == 'trading') 'Terhubung dengan PnL'],
              onTap: () => setState(() => chosen.contains(kind) ? chosen.remove(kind) : chosen.add(kind)),
            ),
            if (chosen.contains(kind))
              MoneyField(
                'Uang sekarang',
                value: start[kind],
                currency: kind == 'trading' ? StoreScope.read(context).currency : 'IDR',
                optional: true,
                hint: 'Belum punya uang? Kosongkan saja.',
                onChanged: (value) => start[kind] = value,
              ),
          ]),
        Btn(widget.button, onTap: chosen.isEmpty ? null : _create),
      ]);
}
