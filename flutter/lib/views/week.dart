import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/text.dart';
import '../core/week.dart';
import '../phone.dart';
import '../ui/look.dart';
import '../ui/pixel.dart';
import '../ui/widgets.dart';

/// Rekap pekan lalu dalam satu lembar yang bisa dibagikan sebagai gambar.
class WeekView extends StatefulWidget {
  const WeekView({super.key, required this.open});
  final Open open;
  @override
  State<WeekView> createState() => _WeekViewState();
}

class _WeekViewState extends State<WeekView> {
  final _paper = GlobalKey();
  var _busy = false;
  String _problem = '';

  Future<void> _share(Week week) async {
    final store = StoreScope.read(context), back = Look.of(context).colors.panel, paper = _paper.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    setState(() {
      _busy = true;
      _problem = '';
    });
    try {
      // Di layar jaraknya sudah dari halaman. Di gambar, tepinya ditambahkan di sini.
      const edge = 72;
      final inside = await paper.toImage(pixelRatio: 3), draw = ui.PictureRecorder();
      Canvas(draw)
        ..drawColor(back, BlendMode.src)
        ..drawImage(inside, Offset(edge.toDouble(), edge.toDouble()), Paint());
      final sheet = draw.endRecording(), image = await sheet.toImage(inside.width + edge * 2, inside.height + edge * 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      for (final used in [inside, image]) {
        used.dispose();
      }
      sheet.dispose();
      await store.phone.shareFile('Istiqomah-pekan-${dayKey(week.end)}.png', bytes!.buffer.asUint8List());
    } catch (error) {
      _problem = 'Gambar belum bisa dibagikan. ${phoneError(error)}';
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), look = Look.of(context), colors = look.colors, week = weekOf(store.data, lastWeek(store.now));
    final head = BackHead('Pekanmu', parent: 'Rekap habit', onBack: () => widget.open('recap'));
    if (week == null) return Stacked([head, const Text('Belum ada catatan pekan lalu. Rekap pertamamu muncul hari Ahad.')]);
    final average = week.average ?? 0, change = week.before == null ? 0 : jsRound(average * 100) - jsRound(week.before! * 100);
    Widget line(String icon, String name, ({Item habit, int done, int due}) item) => Row(spacing: 12, children: [
          IconBadge(icon),
          Expanded(child: RowText('${item.habit['title']}', subs: ['$name, ${item.done} dari ${item.due} kali'], bold: true)),
        ]);
    return Stacked([
      head,
      RepaintBoundary(
        key: _paper,
        child: Container(
          decoration: BoxDecoration(color: colors.panel, borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.all(16),
          child: Stacked(gap: 20, [
            Soft('${dateText(week.start, 'd MMM')} sampai ${dateText(week.end, 'd MMM y')}'),
            // Pintu setiap hari terbuka sebanyak habit yang selesai.
            Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4, children: [
              for (final (i, rate) in week.rates.indexed)
                Expanded(
                  child: MergeSemantics(
                    child: Semantics(
                      label: '${dateText(addDays(week.start, i), 'EEEE')}, ${rate == null ? 'tidak ada catatan' : '${jsRound(rate * 100)}% selesai'}',
                      excludeSemantics: true,
                      child: Column(spacing: 4, children: [
                        AspectRatio(aspectRatio: 2 / 3, child: Opacity(opacity: rate == null ? 0.35 : 1, child: PixelArt('door', id: store.sky, step: rate == null ? 0 : (rate * 4).floor()))),
                        Text(dateText(addDays(week.start, i), 'EEE'), maxLines: 1, style: type(size: 12 * look.cap, weight: 650, height: 1.2)),
                        Text(rate == null ? '' : '${jsRound(rate * 100)}%', maxLines: 1, softWrap: false, style: type(size: 11 * look.cap, height: 1.2, color: colors.soft)),
                      ]),
                    ),
                  ),
                ),
            ]),
            Stacked(gap: 2, [
              BigNumber(week.done, (value) => '$value dari ${week.due}'),
              const Text('kali habit dan salat selesai'),
              if (change != 0) Text(change > 0 ? 'Naik $change poin dari pekan sebelumnya' : 'Turun ${-change} poin dari pekan sebelumnya', style: type(color: change > 0 ? colors.up : colors.soft)),
            ]),
            if (week.salat case final item?) line('pintu', 'Salat paling terjaga', item),
            if (week.habit case final item?) line('bintang', 'Habit paling terjaga', item),
            const Align(alignment: Alignment.centerRight, child: Soft('Istiqomah', small: true)),
          ]),
        ),
      ),
      // Yang perlu diperbaiki tidak ikut di gambar, karena itu untuk diri sendiri.
      AppCard(border: colors.accent, [const H2('Untuk pekan ini'), Text(week.advice)]),
      if (_problem.isNotEmpty) Problem(_problem),
      Btn(_busy ? 'Menyiapkan gambar...' : 'Bagikan gambar', onTap: _busy ? null : () => unawaited(_share(week))),
    ]);
  }
}
