import 'package:flutter/widgets.dart';

import '../core/hijri.dart';
import '../core/logic.dart';
import '../core/plan.dart';
import '../core/text.dart';
import '../store.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/months.dart';
import '../ui/motion.dart';
import '../ui/page.dart';
import '../ui/widgets.dart';
import 'day_sheet.dart';

typedef DayInfo = ({DateTime date, String key, Item? holiday, String? event, ({String kind, String text})? fast, List<Item> agenda, int tasks});

/// Semua keterangan untuk satu tanggal. Libur resmi dipakai jika sudah tersimpan.
DayInfo dayInfo(Store store, DateTime date) {
  final key = dayKey(date), shift = store.settings['hijriShift'] as int, official = (store.online['holidays'] as Map)['${date.year}'] as Map?;
  final fixed = official == null ? fixedHoliday(date) : null;
  return (
    date: date,
    key: key,
    holiday: official == null ? (fixed == null ? null : {'name': fixed}) : official[key] as Item?,
    event: hijriEvent(date, shift),
    fast: fasting(date, shift),
    agenda: agendaOn(store.data, date),
    tasks: store.settings['hideTasks'] == true ? 0 : store.tasks.where((task) => task['due'] == key && !isDone(task)).length,
  );
}

class CalendarView extends StatefulWidget {
  const CalendarView({super.key, required this.open});
  final Open open;
  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  late final store = StoreScope.read(context);
  late final ValueNotifier<String> chosen = ValueNotifier(store.today)..addListener(() => _goTo(chosen.value)); // tanggal terakhir yang diketuk, atau tujuan jadwal yang dipindah
  late var start = _firstOf(fromKey(store.today)); // hari pertama bulan yang ditampilkan
  var slide = 0; // arah geser saat berganti bulan: -1 dari kiri, 1 dari kanan
  var _swipe = 0.0;

  int get shift => store.settings['hijriShift'] as int;
  bool get islamic => store.settings['calendar'] == 'hijri';
  DateTime _firstOf(DateTime date) => islamic ? hijriMonthStart(date, shift) : DateTime(date.year, date.month);
  List<DateTime?> get _cells => islamic ? hijriCells(start, shift) : monthCells(start);

  @override
  void dispose() {
    chosen.dispose();
    super.dispose();
  }

  void _move(int step) => setState(() {
        slide = step;
        start = _firstOf(step < 0 ? addDays(start, -1) : addDays(_cells.last!, 1));
      });

  void _goTo(String key) => setState(() {
        final next = _firstOf(fromKey(key));
        slide = next.compareTo(start);
        start = next;
      });

  void _setKind(String kind) {
    final anchor = _cells.any((date) => date != null && dayKey(date) == chosen.value) ? fromKey(chosen.value) : start;
    store.set('calendar', kind);
    setState(() {
      slide = 0;
      start = _firstOf(anchor);
    });
  }

  void _show(String key) {
    chosen.value = key;
    openDay(context, chosen, open: widget.open);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), look = Look.of(context), colors = look.colors, today = store.today;
    final cells = [for (final date in _cells) date == null ? null : dayInfo(store, date)], days = cells.nonNulls.toList();
    final important = [for (final day in days) if (day.holiday != null || day.event != null || day.agenda.any((item) => !repeats(item))) day];

    String masehi(DateTime date) => dateText(date, 'MMM y');
    String hijri(DateTime date) {
      final (day: _, :month, :year) = toHijri(date, shift);
      return '${hijriMonths[month - 1]} $year H';
    }

    final name = islamic ? masehi : hijri, from = name(days.first.date), to = name(days.last.date);
    final year = to.substring(to.indexOf(' ')); // tahun yang sama cukup ditulis sekali
    final subtitle = from == to ? from : '${from.endsWith(year) ? from.substring(0, from.length - year.length) : from} - $to';

