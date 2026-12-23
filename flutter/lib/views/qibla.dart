import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/qibla.dart';
import '../core/text.dart';
import '../ui/look.dart';
import '../ui/pixel.dart';
import '../ui/widgets.dart';

class QiblaView extends StatefulWidget {
  const QiblaView({super.key, required this.open});
  final Open open;
  @override
  State<QiblaView> createState() => _QiblaViewState();
}

class _QiblaViewState extends State<QiblaView> {
  double? heading;
  var tilted = false, waited = false, locating = false, message = '';
  double _sin = 0, _cos = 0;
  late final StreamSubscription<(double, bool)> _compass;
  late final Timer _wait;

  @override
  void initState() {
    super.initState();
    _compass = StoreScope.read(context).phone.compass().listen(_moved, onError: (_) {});
    _wait = Timer(const Duration(milliseconds: 2500), () => setState(() => waited = true));
  }

  @override
  void dispose() {
    _compass.cancel();
    _wait.cancel();
    super.dispose();
  }

  void _moved((double, bool) event) {
    final raw = event.$1 * pi / 180, first = heading == null;
    // Dihaluskan supaya jarum tidak bergetar.
    _sin = first ? sin(raw) : _sin * 0.8 + sin(raw) * 0.2;
    _cos = first ? cos(raw) : _cos * 0.8 + cos(raw) * 0.2;
    setState(() {
      heading = (atan2(_sin, _cos) * 180 / pi + 360) % 360;
      tilted = event.$2;
    });
  }

  Future<void> _locate() async {
    setState(() {
      locating = true;
      message = '';
    });
    final problem = await StoreScope.read(context).locate();
    if (!mounted) return;
    setState(() {
      locating = false;
      message = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final place = StoreScope.of(context).settings['place'] as Item?;
    return Stacked([
      BackHead('Arah kiblat', parent: 'Ibadah', onBack: () => widget.open('worship')),
      if (message.isNotEmpty) AppCard([Problem(message)]),
      if (place == null)
        AppCard([
          const Text('Arah kiblat dihitung dari tempatmu. Lokasinya hanya disimpan di HP ini dan tidak dikirim ke mana pun.'),
          Btn(locating ? 'Mencari lokasi...' : 'Gunakan lokasi HP', onTap: locating ? null : _locate),
        ])
      else
        _direction((place['lat'] as num).toDouble(), (place['lon'] as num).toDouble()),
    ]);
  }

  Widget _direction(double lat, double lon) {
    final angle = qiblaAngle(lat, lon), turn = heading == null ? null : turnTo(heading!, angle), facing = turn != null && turn.abs() <= 4;
    final text = turn == null
        ? '${jsRound(angle)}° dari utara'
        : facing
            ? 'Kamu sudah menghadap kiblat'
            : 'Putar ke ${turn > 0 ? 'kanan' : 'kiri'} ${jsRound(turn.abs())}°';
    return AppCard([
      Center(child: _Dial(heading: heading ?? 0, angle: angle, facing: facing)),
      Text(text, textAlign: TextAlign.center, style: type(size: 17, weight: 700, height: 1.35)),
      Soft('Kiblat ada di ${jsRound(angle)}° dari utara, arah ${compassName(angle)}, sekitar ${numberText(jsRound(distanceTo(lat, lon)))} km ke Makkah.', align: TextAlign.center),
      Soft(
        turn == null && waited
            ? 'HP ini tidak punya kompas. Anggap bagian atas gambar sebagai utara, lalu cocokkan dengan kompas lain.'
            : tilted
                ? 'Letakkan HP mendatar supaya arahnya tepat.'
                : 'Jauhkan dari logam dan magnet. Jika arahnya terasa salah, gerakkan HP membentuk angka 8 beberapa kali.',
        align: TextAlign.center,
      ),
      Btn(locating ? 'Mencari lokasi...' : 'Perbarui lokasi', alt: true, onTap: locating ? null : _locate),
    ]);
  }
}

/// Piringan kompas. Segitiga di atasnya menunjuk arah depan HP, dan jarumnya menunjuk kiblat.
class _Dial extends StatelessWidget {
  const _Dial({required this.heading, required this.angle, required this.facing});
  final double heading, angle;
  final bool facing;
  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors, size = min(260.0, MediaQuery.sizeOf(context).width * 0.7);
    Widget spoke(double degrees, double top, Widget child) => Positioned.fill(
          child: Transform.rotate(angle: degrees * pi / 180, child: Padding(padding: EdgeInsets.only(top: top), child: Align(alignment: Alignment.topCenter, child: child))),
        );
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: Column(children: [
          CustomPaint(size: const Size(20, 14), painter: _FrontPainter(colors.gold)),
          const SizedBox(height: 8),
          Transform.rotate(
            angle: -heading * pi / 180,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(shape: BoxShape.circle, color: facing ? colors.tint : colors.bg, border: Border.all(color: facing ? colors.accent : colors.line, width: 4)),
              child: Stack(children: [
                for (final (i, name) in const ['U', 'T', 'S', 'B'].indexed) spoke(i * 90, 8, Text(name, textScaler: TextScaler.noScaling, style: type(weight: 700, color: i == 0 ? colors.down : colors.soft))),
                spoke(angle, 32, PixelIcon('kubah', size: 36, color: colors.accent)),
                spoke(angle, 74, Container(width: 6, height: max(0, size / 2 - 4 - 74), decoration: BoxDecoration(color: colors.accent, borderRadius: BorderRadius.circular(3)))),
              ]),
            ),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }
}

class _FrontPainter extends CustomPainter {
  _FrontPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(Path()..addPolygon([Offset.zero, Offset(size.width, 0), Offset(size.width / 2, size.height)], true), Paint()..color = color);
  @override
  bool shouldRepaint(_FrontPainter old) => old.color != color;
}
