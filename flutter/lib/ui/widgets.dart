import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../store.dart';
import 'look.dart';
import 'motion.dart';
import 'pixel.dart';

// Bagian tampilan yang dipakai banyak layar. Jarak mengikuti kelipatan 4.

class H1 extends StatelessWidget {
  const H1(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(header: true, child: Text(text, style: text.contains(RegExp(r'\d')) ? type(size: 25, weight: 750, height: 1.25, spacing: -0.4) : pixelType(28)));
}

class H2 extends StatelessWidget {
  const H2(this.text, {super.key, this.size = 17});
  final String text;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(header: true, child: Text(text, style: type(size: size, weight: 700, height: 1.35)));
}

class Soft extends StatelessWidget {
  const Soft(this.text, {super.key, this.small = false, this.align});
  final String text;
  final bool small;
  final TextAlign? align;
  @override
  Widget build(BuildContext context) => Text(text, textAlign: align, style: type(size: small ? 13 : null, color: Look.of(context).colors.soft));
}

/// Pesan masalah. Langsung dibacakan oleh pembaca layar.
class Problem extends StatelessWidget {
  const Problem(this.text, {super.key, this.small = false});
  final String text;
  final bool small;
  @override
  Widget build(BuildContext context) => Semantics(liveRegion: true, child: Text(text, style: type(size: small ? 13 : null, color: Look.of(context).colors.down)));
}

/// Susunan ke bawah dengan jarak tetap.
class Stacked extends StatelessWidget {
  const Stacked(this.children, {super.key, this.gap = 16});
  final List<Widget> children;
  final double gap;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: gap, children: children);
}

/// Bagian kartu yang area sentuhnya masuk [by] piksel ke jarak di atas dan di bawahnya.
class Tucked extends StatelessWidget {
  const Tucked(this.child, {super.key, required this.by});
  final Widget child;
  final double by;
  @override
  Widget build(BuildContext context) => child;
}

/// Satu kelompok: judul di luar, isinya di dalam panel. Dengan [inside] judulnya ikut di dalam.
/// [border] memberi latar berwarna, untuk hal yang memang perlu menonjol.
class AppCard extends StatelessWidget {
  const AppCard(this.children, {super.key, this.border, this.inside = false});
  final List<Widget> children;
  final Color? border;
  final bool inside;
  static double _tuck(Widget child) => child is Tucked ? child.by : (child is Head && child.end is LinkBtn ? 10 : 0);
  // Baris sudah punya jarak sendiri di atas dan bawahnya.
  static double _edge(Widget child) => child is Tucked ? 16 - child.by : child is Rows || child is ItemRow || child is SwitchItem ? 4 : 16;

  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors, first = children.first;
    final title = !inside && border == null && (first is Head || first is H2) ? first : null, rest = title == null ? children : children.sublist(1);
    final panel = rest.isEmpty
        ? null
        : Container(
            padding: EdgeInsets.fromLTRB(16, _edge(rest.first), 16, _edge(rest.last)),
            decoration: BoxDecoration(color: border == null ? colors.panel : colors.tint, borderRadius: BorderRadius.circular(16)),
            child: Stacked(gap: 0, [
              for (final (i, child) in rest.indexed) ...[if (i > 0) SizedBox(height: 12 - _tuck(rest[i - 1]) - _tuck(child)), child],
            ]),
          );
    if (title == null) return panel!;
    return Stacked(gap: 0, [
      // Semua judul sama tinggi, dengan atau tanpa tautan, supaya jarak antarkelompok tetap.
      Container(constraints: const BoxConstraints(minHeight: 46), padding: EdgeInsets.symmetric(horizontal: 4, vertical: title is Head && title.end is LinkBtn ? 0 : 8), alignment: Alignment.centerLeft, child: title),
      ?panel,
    ]);
  }
}

/// Bagian yang bisa diketuk. Tombol mengecil sedikit saat ditekan, baris (shrink 1) memudar.
class Tap extends StatefulWidget {
  const Tap({super.key, required this.child, this.onTap, this.label, this.radius = 12, this.shrink = 0.97, this.checked, this.radio = false});
  final Widget child;
  final VoidCallback? onTap;

  /// Nama untuk pembaca layar, pengganti tulisan di dalamnya.
  final String? label;
  final double radius, shrink;
  final bool? checked;
  final bool radio;
  @override
  State<Tap> createState() => _TapState();
}

