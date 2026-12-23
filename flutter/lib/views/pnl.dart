import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/text.dart';
import '../forms/pnl_form.dart';
import '../forms/tx_form.dart';
import '../forms/wallet_form.dart';
import '../ui/look.dart';
import '../ui/months.dart';
import '../ui/page.dart';
import '../ui/widgets.dart';

class PnlView extends StatefulWidget {
  const PnlView({super.key, required this.open});
  final Open open;
  @override
  State<PnlView> createState() => _PnlViewState();
}

class _PnlViewState extends State<PnlView> {
  late var month = DateTime(StoreScope.read(context).now.year, StoreScope.read(context).now.month);

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors, today = store.today, trading = store.trading;
    final pnl = store.map('pnl'), prefix = dayKey(month).substring(0, 7), summary = pnlSummary(pnl, prefix);
    final notes = sorted(pnl.entries.where((entry) => entry.key.startsWith(prefix)), (a, b) => b.key.compareTo(a.key));
    final target = store.openWallets.where((item) => item['kind'] != 'trading' && item['kind'] != 'goal').firstOrNull;

    Widget? cell(DateTime? date) {
      if (date == null) return null;
      final key = dayKey(date), amount = pnl[key]?['amount'] as num?, text = amount == null ? '' : shortMoney(amount);
      return DayBox(
        main: Text('${date.day}'),
        small: text,
        tight: text.length > 4,
        today: key == today,
        color: amount == null || amount == 0 ? null : (amount > 0 ? colors.win : colors.lose),
        label: '${dateText(date, 'd MMMM')}, ${amount == null ? 'belum dicatat' : '${moneyText(amount, store.currency)} ${store.currency}'}',
        onTap: key.compareTo(today) > 0 ? null : () => openPnl(context, key),
      );
    }

    return PageBody([
      TabHead('Keuangan', moneyTabs(store), current: 'pnl', open: widget.open),
      AppCard([
        MonthNav(month, onMonth: (value) => setState(() => month = value)),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          BigNumber(summary.total, (value) => '${moneyText(value, store.currency)} ${store.currency}', color: colors.sign(summary.total)),
          Text('${summary.up} hari untung, ${summary.down} hari rugi'),
        ]),
        MonthGrid([for (final date in monthCells(month)) cell(date)]),
        const Soft('Ketuk tanggal untuk mengisi atau mengubah.', small: true),
      ]),
      if (trading != null)
        AppCard([
          Head('Saldo ${trading['name']}', end: Text(walletMoney(trading, store.saldo[trading['id']]!, store.currency), style: strong)),
          const Soft('PnL harian mengubah saldo ini. Uangnya baru bisa dibelanjakan setelah kamu mencatat penarikan.'),
          if (target != null) Btn('Tarik ke dompet', alt: true, onTap: () => openTx(context, {'type': 'move', 'wallet': trading['id'], 'to': target['id']})),
        ])
      else
        AppCard([
          const H2('Hubungkan ke keuangan'),
          const Soft('Buat dompet trading supaya PnL ikut dihitung dalam total uangmu.'),
          Btn('Buat dompet trading', alt: true, onTap: () => openWallet(context, kind: 'trading')),
        ]),
      if (notes.isNotEmpty)
        AppCard([
          const H2('Catatan'),
          Rows([
            for (final MapEntry(:key, :value) in notes)
              ItemRow(
                dateText(fromKey(key), 'EEE, d MMM'),
                bold: false,
                sub: (value['note'] ?? '') as String,
                end: moneyText(value['amount'] as num, store.currency),
                endStyle: type(color: colors.sign(value['amount'] as num)),
                onTap: () => openPnl(context, key),
              ),
          ]),
        ]),
    ]);
  }
}
