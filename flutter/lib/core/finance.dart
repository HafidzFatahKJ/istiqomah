import 'dart:math';

import 'logic.dart';

// Semua dompet memakai rupiah, kecuali dompet Trading yang mengikuti mata uang PnL.

const walletKinds = {'cash': 'Tunai', 'bank': 'Bank', 'ewallet': 'Dompet digital', 'trading': 'Trading'};

List<Item> moneyCategories() => [
      for (final (id, name, type, icon) in const [
        ('makan', 'Makan dan minum', 'out', 'makan'), ('transport', 'Transportasi', 'out', 'jalan'), ('belanja', 'Belanja', 'out', 'tas'), ('tagihan', 'Tagihan dan pulsa', 'out', 'struk'),
        ('rumah', 'Rumah', 'out', 'rumah'), ('kesehatan', 'Kesehatan', 'out', 'hati'), ('pendidikan', 'Pendidikan', 'out', 'buku'), ('hiburan', 'Hiburan', 'out', 'bintang'),
        ('keluarga', 'Keluarga', 'out', 'pesan'), ('sedekah', 'Sedekah', 'out', 'kotak'), ('zakat', 'Zakat', 'out', 'kubah'), ('lain', 'Lainnya', 'out', 'titik'),
        ('gaji', 'Gaji', 'in', 'koper'), ('usaha', 'Usaha', 'in', 'grafik'), ('kiriman', 'Kiriman dan hadiah', 'in', 'kado'), ('lain-masuk', 'Pemasukan lain', 'in', 'titik'),
      ])
        {'id': id, 'name': name, 'type': type, 'icon': icon, 'limit': 0, 'hidden': false},
    ];

/// Saldo tiap dompet dan target: { id: saldo }.
Map<String, num> balances(Item data) {
  final wallets = data['wallets'] as List;
  final result = <String, num>{for (final wallet in wallets) wallet['id'] as String: wallet['start'] as num};
  void add(Object? id, num amount) {
    if (result.containsKey(id)) result[id as String] = result[id]! + amount;
  }

  for (final item in (data['tx'] as Map).values) {
    final amount = item['amount'] as num;
    switch (item['type']) {
      case 'in' || 'adjust':
        add(item['wallet'], amount);
      case 'out':
        add(item['wallet'], -amount);
      case 'debt':
        add(item['wallet'], (item['dir'] as num) * amount);
      case 'move':
        add(item['wallet'], -amount);
        add(item['to'], item['received'] as num);
    }
  }
  // Saldo awal dompet Trading sudah memuat PnL sampai dompet dibuat, jadi hanya PnL sesudahnya yang dihitung.
  for (final wallet in wallets.where((wallet) => wallet['kind'] == 'trading')) {
    for (final MapEntry(:key, :value) in (data['pnl'] as Map).entries) {
      if ((key as String).compareTo(wallet['created'] as String) >= 0) add(wallet['id'], value['amount'] as num);
    }
    add(wallet['id'], -((wallet['counted'] ?? 0) as num));
  }
  return result.map((id, value) => MapEntry(id, cents(value)));
}

/// Nilai dalam rupiah, atau null jika kursnya belum ada. 100 USC = 1 USD.
num? toRupiah(num amount, String currency, num rate) => currency == 'IDR' ? amount : rate == 0 ? null : jsRound(amount * rate / (currency == 'USC' ? 100 : 1));

/// Total semua dompet dalam rupiah. partial = ada dompet yang belum bisa dihitung karena kurs belum ada.
({num total, bool partial}) wealth(Item data, num rate, [Map<String, num>? known]) {
  final saldo = known ?? balances(data);
  num total = 0;
  var partial = false;
  for (final wallet in (data['wallets'] as List).where((wallet) => wallet['archived'] != true)) {
    final own = saldo[wallet['id']]!;
    final value = toRupiah(own, wallet['kind'] == 'trading' ? data['currency'] as String : 'IDR', rate);
    if (value == null) {
      partial = partial || own != 0;
    } else {
      total += value;
    }
  }
  return (total: total, partial: partial);
}

/// Pemasukan dan pengeluaran untuk awalan tanggal, misalnya '2026-12'. Pindah dompet dan utang tidak dihitung.
({num income, num spent, Map<String, num> byCategory}) flow(Map<String, dynamic> tx, String prefix) {
  num income = 0, spent = 0;
  final byCategory = <String, num>{};
  for (final item in tx.values) {
    final type = item['type'];
    if ((type != 'in' && type != 'out') || !(item['date'] as String).startsWith(prefix)) continue;
    final amount = item['amount'] as num;
    type == 'in' ? income += amount : spent += amount;
    byCategory.update(item['category'] as String, (sum) => sum + amount, ifAbsent: () => amount);
  }
  return (income: income, spent: spent, byCategory: byCategory);
}

/// Keadaan satu batas belanja: ok, near (80% ke atas), atau over.
({num left, double part, String level}) limitState(num spent, num limit) => (left: limit - spent, part: min(1, spent / limit), level: spent > limit ? 'over' : spent >= limit * 0.8 ? 'near' : 'ok');

({num paid, num left, double part}) debtState(Item debt, Map<String, dynamic> tx) {
  final amount = debt['amount'] as num;
  final paid = tx.values.fold<num>(0, (sum, item) => item['debt'] == debt['id'] && item['pay'] == true ? sum + (item['amount'] as num) : sum);
  return (paid: paid, left: max(0, amount - paid), part: min(1, paid / amount));
}

/// Kemajuan target, dan jumlah yang perlu disisihkan per bulan supaya tercapai pada tenggatnya.
({num left, double part, num? perMonth, bool late}) goalState(Item goal, num saved, String today) {
  final target = goal['target'] as num;
  final due = (goal['due'] ?? '') as String;
  final left = max<num>(0, target - saved);
  final open = left > 0 && due.isNotEmpty;
  final late = open && due.compareTo(today) <= 0;
  return (left: left, part: max(0, min(1, saved / target)), perMonth: open && !late ? (left / max(1, daysBetween(today, due) / 30.44)).ceilToDouble().clean : null, late: late);
}

/// Perkiraan zakat mal: 2,5% jika harta bersih mencapai nisab senilai 85 gram emas.
({num net, num nisab, num due, bool reached}) zakat({required num money, num receivable = 0, num debts = 0, required num gold}) {
  final net = max<num>(0, money + receivable - debts);
  final nisab = gold * 85;
  final reached = gold > 0 && net >= nisab;
  return (net: net, nisab: nisab, due: reached ? jsRound(net * 0.025) : 0, reached: reached);
}

/// Transaksi terbaru lebih dulu, dikelompokkan per hari. Dengan max, hanya sejumlah itu yang diambil.
List<(String, List<Item>)> byDay(Map<String, dynamic> tx, bool Function(Item item) accept, [int? max]) {
  final days = <String, List<Item>>{};
  final list = sorted(tx.entries.where((entry) => accept(entry.value as Item)), (a, b) {
    final order = (b.value['date'] as String).compareTo(a.value['date'] as String);
    return order != 0 ? order : (b.value['at'] as num).compareTo(a.value['at'] as num);
  });
  for (final MapEntry(:key, :value) in list.take(max ?? list.length)) {
    days.putIfAbsent(value['date'] as String, () => []).add({'id': key, ...value as Item});
  }
  return [for (final MapEntry(:key, :value) in days.entries) (key, value)];
}
