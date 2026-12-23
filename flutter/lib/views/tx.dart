import 'package:flutter/widgets.dart';

import '../core/finance.dart';
import '../core/logic.dart';
import '../core/text.dart';
import '../forms/tx_form.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/months.dart';
import '../ui/motion.dart';
import '../ui/page.dart';
import '../ui/widgets.dart';

/// Satu catatan uang: kategori, dompet, dan jumlahnya.
class TxRow extends StatelessWidget {
  const TxRow(this.tx, {super.key, this.onTap});
  final Item tx;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors;
    Item? find(Object? id) => store.list('wallets').where((wallet) => wallet['id'] == id).firstOrNull;
    String name(Object? id) => (find(id)?['name'] ?? 'Dompet lama') as String;
    final amount = tx['amount'] as num, note = (tx['note'] ?? '') as String, wallet = tx['wallet'], owner = find(wallet);
    String own(num value) => owner == null ? rupiah(value) : walletMoney(owner, value, store.currency);
    final String icon, title, text;
    final List<String> sub;
    var tone = colors.soft;
    switch (tx['type']) {
      case 'move':
        (icon, title, sub, text) = ('pindah', '${name(wallet)} ke ${name(tx['to'])}', ['Pindah uang', note], own(amount));
      case 'adjust':
        (icon, title, sub, text) = ('roda', 'Penyesuaian saldo', [name(wallet)], '${amount > 0 ? '+' : ''}${own(amount)}');
      case 'debt':
        final lend = store.list('debts').where((debt) => debt['id'] == tx['debt']).firstOrNull?['kind'] == 'lend';
        icon = 'pesan';
        title = tx['pay'] == true ? 'Pembayaran ${lend ? 'piutang' : 'utang'}' : (lend ? 'Piutang' : 'Utang');
        sub = [note, if ((wallet ?? '') != '') name(wallet)];
        text = '${(tx['dir'] as num) > 0 ? '+' : '-'}${rupiah(amount)}';
      case final type:
        final category = store.list('moneyCats').where((item) => item['id'] == tx['category']).firstOrNull;
        icon = (category?['icon'] ?? 'titik') as String;
        title = (category?['name'] ?? 'Lainnya') as String;
        sub = [name(wallet), note];
        text = '${type == 'in' ? '+' : '-'}${rupiah(amount)}';
        tone = type == 'in' ? colors.up : colors.ink;
    }
    return ItemRow(title, lead: IconBadge(icon), sub: sub.where((part) => part.isNotEmpty).join(', '), end: text, endStyle: strong.copyWith(color: tone), onTap: onTap);
  }
}

/// Catatan yang diisi lewat form bisa diubah. Penyesuaian dan utang hanya bisa dihapus.
void showTx(BuildContext context, Item tx) {
  if (const ['in', 'out', 'move'].contains(tx['type'])) {
    openTx(context, tx);
    return;
  }
  final adjust = tx['type'] == 'adjust';
  openSheet(
    context,
    title: adjust ? 'Penyesuaian saldo' : 'Catatan utang piutang',
    child: Builder(
      builder: (context) => Stacked([
        TxRow(tx),
        Soft(adjust ? 'Dibuat saat kamu menyamakan saldo dompet. Jika dihapus, saldonya kembali seperti sebelumnya.' : 'Jika dihapus, saldo dompet dan sisa utangnya ikut berubah.'),
        Btn('Hapus catatan', bad: true, onTap: () {
          StoreScope.read(context).removeTx(tx['id'] as String);
          Navigator.of(context).pop();
        }),
      ]),
    ),
  );
}

class TxView extends StatefulWidget {
  const TxView({super.key, required this.open});
  final Open open;
  @override
  State<TxView> createState() => _TxViewState();
}

class _TxViewState extends State<TxView> {
  late var month = DateTime(StoreScope.read(context).now.year, StoreScope.read(context).now.month);
  var wallet = '';

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors, open = widget.open;
    final prefix = dayKey(month).substring(0, 7), wallets = store.list('wallets'), ready = store.openWallets.isNotEmpty;
    final days = byDay(store.tx, (item) => (item['date'] as String).startsWith(prefix) && (wallet.isEmpty || item['wallet'] == wallet || item['to'] == wallet));
    num sum(List<Item> items, String type) => items.fold<num>(0, (total, item) => item['type'] == type ? total + (item['amount'] as num) : total);
    final all = [for (final (_, items) in days) ...items];
    return PageBody([
      TabHead('Keuangan', moneyTabs(store), current: 'tx', open: open),
      AppCard([
        MonthNav(month, onMonth: (value) => setState(() => month = value)),
        Columns(min: 120, [Figure('Masuk', rupiah(sum(all, 'in')), color: colors.up), Figure('Keluar', rupiah(sum(all, 'out')))]),
        if (wallets.length > 1)
          Rows([
            PickRow(
            'Dompet',
            [const ('', 'Semua dompet'), for (final item in wallets) (item['id'] as String, '${item['name']}${item['archived'] == true ? ' (dihapus)' : ''}')],
            value: wallet,
            onPick: (value) => setState(() => wallet = value),
          ),
          ]),
      ]),
      if (!ready) Btn('Buat dompet dulu', onTap: () => open('money')),
      for (final (i, (day, items)) in days.indexed)
        Gradual(key: ValueKey(day), count: 1, step: 1, first: i < 3 ? 1 : 0, tall: 54 + items.length * 68, between: const SizedBox(), item: (_) => AppCard([
          Head(dateText(fromKey(day), 'EEEE, d MMM'), end: sum(items, 'out') == 0 ? null : Soft('Keluar ${rupiah(sum(items, 'out'))}', small: true)),
          Rows([for (final item in items) TxRow(item, onTap: () => showTx(context, item))]),
        ])),
      if (days.isEmpty) const AppCard([Soft('Belum ada catatan pada bulan ini.')]),
    ]);
  }
}