class _TapState extends State<Tap> {
  var _down = false;
  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Semantics(
          button: widget.checked == null,
          enabled: widget.onTap != null,
          checked: widget.checked,
          inMutuallyExclusiveGroup: widget.radio ? true : null,
          label: widget.label,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (down) => setState(() => _down = down),
            borderRadius: BorderRadius.circular(widget.radius),
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            focusColor: Look.of(context).colors.gold.withValues(alpha: 0.35),
            child: ExcludeSemantics(
              excluding: widget.label != null,
              child: Touched(down: _down, child: widget.shrink == 1
                  ? AnimatedOpacity(opacity: _down ? 0.55 : 1, duration: const Duration(milliseconds: 90), child: widget.child)
                  : AnimatedScale(scale: _down && Look.of(context).motion != 'off' ? widget.shrink : 1, duration: const Duration(milliseconds: 90), child: widget.child)),
            ),
          ),
        ),
      );
}

/// Tombol. alt untuk pilihan kedua, bad untuk menghapus.
class Btn extends StatelessWidget {
  const Btn(this.text, {super.key, required this.onTap, this.alt = false, this.bad = false, this.onPage = false, this.label, this.side = 18});
  final String text;
  final VoidCallback? onTap;
  final double side; // bantalan kiri dan kanan

  /// onPage: tombol kedua yang terletak langsung di halaman, bukan di dalam kartu.
  final bool alt, bad, onPage;
  final String? label;
  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors, second = alt || bad;
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: Tap(
        onTap: onTap,
        label: label,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: EdgeInsets.symmetric(horizontal: side, vertical: 8),
          decoration: BoxDecoration(
            color: !second ? colors.accent : (onPage ? colors.panel : colors.bg),
            border: Border.all(color: second ? colors.line : colors.accent),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(text, textAlign: TextAlign.center, style: type(weight: 650, height: 1.3, color: bad ? colors.down : (second ? colors.ink : colors.onAccent))),
          ),
        ),
      ),
    );
  }
}

/// Tombol persegi 48 x 48 untuk tanda seperti ‹ › + − ×.
class StepBtn extends StatelessWidget {
  const StepBtn(this.sign, {super.key, required this.label, required this.onTap, this.bad = false, this.onPage = false, this.main = false, this.icon});
  final String sign, label;
  final String? icon; // gambar pixel pengganti tanda
  final VoidCallback? onTap;
  final bool bad, onPage, main;
  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors;
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: Tap(
        onTap: onTap,
        label: label,
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: main ? colors.accent : (onPage ? colors.panel : colors.bg), border: Border.all(color: main ? colors.accent : colors.line), borderRadius: BorderRadius.circular(12)),
          child: icon != null
              ? PixelIcon(icon!, size: 18, color: main ? colors.onAccent : colors.ink)
              : Text(sign, textScaler: TextScaler.noScaling, style: type(size: 20, weight: 650, height: 1.2, color: bad ? colors.down : colors.ink)),
        ),
      ),
    );
  }
}

class LinkBtn extends StatelessWidget {
  const LinkBtn(this.text, {super.key, required this.onTap});
  final String text;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46.5),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            heightFactor: 1,
            child: Text(text, style: type(weight: 650, color: Look.of(context).colors.accent)),
          ),
        ),
      );
}

/// Tombol berjajar, yang pertama paling lebar. Saat huruf HP besar, susunannya ke bawah.
class ButtonRow extends StatelessWidget {
  const ButtonRow(this.children, {super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Look.of(context).bigText
      ? Stacked(children, gap: 8)
      : Row(spacing: 8, children: [Expanded(child: children.first), ...children.skip(1)]);
}

/// Kolom sama lebar, sebanyak yang muat jika paling sempit min.
class Columns extends StatelessWidget {
  const Columns(this.children, {super.key, this.min = 130, this.gap = 12, this.runGap = 12, this.bottom = false});
  final List<Widget> children;
  final double min, gap, runGap;
  final bool bottom; // kolom isian tetap sejajar meskipun salah satu namanya dua baris
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final grid = min < 60; // kisi ikon dan warna: ukurannya tetap, kolomnya sebanyak yang muat
          final least = !grid && Look.of(context).bigText ? min * 1.4 : min;
          final fit = ((box.maxWidth + gap) / (least + gap)).floor();
          final count = fit.clamp(1, grid ? 12 : children.length);
          return Stacked(gap: runGap, [
            for (var i = 0; i < children.length; i += count)
              Row(
                crossAxisAlignment: bottom ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                spacing: gap,
                children: [for (var j = i; j < i + count; j++) Expanded(child: j < children.length ? children[j] : const SizedBox())],
              ),
          ]);
        },
      );
}

