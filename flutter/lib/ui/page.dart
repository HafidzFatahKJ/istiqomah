import 'dart:async';
import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'look.dart';
import 'motion.dart';

// Tata letak halaman untuk semua ukuran layar, dan perpindahan antarhalaman.

/// Isi satu halaman. Di HP tersusun ke bawah. Di tablet dan HP lipat yang terbuka, panelnya dibagi menjadi 2 atau 3 kolom.
/// [wide] bagian pertama, misalnya judul, selalu selebar halaman.
class PageBody extends StatelessWidget {
  const PageBody(this.children, {super.key, this.wide = 1});
  final List<Widget> children;
  final int wide;
  @override
  Widget build(BuildContext context) => _Panels(wide: wide, least: 300 * max(1, Look.of(context).zoom), children: children);
}

class _Panels extends MultiChildRenderObjectWidget {
  const _Panels({required this.wide, required this.least, required super.children});
  final int wide;
  final double least;
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPanels(wide, least);
  @override
  void updateRenderObject(BuildContext context, _RenderPanels renderObject) => renderObject
    ..wide = wide
    ..least = least;
}

class _Place extends ContainerBoxParentData<RenderBox> {
  int? column;
}

class _RenderPanels extends RenderBox with ContainerRenderObjectMixin<RenderBox, _Place>, RenderBoxContainerDefaultsMixin<RenderBox, _Place> {
  _RenderPanels(this._wide, this._least);
  static const _gap = 16.0, _middle = 20.0;
  int _wide;
  set wide(int value) {
    if (value == _wide) return;
    _wide = value;
    markNeedsLayout();
  }

  double _least; // lebar kolom paling sempit
  set least(double value) {
    if (value == _least) return;
    _least = value;
    markNeedsLayout();
  }

  (int, int) _before = (0, 0); // jumlah kolom dan panel terakhir

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Place) child.parentData = _Place();
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth, columns = ((width + _middle) / (_least + _middle)).floor().clamp(1, 3);
    // Panel tetap di kolomnya selama susunannya sama, supaya tidak berpindah saat isinya dibuka.
    final keep = _before == (columns, childCount);
    _before = (columns, childCount);
    final ends = List.filled(columns, 0.0), each = (width - _middle * (columns - 1)) / columns;
    var child = firstChild, index = 0;
    while (child != null) {
      final place = child.parentData! as _Place;
      if (index < _wide || columns == 1) {
        final top = ends.reduce(max);
        child.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
        place.offset = Offset(0, top);
        ends.fillRange(0, columns, top + child.size.height + _gap);
      } else {
        // Satu panel saja tidak perlu dibagi, cukup dibuat enak dibaca.
        final alone = childCount - _wide == 1;
        child.layout(BoxConstraints.tightFor(width: alone ? min(width, 680) : each), parentUsesSize: true);
        final column = keep && place.column != null ? place.column! : ends.indexOf(ends.reduce(min));
        place
          ..column = column
          ..offset = Offset(column * (each + _middle), ends[column]);
        ends[column] += child.size.height + _gap;
      }
      index++;
      child = place.nextSibling;
    }
    size = constraints.constrain(Size(width, max(0, ends.reduce(max) - _gap)));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => defaultHitTestChildren(result, position: position);
}

/// Cara halaman baru datang: dari samping, masuk lebih dalam, kembali, atau hanya berganti.
enum Turn { left, right, into, back, fade }

/// Halaman yang sedang tampil. Halaman lama ikut terlihat selama perpindahan.
class Pages extends StatefulWidget {
  const Pages({super.key, required this.id, required this.turn, required this.build, this.behind, required this.onBack});
  final Object id;
  final Turn turn;
  final Widget build;

  /// Halaman di bawahnya beserta id yang akan dipakainya, terlihat saat halaman ini digeser ke kanan. Null jika tidak ada.
  final (Object, Widget) Function()? behind;
  final VoidCallback onBack;
  @override
  State<Pages> createState() => _PagesState();
}

