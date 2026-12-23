import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../forms/city_picker.dart';
import '../store.dart';
import '../ui/look.dart';
import '../ui/motion.dart';
import '../ui/widgets.dart';

/// Panduan awal dalam tiga langkah: kota, keseharian, lalu habit. Dompet ditanyakan di Keuangan saat pertama dibuka.
class SetupView extends StatefulWidget {
  const SetupView({super.key, required this.open});
  final Open open;
  @override
  State<SetupView> createState() => _SetupViewState();
}

class _SetupViewState extends State<SetupView> {
  // Yang paling umum dijaga. Ide lainnya ada di bawahnya.
  static const _common = ["Tilawah Al-Qur'an", 'Dzikir pagi', 'Salat Dhuha', 'Sedekah', 'Minum air putih', 'Olahraga', 'Baca buku', 'Catat pengeluaran'];
  static const _lives = [
    ('kuliah', 'Kuliah atau sekolah', 'buku', ['Ulang pelajaran', 'Baca buku']),
    ('kerja', 'Kerja', 'koper', ['Tulis 3 prioritas hari ini', 'Fokus tanpa HP']),
    ('rumah', 'Mengurus rumah', 'rumah', ['Rapikan kamar', 'Kabari orang tua']),
    ('santai', 'Santai saja', 'hati', ['Jalan kaki', 'Minum air putih']),
  ];
  var step = 0, remind = true, tasks = true, money = true;
  final lives = <String>{};
  var first = <String>{}; // habit yang ditulis paling atas
  final chosen = <String>{};

  void _go(int next) {
    setState(() {
      step = next;
      first = {...chosen, ..._common}; // ditentukan sekali, supaya urutannya tidak berubah saat dicentang
    });
    Scrollable.maybeOf(context)?.position.jumpTo(0);
  }

  /// Saat ada cadangan, habit pilihan tidak dibuat supaya tidak dobel dengan isi file.
  void _finish(String page) {
    final store = StoreScope.read(context);
    store.finishSetup([if (page != 'backup') for (final idea in ideas) if (chosen.contains(idea['title'])) idea], {'life': lives.toList(), 'hideTasks': !tasks, 'hideMoney': !money, 'hidePnl': true}); // PnL muncul sendiri setelah ada akun trading
    if (store.online['city'] != null && remind) unawaited(store.setAutoSalat(true).then((_) {}, onError: (_) {}));
    widget.open(page);
  }

  Widget _idea(Item idea) {
    final title = idea['title'] as String;
    return CheckItem(
      title,
      on: chosen.contains(title),
      subs: [if (idea['target'] != null) '${idea['target']} ${idea['unit']} per hari'],
      onTap: () => setState(() => chosen.contains(title) ? chosen.remove(title) : chosen.add(title)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), city = store.online['city'] != null;
    if (step == 0) {
      return Stacked([
        Stacked(gap: 4, const [H1("Assalamu'alaikum"), Text('Di kota mana kamu tinggal? Jam salat, pengingat, dan warna langit di aplikasi ini mengikutinya.')]),
        AppCard([
          const CityPicker(),
          if (city) SwitchItem('Ingatkan setiap waktu salat', on: remind, onTap: () => setState(() => remind = !remind)),
        ]),
        Btn(city ? 'Lanjut' : 'Nanti saja', alt: !city, onTap: () => _go(1)),
        AppCard([const Soft('Pindah dari HP lain?'), Btn('Kembalikan data lama', alt: true, onTap: () => _finish('backup'))]),
      ]);
    }
    if (step == 1) {
      return Stacked([
        BackHead('Keseharianmu', parent: 'pilihan kota', onBack: () => _go(0)),
        const Text('Pilih yang sesuai, boleh lebih dari satu. Contoh habit dan kelompok tugasnya mengikuti pilihanmu.'),
        Columns(min: 130, [
          for (final (id, name, icon, titles) in _lives)
            PickBox(
              on: lives.contains(id),
              onPage: true,
              minHeight: 104,
              radius: 16,
              padding: const EdgeInsets.all(12),
              onTap: () => setState(() {
                if (lives.remove(id)) return chosen.removeAll(titles);
                lives.add(id);
                chosen.addAll(titles);
              }),
              child: Column(mainAxisSize: MainAxisSize.min, spacing: 8, children: [LiveIcon(icon, size: 30, on: lives.contains(id), color: Look.of(context).colors.accent), Text(name, textAlign: TextAlign.center, style: strong)]),
            ),
        ]),
        AppCard([
          const H2('Bagian yang dipakai'),
          Rows([
            SwitchItem('Tugas dan tenggat', on: tasks, onTap: () => setState(() => tasks = !tasks)),
            SwitchItem('Keuangan', sub: 'Dompet, pengeluaran, dan tabungan', on: money, onTap: () => setState(() => money = !money)),
          ]),
          const Soft('Bisa diubah kapan saja di Lainnya.', small: true),
        ]),
        Btn('Lanjut', onTap: () => _go(2)),
      ]);
    }
    final count = chosen.length;
    return Stacked([
      BackHead('Pilih habit', parent: 'keseharian', onBack: () => _go(1)),
      const Text('Salat 5 waktu sudah siap. Pilih 3 sampai 5 habit lain untuk memulai.'),
      AppCard([Rows([for (final title in first) _idea(ideas.firstWhere((idea) => idea['title'] == title))])]),
      Fold(
        arrow: true,
        head: const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('Lihat ide lainnya')),
        child: AppCard([Rows([for (final idea in ideas) if (!first.contains(idea['title'])) _idea(idea)])]),
      ),
      Btn(count == 0 ? 'Mulai dengan salat saja' : 'Mulai dengan $count habit', onTap: () => _finish('today')),
      Soft(count > 5 ? 'Boleh, tetapi 3 sampai 5 biasanya lebih mudah dijaga. Sisanya bisa ditambah kapan saja.' : 'Habit bisa ditambah atau diubah kapan saja di Lainnya.', small: true),
    ]);
  }
}
