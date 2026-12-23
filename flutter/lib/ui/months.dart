import 'package:material_ui/material_ui.dart';

import '../core/logic.dart';
import '../core/text.dart';
import '../store.dart';
import 'look.dart';
import 'widgets.dart';

// Bagian yang dipakai Keuangan dan Jadwal: tab, judul bulan, dan kisi tanggal.

List<(String, String)> moneyTabs(Store store) => [('money', 'Ringkasan'), ('tx', 'Riwayat'), if (store.settings['hidePnl'] != true) ('pnl', 'PnL'), ('plan', 'Rencana')];
List<(String, String)> planTabs(Store store) => [if (store.settings['hideTasks'] != true) ('tasks', 'Tugas'), ('days', 'Pekan'), ('calendar', 'Kalender')];

/// Pindah antarhalaman di dalam satu menu, misalnya Ringkasan, Riwayat, PnL, Rencana.
class SubTabs extends StatelessWidget {
  static final _last = <String, int>{}; // pilihan terakhir setiap menu, supaya penandanya meluncur dari sana

  const SubTabs(this.tabs, {super.key, required this.current, required this.open});
  final List<(String, String)> tabs;
  final String current;
  final Open open;
  @override
  Widget build(BuildContext context) {
    final from = _last[tabs.last.$1];
    WidgetsBinding.instance.addPostFrameCallback((_) => _last[tabs.last.$1] = tabs.indexWhere((tab) => tab.$1 == current));
    return Segment(tabs, value: current, from: from, onPick: open, onPage: true);
  }
}

/// Judul tab dengan pilihan halamannya. Letaknya sama di semua tab.
class TabHead extends StatelessWidget {
  const TabHead(this.title, this.tabs, {super.key, required this.current, required this.open, this.end});
  final String title, current;
  final List<(String, String)> tabs;
  final Open open;
  final Widget? end;
  @override
  Widget build(BuildContext context) => Stacked([Row(spacing: 12, children: [Expanded(child: H1(title)), ?end]), Align(alignment: Alignment.centerLeft, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: SubTabs(tabs, current: current, open: open)))], gap: 12);
}

/// Judul bulan dengan tombol maju mundur. onNext kosong berarti sudah di bulan terakhir.
class MonthHead extends StatelessWidget {
  const MonthHead(this.title, {super.key, this.sub, this.unit = 'Bulan', required this.onBack, required this.onNext});
  final String title, unit;
  final String? sub;
  final VoidCallback onBack;
  final VoidCallback? onNext;
  @override
  Widget build(BuildContext context) {
    final text = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [H2(title, size: 20), if (sub != null) Soft(sub!, small: true)]);
    final steps = Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: [
      StepBtn('‹', label: '$unit sebelumnya', onPage: true, onTap: onBack),
      StepBtn('›', label: '$unit berikutnya', onPage: true, onTap: onNext),
    ]);
    return Look.of(context).bigText ? Ends(text, steps) : Row(spacing: 12, children: [Expanded(child: text), steps]);
  }
}

/// Judul bulan Masehi, paling jauh sampai bulan ini. month: tanggal 1 pada bulan itu.
class MonthNav extends StatelessWidget {
  const MonthNav(this.month, {super.key, required this.onMonth});
  final DateTime month;
  final void Function(DateTime month) onMonth;
  @override
  Widget build(BuildContext context) {
    final last = dayKey(month).substring(0, 7).compareTo(StoreScope.of(context).today.substring(0, 7)) >= 0;
    return MonthHead(
      dateText(month, 'MMMM y'),
      onBack: () => onMonth(DateTime(month.year, month.month - 1)),
      onNext: last ? null : () => onMonth(DateTime(month.year, month.month + 1)),
    );
  }
}

/// Kisi tanggal 7 kolom mulai Senin. null = kotak kosong.
class MonthGrid extends StatelessWidget {
  const MonthGrid(this.cells, {super.key, this.redSunday = false});
  final List<Widget?> cells;
  final bool redSunday;
  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), colors = look.colors;
    Widget row(List<Widget> items) => Row(spacing: 4, children: [for (final item in items) Expanded(child: item)]);
    return Stacked(gap: 4, [
      ExcludeSemantics(
        child: row([
          for (final (i, name) in dayNames.indexed)
            Text(name, textAlign: TextAlign.center, maxLines: 1, softWrap: false, style: type(size: 14 * look.cap, color: redSunday && i == 6 ? colors.down : colors.soft)),
        ]),
      ),
      for (var i = 0; i < cells.length; i += 7) row([for (var j = i; j < i + 7; j++) (j < cells.length ? cells[j] : null) ?? const SizedBox()]),
    ]);
  }
}

/// Satu tanggal di kisi. Isinya tulisan utama, lalu tulisan kecil di bawahnya.
class DayBox extends StatelessWidget {
  const DayBox({super.key, required this.main, required this.label, required this.onTap, this.small = '', this.tight = false, this.today = false, this.color, this.ink, this.smallInk, this.height = 52, this.below, this.under, this.full = false});
  final Widget main;
  final String label, small;

  /// tight: huruf kecilnya lebih kecil lagi. full: isinya di tengah kotak.
  final bool tight, today, full;
  final VoidCallback? onTap;
  final Color? color, ink, smallInk;
  final double height;

  /// below: penanda di bawah tulisan. under: gambar di belakang semua isi.
  final Widget? below, under;
  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), colors = look.colors;
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: Tap(
        onTap: onTap,
        label: label,
        radius: 10,
        child: Container(
          height: height,
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
          foregroundDecoration: today ? BoxDecoration(border: Border.all(color: colors.gold, width: 2), borderRadius: BorderRadius.circular(10)) : null,
          child: Stack(fit: StackFit.expand, children: [
            ?under,
            Padding(
              padding: EdgeInsets.fromLTRB(1, full ? 0 : 7, 1, 0),
              child: DefaultTextStyle.merge(
                style: type(size: 14 * look.cap, weight: 650, height: 1.2, color: ink),
                child: Column(mainAxisAlignment: full ? MainAxisAlignment.center : MainAxisAlignment.start, children: [
                  main,
                  if (small.isNotEmpty) FittedBox(fit: BoxFit.scaleDown, child: Text(small, maxLines: 1, style: type(size: (tight ? 10 : 11) * look.cap, weight: tight ? 500 : 600, height: 1.2, color: smallInk))),
                  ?below,
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