class _PagesState extends State<Pages> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: const Duration(milliseconds: 300), value: 1);
  (Object, Widget)? _old; // halaman yang sedang pergi, atau yang mengintip di bawah saat digeser
  var _dragging = false, _dropped = false; // _dropped: jari dilepas dan halamannya sedang pergi

  @override
  void didUpdateWidget(Pages old) {
    super.didUpdateWidget(old);
    if (old.id == widget.id) return;
    _dragging = false;
    if (_dropped || !Look.of(context).full) {
      _dropped = false;
      _old = null;
      _time.value = 1;
      return;
    }
    _old = (old.id, old.build);
    unawaited(_time.forward(from: 0).then((_) {
      if (mounted && !_dragging) setState(() => _old = null);
    }, onError: (_) {}));
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  // Digeser ke kanan dengan jari: halamannya ikut, dan halaman sebelumnya terlihat di bawah.
  void _start(DragStartDetails _) {
    if (widget.behind == null || _time.isAnimating || !Look.of(context).full) return;
    setState(() {
      _dragging = true;
      _old = widget.behind!();
    });
  }

  void _drag(DragUpdateDetails drag) {
    if (_dragging) _time.value -= drag.delta.dx / context.size!.width;
  }

  void _end(DragEndDetails drag) {
    if (!_dragging) return;
    final speed = drag.velocity.pixelsPerSecond.dx, leave = speed > 500 || (_time.value < 0.6 && speed > -500);
    const time = Duration(milliseconds: 200);
    if (leave) {
      unawaited(_time.animateTo(0, duration: time, curve: Curves.easeOut).then((_) {
        if (!mounted) return;
        _dropped = true;
        widget.onBack();
      }));
    } else {
      unawaited(_time.animateTo(1, duration: time, curve: Curves.easeOut).then((_) {
        if (mounted) setState(() => (_old = null, _dragging = false));
      }));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Susunan pembungkusnya selalu sama, supaya isi halaman tidak dibuat ulang setelah perpindahan selesai.
    Widget at((Object, Widget) page, double x, [double clear = 1]) => IgnorePointer(
          key: ValueKey(page.$1),
          ignoring: page.$1 != widget.id,
          child: FractionalTranslation(translation: Offset(x, 0), child: Opacity(opacity: clear.clamp(0, 1), child: _Sheet(moving: _old != null, child: page.$2))),
        );
    // Selama digeser, halaman ini di atas dan bergerak seperti saat baru masuk.
    final now = (widget.id, widget.build), old = _old, turn = _dragging ? Turn.into : widget.turn;
    final page = AnimatedBuilder(
      animation: _time,
      builder: (context, _) {
        final time = _dragging ? _time.value : Curves.easeOutCubic.transform(_time.value);
        return Stack(
          fit: StackFit.expand,
          children: old == null
              ? [at(now, 0)]
              : switch (turn) {
                  Turn.into => [at(old, -0.25 * time), at(now, 1 - time)],
                  Turn.back => [at(now, -0.25 * (1 - time)), at(old, time)],
                  Turn.fade => [at(old, 0), at(now, 0, time)],
                  // Halaman lama hilang dulu, baru yang baru muncul. Hanya satu yang tembus pandang, supaya ringan dilukis.
                  Turn.left => [at(old, 0.12 * time, 1 - time / 0.35), at(now, -0.12 * (1 - time), (time - 0.35) / 0.65)],
                  Turn.right => [at(old, -0.12 * time, 1 - time / 0.35), at(now, 0.12 * (1 - time), (time - 0.35) / 0.65)],
                },
        );
      },
    );
    return GestureDetector(
      onHorizontalDragStart: widget.behind == null ? null : _start,
      onHorizontalDragUpdate: widget.behind == null ? null : _drag,
      onHorizontalDragEnd: widget.behind == null ? null : _end,
      child: ClipRect(child: page),
    );
  }
}

/// Satu halaman, yang memberi tahu isinya selama halaman itu bergerak.
class _Sheet extends StatefulWidget {
  const _Sheet({required this.moving, required this.child});
  final bool moving;
  final Widget child;
  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  late final _moving = ValueNotifier(widget.moving);

  @override
  void didUpdateWidget(_Sheet old) {
    super.didUpdateWidget(old);
    _moving.value = widget.moving;
  }

  @override
  void dispose() {
    _moving.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: Moving(now: _moving, child: widget.child));
}