/// Judul bagian dengan keterangan atau tautan di kanan.
class Head extends StatelessWidget {
  const Head(this.title, {super.key, this.end, this.icon, this.tone});
  final String title;
  final Widget? end;
  final String? icon;
  final Color? tone;
  @override
  Widget build(BuildContext context) {
    final below = end != null && icon == null && Look.of(context).bigText;
    // Kartu merapat 10 piksel ke tautan. Jarak ini menjaga judul dua baris tidak ikut merapat.
    final name = Padding(padding: EdgeInsets.only(top: end is LinkBtn ? 10 : 0, bottom: end is LinkBtn && !below ? 10 : 0), child: H2(title));
    return below ? Ends(name, end!) : Row(spacing: 12, children: [if (icon != null) IconBadge(icon!, tone: tone), Expanded(child: name), ?end]);
  }
}

/// Dua isi di kiri dan kanan. Yang kanan turun ke bawah jika tidak muat.
class Ends extends StatelessWidget {
  const Ends(this.left, this.right, {super.key});
  final Widget left, right;
  @override
  Widget build(BuildContext context) => Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 12, runSpacing: 4, children: [left, right]);
}

/// Angka besar, misalnya total uang.
class BigNumber extends StatelessWidget {
  const BigNumber(this.value, this.text, {super.key, this.color});
  final num value;
  final String Function(num value) text;
  final Color? color;
  @override
  Widget build(BuildContext context) => RunNumber(value, text, style: type(size: 32 * Look.of(context).cap, weight: 750, height: 1.2, spacing: -0.6, color: color));
}

/// Keterangan kecil dengan nilai tebal di bawahnya.
class Figure extends StatelessWidget {
  const Figure(this.name, this.value, {super.key, this.color});
  final String name, value;
  final Color? color;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Soft(name, small: true), Text(value, style: strong.copyWith(color: color))]);
}

/// Judul halaman di dalam menu lain, dengan tombol kembali ke induknya.
class BackHead extends StatelessWidget {
  const BackHead(this.title, {super.key, required this.parent, required this.onBack, this.end});
  final String title, parent;
  final VoidCallback onBack;
  final Widget? end;
  @override
  Widget build(BuildContext context) {
    final below = end != null && Look.of(context).bigText; // huruf besar: tombolnya pindah ke bawah judul
    final row = Row(spacing: 12, children: [StepBtn('‹', label: 'Kembali ke $parent', onTap: onBack, onPage: true), Expanded(child: H1(title)), if (!below) ?end]);
    return below ? Stacked([row, end!], gap: 12) : row;
  }
}

/// Ikon pixel di depan nama.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.tone});
  final String icon;
  final Color? tone;
  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors, color = tone ?? colors.accent;
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.centerLeft,
      child: LiveIcon(icon, size: 24, color: color),
    );
  }
}

/// Nomor surah atau juz di dalam kotak berwarna.
class NumberBadge extends StatelessWidget {
  const NumberBadge(this.number, {super.key});
  final int number;
  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors;
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: Color.lerp(colors.card, colors.accent, 0.14), borderRadius: BorderRadius.circular(12)),
      child: Text('$number', textScaler: TextScaler.noScaling, style: type(weight: 700, color: colors.accent)),
    );
  }
}

/// Daftar dengan garis di antara barisnya. Baris yang semuanya punya key membuka dan menutup tempat saat bertambah atau hilang.
class Rows extends StatelessWidget {
  const Rows(this.children, {super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Look.of(context).full && children.isNotEmpty && children.every((child) => child.key != null) ? LiveRows(children, between: const Line()) : Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed) ...[if (i > 0) const Line(), child],
        ],
      );
}

class Line extends StatelessWidget {
  const Line({super.key});
  @override
  Widget build(BuildContext context) => Divider(height: 1, thickness: 1, color: Look.of(context).colors.line);
}

