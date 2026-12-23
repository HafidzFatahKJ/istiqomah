import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/backup.dart';
import '../core/hijri.dart';
import '../core/logic.dart';
import '../core/online.dart';
import '../core/text.dart';
import '../forms/city_picker.dart';
import '../store.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/page.dart';
import '../ui/widgets.dart';
import 'money.dart';

/// Tab Lainnya: catatan, semua pengaturan, dan tentang aplikasi. Nilainya langsung terlihat di kanan.
class MoreView extends StatelessWidget {
  const MoreView({super.key, required this.open});
  final Open open;

  static Future<void> _remind(Store store, String name) async {
    final allowed = await store.setAutoSalat(store.settings[name] != true, name).catchError((_) => false);
    if (!allowed && store.settings[name] == true) store.offerUndo('Pengingat belum aktif. Izinkan notifikasi untuk Istiqomah di pengaturan Android.');
  }

  static Future<void> _lock(Store store) async {
    final wanted = store.settings['lock'] != true, result = await store.setLock(wanted);
    if (result == 'none' && wanted) store.offerUndo('HP ini belum memakai kunci layar. Pasang PIN, pola, atau sidik jari di pengaturan Android dulu.');
    if (result == 'no') store.offerUndo('Belum berhasil diperiksa. Coba lagi.');
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), settings = store.settings, city = store.online['city'] as Item?, scheduled = lastScheduled(store.schedule) != null;
    final saved = DateTime.tryParse('${settings['lastBackup']}')?.toLocal(), shift = settings['hijriShift'] as num;
    return PageBody([
      const H1('Lainnya'),
      AppCard([
        const H2('Catatanku'),
        Rows([
          ItemRow('Rekap habit', sub: 'Kalender habit, kemajuan, level, dan lencana', onTap: () => open('recap')),
          ItemRow('Jurnal', end: store.map('journal')[store.today] == null ? 'Belum ditulis' : 'Sudah ditulis', onTap: () => open('journal')),
          ItemRow('Habit', end: '${store.active.length} aktif', onTap: () => open('habits')),
          ItemRow('Kategori habit', onTap: () => open('categories')),
        ]),
      ]),
      AppCard([
        const H2('Salat dan pengingat'),
        Rows([
          ItemRow('Kota', end: city == null ? 'Belum dipilih' : cityName(city), onTap: () => openCity(context)),
          if (scheduled) ...[
            SwitchItem('Pengingat salat', on: settings['autoSalat'] == true, onTap: () => unawaited(_remind(store, 'autoSalat'))),
            SwitchItem("Pengingat Al-Ma'tsurat", sub: '15 menit setelah Subuh dan Ashar', on: settings['matsuratRemind'] == true, onTap: () => unawaited(_remind(store, 'matsuratRemind'))),
          ],
          ItemRow('Suara pengingat', onTap: () => open('sounds')),
        ]),
      ]),
      AppCard([
        const H2('Tampilan'),
        Rows([
          PickRow('Warna', const [('auto', 'Mengikuti langit'), ('phone', 'Mengikuti HP'), ('light', 'Siang (terang)'), ('dark', 'Malam (gelap)')], value: settings['theme'] as String, hint: 'Mengikuti langit: terang sejak Subuh, gelap sejak Maghrib.', onPick: (value) => store.set('theme', value)),
          PickRow('Animasi', const [('auto', 'Menyesuaikan HP'), ('full', 'Lengkap'), ('light', 'Ringan')], value: settings['motion'] as String, hint: 'Pilih Ringan jika HP terasa lambat.', onPick: (value) => store.set('motion', value)),
          PickRow<num>(
            'Tanggal Hijriah',
            const [(-2, 'Mundur 2 hari'), (-1, 'Mundur 1 hari'), (0, 'Sudah sesuai'), (1, 'Maju 1 hari'), (2, 'Maju 2 hari')],
            value: shift,
            hint: 'Hari ini: ${hijriText(store.now, shift.toInt())}. Samakan dengan pengumuman Kemenag.',
            onPick: (value) => store.set('hijriShift', value),
          ),
        ]),
      ]),
      AppCard([
        const H2('Bagian yang dipakai'),
        Rows([
          for (final (name, title, sub) in const [('hideTasks', 'Tugas', 'Tenggat kuliah, kerja, dan rumah'), ('hideMoney', 'Keuangan', 'Dompet, catatan, dan rencana uang'), ('hidePnl', 'PnL trading', 'Hasil trading harian')])
            if (name != 'hidePnl' || settings['hideMoney'] != true) SwitchItem(title, sub: sub, on: settings[name] != true, onTap: () => store.setHidden(name, settings[name] != true)),
        ]),
        const Soft('Yang dimatikan hanya disembunyikan. Datanya tetap ada.', small: true),
      ]),
      if (settings['hideMoney'] != true && (settings['hidePnl'] != true || store.trading != null)) AppCard([
        const H2('Mata uang'),
        Rows([
          PickRow('Mata uang PnL', [for (final code in currencies) (code, code)], value: store.currency, hint: 'Angka yang sudah dicatat tidak ikut dihitung ulang.', onPick: store.setCurrency),
          if (store.currency != 'IDR') ItemRow('Kurs dolar', end: store.rate == 0 ? 'Belum ada' : rupiah(store.rate), onTap: () => openSheet(context, title: 'Kurs dolar', child: const _Rate())),
        ]),
      ]),
      AppCard([
        const H2('Data dan keamanan'),
        Rows([
          SwitchItem('Kunci aplikasi', sub: 'Dengan sidik jari atau kunci layar', on: settings['lock'] == true, onTap: () => unawaited(_lock(store))),
          ItemRow('Cadangan data', end: saved == null ? 'Belum pernah' : dateText(saved, 'd MMM y'), onTap: () => open('backup')),
          ItemRow('Data internet', end: store.syncing ? 'Memperbarui' : (store.connected ? 'Tersambung' : 'Tanpa internet'), onTap: () => openSheet(context, title: 'Data internet', child: const _Internet())),
        ]),
      ]),
      AppCard([ItemRow('Tentang Istiqomah', end: 'Versi $appVersion', onTap: () => open('about'))]),
    ]);
  }
}

