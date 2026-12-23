import 'package:flutter/widgets.dart';

import '../core/finance.dart';
import '../core/logic.dart';
import '../core/text.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';

/// Tanpa debt: membuat utang atau piutang baru. Dengan debt: mencatat pembayaran, mengubah, atau menghapus.
Future<void> openDebt(BuildContext context, [Item? debt]) =>
    openSheet(context, title: debt == null ? 'Utang piutang baru' : '${debt['kind'] == 'owe' ? 'Utang ke' : 'Piutang dari'} ${debt['person']}', child: _DebtForm(debt));

class _DebtForm extends StatefulWidget {
  const _DebtForm(this.debt);
  final Item? debt;
  @override
  State<_DebtForm> createState() => _DebtFormState();
}

class _DebtFormState extends State<_DebtForm> {
  late final store = StoreScope.read(context);
  late final debt = widget.debt;
  late var editing = debt == null;
  late var kind = (debt?['kind'] ?? 'owe') as String, date = (debt?['date'] ?? store.today) as String, due = (debt?['due'] ?? '') as String;
  late num? amount = debt?['amount'] as num?;
  late final person = TextEditingController(text: (debt?['person'] ?? '') as String), note = TextEditingController(text: (debt?['note'] ?? '') as String);
  late final wallets = [for (final item in store.openWallets) if (item['kind'] != 'trading' && item['kind'] != 'goal') (item['id'] as String, item['name'] as String)];
  late var wallet = wallets.firstOrNull?.$1 ?? '';
  late num? paid = debt == null ? null : debtState(debt!, store.tx).left;
  late var payDate = store.today;
  var missing = false;
  bool get owe => kind == 'owe';

  @override
  void dispose() {
    person.dispose();
    note.dispose();
    super.dispose();
  }

  void _close(void Function() change) {
    change();
    Navigator.of(context).pop();
  }

  void _save() {
    if (person.text.trim().isEmpty) return setState(() => missing = true);
    _close(() => store.saveDebt({'id': debt?['id'], 'kind': kind, 'person': person.text.trim(), 'amount': amount, 'date': date, 'due': due, 'note': note.text.trim()}, wallet));
  }

  @override
  Widget build(BuildContext context) => editing ? _edit() : _pay(context);

  Widget _pay(BuildContext context) {
    final colors = Look.of(context).colors, item = debt!, status = debtState(item, store.tx), noted = (item['note'] ?? '') as String;
    final tooMuch = (paid ?? 0) > status.left;
    return Stacked(gap: 18, [
      Stacked(gap: 8, [
        Ends(const Text('Sisa'), Text(rupiah(status.left), style: strong)),
        Bar(status.part),
        Soft('Sudah dibayar ${rupiah(status.paid)} dari ${rupiah(item['amount'] as num)}', small: true),
        if (noted.isNotEmpty) Soft(noted),
      ]),
      if (status.left > 0) ...[
        MoneyField(owe ? 'Bayar sekarang' : 'Uang yang diterima', value: paid, big: true, onChanged: (value) => setState(() => paid = value)),
        if (tooMuch) Problem('Jumlahnya lebih besar dari sisa ${rupiah(status.left)}.', small: true),
        Columns(runGap: 16, bottom: true, [
          SelectField(owe ? 'Bayar dari' : 'Masuk ke', [...wallets, const ('', 'Tidak lewat dompet')], value: wallet, onPick: (value) => setState(() => wallet = value)),
          DateField('Tanggal', value: payDate, last: store.today, onChanged: (value) => setState(() => payDate = value)),
        ]),
        Btn('Catat pembayaran', onTap: (paid ?? 0) == 0 || tooMuch ? null : () => _close(() => store.payDebt(item, amount: paid!, wallet: wallet, date: payDate))),
      ] else
        Text('Lunas', style: strong.copyWith(color: colors.up)),
      ButtonRow([
        Btn('Ubah', alt: true, onTap: () => setState(() => editing = true)),
        Btn('Hapus', bad: true, onTap: () => _close(() => store.removeDebt(item['id'] as String))),
      ]),
    ]);
  }

  Widget _edit() => Stacked(gap: 18, [
        if (debt == null) Segment(const [('owe', 'Saya meminjam'), ('lend', 'Saya meminjamkan')], value: kind, onPick: (value) => setState(() => kind = value)),
        Field(
          owe ? 'Pinjam dari siapa' : 'Dipinjam siapa',
          problem: missing ? 'Nama belum diisi.' : null,
          child: TextBox(person, max: 40, onChanged: (_) {
            if (missing) setState(() => missing = false);
          }),
        ),
        MoneyField('Jumlah', value: amount, big: true, onChanged: (value) => setState(() => amount = value)),
        if (debt == null)
          SelectField(
            owe ? 'Uangnya masuk ke' : 'Uangnya diambil dari',
            [...wallets, const ('', 'Jangan ubah dompet')],
            value: wallet,
            hint: 'Pilih Jangan ubah dompet jika pinjamannya sudah lama.',
            onPick: (value) => setState(() => wallet = value),
          ),
        Columns(runGap: 16, bottom: true, [
          DateField('Tanggal pinjam', value: date, last: store.today, onChanged: (value) => setState(() => date = value)),
          DateField('Jatuh tempo', value: due, optional: true, onChanged: (value) => setState(() => due = value)),
        ]),
        const Soft('Pengingat muncul jam 09.00 pada tanggal jatuh tempo.', small: true),
        Field('Catatan', extra: 'boleh kosong', child: TextBox(note, max: 200)),
        Btn('Simpan', onTap: (amount ?? 0) == 0 ? null : _save),
      ]);
}