/// Tulisan satu baris daftar: nama, lalu keterangan kecil di bawahnya.
class RowText extends StatelessWidget {
  const RowText(this.title, {super.key, this.subs = const [], this.bold = false, this.tone, this.lines, this.faded = false});
  final String title;
  final List<String> subs;
  final bool bold, faded;
  final Color? tone; // warna keterangan
  final int? lines; // paling banyak baris keterangan
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: faded ? type(color: Look.of(context).colors.soft).copyWith(decoration: TextDecoration.lineThrough) : (bold ? strong : null)),
          for (final sub in subs)
            if (sub.isNotEmpty) Text(sub, maxLines: lines, overflow: lines == null ? null : TextOverflow.ellipsis, style: type(size: 13, height: 1.45, color: tone ?? Look.of(context).colors.soft)),
        ],
      );
}

/// Satu baris: ikon, nama, keterangan, dan nilai di kanan.
class ItemRow extends StatelessWidget {
  const ItemRow(this.title, {super.key, this.sub = '', this.subTone, this.lead, this.end, this.endSub, this.endStyle, this.onTap, this.bold = true, this.arrow = true, this.subLines, this.faded = false});
  final String title, sub;
  final Widget? lead;
  final String? end, endSub;

  /// endStyle: untuk nilai uang. Tanpa ini, tulisan di kanan berwarna lembut.
  final TextStyle? endStyle;
  final Color? subTone;
  final VoidCallback? onTap;
  final bool bold, arrow, faded; // faded: sudah selesai
  final int? subLines;
  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors, big = Look.of(context).bigText;
    final value = endStyle == null && big
        ? null
        : Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
            if (end != null) Text(end!, textAlign: TextAlign.right, style: endStyle ?? type(color: colors.soft)),
            if (endSub != null) Text(endSub!, textAlign: TextAlign.right, style: type(size: 13, height: 1.45, color: colors.soft)),
          ]);
    final text = RowText(title, subs: [sub, if (big && endStyle == null) ?end], bold: bold, tone: subTone, lines: subLines, faded: faded);
    final row = Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(builder: (context, box) => Row(
        spacing: 12,
        children: [
          ?lead,
          Expanded(child: big && value != null ? Stacked(gap: 4, [text, value]) : text),
          if (!big && end != null) ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth * 0.45), child: value),
          if (arrow && endStyle == null && onTap != null) ExcludeSemantics(child: Text('›', style: type(size: 18, color: colors.soft))),
        ],
      )),
    );
    return onTap == null ? row : Tap(onTap: onTap, shrink: 1, child: row);
  }
}

/// Kotak centang dengan tulisannya. radio untuk pilihan yang hanya boleh satu.
class CheckItem extends StatelessWidget {
  const CheckItem(this.title, {super.key, required this.on, required this.onTap, this.subs = const [], this.bold = false, this.radio = false, this.label});
  final String title;
  final List<String> subs;
  final String? label;
  final bool on, bold, radio;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return Tap(
      onTap: onTap,
      checked: on,
      radio: radio,
      label: label,
      shrink: 1,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            CheckMark(on: on),
            Expanded(child: RowText(title, subs: subs, bold: bold)),
          ],
        ),
      ),
    );
  }
}

/// Pengaturan yang menyala atau mati. Kotak centang hanya untuk hal yang dikerjakan.
class SwitchItem extends StatelessWidget {
  const SwitchItem(this.title, {super.key, required this.on, required this.onTap, this.sub = ''});
  final String title, sub;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), colors = look.colors, time = touch(context);
    return Tap(
      onTap: onTap,
      checked: on,
      shrink: 1,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(spacing: 12, children: [
          Expanded(child: RowText(title, subs: [sub], bold: true)),
          AnimatedContainer(
            duration: time,
            width: 48,
            height: 28,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: on ? colors.accent : null, border: Border.all(color: on ? colors.accent : colors.edge, width: 2), borderRadius: BorderRadius.circular(14)),
            child: AnimatedAlign(
              duration: time,
              curve: Curves.easeOutCubic,
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(width: 18, height: 18, decoration: BoxDecoration(color: on ? colors.onAccent : colors.edge, shape: BoxShape.circle)),
            ),
          ),
        ]),
      ),
    );
  }
}