class _Rate extends StatelessWidget {
  const _Rate();
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), cached = store.online['rate'] as Item?;
    return Stacked([
      Text(cached == null ? 'Kurs otomatis diunduh setelah ada dompet trading dan internet.' : 'Kurs otomatis ${rupiah(cached['value'] as num)} per USD, ${dateText(rateDay(cached), 'd MMM y')}.'),
      MoneyField('Pakai kurs sendiri untuk 1 USD', value: store.settings['rate'] as num?, optional: true, hint: 'Kosongkan untuk memakai kurs otomatis.', onChanged: (value) => store.set('rate', value)),
      const Soft('Dipakai hanya untuk memperkirakan total. Saat menarik uang, yang dicatat adalah rupiah yang kamu terima.', small: true),
    ]);
  }
}

class _Internet extends StatelessWidget {
  const _Internet();
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), last = lastScheduled(store.schedule), updated = DateTime.tryParse('${store.online['updated']}')?.toLocal();
    String date(DateTime value) => dateText(value, 'd MMM y');
    return Stacked([
      const Text('Jadwal salat, hari libur, dan kurs diperbarui sendiri saat ada internet. Tanpa internet, yang tersimpan tetap dipakai.'),
      Rows([
        ItemRow('Terakhir diperbarui', end: updated == null ? 'Belum pernah' : date(updated)),
        if (last != null) ItemRow('Jadwal salat tersimpan sampai', end: date(fromKey(last))),
      ]),
      if (last != null && store.settings['autoSalat'] == true) const Soft('Buka aplikasi minimal sebulan sekali supaya pengingat terus berjalan.', small: true),
      if (store.syncError.isNotEmpty) Problem(store.syncError),
      Btn(store.syncing ? 'Memperbarui...' : 'Perbarui sekarang', onTap: store.connected && !store.syncing ? () => store.sync(force: true) : null),
    ]);
  }
}
