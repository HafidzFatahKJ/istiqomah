import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../core/quran.dart';
import '../core/quran_index.dart';
import '../ui/look.dart';

/// Satu halaman mushaf 604 halaman: teks Kemenag dengan huruf LPMQ, dibagi per baris seperti cetakannya.
class MushafPage extends StatefulWidget {
  const MushafPage({super.key, required this.page, required this.lines, this.active, this.onVerse});
  final int page;
  final List<List<dynamic>> lines; // isi assets/quran/page/{n}.json
  final (int, int)? active;
  final void Function(int surah, int ayat)? onVerse;

  @override
  State<MushafPage> createState() => _MushafPageState();
}

const _head = TextStyle(fontFamily: 'Arab', fontSize: 22, height: 1.7, fontVariations: [], fontFeatures: []);

class _MushafPageState extends State<MushafPage> {
  final _taps = <(int, int), TapGestureRecognizer>{};
  late var _widths = _measureAll(); // cukup diukur sekali untuk setiap halaman

  List<double> _measureAll() => [for (final line in widget.lines) line[0][0] is int ? _measure(_text(line)) : 0.0];

  @override
  void didUpdateWidget(MushafPage old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page) _clear();
    if (old.lines != widget.lines) _widths = _measureAll();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  void _clear() {
    for (final tap in _taps.values) {
      tap.dispose();
    }
    _taps.clear();
  }

  /// Mesin teks Flutter tidak memasukkan nomor ke dalam lingkaran U+06DD, jadi nomor ayat memakai kurung hias.
  String _part(List<dynamic> part) => (part[2] as String).replaceAllMapped(RegExp('\u06DD([\u0660-\u0669]+)'), (m) => '\uFD3F${m[1]}\uFD3E');

  String _text(List<dynamic> line) => line.map((part) => _part(part as List)).join(' ');

  /// Lebar baris pada ukuran 20.
  double _measure(String text) {
    final painter = TextPainter(text: TextSpan(text: text, style: TextStyle(fontFamily: 'Arab', fontSize: 20)), textDirection: TextDirection.rtl, maxLines: 1)..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors;
    return LayoutBuilder(builder: (context, box) {
      final widths = _widths;
      final widest = widths.reduce((a, b) => a > b ? a : b);
      // Ukuran huruf dipilih supaya baris terpanjang tepat selebar layar.
      final size = (box.maxWidth - 2) / widest * 20;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, line) in widget.lines.indexed)
          switch (line[0][0]) {
            'h' => Container(
                margin: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(color: colors.tint, border: Border.all(color: colors.gold, width: 2), borderRadius: BorderRadius.circular(8)),
                child: Text('سُورَةُ ${surahs[(line[0][1] as int) - 1].arab}', semanticsLabel: 'Surah ${surahName(line[0][1] as int)}', textAlign: TextAlign.center, textDirection: TextDirection.rtl, textScaler: TextScaler.noScaling, style: _head),
              ),
            'b' => const Text('بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ', textAlign: TextAlign.center, textDirection: TextDirection.rtl, textScaler: TextScaler.noScaling, style: _head),
            _ => _line(line, widths[i] * size / 20, box.maxWidth, size, widget.page < 3 || widths[i] < widest * 0.6, 2.3, colors),
          },
      ]);
    });
  }

  Widget _line(List<dynamic> line, double natural, double room, double size, bool center, double height, Palette colors) {
    final gaps = ' '.allMatches(_text(line)).length;
    return Text.rich(
      TextSpan(children: [
        for (final (i, part) in line.indexed)
          TextSpan(
            text: '${i > 0 ? ' ' : ''}${_part(part as List)}',
            style: widget.active == (part[0], part[1]) ? TextStyle(color: colors.accent, backgroundColor: colors.tint) : null,
            recognizer: widget.onVerse == null ? null : _taps.putIfAbsent((part[0] as int, part[1] as int), () => TapGestureRecognizer()..onTap = () => widget.onVerse!(part[0] as int, part[1] as int)),
          ),
      ]),
      softWrap: false,
      maxLines: 1,
      overflow: TextOverflow.visible,
      textAlign: center ? TextAlign.center : TextAlign.start,
      textDirection: TextDirection.rtl,
      textScaler: TextScaler.noScaling,
      // Sisa ruang dibagi rata di antara kata, supaya kedua tepi baris sejajar.
      style: TextStyle(fontFamily: 'Arab', fontVariations: const [], fontFeatures: const [], fontSize: size, height: height, wordSpacing: center || gaps == 0 ? 0 : (room - 1 - natural).clamp(0, double.infinity) / gaps),
    );
  }
}
