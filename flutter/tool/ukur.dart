// Pengukur kelancaran, hanya untuk pengembangan. Membuka setiap halaman sendiri dan mencatat waktu setiap gambar.
// Jalankan: flutter build apk --profile -t tool/ukur.dart, pasang, lalu baca logcat baris UKUR.
import 'dart:async';
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:istiqomah/app.dart';
import 'package:istiqomah/core/reward.dart';
import 'package:istiqomah/phone.dart';
import 'package:istiqomah/store.dart';
import 'package:istiqomah/ui/pixel.dart';

final _frames = <FrameTiming>[];
var _finger = 100;

Offset? _find(String label) {
  Offset? spot;
  void visit(Element element) {
    final widget = element.widget;
    if (widget is IgnorePointer && widget.ignoring) return;
    final text = widget is Text ? widget.data ?? widget.textSpan?.toPlainText() : widget is Semantics ? widget.properties.label : null;
    if (text == label && element.renderObject is RenderBox) {
      final box = element.renderObject! as RenderBox;
      if (box.hasSize && box.attached) spot = box.localToGlobal(box.size.center(Offset.zero));
    }
    element.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement!.visitChildren(visit);
  return spot;
}

Future<void> _wait(int time) => Future.delayed(Duration(milliseconds: time));

Future<void> _tap(String label, [String? name]) async {
  var spot = _find(label);
  final height = PlatformDispatcher.instance.views.first.physicalSize.height / PlatformDispatcher.instance.views.first.devicePixelRatio;
  if (spot == null) return debugPrint('UKUR ${name ?? label}: TIDAK ADA');
  // Digulir dulu sampai terlihat.
  for (var i = 0; i < 14 && (spot!.dy > height - 110 || spot.dy < 60); i++) {
    final from = Offset(12, height / 2), move = spot.dy > height / 2 ? -28.0 : 28.0;
    final finger = _finger++;
    void send(PointerEvent event) => GestureBinding.instance.handlePointerEvent(event);
    send(PointerDownEvent(pointer: finger, position: from));
    for (var step = 1; step <= 10; step++) {
      send(PointerMoveEvent(pointer: finger, position: from + Offset(0, move * step), delta: Offset(0, move)));
      await _wait(16);
    }
    await _wait(60);
    send(PointerUpEvent(pointer: finger, position: from + Offset(0, move * 10)));
    await _wait(120);
    spot = _find(label);
    if (spot == null) return debugPrint('UKUR ${name ?? label}: HILANG');
  }
  await _wait(400);
  _frames.clear();
  final finger = _finger++;
  GestureBinding.instance.handlePointerEvent(PointerDownEvent(pointer: finger, position: spot!));
  await _wait(30);
  GestureBinding.instance.handlePointerEvent(PointerUpEvent(pointer: finger, position: spot));
  await _wait(1150); // kabar waktu gambar dikirim paling lambat tiap 1 detik
  _report(name ?? label);
}

/// Digulir cepat lalu dilepas.
Future<void> _fling(String name) async {
  final height = PlatformDispatcher.instance.views.first.physicalSize.height / PlatformDispatcher.instance.views.first.devicePixelRatio;
  _frames.clear();
  for (var i = 0; i < 2; i++) {
    final finger = _finger++, from = Offset(12, height * 0.8), clock = Stopwatch()..start();
    GestureBinding.instance.handlePointerEvent(PointerDownEvent(pointer: finger, position: from, timeStamp: clock.elapsed));
    for (var step = 1; step <= 8; step++) {
      await _wait(16);
      GestureBinding.instance.handlePointerEvent(PointerMoveEvent(pointer: finger, position: from - Offset(0, 40.0 * step), delta: const Offset(0, -40), timeStamp: clock.elapsed));
    }
    GestureBinding.instance.handlePointerEvent(PointerUpEvent(pointer: finger, position: from - const Offset(0, 320), timeStamp: clock.elapsed));
    await _wait(700);
  }
  await _wait(1000);
  _report('gulir $name');
}

void _report(String name) {
  final builds = [for (final frame in _frames) frame.buildDuration.inMicroseconds / 1000], rasters = [for (final frame in _frames) frame.rasterDuration.inMicroseconds / 1000];
  String top(List<double> times) => ([...times]..sort((a, b) => b.compareTo(a))).take(4).map((time) => time.toStringAsFixed(0)).join(',');
  debugPrint('UKUR ${name.padRight(26)} gambar ${_frames.length.toString().padLeft(3)}  susun ${top(builds).padRight(16)} lukis ${top(rasters).padRight(16)} rata ${(rasters.fold<double>(0, (a, b) => a + b) / (rasters.isEmpty ? 1 : rasters.length)).toStringAsFixed(1)}  lambat ${builds.where((time) => time > 16).length}/${rasters.where((time) => time > 20).length}');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = Store(AndroidPhone());
  await store.load();
  store.settings['motion'] = 'full'; // emulator ber-RAM kecil biasanya memakai gerak ringan
  final wallet = store.openWallets.firstOrNull?['id'];
  if (wallet != null) {
    final day = store.today.substring(0, 8);
    store.tx.addAll({for (var i = 0; i < 150; i++) 'ukur$i': {'type': 'out', 'amount': 1000 * i, 'wallet': wallet, 'category': 'x', 'note': 'Ukur $i', 'at': i, 'date': '$day${(i % 22 + 1).toString().padLeft(2, '0')}'}});
  }
  await loadArt(mosqueStage(store.data));
  runApp(IstiqomahApp(store));
  WidgetsBinding.instance.addTimingsCallback(_frames.addAll);
  await _wait(6000);
  for (var round = 1; round <= 1; round++) {
    debugPrint('UKUR == putaran $round');
    const steps = [
      'Ibadah', "Al-Qur'an", 'Juz', 'Halaman', 'Surah', '~daftar surah', '=Kembali ke Ibadah', "Al-Qur'an", 'Al-Baqarah', '~ayat', '=Kembali ke Al-Qur\'an', 'Ali \'Imran', 'Per halaman', 'Per ayat', "=Kembali ke Al-Qur'an", '=Kembali ke Ibadah',
      'Dzikir dan tasbih', 'Pagi', '~dzikir', 'Tasbih', '=Kembali ke Ibadah', 'Bacaan', 'Asmaul Husna', '=Kembali ke Ibadah', "Muraja'ah hafalan", '=Kembali ke Ibadah', 'Arah kiblat', '=Kembali ke Ibadah', 'Qadha', '=×',
      'Keuangan', 'Catat uang', '=×', 'Riwayat', '~riwayat', 'PnL', 'Rencana', 'Jadwal', 'Pekan', 'Kalender', 'Jadwal baru', '=×', 'Tugas', '~tugas', 'Lainnya',
      'Rekap habit', '=Kembali ke Lainnya', 'Jurnal', '=Kembali ke Lainnya', 'Habit', '=Kembali ke Lainnya', 'Kategori habit', '=Kembali ke Habit', '=Kembali ke Lainnya', 'Kota', '=×', 'Suara pengingat', '=Kembali ke Lainnya', 'Cadangan data', '=Kembali ke Lainnya', 'Tentang Istiqomah', '=Kembali ke Lainnya', 'Hari ini', '~hari ini',
    ];
    // --dart-define=MULAI=Keuangan: mulai dari langkah itu saja.
    const from = String.fromEnvironment('MULAI');
    for (final step in steps.skip(from.isEmpty ? 0 : steps.indexOf(from))) {
      await (step.startsWith('=') ? _tap(step.substring(1), '  kembali') : step.startsWith('~') ? _fling(step.substring(1)) : _tap(step));
    }
  }
  store.tx.removeWhere((id, _) => id.startsWith('ukur'));
  store.tick();
  store.change('tasbih', {}); // menyimpan data tanpa catatan ukur
  await store.flush();
  debugPrint('UKUR SELESAI');
}