class CheckMark extends StatelessWidget {
  const CheckMark({super.key, required this.on, this.size = 26});
  final bool on;
  final double size;
  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors;
    // Kotaknya terisi, lalu tandanya tergambar dari kiri ke kanan sambil membesar sedikit.
    return TweenAnimationBuilder(
      tween: Tween(end: on ? 1.0 : 0.0),
      duration: touch(context, calm),
      builder: (context, time, _) {
        final fill = (time * 2.5).clamp(0.0, 1.0);
        return Transform.scale(
          scale: on ? 1 + 0.14 * sin(time * pi) : 1,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: Color.lerp(colors.card, colors.accent, fill), border: Border.all(color: Color.lerp(colors.edge, colors.accent, fill)!, width: 2), borderRadius: BorderRadius.circular(4)),
            child: time == 0 ? null : CustomPaint(painter: _CheckPainter(colors.onAccent, ((time - 0.25) / 0.75).clamp(0, 1))),
          ),
        );
      },
    );
  }
}

/// Kotak centang di depan baris yang namanya punya kegunaan lain.
class CheckBox extends StatelessWidget {
  const CheckBox(this.label, {super.key, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        checked: on,
        label: label,
        child: SizedBox(width: 38, height: 52, child: Align(alignment: Alignment.centerLeft, child: CheckMark(on: on))),
      );
}

class _CheckPainter extends CustomPainter {
  _CheckPainter(this.color, this.part);
  final Color color;
  final double part; // bagian tanda yang sudah tergambar
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.22, size.height * 0.52)
      ..lineTo(size.width * 0.42, size.height * 0.72)
      ..lineTo(size.width * 0.78, size.height * 0.3);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final line = path.computeMetrics().first;
    canvas.drawPath(line.extractPath(0, line.length * part), paint);
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.color != color || old.part != part;
}

/// Batang kemajuan 0 sampai 1.
class Bar extends StatelessWidget {
  const Bar(this.part, {super.key, this.color});
  final double part;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), colors = look.colors;
    return Container(
      height: 8,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(color: Color.lerp(colors.card, colors.ink, 0.12), borderRadius: BorderRadius.circular(4)),
      child: AnimatedFractionallySizedBox(
        duration: touch(context, const Duration(milliseconds: 350)),
        curve: Curves.easeOutCubic,
        alignment: Alignment.centerLeft,
        widthFactor: part.clamp(0, 1),
        child: DecoratedBox(decoration: BoxDecoration(color: color ?? colors.accent, borderRadius: BorderRadius.circular(4))),
      ),
    );
  }
}

/// Pilihan berjajar, misalnya Untung dan Rugi.
class Segment<T> extends StatelessWidget {
  const Segment(this.options, {super.key, required this.value, required this.onPick, this.color, this.onPage = false, this.from});
  final List<(T, String)> options;
  final int? from; // pilihan di halaman sebelumnya, tempat latarnya mulai meluncur
  final T value;
  final void Function(T value) onPick;
  final Color? color;

  /// Pilihan halaman, langsung di atas latar. Namanya selalu satu baris dan mengecil jika tempatnya sempit.
  final bool onPage;
  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), colors = look.colors;
    Widget label(T id, String name) => Text(name, textAlign: TextAlign.center, style: type(size: 13 * look.cap, weight: 650, height: 1.2, color: id == value ? colors.onAccent : colors.soft));
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: onPage ? colors.panel : colors.bg, border: Border.all(color: colors.line), borderRadius: BorderRadius.circular(14)),
      child: _Glider(
        index: options.indexWhere((option) => option.$1 == value),
        count: options.length,
        from: from,
        color: color ?? colors.accent,
        child: Row(
        spacing: 4,
        children: [
          for (final (id, name) in options)
            Expanded(
              child: Tap(
                onTap: () => onPick(id),
                checked: id == value,
                radio: true,
                radius: 10,
                shrink: 1,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.all(4),
                  child: Center(
                    heightFactor: 1,
                    child: onPage ? FittedBox(fit: BoxFit.scaleDown, child: label(id, name)) : label(id, name),
                  ),
                ),
              ),
            ),
        ],
      )),
    );
  }
}

