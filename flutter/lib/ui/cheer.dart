import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../store.dart';
import 'look.dart';
import 'motion.dart';
import 'pixel.dart';
import 'widgets.dart';

/// Perayaan singkat: lentera pixel naik ke langit di belakang kabar baiknya. Satu ketukan melewatinya.
class CheerScene extends StatefulWidget {
  const CheerScene(this.cheer, {super.key, required this.onDone});
  final Cheer cheer;
  final VoidCallback onDone;
  @override
  State<CheerScene> createState() => _CheerSceneState();
}

class _CheerSceneState extends State<CheerScene> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void initState() {
    super.initState();
    _time
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onDone();
      })
      ..forward();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors, cheer = widget.cheer;
    return Semantics(
      liveRegion: true,
      child: GestureDetector(
        key: const ValueKey('perayaan'),
        behavior: HitTestBehavior.opaque,
        onTap: widget.onDone,
        child: FadeTransition(
          opacity: TweenSequence([TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 8), TweenSequenceItem(tween: ConstantTween(1.0), weight: 80), TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 12)]).animate(_time),
          child: CustomPaint(
            painter: _LanternsPainter(_time),
            child: Material(
              type: MaterialType.transparency,
              child: Center(
              child: SingleChildScrollView(
              child: ScaleTransition(
                scale: Tween(begin: 0.7, end: 1.0).animate(CurvedAnimation(parent: _time, curve: const Interval(0, 0.14, curve: Curves.easeOutBack))),
                child: Container(
                  margin: const EdgeInsets.all(32),
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                  constraints: const BoxConstraints(maxWidth: 320),
                  decoration: BoxDecoration(color: colors.card, borderRadius: BorderRadius.circular(22)),
                  child: Column(mainAxisSize: MainAxisSize.min, spacing: 10, children: [
                    PixelIcon(cheer.icon, size: 60, color: colors.gold),
                    Text(cheer.title, textAlign: TextAlign.center, style: cheer.title.contains(RegExp(r'\d')) ? type(size: 25, weight: 750, height: 1.25) : pixelType(28)),
                    Soft(cheer.text, align: TextAlign.center),
                  ]),
                ),
              ))),
            ),
          ),
        ),
      ),
    );
  }
}

class _LanternsPainter extends CustomPainter {
  _LanternsPainter(this.time) : super(repaint: time);
  final Animation<double> time;
  static const _lantern = ['..##..', '.####.', '######', '#oooo#', '#oooo#', '#oooo#', '######', '.####.', '..##..'];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xD90B0F33));
    final random = Random(7), many = (size.width / 34).clamp(10, 26).round();
    final shell = Paint()..isAntiAlias = false, light = Paint()..isAntiAlias = false..color = const Color(0xFFFFE9A8), glow = Paint()..isAntiAlias = false;
    for (var i = 0; i < many; i++) {
      final unit = 2.0 + random.nextInt(3), left = (i + random.nextDouble()) / many * size.width, delay = random.nextDouble() * 0.35, speed = 0.9 + random.nextDouble() * 0.5;
      final up = ((time.value - delay) * speed).clamp(0.0, 1.0);
      if (up == 0) continue;
      // Naik lurus dengan ayunan kecil, melompat antar piksel supaya tetap terasa seperti gambar pixel.
      final x = ((left + sin(up * 9 + i) * 8) / unit).round() * unit, y = ((size.height + 20 - up * (size.height + 80)) / unit).round() * unit;
      canvas.drawRect(Rect.fromLTWH(x - 2 * unit, y, 10 * unit, 9 * unit), glow..color = const Color(0x22F2BD45));
      for (final (row, line) in _lantern.indexed) {
        for (var column = 0; column < line.length; column++) {
          if (line[column] == '.') continue;
          canvas.drawRect(Rect.fromLTWH(x + column * unit, y + row * unit, unit, unit), line[column] == 'o' ? light : (shell..color = const Color(0xFFF2BD45)));
        }
      }
    }
  }

  @override
  bool shouldRepaint(_LanternsPainter old) => false;
}

/// Isi dengan tombol tutup kecil, dipakai panel yang bisa disembunyikan sehari.
class Notice extends StatelessWidget {
  const Notice(this.title, {super.key, required this.onClose, required this.children});
  final String title;
  final VoidCallback onClose;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Smooth(
        child: AppCard(border: Look.of(context).colors.accent, [
          Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
            Expanded(child: H2(title)),
            Tap(onTap: onClose, label: 'Tutup $title', child: SizedBox(width: 32, height: 32, child: Center(child: Text('×', textScaler: TextScaler.noScaling, style: type(size: 20, weight: 650, height: 1.2, color: Look.of(context).colors.soft))))),
          ]),
          ...children,
        ]),
      );
}
