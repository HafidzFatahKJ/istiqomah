import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'look.dart';
import 'pixel.dart';

// Gerak yang menjelaskan perubahan: baris membuka tempat, angka berjalan, ikon bergerak saat dipilih.
// Semuanya diam jika gerak dikurangi.

const quick = Duration(milliseconds: 180), calm = Duration(milliseconds: 260);

/// Lama gerak sebagai tanggapan sentuhan. Nol hanya jika gerak dimatikan.
Duration touch(BuildContext context, [Duration time = quick]) => Look.of(context).motion == 'off' ? Duration.zero : time;

/// Tinggi isinya berubah perlahan, misalnya saat satu bagian dibuka.
class Smooth extends StatelessWidget {
  const Smooth({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Look.of(context).motion == 'off' ? child : AnimatedSize(duration: calm, curve: Curves.easeOutCubic, alignment: Alignment.topCenter, child: child);
}

/// Isi baru bergeser masuk dari kiri (-1) atau kanan (1), misalnya saat bulan atau tanggal berganti.
class Glide extends StatefulWidget {
  const Glide({super.key, required this.from, required this.child});
  final int from;
  final Widget child;
  @override
  State<Glide> createState() => _GlideState();
}

class _GlideState extends State<Glide> {
  late final _moving = ValueNotifier(widget.from != 0 && Look.of(context).full);

  @override
  void dispose() {
    _moving.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
        tween: Tween(begin: _moving.value ? 0.0 : 1.0, end: 1.0),
        duration: calm,
        curve: Curves.easeOutCubic,
        onEnd: () => _moving.value = false,
        builder: (context, time, child) => Opacity(opacity: time, child: Transform.translate(offset: Offset(widget.from * 40 * (1 - time), 0), child: child)),
        child: Moving(now: _moving, up: Moving.of(context), child: RepaintBoundary(child: widget.child)),
      );
}

/// Memberi tahu isinya bahwa halaman sedang bergerak, supaya pekerjaan berat menunggu sampai diam.
class Moving extends InheritedWidget {
  const Moving({super.key, required this.now, this.up, required super.child});
  final ValueListenable<bool> now;
  final Moving? up;
  static Moving? of(BuildContext context) => context.getInheritedWidgetOfExactType<Moving>();
  @override
  bool updateShouldNotify(Moving old) => false;
}

/// Daftar panjang yang disusun sedikit demi sedikit: yang terlihat lebih dulu, sisanya setelah halaman diam.
/// Yang belum disusun diganti ruang kosong setinggi perkiraannya, jadi letak gulungan tidak berubah.
class Gradual extends StatefulWidget {
  const Gradual({super.key, required this.count, required this.item, required this.between, required this.tall, this.step = 4, this.first = 2, this.name});
  final int count, step, first; // isi, isi per bagian, dan bagian yang langsung disusun
  final Widget Function(int i) item;
  final Widget between;
  final double tall; // perkiraan tinggi satu isi
  final String? name; // jika diisi, tinggi tiap bagian diingat untuk kunjungan berikutnya
  @override
  State<Gradual> createState() => _GradualState();
}

class _GradualState extends State<Gradual> {
  static Duration? _lastBuilt; // di seluruh layar hanya satu bagian tak terlihat yang disusun dalam satu gambar
  static final _known = <String, Map<int, double>>{};
  final _done = <int>{}, _keys = <int, GlobalKey>{};
  final _parts = <int, Widget>{}; // bagian yang sudah jadi tidak disusun ulang saat bagian lain menyusul
  final _waiting = <ValueListenable<bool>>[];
  var _asked = false;

  int get _count => (widget.count / widget.step).ceil();

  @override
  void initState() {
    super.initState();
    _done.addAll([for (var i = 0; i < widget.first; i++) i]);
    _ask();
  }

  @override
  void didUpdateWidget(Gradual old) {
    super.didUpdateWidget(old);
    _parts.clear();
    _ask();
  }

  @override
  void dispose() {
    _stopWaiting();
    super.dispose();
  }

  void _stopWaiting() {
    for (final moving in _waiting) {
      moving.removeListener(_ask);
    }
    _waiting.clear();
  }

  void _ask() {
    if (_asked) return;
    _asked = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => _next())
      ..scheduleFrame();
  }

  void _next() {
    _asked = false;
    if (!mounted) return;
    _stopWaiting();
    final view = Scrollable.maybeOf(context)?.context.findRenderObject() as RenderBox?, known = widget.name == null ? null : _known.putIfAbsent(widget.name!, () => {});
    final seen = <int>[];
    int? near;
    var least = double.infinity;
    for (var i = 0; i < _count; i++) {
      final box = _keys[i]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      if (_done.contains(i)) {
        known?[i] = box.size.height;
        continue;
      }
      final top = box.localToGlobal(Offset.zero, ancestor: view).dy, away = max(top - (view?.size.height ?? 0), -top - box.size.height);
      if (away < 0) seen.add(i);
      if (away < least) (least, near) = (away, i);
    }
    if (near == null) return;
    if (seen.isEmpty) {
      for (var moving = Moving.of(context); moving != null; moving = moving.up) {
        if (moving.now.value) _waiting.add(moving.now..addListener(_ask));
      }
      if (_waiting.isNotEmpty) return;
      final frame = WidgetsBinding.instance.currentFrameTimeStamp;
      if (frame == _lastBuilt) return _ask();
      _lastBuilt = frame;
      seen.add(near);
    }
    setState(() => _done.addAll(seen));
    _ask();
  }

  Widget _part(int part) {
    final from = part * widget.step, to = min(from + widget.step, widget.count);
    return RepaintBoundary(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        for (var i = from; i < to; i++) ...[if (i > 0) widget.between, widget.item(i)],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final known = _known[widget.name];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < _count; i++)
        KeyedSubtree(
          key: _keys.putIfAbsent(i, GlobalKey.new),
          child: _done.contains(i) ? _parts.putIfAbsent(i, () => _part(i)) : SizedBox(height: known?[i] ?? widget.tall * min(widget.step, widget.count - i * widget.step)),
        ),
    ]);
  }
}

