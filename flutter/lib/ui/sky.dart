import 'package:flutter/widgets.dart';

import 'look.dart';
import 'pixel.dart';

// Hiasan yang bergerak. Semuanya diam jika gerak dikurangi.

/// Pemandangan masjid di atas layar Hari ini, dengan awan atau bintang yang bergerak pelan.
class SkyScene extends StatefulWidget {
  const SkyScene({super.key, required this.sky, required this.lively, required this.stage, required this.lit});
  final String sky;
  final int stage; // tahap masjid menurut level
  final bool lit; // semua habit hari ini selesai, jadi lenteranya menyala
  final bool lively;
  @override
  State<SkyScene> createState() => _SkySceneState();
}

class _SkySceneState extends State<SkyScene> with TickerProviderStateMixin {
  late final _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500), value: widget.lit ? 1 : 0);
  late var _stage = widget.stage; // tahap yang gambarnya sudah siap
  static const _stars = [(0.12, 22.0), (0.30, 52.0), (0.55, 14.0), (0.71, 40.0), (0.88, 24.0)]; // kiri (bagian), atas (px)
  // Satu putaran 180 detik memuat 3 lintasan awan atas (60 detik) dan 2 lintasan awan bawah (90 detik).
  late final _time = AnimationController(vsync: this, duration: const Duration(seconds: 180));

  @override
  void initState() {
    super.initState();
    if (widget.lively) _time.repeat();
  }

  @override
  void didUpdateWidget(SkyScene old) {
    super.didUpdateWidget(old);
    if (widget.lit != old.lit) widget.lit && Look.of(context).motion != 'off' ? _glow.forward(from: 0) : _glow.value = widget.lit ? 1 : 0;
    if (widget.stage != _stage) {
      final next = widget.stage;
      loadScenes(next).then((_) {
        if (mounted && next == widget.stage) setState(() => _stage = next);
      });
    }
    if (widget.lively != old.lively) widget.lively ? _time.repeat() : _time.stop();
  }

  @override
  void dispose() {
    _glow.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final night = widget.sky == 'isya' || widget.sky == 'subuh';
    return ExcludeSemantics(
      child: SizedBox(
        height: 186,
        width: double.infinity,
        child: ClipRect(
          child: Stack(fit: StackFit.expand, children: [
            RepaintBoundary(child: PixelArt('scene', id: widget.sky, step: _stage, scale: 1 / 3, fit: BoxFit.none, repeat: ImageRepeat.repeatX)),
            if (widget.lively)
              RepaintBoundary(
                child: LayoutBuilder(
                  builder: (context, box) => night
                      ? Stack(children: [for (final (i, (left, top)) in _stars.indexed) Positioned(left: box.maxWidth * left, top: top, child: _Star(_time, i))])
                      : Stack(children: [
                          for (final (top, rounds, start) in const [(8.0, 3, 0.0), (34.0, 2, 5 / 9)])
                            Positioned(
                              top: top,
                              child: AnimatedBuilder(
                                animation: _time,
                                builder: (context, child) => Transform.translate(offset: Offset((_time.value * rounds + start) % 1 * (box.maxWidth + 96) - 96, 0), child: child),
                                child: const PixelArt('cloud', width: 96, height: 30),
                              ),
                            ),
                        ]),
                ),
              ),
            CustomPaint(painter: _LanternPainter(_glow, _stage)),
            // Lembar isi naik menutupi kaki bukit, dengan sudut bertangga seperti gambar pixel.
            for (final (bottom, inset) in const [(0.0, 3.0), (3.0, 3.0), (6.0, 6.0), (9.0, 12.0)]) Positioned(left: inset, right: inset, bottom: bottom, height: 3.5, child: ColoredBox(color: Look.of(context).colors.page)),
          ]),
        ),
      ),
    );
  }
}

/// Berkedip setiap 3 detik, bergantian.
class _Star extends AnimatedWidget {
  const _Star(Animation<double> time, this.index) : super(listenable: time);
  final int index;
  @override
  Widget build(BuildContext context) {
    final part = ((listenable as Animation<double>).value * 60 + index * 0.7 / 3) % 1;
    return Container(width: 3, height: 3, color: const Color(0xFFFFF3CF).withValues(alpha: part < 0.5 ? 1 : 0.3));
  }
}

/// Lima lentera pada tali di depan masjid, menyala satu per satu dari kiri saat semua habit selesai.
class _LanternPainter extends CustomPainter {
  _LanternPainter(this.time, this.stage) : super(repaint: time);
  final Animation<double> time;
  final int stage;

  @override
  void paint(Canvas canvas, Size size) {
    if (time.value == 0) return;
    // Titik gambar sama dengan pemandangan: 3 piksel layar, dengan tengah gambar di tengah layar.
    void put(num x, num y, int color, [num w = 1, num h = 1, double alpha = 1]) => canvas.drawRect(Rect.fromLTWH(size.width / 2 + x * 3, y * 3, w * 3, h * 3), Paint()..color = Color(color).withValues(alpha: alpha)..isAntiAlias = false);
    const ink = 0xFF1C2350, gold = 0xFFF2BD45;
    // Tali diikat ke menara. Selama menaranya belum ada, ke tiang kayu.
    for (final (x, tower) in const [(-33, 3), (32, 4)]) {
      if (stage < tower) put(x, 26, 0xFF63301A, 2, 32);
    }
    int rope(int x) => 34 - (x * x) ~/ 170;
    for (var x = -32; x < 33; x++) {
      put(x, rope(x), ink);
    }
    for (var i = 0; i < 5; i++) {
      final x = (i - 2) * 12, y = rope(x) + 1, light = ((time.value - 0.2 - i * 0.13) / 0.12).clamp(0.0, 1.0);
      if (light > 0) {
        put(x - 6, y - 2, gold, 12, 12, 0.16 * light);
        put(x - 4, y - 1, gold, 8, 10, 0.28 * light);
      }
      put(x - 1, y, ink, 2, 1);
      put(x - 2, y + 1, ink, 4, 1);
      put(x - 3, y + 2, ink, 6, 5);
      put(x - 2, y + 2, light > 0.5 ? 0xFFFFF3CF : 0xFF3A4384, 4, 5);
      if (light > 0.5) put(x - 1, y + 4, gold, 2, 3);
      put(x - 2, y + 7, ink, 4, 1);
    }
  }

  @override
  bool shouldRepaint(_LanternPainter old) => old.stage != stage;
}

/// Pintu salat. Daunnya bergeser dalam 4 gambar, hanya saat dicentang. Pindah tanggal langsung berganti.
class SalatDoor extends StatefulWidget {
  const SalatDoor({super.key, required this.id, required this.open, required this.day});
  final String id, day;
  final bool open;
  @override
  State<SalatDoor> createState() => _SalatDoorState();
}

class _SalatDoorState extends State<SalatDoor> with SingleTickerProviderStateMixin {
  late final _slide = AnimationController(vsync: this, duration: const Duration(milliseconds: 240), value: widget.open ? 1 : 0);

  @override
  void didUpdateWidget(SalatDoor old) {
    super.didUpdateWidget(old);
    if (widget.open == old.open && widget.day == old.day) return;
    if (widget.open && widget.day == old.day && Look.of(context).motion != 'off') {
      _slide.forward(from: 0);
    } else {
      _slide.value = widget.open ? 1 : 0;
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: _slide, builder: (context, _) => PixelArt('door', id: widget.id, step: (_slide.value * 4).floor(), width: 60, height: 90));
}
