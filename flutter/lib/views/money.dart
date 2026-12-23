import 'package:flutter/widgets.dart';

import '../core/finance.dart';
import '../core/logic.dart';
import '../core/text.dart';
import '../forms/tx_form.dart';
import '../forms/wallet_form.dart';
import '../forms/wallet_starter.dart';
import '../store.dart';
import '../ui/look.dart';
import '../ui/months.dart';
import '../ui/page.dart';
import '../ui/widgets.dart';
import 'tx.dart';

const _icons = {'cash': 'dinar', 'bank': 'rumah', 'ewallet': 'dompet', 'trading': 'grafik'};

/// Tanggal kurs dari bank sentral, atau tanggal diunduh jika tidak disebut.
DateTime rateDay(Item rate) => fromKey(((rate['date'] ?? '') == '' ? rate['day'] : rate['date']) as String);

class MoneyView extends StatelessWidget {
  const MoneyView({super.key, required this.open});
  final Open open;

  static String _rateText(Store store) {
    if (store.trading == null || store.currency == 'IDR') return '';
    if (store.rate == 0) return 'Dompet trading belum ikut dihitung karena kurs belum ada. Sambungkan internet, atau isi kursnya di Lainnya.';
    final own = ((store.settings['rate'] ?? 0) as num) != 0;
    return 'Perkiraan, dengan kurs ${rupiah(store.rate)} per USD (${own ? 'isian kamu' : dateText(rateDay(store.online['rate'] as Item), 'd MMM')}).';
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors;
    final wallets = [for (final item in store.openWallets) if (item['kind'] != 'goal') item];
    if (wallets.isEmpty) {
      return PageBody([
        TabHead('Keuangan', moneyTabs(store), current: 'money', open: open),
        AppCard([
          const H2('Mulai dari uang yang kamu punya'),
          const Text('Pilih tempat kamu menyimpan uang, lalu isi jumlahnya sekarang. Semuanya bisa diubah nanti.'),
          WalletStarter(onDone: () {}),
        ]),
      ]);
    }
    final saldo = store.saldo, total = wealth(store.data, store.rate, saldo).total, trading = store.trading, note = _rateText(store);
    final saved = store.openWallets.where((item) => item['kind'] == 'goal').fold<num>(0, (sum, item) => sum + saldo[item['id']]!);
    final month = flow(store.tx, store.today.substring(0, 7));
    final spending = sorted(
      [
        for (final item in store.list('moneyCats'))
          if (item['type'] == 'out')
            if (month.byCategory[item['id']] case final amount? when amount != 0) (item['name'] as String, amount),
      ],
      (a, b) => b.$2.compareTo(a.$2),
    ).take(5).toList();
    final recent = [for (final (_, items) in byDay(store.tx, (item) => const ['in', 'out', 'move'].contains(item['type']), 5)) ...items];
    final estimate = trading == null || store.currency == 'IDR' ? null : toRupiah(saldo[trading['id']]!, store.currency, store.rate);
    return PageBody([
      TabHead('Keuangan', moneyTabs(store), current: 'money', open: open),
      AppCard([
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Soft('Total uangmu'), BigNumber(total, rupiah), if (note.isNotEmpty) Soft(note, small: true)]),
        const Line(),
        Columns(min: 120, [Figure('Masuk bulan ini', rupiah(month.income), color: colors.up), Figure('Keluar bulan ini', rupiah(month.spent))]),
      ]),
      AppCard([
        Head('Dompet kita', end: LinkBtn('+ Tambah', onTap: () => openWallet(context))),
        Rows([
          for (final item in wallets)
            ItemRow(
              item['name'] as String,
              lead: IconBadge(_icons[item['kind']]!),
              sub: walletKinds[item['kind']]!,
              end: walletMoney(item, saldo[item['id']]!, store.currency),
              endStyle: strong.copyWith(color: saldo[item['id']]! < 0 ? colors.down : colors.ink),
              endSub: item['kind'] == 'trading' && (estimate ?? 0) != 0 ? 'sekitar ${rupiah(estimate!)}' : null,
              onTap: () => openWallet(context, wallet: item),
            ),
          if (saved != 0) ItemRow('Target tabungan', lead: const IconBadge('target'), end: rupiah(saved), endStyle: strong, onTap: () => open('goals')),
        ]),
        if (trading != null && wallets.length > 1)
          Btn('Tarik uang dari trading', alt: true, onTap: () => openTx(context, {'type': 'move', 'wallet': trading['id'], 'to': wallets.firstWhere((item) => item['id'] != trading['id'])['id']})),
      ]),
      if (spending.isNotEmpty)
        AppCard([
          const H2('Pengeluaran terbesar bulan ini'),
          Stacked(gap: 14, [
            for (final (name, amount) in spending) Stacked(gap: 6, [Ends(Text(name), Text(rupiah(amount), style: strong)), Bar(amount / spending.first.$2)]),
          ]),
        ]),
      AppCard([
        Head('Catatan terbaru', end: recent.isEmpty ? null : LinkBtn('Lihat semua', onTap: () => open('tx'))),
        if (recent.isEmpty)
          const Soft('Belum ada catatan. Ketuk Catat uang setiap kali ada uang keluar atau masuk.')
        else
          Rows([for (final item in recent) TxRow(item, onTap: () => openTx(context, item))]),
      ]),
    ]);
  }
}
