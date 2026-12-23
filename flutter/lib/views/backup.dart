import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../core/backup.dart';
import '../core/logic.dart';
import '../core/text.dart';
import '../ui/look.dart';
import '../ui/page.dart';
import '../ui/widgets.dart';

// File dikerjakan terpisah dari layar, supaya layar tidak macet saat datanya banyak.
Future<Uint8List> _write(Item data, DateTime time) => Isolate.run(() => writeBackup(data, time));
Future<({Item data, String exportedAt})> _read(Uint8List bytes, DateTime today) => Isolate.run(() => readBackup(bytes, today));

String _date(DateTime value) => dateText(value, 'd MMM y');

class BackupView extends StatefulWidget {
  const BackupView({super.key, required this.open});
  final Open open;
  @override
  State<BackupView> createState() => _BackupViewState();
}

class _BackupViewState extends State<BackupView> {
  late final store = StoreScope.read(context);
  var busy = false, replace = false, bad = false;
  var message = '';
  ({Item data, String exportedAt})? picked;

  /// Menjalankan satu pekerjaan dan menampilkan penyebabnya jika gagal. [task] mengembalikan pesan jika berhasil.
  Future<void> _run(Future<String> Function() task, String fallback) async {
    setState(() {
      busy = true;
      message = '';
    });
    var text = '', failed = false;
    try {
      text = await task();
    } catch (error) {
      if (error is! BackupError) debugPrint('$error');
      failed = true;
      text = '${error is BackupError ? error.message : fallback} Data di HP tidak berubah.';
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      bad = failed;
      message = text;
    });
  }

  void _create() => _run(() async {
        final time = store.clock(), file = await _write(store.snapshot(), time);
        if (!await store.phone.shareFile(fileName(time), file)) return '';
        store.markBackedUp();
        return 'Cadangan dibuat. Simpan di Google Drive agar aman jika HP rusak.';
      }, 'Cadangan gagal dibuat. Pastikan penyimpanan HP masih cukup, lalu coba lagi.');

  void _pick() => _run(() async {
        final bytes = await store.phone.pickFile();
        if (bytes == null) return '';
        if (bytes.length > 20000000) throw const BackupError('File terlalu besar untuk cadangan Istiqomah.');
        final file = await _read(bytes, store.clock()), current = summarize(store.data);
        // HP yang masih kosong biasanya HP baru, jadi Ganti semua lebih cocok.
        replace = ['checks', 'pnl', 'agenda', 'wallets', 'journal', 'marks', 'tasks'].every((name) => (current[name] ?? 0) == 0);
        picked = file;
        return '';
      }, 'File gagal dibaca. Coba pilih file lagi.');

  void _apply() => _run(() async {
        final allowed = await store.restore(picked!.data, replace: replace);
        picked = null;
        return 'Data sudah dikembalikan.${allowed ? '' : ' Pengingat belum aktif. Izinkan notifikasi untuk Istiqomah di pengaturan Android.'}';
      }, 'Data gagal dikembalikan. Pastikan penyimpanan HP masih cukup, lalu coba lagi.');

  void _revert() => _run(() async {
        await store.undoRestore();
        return 'Dibatalkan. Data kembali seperti sebelumnya.';
      }, 'Gagal dibatalkan. Coba lagi.');

  @override
  Widget build(BuildContext context) {
    StoreScope.of(context);
    return PageBody([
      BackHead('Cadangan', parent: 'Lainnya', onBack: () => widget.open('more')),
      if (message.isNotEmpty) AppCard([bad ? Problem(message) : Semantics(liveRegion: true, child: Text(message))]),
      if (busy) Semantics(liveRegion: true, child: const Soft('Sebentar, file sedang diproses.')),
      if (picked != null) _preview(picked!) else ...[_make(), _return()],
    ]);
  }

  Widget _preview(({Item data, String exportedAt}) file) {
    final sum = summarize(file.data), made = DateTime.tryParse(file.exportedAt)?.toLocal(), first = sum['first'] as String?;
    return AppCard([
      const H2('Isi file yang dipilih'),
      Stacked(gap: 10, [
        for (final (name, value) in [
          ('Dibuat', made == null ? 'tidak diketahui' : _date(made)),
          ('Rentang', first == null ? 'kosong' : '${_date(fromKey(first))} - ${_date(fromKey(sum['last'] as String))}'),
          ('Habit', sum['habits']),
          ('Habit selesai', sum['checks']),
          ('Berhalangan', sum['excused']),
          ('PnL', '${sum['pnl']} (${sum['currency']})'),
          ('Jadwal', sum['agenda']),
          ('Tugas', sum['tasks'] ?? 0),
          ('Dompet dan target', sum['wallets']),
          ('Catatan uang', sum['tx']),
          ('Jurnal', sum['journal']),
          ('Ayat tersimpan', sum['marks']),
        ])
          MergeSemantics(child: Ends(Text(name), Text('$value'))),
      ]),
      CheckItem('Gabungkan', subs: const ['Data di HP tetap ada'], on: !replace, radio: true, onTap: () => setState(() => replace = false)),
      CheckItem('Ganti semua', subs: const ['Data di HP diganti isi file'], on: replace, radio: true, onTap: () => setState(() => replace = true)),
      ButtonRow([
        Btn('Kembalikan', onTap: busy ? null : _apply),
        Btn('Batal', alt: true, onTap: busy ? null : () => setState(() => picked = null)),
      ]),
    ]);
  }

  Widget _make() {
    final sum = summarize(store.data), last = DateTime.tryParse('${store.settings['lastBackup']}');
    return AppCard([
      const H2('Buat cadangan'),
      Text('Semua datamu dalam satu file: ${sum['checks']} habit selesai, ${sum['tx']} catatan uang, ${sum['pnl']} PnL, dan ${sum['journal']} jurnal.'),
      Soft('Terakhir: ${last == null ? 'belum pernah' : _date(last.toLocal())}'),
      Btn('Buat file Excel', onTap: busy ? null : _create),
      const Soft('Simpan di tempat pribadi. Siapa pun yang memegang file ini bisa membaca catatanmu.'),
    ]);
  }

  Widget _return() => AppCard([
        const H2('Kembalikan data'),
        const Text('Pilih file cadangan. Isinya diperiksa dulu sebelum mengubah data.'),
        Btn('Pilih file', alt: true, onTap: busy ? null : _pick),
        if (store.canUndoRestore) ...[
          Btn('Batalkan pengembalian terakhir', bad: true, onTap: busy ? null : _revert),
          const Soft('Data kembali seperti sebelum dikembalikan dari file. Perubahan sesudahnya ikut hilang.'),
        ],
      ]);
}
