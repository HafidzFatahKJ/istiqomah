import 'package:flutter/widgets.dart';

import '../core/finance.dart';
import '../core/logic.dart';
import '../core/text.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';

/// Dipakai untuk dompet dan target tabungan (kind 'goal').
Future<void> openWallet(BuildContext context, {Item? wallet, String kind = 'cash'}) {
  final what = (wallet?['kind'] ?? kind) == 'goal' ? 'target' : 'dompet';
  return openSheet(context, title: '${wallet == null ? 'Tambah' : 'Ubah'} $what', child: _WalletForm(wallet, kind));
}

class _WalletForm extends StatefulWidget {
  const _WalletForm(this.wallet, this.kind);
  final Item? wallet;
  final String kind;
  @override
  State<_WalletForm> createState() => _WalletFormState();
}

class _WalletFormState extends State<_WalletForm> {
  late final store = StoreScope.read(context);
  late final wallet = widget.wallet;
  late final num? balance = wallet == null ? null : store.saldo[wallet!['id']];
  late final name = TextEditingController(text: (wallet?['name'] ?? (widget.kind == 'trading' ? 'Akun trading' : '')) as String);
  late var kind = (wallet?['kind'] ?? widget.kind) as String;
  late num? start = balance?.abs(), target = wallet?['target'] as num?;
  late var negative = (balance ?? 0) < 0;
  late var due = (wallet?['due'] ?? '') as String;
  var checked = false; // pesan masalah muncul setelah mencoba menyimpan
  bool get goal => kind == 'goal';
  bool get noName => name.text.trim().isEmpty;
  bool get noTarget => goal && (target ?? 0) == 0;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  void _save() {
    if (noName || noTarget) return setState(() => checked = true);
    final label = name.text.trim(), saved = wallet;
    if (saved == null) {
      store.addWallet(name: label, kind: kind, start: start ?? 0, target: target, due: due);
    } else {
      store.saveItem('wallets', {'id': saved['id'], 'name': label, if (goal) ...{'target': target, 'due': due}});
      if (!goal && start != null) store.correctBalance(saved['id'] as String, negative ? -start! : start!);
    }
    Navigator.of(context).pop();
  }

  void _remove() {
    store.removeWallet(wallet!['id'] as String);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final trading = kind == 'trading', old = wallet;
    return Stacked(gap: 18, [
      Field(
        'Nama',
        problem: checked && noName ? 'Nama belum diisi.' : null,
        child: TextBox(name, max: 40, hint: goal ? 'Misalnya Umrah' : 'Misalnya Uang tunai', onChanged: (_) {
          if (checked) setState(() {});
        }),
      ),
      if (!goal && old == null)
        ChipGroup('Jenis', [
          for (final MapEntry(:key, :value) in walletKinds.entries)
            if (key != 'trading' || store.trading == null) AppChip(value, on: kind == key, onTap: () => setState(() => kind = key)),
        ]),
      if (goal) ...[
        Stacked(gap: 6, [
          MoneyField('Jumlah yang ingin dicapai', value: target, onChanged: (value) => setState(() => target = value)),
          if (checked && noTarget) const Problem('Jumlahnya belum diisi.', small: true),
        ]),
        DateField('Tercapai sebelum', value: due, first: store.today, optional: true, onChanged: (value) => setState(() => due = value)),
        if (old != null && balance != 0) Soft('Terkumpul ${walletMoney(old, balance!, store.currency)}. Untuk menghapus target ini, pindahkan dulu uangnya ke dompet lain.', small: true),
      ] else ...[
        MoneyField(
          'Uang yang ada sekarang',
          value: start,
          currency: trading ? store.currency : 'IDR',
          big: true,
          optional: old == null,
          hint: old == null ? 'Belum punya uang? Kosongkan atau isi 0.' : 'Isi sesuai uang yang benar-benar ada. Selisihnya dicatat sebagai penyesuaian.',
          onChanged: (value) => setState(() => start = value),
        ),
        if ((balance ?? 0) < 0) CheckItem('Saldonya masih minus', on: negative, onTap: () => setState(() => negative = !negative)),
        // Dompet bersaldo yang dihapus akan hilang dari total uang tanpa jejak.
        if (old != null && balance != 0) const Soft('Untuk menghapus dompet ini, pindahkan dulu uangnya ke dompet lain atau sesuaikan sampai 0.', small: true),
        if (trading) Soft('PnL yang kamu catat mulai ${old == null ? 'hari ini' : 'dompet ini dibuat'} menambah atau mengurangi dompet ini.', small: true),
      ],
      ButtonRow([
        Btn('Simpan', onTap: !goal && old != null && start == null ? null : _save),
        if (old != null && balance == 0) Btn('Hapus', bad: true, onTap: _remove),
      ]),
    ]);
  }
}
