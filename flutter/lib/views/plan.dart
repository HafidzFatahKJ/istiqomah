import 'package:flutter/widgets.dart';

import '../core/finance.dart';
import '../core/logic.dart';
import '../core/text.dart';
import '../forms/category_form.dart';
import '../forms/debt_form.dart';
import '../forms/tx_form.dart';
import '../forms/wallet_form.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/months.dart';
import '../ui/page.dart';
import '../ui/widgets.dart';

/// Tab Rencana: angka terpentingnya saja. Setiap baris membuka layarnya sendiri.
class PlanView extends StatelessWidget {
  const PlanView({super.key, required this.open});
  final Open open;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), saldo = store.saldo, spent = flow(store.tx, store.today.substring(0, 7)).byCategory;
    final limits = [for (final item in store.list('moneyCats')) if (item['type'] == 'out' && ((item['limit'] ?? 0) as num) != 0 && item['hidden'] != true) limitState(spent[item['id']] ?? 0, item['limit'] as num)];
    final over = limits.where((state) => state.level == 'over').length, goals = store.openWallets.where((item) => item['kind'] == 'goal');
    num open(String kind) => store.list('debts').where((item) => item['kind'] == kind).fold<num>(0, (sum, item) => sum + debtState(item, store.tx).left);
    final owe = open('owe'), lend = open('lend'), gold = (store.settings['gold'] ?? 0) as num;
    final estimate = zakat(money: wealth(store.data, store.rate, saldo).total, receivable: lend, debts: owe, gold: gold);
    return PageBody([
      TabHead('Keuangan', moneyTabs(store), current: 'plan', open: this.open),
      AppCard([
        Rows([
          for (final (id, name, icon, value) in [
            ('limits', 'Batas belanja', 'grafik', limits.isEmpty ? 'Belum diatur' : (over > 0 ? '$over terlewati' : 'Sisa ${rupiah(limits.fold<num>(0, (sum, state) => sum + state.left))}')),
            ('goals', 'Target tabungan', 'target', goals.isEmpty ? 'Belum ada' : rupiah(goals.fold<num>(0, (sum, item) => sum + saldo[item['id']]!))),
            ('debts', 'Utang piutang', 'pesan', owe == 0 && lend == 0 ? 'Tidak ada' : (owe > 0 ? 'Utang ${rupiah(owe)}' : 'Piutang ${rupiah(lend)}')),
            ('alms', 'Sedekah', 'hati', '${rupiah(spent['sedekah'] ?? 0)} bulan ini'),
            ('zakat', 'Zakat mal', 'dinar', gold == 0 ? 'Isi harga emas' : (estimate.reached ? rupiah(estimate.due) : 'Belum nisab')),
          ])
            ItemRow(name, lead: IconBadge(icon), end: value, onTap: () => this.open(id)),
        ]),
      ]),
    ]);
  }
}