/// Latar pilihan yang meluncur dari pilihan sebelumnya.
class _Glider extends StatelessWidget {
  const _Glider({required this.index, required this.count, required this.from, required this.color, required this.child});
  final int index, count;
  final int? from;
  final Color color;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    double at(int index) => count < 2 ? 0 : index * 2 / (count - 1) - 1;
    return TweenAnimationBuilder(
      tween: Tween(begin: from == null || !Look.of(context).full ? null : at(from!), end: at(max(0, index))),
      duration: touch(context, calm),
      curve: Curves.easeOutCubic,
      builder: (context, spot, child) => Stack(children: [
        if (index >= 0)
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, box) => Align(
                alignment: Alignment(spot, 0),
                child: AnimatedContainer(duration: touch(context), width: (box.maxWidth - 4 * (count - 1)) / count, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10))),
              ),
            ),
          ),
        child!,
      ]),
      child: child,
    );
  }
}

/// Kotak pilihan dengan bingkai yang menyala, misalnya ikon, warna, dan suasana hati.
class PickBox extends StatelessWidget {
  const PickBox({super.key, required this.on, required this.onTap, required this.child, this.label, this.minHeight = 48, this.radius = 12, this.padding = EdgeInsets.zero, this.onPage = false});
  final bool on, onPage;
  final VoidCallback onTap;
  final Widget child;
  final String? label;
  final double minHeight, radius;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors;
    return Tap(
      onTap: onTap,
      checked: on,
      radio: true,
      label: label,
      radius: radius,
      child: AnimatedContainer(
        duration: touch(context),
        constraints: BoxConstraints(minHeight: minHeight),
        padding: padding,
        decoration: BoxDecoration(color: on ? colors.tint : (onPage ? colors.panel : colors.bg), borderRadius: BorderRadius.circular(radius)),
        foregroundDecoration: BoxDecoration(border: Border.all(color: on ? colors.accent : colors.line, width: on ? 2 : 1), borderRadius: BorderRadius.circular(radius)),
        child: Center(widthFactor: 1, heightFactor: 1, child: child),
      ),
    );
  }
}

class ChipText extends StatelessWidget {
  const ChipText(this.text, {super.key, this.icon, this.tone});
  final String text;
  final String? icon;
  final Color? tone;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (icon != null) PixelIcon(icon!, size: 16, color: tone ?? Look.of(context).colors.accent),
          Flexible(child: Text(text, style: type(weight: 600, height: 1.3))),
        ],
      );
}

/// Pilihan berbentuk lonjong. on kosong berarti tombol biasa, dan onTap kosong berarti hanya keterangan.
class AppChip extends StatelessWidget {
  const AppChip(this.text, {super.key, this.onTap, this.icon, this.tone, this.on, this.label, this.onPage = false});
  final String text;
  final VoidCallback? onTap;
  final String? icon, label;
  final Color? tone;
  final bool? on;
  final bool onPage;
  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.symmetric(horizontal: 14, vertical: 6);
    final colors = Look.of(context).colors, content = ChipText(text, icon: icon, tone: tone);
    if (on != null) return PickBox(on: on!, onTap: onTap!, label: label, onPage: onPage, minHeight: 44, radius: 22, padding: padding, child: content);
    final chip = Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: padding,
      decoration: BoxDecoration(color: colors.card, border: Border.all(color: colors.line), borderRadius: BorderRadius.circular(22)),
      child: Center(widthFactor: 1, heightFactor: 1, child: content),
    );
    return onTap == null ? chip : Tap(onTap: onTap, label: label, radius: 22, child: chip);
  }
}

/// Pilihan berbentuk lonjong dengan namanya. empty ditulis jika tidak ada pilihan.
class ChipGroup extends StatelessWidget {
  const ChipGroup(this.name, this.chips, {super.key, this.empty = ''});
  final String name, empty;
  final List<Widget> chips;
  @override
  Widget build(BuildContext context) => Stacked(gap: 8, [
        Text(name, style: type(weight: 650)),
        chips.isEmpty ? Soft(empty) : Wrap(spacing: 8, runSpacing: 8, children: chips),
      ]);
}

/// Bagian yang bisa dibuka dan ditutup.
class Fold extends StatefulWidget {
  const Fold({super.key, required this.head, required this.child, this.open = false, this.arrow = false});
  final Widget head, child;
  final bool open, arrow; // arrow: tanda panah di depan judul
  @override
  State<Fold> createState() => _FoldState();
}