/// Angka yang berjalan ke nilai barunya. Saat pertama tampil langsung diam di nilainya.
class RunNumber extends StatelessWidget {
  const RunNumber(this.value, this.text, {super.key, this.style});
  final num value;
  final String Function(num value) text;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: value.toDouble()),
        duration: Look.of(context).full ? const Duration(milliseconds: 350) : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, now, _) => Text(text(now == value ? value : (value is int ? now.round() : now)), style: style),
      );
}

/// Daftar yang barisnya membuka dan menutup tempat saat ditambah atau hilang. Setiap baris perlu key.
class LiveRows extends StatefulWidget {
  const LiveRows(this.children, {super.key, required this.between});
  final List<Widget> children;
  final Widget between;
  @override
  State<LiveRows> createState() => _LiveRowsState();
}

class _LiveRowsState extends State<LiveRows> {
  late var _shown = [for (final child in widget.children) (child: child, fresh: false, gone: false)];

  @override
  void didUpdateWidget(LiveRows old) {
    super.didUpdateWidget(old);
    final keys = {for (final child in widget.children) child.key}, before = {for (final row in _shown) if (!row.gone) row.child.key};
    final next = [for (final child in widget.children) (child: child, fresh: !before.contains(child.key), gone: false)];
    // Baris yang hilang tetap di tempatnya sampai selesai menutup.
    for (final (i, row) in _shown.indexed) {
      if (keys.contains(row.child.key)) continue;
      final above = _shown.take(i).toList().reversed.where((other) => next.any((item) => item.child.key == other.child.key)).firstOrNull;
      next.insert(above == null ? 0 : next.indexWhere((item) => item.child.key == above.child.key) + 1, (child: row.child, fresh: false, gone: true));
    }
    _shown = next;
  }

  void _remove(Key? key) {
    if (mounted) setState(() => _shown = [for (final row in _shown) if (!row.gone || row.child.key != key) row]);
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, row) in _shown.indexed)
          _Room(
            key: row.child.key,
            open: !row.gone,
            fresh: row.fresh,
            onClosed: () => _remove(row.child.key),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [if (i > 0) widget.between, row.child]),
          ),
      ]);
}

class _Room extends StatefulWidget {
  const _Room({super.key, required this.open, required this.fresh, required this.onClosed, required this.child});
  final bool open, fresh;
  final VoidCallback onClosed;
  final Widget child;
  @override
  State<_Room> createState() => _RoomState();
}

class _RoomState extends State<_Room> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: calm, reverseDuration: const Duration(milliseconds: 380), value: widget.fresh ? 0 : 1);
  // Saat hilang, tanda centangnya sempat terlihat sebelum barisnya menutup.
  late final _size = CurvedAnimation(parent: _time, curve: Curves.easeOutCubic, reverseCurve: const Interval(0, 0.6, curve: Curves.easeInCubic));

  @override
  void initState() {
    super.initState();
    _time.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && !widget.open) widget.onClosed();
    });
    if (widget.fresh) _time.forward();
  }

  @override
  void didUpdateWidget(_Room old) {
    super.didUpdateWidget(old);
    if (widget.open != old.open) widget.open ? _time.forward() : _time.reverse();
  }

  @override
  void dispose() {
    _size.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(ignoring: !widget.open, child: SizeTransition(sizeFactor: _size, alignment: Alignment.topCenter, child: FadeTransition(opacity: _size, child: widget.child)));
}

/// Dipasang oleh Tap, supaya ikon di dalamnya tahu kapan barisnya disentuh.
class Touched extends InheritedWidget {
  const Touched({super.key, required this.down, required super.child});
  final bool down;
  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<Touched>()?.down ?? false;
  @override
  bool updateShouldNotify(Touched old) => old.down != down;
}

/// Ikon pixel yang bergerak sekali saat dipilih atau disentuh, lalu diam lagi. Ikon tanpa gambar gerak melompat kecil.
class LiveIcon extends StatefulWidget {
  const LiveIcon(this.name, {super.key, this.size = 20, this.color, this.on = false});
  final String name;
  final double size;
  final Color? color;
  final bool on;
  @override
  State<LiveIcon> createState() => _LiveIconState();
}

class _LiveIconState extends State<LiveIcon> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: const Duration(milliseconds: 420), value: 1);
  var _down = false;

  void _play() {
    if (Look.of(context).full) _time.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final down = Touched.of(context);
    if (down && !_down) _play();
    _down = down;
  }

  @override
  void didUpdateWidget(LiveIcon old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on && !_time.isAnimating) _play();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frames = iconMoves[widget.name] ?? 0;
    return AnimatedBuilder(
      animation: _time,
      builder: (context, _) {
        final time = _time.value, still = time == 1 || time == 0;
        final frame = frames == 0 || still ? 0 : min((time * frames).floor() + 1, frames);
        final icon = PixelIcon(frame == 0 ? widget.name : '${widget.name}-$frame', size: widget.size, color: widget.color);
        return frames > 0 || still ? icon : Transform.translate(offset: Offset(0, -widget.size / 10 * (2 * sin(time * pi)).round()), child: icon);
      },
    );
  }
}