class PlanPage extends StatefulWidget {
  const PlanPage(this.part, {super.key, required this.open});
  final String part; // limits, goals, debts, alms, atau zakat
  final Open open;
  @override
  State<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<PlanPage> {
  var manage = false; // tampilkan semua kategori uang

  static String _date(String key) => dateText(fromKey(key), 'd MMM y');

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors, today = store.today, cats = store.list('moneyCats'), saldo = store.saldo;
    final spent = flow(store.tx, today.substring(0, 7)).byCategory;
    final limits = [for (final item in cats) if (item['type'] == 'out' && ((item['limit'] ?? 0) as num) != 0 && item['hidden'] != true) item];
    final goals = [for (final item in store.openWallets) if (item['kind'] == 'goal') item];
    // Yang belum lunas lebih dulu, lalu yang paling dekat jatuh temponya.
    final debts = sorted([for (final item in store.list('debts')) (item, debtState(item, store.tx).left)], (a, b) {
      if ((a.$2 == 0) != (b.$2 == 0)) return a.$2 == 0 ? 1 : -1;
      String due(Item item) => (item['due'] ?? '') == '' ? '9' : item['due'] as String;
      return due(a.$1).compareTo(due(b.$1));
    });
    num open(String kind) => debts.fold<num>(0, (sum, debt) => debt.$1['kind'] == kind ? sum + debt.$2 : sum);
    final owe = open('owe'), lend = open('lend');
    final source = store.openWallets.where((item) => item['kind'] != 'goal' && item['kind'] != 'trading').firstOrNull?['id'] as String?;
    final total = wealth(store.data, store.rate, saldo), gold = (store.settings['gold'] ?? 0) as num;
    final estimate = zakat(money: total.total, receivable: lend, debts: owe, gold: gold);
    Widget line(String name, num value, [TextStyle? style]) => Ends(Text(name, style: style), Text(rupiah(value), style: style));

    Widget head(String title, [Widget? end]) => BackHead(title, parent: 'Rencana', onBack: () => widget.open('plan'), end: end);

    return Stacked(switch (widget.part) {
      'limits' => [
          head('Batas', Btn(manage ? 'Selesai' : 'Atur', alt: manage, onPage: true, onTap: () => setState(() => manage = !manage))),
          if (limits.isNotEmpty || !manage) AppCard([
            if (limits.isNotEmpty)
              Stacked(gap: 20, [for (final item in limits) _limit(item, spent[item['id']] ?? 0, colors)])
            else
              const Soft('Belum ada batas. Ketuk Atur, pilih kategori, lalu isi batas per bulan.'),
          ]),
          if (manage)
            for (final (type, name) in const [('out', 'Kategori pengeluaran'), ('in', 'Kategori pemasukan')])
              AppCard([
                Head(name, end: LinkBtn('+ Tambah', onTap: () => openCategory(context, 'moneyCats', type: type))),
                Rows([
                  for (final item in cats)
                    if (item['type'] == type)
                      ItemRow(
                        item['name'] as String,
                        lead: IconBadge(item['icon'] as String),
                        end: item['hidden'] == true ? 'Disembunyikan' : (((item['limit'] ?? 0) as num) == 0 ? '' : rupiah(item['limit'] as num)),
                        onTap: () => openCategory(context, 'moneyCats', item: item),
                      ),
                ]),
              ]),
        ],
      'goals' => [
          head('Tabungan', Btn('Tambah', onTap: () => openWallet(context, kind: 'goal'))),
          if (goals.isEmpty) const AppCard([Soft('Misalnya umrah, laptop, atau dana darurat. Uangnya disisihkan dari dompetmu.')]),
          for (final item in goals) AppCard([_goal(item, saldo[item['id']]!, today, source, colors)]),
          if (goals.isNotEmpty && source == null) const Soft('Untuk menabung, buat dompet dulu di Ringkasan.', small: true),
        ],
      'debts' => [
          head('Utang', Btn('Tambah', onTap: () => openDebt(context))),
          AppCard([Columns(min: 120, [Figure('Utangmu', rupiah(owe)), Figure('Uangmu di orang lain', rupiah(lend))])]),
          AppCard([if (debts.isEmpty) const Soft('Belum ada utang atau piutang.') else Rows([for (final (item, left) in debts) _debt(item, left, today, colors)])]),
        ],
      'alms' => [
          head('Sedekah'),
          AppCard([
            Columns(min: 120, [
              Figure('Bulan ini', rupiah(spent['sedekah'] ?? 0)),
              Figure('Tahun ini', rupiah(flow(store.tx, today.substring(0, 4)).byCategory['sedekah'] ?? 0)),
            ]),
          ]),
          Btn('Catat sedekah', onTap: source == null ? null : () => openTx(context, {'type': 'out', 'category': 'sedekah'})),
        ],
      _ => [
          head('Zakat mal'),
          AppCard([MoneyField('Harga emas per gram hari ini', value: store.settings['gold'] as num?, optional: true, hint: 'Isi harga emas yang sedang berlaku.', onChanged: (value) => store.set('gold', value))]),
          if (gold != 0)
            AppCard([
              const H2('Perkiraan'),
              Stacked(gap: 10, [
                line('Uang, tabungan, dan piutang', total.total + lend),
                line('Dikurangi utang', owe),
                line('Nisab (85 gram emas)', estimate.nisab),
                line(estimate.reached ? 'Zakat 2,5%' : 'Belum mencapai nisab', estimate.due, strong),
              ]),
            ]),
          if (estimate.reached) Btn('Catat pembayaran zakat', onTap: source == null ? null : () => openTx(context, {'type': 'out', 'category': 'zakat', 'amount': estimate.due})),
          if (total.partial) const Problem('Dompet trading belum ikut dihitung karena kurs belum ada.', small: true),
          const Soft('Ini hanya perkiraan. Zakat mal wajib jika harta mencapai nisab dan sudah dimiliki satu tahun Hijriah. Untuk kepastian, tanyakan ke BAZNAS atau ustaz.', small: true),
        ],
    });
  }

