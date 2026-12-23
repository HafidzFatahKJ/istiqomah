import 'dart:math';

import 'logic.dart';

// Tanggal dan angka dalam bahasa Indonesia.
const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const dayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _months = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
const _short = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// Pola: EEEE Senin, EEE Sen, d 14, MMMM Desember, MMM Des, y 2026, HH jam, mm menit.
String dateText(DateTime date, String pattern) => pattern.replaceAllMapped(RegExp('EEEE|EEE|MMMM|MMM|HH|mm|d|y'), (match) => switch (match[0]) {
      'EEEE' => _days[date.weekday - 1],
      'EEE' => dayNames[date.weekday - 1],
      'MMMM' => _months[date.month - 1],
      'MMM' => _short[date.month - 1],
      'HH' => pad2(date.hour),
      'mm' => pad2(date.minute),
      'd' => '${date.day}',
      _ => '${date.year}',
    });

/// 1234567.5 dengan 2 desimal menjadi 1.234.567,50.
/// Dibulatkan dari angka yang terlihat, jadi 1,005 menjadi 1,01 seperti di versi 4.2.
String numberText(num value, [int digits = 0]) {
  final shown = '${value.abs()}';
  final rounded = shown.contains('e') ? value.abs().toStringAsFixed(digits) : (num.parse('${shown}e$digits').round() / pow(10, digits)).toStringAsFixed(digits);
  final [whole, ...rest] = rounded.split('.');
  final grouped = whole.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
  return '${value < 0 ? '-' : ''}$grouped${rest.isEmpty ? '' : ',${rest.single}'}';
}

/// Rupiah tanpa tanda plus, misalnya Rp25.000 atau -Rp1.000.
String rupiah(num value) => '${value < 0 ? '-' : ''}Rp${numberText(jsRound(value).abs())}';

/// Saldo dompet dalam mata uangnya sendiri.
String walletMoney(Item wallet, num value, String currency) => wallet['kind'] != 'trading' || currency == 'IDR' ? rupiah(value) : '${value < 0 ? '-' : ''}${numberText(value.abs(), 2)} $currency';

/// PnL dengan tanda plus atau minus.
String moneyText(num value, String currency) => '${value < 0 ? '-' : value > 0 ? '+' : ''}${numberText(value.abs(), currency == 'IDR' ? 0 : 2)}';

/// PnL ringkas untuk kotak kalender, misalnya +12, -0,5, atau +25rb.
String shortMoney(num value) {
  final size = value.abs(), sign = value < 0 ? '-' : value > 0 ? '+' : '';
  if (size < 1000) return '$sign${numberText(size, size < 1 ? 1 : 0).replaceFirst(',0', '')}';
  for (final (limit, name) in const [(1e3, 'rb'), (1e6, 'jt'), (1e9, 'M')]) {
    if (jsRound(size / limit) < 1000) return '$sign${jsRound(size / limit)}$name';
  }
  return '$sign${numberText(size / 1e12)}T';
}
