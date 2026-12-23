import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'look.dart';
import 'pixel.dart';

/// Biru ikon aplikasi dan layar pembuka Android. Sama dengan ic_launcher_background.
const brand = Color(0xFF1D3B78);

/// Pembuka: logo berupa pintu masjid terbuka, lalu kita masuk melaluinya ke aplikasi. Ketuk untuk melewati.
class Opening extends StatefulWidget {
  const Opening({super.key, required this.sky, required this.child});
  final String sky;
  final Widget child;
  @override
  State<Opening> createState() => _OpeningState();
}

class _OpeningState extends State<Opening> with SingleTickerProviderStateMixin {
  static const _length = 1200, _longest = 40; // milidetik
  final _time = ValueNotifier(0.0); // 0 sampai 1
  late final Ticker _ticker;
  var _last = Duration.zero;
  late final _sky = widget.sky; // tidak ikut berganti di tengah gerakan

  @override
  void initState() {
    super.initState();
    // Saat baru dibuka, HP sering tersendat. Satu gambar maju paling jauh 40 milidetik, supaya gerakan pintunya tidak terlompati.
    _ticker = createTicker((elapsed) {
      _go(_time.value + min((elapsed - _last).inMilliseconds, _longest) / _length);
      _last = elapsed;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Look.of(context).motion == 'off' ? _go(1) : _ticker.start();
    });
  }

  void _go(double value) {
    _time.value = min(value, 1);
    if (_time.value < 1) return;
    _ticker.stop();
    setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        widget.child,
        if (_time.value < 1)
          ExcludeSemantics(
            child: GestureDetector(
              key: const ValueKey('pembuka'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _go(1),
              child: RepaintBoundary(child: CustomPaint(painter: _DoorPainter(_time, _sky))),
            ),
          ),
      ]);
}

class _DoorPainter extends CustomPainter {
  _DoorPainter(this.time, this.sky) : super(repaint: time);
  final ValueNotifier<double> time;
  final String sky;

  // Satu piksel logo = 4,8. Sama dengan ikon di layar pembuka Android, supaya sambungannya tidak terlihat.
  static const _unit = 4.8, _middle = Offset(10, 16.5);

  @override
  void paint(Canvas canvas, Size size) {
    if (time.value == 1) return;
    final open = ((time.value - 0.12) / 0.3).clamp(0.0, 1.0), walk = Curves.easeInCubic.transform(((time.value - 0.46) / 0.54).clamp(0.0, 1.0));
    // Lubang pintu di akhir gerakan harus lebih besar dari layar.
    final last = max(size.width / 2 / (6 * _unit), size.height / 2 / (5.5 * _unit)) * 1.1;
    final unit = _unit * pow(last, walk);
    final origin = size.center(const Offset(0, 1.5 * _unit)) - _middle * unit;
    final screen = Offset.zero & size, door = origin & Size(20 * unit, 30 * unit);
    final hole = Path();
    for (final (left, top, width, height) in archRects) {
      hole.addRect(Rect.fromLTWH(origin.dx + left * unit, origin.dy + top * unit, width * unit, height * unit));
    }
    final image = artImage('door', sky, (open * 4).floor()), source = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    canvas.save();
    canvas.clipPath(Path.combine(PathOperation.difference, Path()..addRect(screen), hole));
    // Dari biru ikon, perlahan menjadi warna langit saat ini.
    canvas.drawRect(screen, Paint()..color = Color.lerp(brand, Palette.skies[sky]!.sky, open)!);
    canvas.drawImageRect(image, source, door, Paint()..filterQuality = FilterQuality.none);
    canvas.restore();
    // Di dalam pintu: langit saat ini, lalu perlahan menjadi aplikasinya.
    final cover = 1 - ((walk - 0.02) / 0.35).clamp(0.0, 1.0);
    if (cover > 0) {
      canvas.save();
      canvas.clipPath(hole);
      canvas.drawImageRect(image, source, door, Paint()..filterQuality = FilterQuality.none..color = Color.fromRGBO(0, 0, 0, cover));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_DoorPainter old) => old.sky != sky;
}