    Widget dot(Color color) => Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
    Widget? cell(DayInfo? day) {
      if (day == null) return null;
      final date = day.date, hijriDay = toHijri(date, shift).day;
      final rate = day.key.compareTo(today) <= 0 ? dayRate(store.data, date) : null;
      return DayBox(
        height: 58,
        today: day.key == today,
        main: Text('${islamic ? hijriDay : date.day}', style: type(color: date.weekday == DateTime.sunday || day.holiday != null ? colors.down : null)),
        small: islamic ? '${date.day}/${date.month}' : '$hijriDay',
        tight: true,
        smallInk: colors.soft,
        below: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 2, children: [if (day.holiday != null) dot(colors.down), if (day.event != null) dot(colors.gold), if (day.agenda.isNotEmpty || day.tasks > 0) dot(colors.accent)]),
        ),
        under: (rate ?? 0) == 0
            ? null
            : Padding(
                padding: const EdgeInsets.fromLTRB(9, 0, 9, 4),
                child: Align(alignment: Alignment.bottomLeft, child: FractionallySizedBox(widthFactor: rate, child: Container(height: 4, decoration: BoxDecoration(color: colors.up, borderRadius: BorderRadius.circular(2))))),
              ),
        label: [
          dateText(date, 'EEEE, d MMMM'),
          hijriText(date, shift),
          ?day.holiday?['name'] as String?,
          ?day.event,
          if (day.agenda.isNotEmpty) '${day.agenda.length} jadwal',
          if (day.tasks > 0) '${day.tasks} tugas',
          if (rate != null) '${jsRound(rate * 100)}% habit selesai',
        ].join(', '),
        onTap: () => _show(day.key),
      );
    }

    Widget legend(Widget mark, String text) => Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [mark, Flexible(child: Soft(text, small: true))]);
    return PageBody([
      TabHead('Jadwal', planTabs(store), current: 'calendar', open: widget.open),
      AppCard([
        MonthHead(islamic ? hijri(start) : dateText(start, 'MMMM y'), sub: subtitle, onBack: () => _move(-1), onNext: () => _move(1)),
      GestureDetector(
        onHorizontalDragStart: (_) => _swipe = 0,
        onHorizontalDragUpdate: (drag) => _swipe += drag.delta.dx,
        onHorizontalDragEnd: (_) {
          if (_swipe.abs() > 60) _move(_swipe > 0 ? -1 : 1);
        },
        child: ClipRect(child: Glide(key: ValueKey('$islamic $start'), from: slide, child: MonthGrid(redSunday: true, [for (final day in cells) cell(day)]))),
      ),
      Wrap(spacing: 14, runSpacing: 4, children: [
        legend(dot(colors.down), 'Libur'),
        legend(dot(colors.gold), 'Hari besar Islam'),
        legend(dot(colors.accent), store.settings['hideTasks'] == true ? 'Jadwal' : 'Jadwal atau tugas'),
        legend(Container(width: 14, height: 4, decoration: BoxDecoration(color: colors.up, borderRadius: BorderRadius.circular(2))), 'Habit selesai'),
      ]),
        Rows([PickRow('Tanggal utama', const [('masehi', 'Masehi'), ('hijri', 'Hijriah')], value: islamic ? 'hijri' : 'masehi', onPick: _setKind)]),
      ]),
      if (!days.any((day) => day.key == today)) Btn('Kembali ke bulan ini', alt: true, onPage: true, onTap: () => _goTo(today)),
      AppCard([
        const H2('Hari penting bulan ini'),
        if (important.isEmpty) const Soft('Tidak ada hari libur, hari besar Islam, atau janji.') else Rows([for (final day in important) _important(day, look)]),
        const Soft('Hari besar Islam di sini adalah perkiraan. Ikuti pengumuman Kemenag.', small: true),
        if ((store.online['holidays'] as Map)['${start.year}'] == null) const Soft('Daftar libur tahun ini belum lengkap. Akan dilengkapi otomatis jika tersedia saat ada internet.'),
      ]),
    ]);
  }

  Widget _important(DayInfo day, Look look) {
    final when = Soft(dateText(day.date, 'EEE, d MMM'));
    final texts = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (day.holiday != null) Text('${day.holiday!['name']}${day.holiday!['leave'] == true ? ' (cuti bersama)' : ''}', style: type(color: look.colors.down)),
      if (day.event != null) Text(day.event!),
      for (final item in day.agenda) if (!repeats(item)) Text(item['title'] as String), // yang pekanan sudah ada di Pekan
    ]);
    return Tap(
      onTap: () => _show(day.key),
      shrink: 1,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.centerLeft,
        child: look.bigText ? Stacked(gap: 4, [when, texts]) : Row(spacing: 12, children: [SizedBox(width: 92, child: when), Expanded(child: texts)]),
      ),
    );
  }
}