  Widget _limit(Item item, num spent, Palette colors) {
    final limit = item['limit'] as num;
    final (:left, :part, :level) = limitState(spent, limit);
    final over = level == 'over';
    return Stacked(gap: 6, [
      Ends(
        Text(item['name'] as String, style: strong),
        Text.rich(TextSpan(text: '${rupiah(spent)} ', children: [TextSpan(text: '/ ${rupiah(limit)}', style: type(color: colors.soft))])),
      ),
      Bar(part, color: over ? colors.down : (level == 'near' ? colors.gold : null)),
      Text(over ? 'Terlewati ${rupiah(-left)}' : 'Sisa ${rupiah(left)}', style: type(size: 13, color: over ? colors.down : colors.soft)),
    ]);
  }

  Widget _goal(Item item, num saved, String today, String? source, Palette colors) {
    final (:left, :part, :perMonth, :late) = goalState(item, saved, today);
    final due = (item['due'] ?? '') as String;
    return Stacked(gap: 6, [
      Ends(Text(item['name'] as String, style: strong), Text('${(part * 100).floor()}%')),
      Bar(part),
      Soft('${rupiah(saved)} dari ${rupiah(item['target'] as num)}${due.isEmpty ? '' : ', sebelum ${_date(due)}'}', small: true),
      if (left == 0)
        Text('Alhamdulillah, tercapai.', style: type(size: 13, weight: 700, color: colors.up))
      else if (perMonth != null)
        Text('Sisihkan sekitar ${rupiah(perMonth)} per bulan.', style: type(size: 13))
      else if (late)
        Text('Tanggalnya sudah lewat. Ubah tanggal atau lanjutkan menabung.', style: type(size: 13, color: colors.down)),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: ButtonRow([
          Btn('Tabung', onTap: source == null ? null : () => openTx(context, {'type': 'move', 'wallet': source, 'to': item['id']})),
          Btn('Ubah', alt: true, onTap: () => openWallet(context, wallet: item)),
        ]),
      ),
    ]);
  }

  Widget _debt(Item item, num left, String today, Palette colors) {
    final due = left == 0 ? '' : (item['due'] ?? '') as String;
    return ItemRow(
      item['person'] as String,
      sub: '${item['kind'] == 'owe' ? 'Utangmu' : 'Dipinjam darimu'}${due.isEmpty ? '' : ', jatuh tempo ${_date(due)}'}',
      subTone: due.isNotEmpty && due.compareTo(today) < 0 ? colors.down : null,
      end: left == 0 ? 'Lunas' : rupiah(left),
      endStyle: strong.copyWith(color: left == 0 ? colors.up : colors.ink),
      onTap: () => openDebt(context, item),
    );
  }
}
