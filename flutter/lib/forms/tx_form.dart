import 'package:flutter/widgets.dart';

import '../core/finance.dart';
import '../core/logic.dart';
import '../core/text.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';

/// [tx]: catatan yang diubah, atau isian awal seperti {type: 'out', category: 'sedekah'}.
Future<void> openTx(BuildContext context, Item tx) => openSheet(context, title: tx['id'] == null ? 'Catat uang' : 'Ubah catatan', child: _TxForm(tx));

class _TxForm extends StatefulWidget {
  const _TxForm(this.tx);
  final Item tx;
  @override
  State<_TxForm> createState() => _TxFormState();
}

class _TxFormState extends State<_TxForm> {
  late final store = StoreScope.read(context);
  late final tx = widget.tx, id = tx['id'] as String?;
  late var type = (tx['type'] ?? 'out') as String;
  late var amount = tx['amount'] as num?, received = tx['received'] as num?;
  late var to = (tx['to'] ?? '') as String, category = (tx['category'] ?? '') as String, date = (tx['date'] ?? store.today) as String;
  late var wallet = (tx['wallet'] ?? _lastUsed() ?? _everyday.firstOrNull?['id'] ?? '') as String;
  late final note = TextEditingController(text: (tx['note'] ?? '') as String);

  @override
  void initState() {
    super.initState();
    _checkType();
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  List<Item> get _everyday => [for (final item in store.openWallets) if (item['kind'] != 'trading' && item['kind'] != 'goal') item];

  /// Dompet yang terakhir dipakai, supaya tidak perlu memilih ulang setiap kali.
  String? _lastUsed() {
    final ids = {for (final item in _everyday) item['id']};
    Item? last;
    for (final item in store.tx.values.cast<Item>()) {
      if ((item['type'] == 'out' || item['type'] == 'in') && ids.contains(item['wallet']) && (last == null || (item['at'] as num) > (last['at'] as num))) last = item;
    }
    return last?['wallet'] as String?;
  }

  // Dompet yang sudah dihapus tetap muncul di catatan lama yang memakainya.
  List<Item> get _options => [
        ...type == 'move' ? store.openWallets : _everyday,
        for (final item in store.list('wallets')) if (item['archived'] == true && (item['id'] == tx['wallet'] || item['id'] == tx['to'])) item,
      ];
  List<Item> get _categories => [for (final item in store.list('moneyCats')) if (item['type'] == type && (item['hidden'] != true || item['id'] == category)) item];
  Item? _find(String id) => store.list('wallets').where((item) => item['id'] == id).firstOrNull;
  String _unit(String id) => _find(id)?['kind'] == 'trading' ? store.currency : 'IDR';
  bool get _exchange => type == 'move' && to.isNotEmpty && _unit(wallet) != _unit(to);

  /// Saldo setelah dicatat, jika hasilnya minus.
  num? get _short {
    if (type == 'in' || (amount ?? 0) == 0 || _find(wallet) == null) return null;
    final before = id != null && tx['type'] != 'in' && tx['wallet'] == wallet ? tx['amount'] as num : 0;
    final left = store.saldo[wallet]! + before - amount!;
    return left < 0 ? left : null;
  }

  bool get _invalid => (amount ?? 0) == 0 || wallet.isEmpty || (type == 'move' ? to.isEmpty || (_exchange && (received ?? 0) == 0) : category.isEmpty);

  void _checkType() {
    if (!_categories.any((item) => item['id'] == category)) category = '';
    final options = _options;
    if (!options.any((item) => item['id'] == wallet)) wallet = (options.firstOrNull?['id'] ?? '') as String;
  }

  void _setType(String value) => setState(() {
        type = value;
        final before = wallet;
        _checkType();
        if (wallet != before) _checkMove();
      });

  /// Jumlah yang diterima diperkirakan dari kurs, lalu bisa disesuaikan dengan yang benar-benar masuk.
  void _checkMove() {
    if (to == wallet) to = '';
    if (!_exchange || store.rate == 0 || (amount ?? 0) == 0) return;
    final into = _unit(to);
    received = into == 'IDR' ? toRupiah(amount!, _unit(wallet), store.rate) : cents(amount! / (store.rate / (into == 'USC' ? 100 : 1)));
  }

  void _change(void Function() change) => setState(() {
        change();
        _checkMove();
      });

  void _save() {
    store.saveTx({
      'id': ?id,
      'type': type,
      'amount': amount,
      'wallet': wallet,
      'date': date,
      'note': note.text.trim(),
      if (type == 'move') ...{'to': to, 'received': _exchange ? received : amount} else 'category': category,
    });
    Navigator.of(context).pop();
  }

  void _remove() {
    store.removeTx(id!);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final options = _options, short = _short, exchange = _exchange, into = _unit(to), own = _find(wallet);
    (String, String) choice(Item item) => (item['id'] as String, item['name'] as String);
    return Stacked(gap: 18, [
      Segment(const [('out', 'Keluar'), ('in', 'Masuk'), ('move', 'Pindah')], value: type, onPick: _setType),
      if (type == 'move') ...[
        if (store.openWallets.length < 2) const Soft('Pindah uang memerlukan minimal dua dompet. Tambah dompet dulu di Keuangan.'),
        Columns(runGap: 16, bottom: true, [
          SelectField('Dari', [for (final item in options) choice(item)], value: wallet, onPick: (value) => _change(() => wallet = value)),
          SelectField('Ke', [const ('', 'Pilih tujuan'), for (final item in options) if (item['id'] != wallet) choice(item)], value: to, onPick: (value) => _change(() => to = value)),
        ]),
      ],
      MoneyField(exchange ? 'Jumlah yang dipindahkan' : 'Jumlah', value: amount, currency: _unit(wallet), big: true, onChanged: (value) => _change(() => amount = value)),
      if (short != null) Problem('Uangnya kurang. Saldo ${own!['name']} akan menjadi ${walletMoney(own, short, store.currency)}.', small: true),
      if (exchange)
        MoneyField(
          'Jumlah yang diterima',
          key: ValueKey(into),
          value: received,
          currency: into,
          hint: store.rate != 0 ? 'Perkiraan dari kurs. Ganti dengan jumlah yang benar-benar masuk.' : 'Isi jumlah yang benar-benar masuk.',
          onChanged: (value) => setState(() => received = value),
        ),
      if (type != 'move') ...[
        ChipGroup('Kategori', [
          for (final item in _categories) AppChip(item['name'] as String, icon: item['icon'] as String, on: category == item['id'], onTap: () => setState(() => category = item['id'] as String)),
        ]),
        ChipGroup(type == 'out' ? 'Bayar dari' : 'Masuk ke', empty: 'Tambah dompet tunai, bank, atau digital dulu di Keuangan.', [
          for (final item in options) AppChip(item['name'] as String, on: wallet == item['id'], onTap: () => _change(() => wallet = item['id'] as String)),
        ]),
      ],
      Columns(runGap: 16, bottom: true, [
        DateField('Tanggal', value: date, last: store.today, onChanged: (value) => setState(() => date = value)),
        Field('Catatan', extra: 'boleh kosong', child: TextBox(note, max: 200)),
      ]),
      ButtonRow([
        Btn('Simpan', onTap: _invalid ? null : _save),
        if (id != null) Btn('Hapus', bad: true, onTap: _remove),
      ]),
    ]);
  }
}
