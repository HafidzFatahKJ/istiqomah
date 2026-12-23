import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/backup.dart';
import '../ui/look.dart';
import '../ui/page.dart';
import '../ui/pixel.dart';
import '../ui/widgets.dart';

class AboutView extends StatelessWidget {
  const AboutView({super.key, required this.open});
  final Open open;
  static var _registered = false;

  /// Lisensi huruf ikut di daftar lisensi, di samping lisensi perangkat lunaknya.
  static void _licenses(BuildContext context) {
    if (!_registered) {
      _registered = true;
      LicenseRegistry.addLicense(() async* {
        yield LicenseEntryWithLineBreaks(const ['Plus Jakarta Sans', 'Pixelify Sans'], await rootBundle.loadString('assets/lisensi-huruf.txt'));
        yield LicenseEntryWithLineBreaks(const ['LPMQ Isep Misbah'], await rootBundle.loadString('assets/lisensi-huruf-arab.txt'));
      });
    }
    showLicensePage(context: context, applicationName: 'Istiqomah', applicationVersion: 'Versi $appVersion');
  }

  @override
  Widget build(BuildContext context) => PageBody([
        BackHead('Tentang', parent: 'Lainnya', onBack: () => open('more')),
        AppCard([
          Row(spacing: 16, children: [
            SizedBox(width: 60, height: 90, child: PixelArt('door', id: StoreScope.of(context).sky, step: 4)),
            const Expanded(child: RowText('Istiqomah $appVersion', bold: true, subs: ['Teman menjaga salat, habit, dan keuangan setiap hari.', 'Dibuat oleh Hafidz.'])),
          ]),
        ]),
        const AppCard([
          H2('Yang baru di versi ini'),
          Text('Tugas dan Jadwal: catat tenggat dan kegiatan, lalu bagikan ke teman lewat WhatsApp.'),
          Text('Dua widget layar utama yang bisa dicentang langsung.'),
          Text('Ajakan mulai lagi setelah terlewat, perayaan kecil, dan ringkasan malam.'),
          Text('Gerak yang lebih halus, dan tata letak untuk tablet serta HP lipat.'),
          Text('Bagian yang tidak dipakai bisa disembunyikan di Lainnya.'),
        ]),
        const AppCard([
          H2('Privasi'),
          Text('Habit, keuangan, jurnal, dan lokasimu tetap di HP ini. Tidak ada akun dan tidak ada iklan.'),
          Soft('Yang dikirim hanya kode kota dan bulan untuk jadwal salat, permintaan hari libur dan kurs, serta nomor surah dan ayat saat kamu membuka tafsir atau murottal.', small: true),
        ]),
        AppCard([
          const H2('Sumber dan lisensi'),
          Rows([
            for (final (name, source) in const [
              ('Jadwal salat', 'myQuran, dari data Kemenag'),
              ('Hari libur', 'Tanggal Merah'),
              ('Kurs dolar', 'Frankfurter'),
              ("Al-Qur'an", 'Teks dan terjemah Kemenag'),
              ('Tafsir dan murottal', 'EQuran.id'),
              ('Doa harian', "Hisnul Muslim, Sa'id al-Qahthani"),
              ('Adzan', 'Beautiful adhan oleh Adam-synagda, Wikimedia Commons, CC0'),
              ('Huruf', 'Plus Jakarta Sans, Pixelify Sans, dan LPMQ Isep Misbah'),
            ])
              ItemRow(name, sub: source),
            ItemRow('Semua lisensi', onTap: () => _licenses(context)),
          ]),
        ]),
      ]);
}