class FoldTitle extends StatelessWidget {
  const FoldTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Align(alignment: Alignment.centerLeft, heightFactor: 1, child: Text(text, style: type(weight: 650, color: Look.of(context).colors.accent))),
      );
}

class _FoldState extends State<Fold> {
  late var _open = widget.open;
  @override
  Widget build(BuildContext context) => Stacked(gap: _open ? 8 : 0, [
        Semantics(
          expanded: _open,
          child: Tap(onTap: () => setState(() => _open = !_open), shrink: 1, child: widget.arrow ? Row(spacing: 8, children: [AnimatedRotation(turns: _open ? 0.25 : 0, duration: touch(context), child: CustomPaint(size: const Size(8, 8), painter: _ArrowPainter(Look.of(context).colors.accent))), Expanded(child: widget.head)]) : widget.head),
        ),
        Smooth(child: _open ? widget.child : const SizedBox(width: double.infinity)),
      ]);
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final Size(width: w, height: h) = size;
    canvas.drawPath(Path()..addPolygon([Offset(w * 0.1, 0), Offset(w * 0.9, h / 2), Offset(w * 0.1, h)], true), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.color != color;
}

class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.on});
  final bool on;
  @override
  Widget build(BuildContext context) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: on ? Look.of(context).colors.up : Look.of(context).colors.soft, shape: BoxShape.circle),
      );
}

/// Pesan singkat dengan tombol Urungkan.
class ToastBar extends StatelessWidget {
  const ToastBar(this.toast, {super.key});
  final Toast toast;
  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56, maxWidth: 528),
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        decoration: BoxDecoration(
          color: colors.card,
          border: Border.all(color: colors.line),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [BoxShadow(color: Color(0x38080B24), offset: Offset(0, 4), blurRadius: 16)],
        ),
        child: Row(spacing: 10, children: [Expanded(child: Text(toast.text)), if (toast.undo != null) Btn('Urungkan', onTap: toast.undo)]),
      ),
    );
  }
}

/// Tempat pesan singkat. Pesannya naik saat datang dan turun saat pergi.
class ToastSlot extends StatelessWidget {
  const ToastSlot(this.toast, {super.key});
  final Toast? toast;
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: touch(context, calm),
        switchInCurve: Curves.easeOutCubic,
        layoutBuilder: (now, before) => Stack(alignment: Alignment.bottomCenter, children: [for (final old in before) IgnorePointer(key: old.key, child: old), ?now]),
        transitionBuilder: (child, time) => SlideTransition(position: Tween(begin: const Offset(0, 0.6), end: Offset.zero).animate(time), child: FadeTransition(opacity: time, child: child)),
        child: toast == null ? const SizedBox() : ToastBar(toast!, key: ValueKey(toast!.text)),
      );
}

/// Lembar dari bawah layar yang dipakai semua form. Tombol kembali Android menutupnya.
/// [head] menggantikan judul jika isinya bisa berubah selama lembarnya terbuka.
Future<void> openSheet(BuildContext context, {String title = '', Widget? head, required Widget child}) {
  final look = Look.of(context), colors = look.colors;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: colors.card,
    barrierColor: const Color(0x99080B24),
    barrierLabel: 'Tutup',
    elevation: 0,
    clipBehavior: Clip.antiAlias,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    sheetAnimationStyle: look.full ? const AnimationStyle(duration: Duration(milliseconds: 300), reverseDuration: Duration(milliseconds: 200), curve: Curves.easeOutCubic) : AnimationStyle.noAnimation,
    builder: (context) {
      final toast = StoreScope.of(context).toast, screen = MediaQuery.of(context);
      return Padding(
        padding: EdgeInsets.only(bottom: screen.viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16, 20, 16, 20 + screen.viewPadding.bottom),
                child: Stacked([
                  Row(spacing: 12, children: [Expanded(child: head ?? H2(title, size: 20)), StepBtn('×', label: 'Tutup', onTap: () => Navigator.of(context).pop())]),
                  child,
                ]),
              ),
            ),
            Smooth(child: Padding(padding: EdgeInsets.fromLTRB(12, 0, 12, toast == null ? 0 : 12 + screen.viewPadding.bottom), child: ToastSlot(toast))),
          ],
        ),
      );
    },
  );
}
