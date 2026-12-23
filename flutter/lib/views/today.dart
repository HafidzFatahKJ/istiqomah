import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/finance.dart';
import '../core/hafalan.dart';
import '../core/hijri.dart';
import '../core/logic.dart';
import '../core/online.dart';
import '../core/plan.dart';
import '../core/quran.dart';
import '../core/text.dart';
import '../core/week.dart';
import '../forms/check_form.dart';
import '../forms/city_picker.dart';
import '../forms/habit_sheet.dart';
import '../forms/journal_form.dart';
import '../forms/pnl_form.dart';
import '../forms/tx_form.dart';
import '../store.dart';
import '../ui/cheer.dart';
import '../ui/look.dart';
import '../ui/page.dart';
import '../ui/motion.dart';
import '../ui/pixel.dart';
import '../ui/sky.dart';
import '../ui/widgets.dart';
import 'tasks.dart';

class TodayView extends StatefulWidget {
  const TodayView({super.key, required this.date, required this.onDate, required this.open});
  final DateTime date;
  final void Function(DateTime date) onDate;
  final Open open;
  @override
  State<TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends State<TodayView> {
  (String, bool)? _before; // tanggal dan semua selesai pada gambar sebelumnya
  var _from = 0; // arah geser saat tanggal berganti
  final _folds = <String, bool>{}; // bagian hari yang dibuka atau ditutup sendiri oleh pengguna

  @override
  void didUpdateWidget(TodayView old) {
    super.didUpdateWidget(old);
    if (dayKey(old.date) != dayKey(widget.date)) _from = widget.date.compareTo(old.date);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), look = Look.of(context), colors = look.colors, open = widget.open;
    final date = widget.date, key = dayKey(date), today = store.today, isToday = key == today;
    final excused = store.map('excused')[key] == true;
    final planned = [for (final habit in store.list('habits')) if (isPlanned(habit, date)) habit];
    final salat = [for (final (id, _) in salatList) ...planned.where((habit) => habit['id'] == id)];
    final due = [for (final habit in planned) if (isDue(habit, date, store.map('excused'))) habit];
    bool isDone(Item habit) => checked(store.log, key, habit['id']);
    final done = due.where(isDone).length, complete = due.isNotEmpty && done == due.length;
    // Habit terakhir hari ini baru saja selesai: naik ke atas untuk melihat lenteranya menyala.
    if (_before case (final day, final was) when day == key && isToday) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        if (complete && !was && look.full) unawaited(Scrollable.of(context).position.animateTo(0, duration: const Duration(milliseconds: 350), curve: Curves.easeOut));
      });
    }
    _before = (key, complete);

    final first = store.list('habits').fold(today, (early, habit) => (habit['created'] as String).compareTo(early) < 0 ? habit['created'] as String : early);
    final schedule = store.schedule[key] as Item?;
    final others = [for (final habit in planned) if (!salat.contains(habit)) habit];
    bool isEarly(Item habit) => isToday && salat.contains(habit) && schedule?[habit['id']] != null && atTime(key, schedule![habit['id']] as String).isAfter(store.now);
    final left = [for (final habit in [...salat, ...others]) if (due.contains(habit) && !isDone(habit)) habit], ready = left.where((habit) => !isEarly(habit)).toList();
    final sections = [
      for (final (id, name) in dayParts)
        if ([for (final habit in others) if (partOf(habit, schedule) == id) habit] case final habits when habits.isNotEmpty) (id, name, habits),
    ];
    final clock = '${pad2(store.now.hour)}:${pad2(store.now.minute)}', now = partAt(clock, schedule);
    final next = isToday ? nextSalat(store.schedule, store.now) : null;
    final pnl = store.map('pnl')[key] as Item?, journal = store.map('journal')[key] as Item?;
    final everyday = store.openWallets.any((wallet) => wallet['kind'] != 'trading' && wallet['kind'] != 'goal');
    final mood = switch (journal?['mood']) { final int mood when mood > 0 && mood <= moods.length => mood - 1, _ => null };
    final review = isToday ? dueToday(store.hafalan, today, store.settings['murajaah'] as int) : const <Item>[];

    final night = isToday && store.now.hour >= 20 && store.settings['nightOn'] != today;
    final back = isToday && !night && !excused && store.settings['comebackOn'] != today ? comeback(store.data, store.now) : null;
    final money = store.settings['hideMoney'] != true;
    final panels = <Widget>[
      if (night) _Night(done: done, all: due.length),
      if (back != null) _Comeback(back, day: key),
      AppCard([
        if (next != null)
          MergeSemantics(
            child: Ends(
              Text.rich(TextSpan(children: [
                TextSpan(text: '${salatName(next.id)} ', style: pixelType(32 * look.cap)),
                TextSpan(text: next.time, style: type(size: 30 * look.cap, weight: 750, height: 1.15, spacing: -0.8)),
              ])),
              Soft(next.minutes < 60 ? '${next.minutes} menit lagi' : '${next.minutes ~/ 60} jam ${next.minutes % 60} menit lagi'),
            ),
          )
        else if (isToday && store.online['city'] == null)
          Tucked(by: 10, LinkBtn('Pilih kota untuk melihat jam salat', onTap: () => openCity(context))),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final habit in salat)
            Expanded(
              child: Tap(
                onTap: () {
                  // Yang sudah dicentang selalu bisa dibatalkan. Yang belum: tidak saat berhalangan, dan tidak sebelum waktunya.
                  if (isDone(habit)) return store.toggle(habit['id'] as String, key);
                  if (excused) return store.offerUndo('Hari ini ditandai berhalangan, jadi salat tidak dicatat.');
                  if (isEarly(habit)) return store.offerUndo('Belum masuk waktu ${habit['title']} (${schedule![habit['id']]}).');
                  store.toggle(habit['id'] as String, key);
                },
                label: '${habit['title']}, ${isDone(habit) ? 'selesai' : (excused ? 'berhalangan' : 'belum')}${schedule == null ? '' : ', pukul ${schedule[habit['id']]}'}',
                shrink: 1,
                child: Column(children: [
                  LayoutBuilder(builder: (context, box) {
                    final door = _Faded(on: excused, child: SalatDoor(id: habit['id'] as String, open: isDone(habit), day: key));
                    // Beda 1 piksel dibiarkan menumpuk supaya titik gambarnya tetap sama besar.
                    return box.maxWidth < 58 ? FittedBox(child: door) : SizedBox(height: 90, child: OverflowBox(minWidth: 60, maxWidth: 60, child: door));
                  }),
                  const SizedBox(height: 8),
                  Text(habit['title'] as String, maxLines: 1, softWrap: false, overflow: TextOverflow.visible, style: type(size: 12.5 * look.cap, weight: 700, height: 1.35)),
                  if (schedule != null) const SizedBox(height: 2),
                  if (schedule != null) Text(schedule[habit['id']] as String, style: type(size: 12.5 * look.cap, height: 1.35, color: colors.soft)),
                ]),
              ),
            ),
        ]),
        if (excused) const Soft('Sedang berhalangan. Salat dan ibadah tidak dihitung, hari beruntun tetap aman.', small: true),
        if (due.isNotEmpty) Bar(done / due.length),
        if (due.isNotEmpty)
          Tucked(
            by: ready.length > 1 ? 10 : 0,
            Ends(
              Soft(complete ? 'Alhamdulillah, semuanya selesai' : '$done dari ${due.length} selesai'),
              ready.length > 1 ? LinkBtn('Centang semua', onTap: () => openCheckAll(context, ready, key, early: ready.length < left.length)) : const SizedBox(),
            ),
          ),
      ]),
      // Setiap Ahad, cerita pekan yang baru selesai.
      if (isToday && date.weekday == DateTime.sunday && weekOf(store.data, lastWeek(date)) != null)
        AppCard(border: colors.accent, [ItemRow('Rekap pekanmu sudah jadi', sub: 'Salat paling terjaga, habit terkuat, dan satu saran.', onTap: () => open('week'))]),
      AppCard([
        Head('Habit', end: LinkBtn('Atur', onTap: () => open('habits'))),
        if (sections.isEmpty)
          const Soft('Selain salat, belum ada habit untuk hari ini.')
        else
          Tucked(
            by: 12,
            Column(children: [
              for (final (id, name, habits) in sections)
                _DayPart(
                  name: name,
                  habits: habits,
                  day: key,
                  now: isToday && id == now,
                  // Terbuka: yang sedang berlangsung, yang bisa kapan saja, dan yang sudah lewat tetapi belum selesai.
                  open: _folds['$key $id'] ?? (!isToday || id.isEmpty || id == now || (dayParts.indexWhere((part) => part.$1 == id) < dayParts.indexWhere((part) => part.$1 == now) && !habits.every(isDone))),
                  onFold: (open) => setState(() => _folds['$key $id'] = open),
                ),
            ]),
          ),
      ]),
      DayPlan(date, open: open),
      AppCard([
        H2('Catatan ${isToday ? 'hari ini' : 'tanggal ini'}'),
        Rows([
          if (money) ItemRow('Pengeluaran', end: rupiah(flow(store.tx, key).spent), onTap: () => everyday ? openTx(context, {'type': 'out', 'date': key}) : open('money')),
          if (money && store.settings['hidePnl'] != true) ItemRow('PnL', end: pnl == null ? 'Belum dicatat' : '${moneyText(pnl['amount'] as num, store.currency)} ${store.currency}', onTap: () => openPnl(context, key)),
          ItemRow('Jurnal', sub: journal?['text'] as String? ?? '', subLines: 2, end: journal == null ? 'Belum ditulis' : (mood == null ? '' : moods[mood].$1), onTap: () => openJournal(context, key)),
          if (review.isNotEmpty) ItemRow("Muraja'ah", sub: '${review.map(hafalanName).take(2).join(', ')}${review.length > 2 ? ', ...' : ''}', end: '${review.length} bagian', onTap: () => open('hafalan')),
        ]),
      ]),
      if (store.backupDue)
        AppCard([
          const Text('Sudah 14 hari tanpa cadangan. Simpan datamu supaya aman jika HP rusak.'),
          ButtonRow([Btn('Buat cadangan', onTap: () => open('backup')), Btn('Nanti', alt: true, onTap: store.snoozeBackup)]),
        ]),
      if (isToday) VerseCard(store.now, open: open),
    ];
    return PageBody(wide: 2, [
      Row(spacing: 12, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [H2(dateText(date, 'EEEE, d MMM'), size: 20), Soft('Sekitar ${hijriText(date, store.settings['hijriShift'] as int)}', small: true)])),
        StepBtn('', icon: 'titik', label: 'Pilihan untuk hari ini', onPage: true, onTap: () => _menu(key)),
      ]),
      _WeekStrip(date: date, first: first, onDate: widget.onDate),
      // Isi hari yang dipilih bergeser masuk dari arah tanggalnya.
      for (final (i, panel) in panels.indexed) Glide(key: ValueKey('$key ${i - panels.length}'), from: _from, child: panel),
    ]);
  }

  /// Hal yang jarang dipakai, supaya halamannya tetap ringkas.
  Future<void> _menu(String key) => openSheet(
        context,
        title: dateText(fromKey(key), 'EEEE, d MMM'),
        child: Builder(builder: (context) {
          final store = StoreScope.of(context), excused = store.map('excused')[key] == true;
          void go(void Function() move) {
            Navigator.of(context).pop();
            move();
          }

          return Rows([
            SwitchItem('Sedang berhalangan (udzur)', sub: 'Salat dan ibadah tidak dihitung, hari beruntun tetap aman.', on: excused, onTap: () => store.setExcused(key, !excused)),
            if (key != store.today) ItemRow('Kembali ke hari ini', onTap: () => go(() => widget.onDate(store.now))),
            ItemRow('Pilih tanggal dari kalender', onTap: () => go(() => widget.open('calendar'))),
          ]);
        }),
      );
}

/// Ringkasan malam: yang selesai hari ini, yang masih tersisa, dan jadwal besok.
class _Night extends StatelessWidget {
  const _Night({required this.done, required this.all});
  final int done, all;
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), today = store.today, tomorrow = addDays(store.now, 1), hidden = store.settings['hideTasks'] == true;
    final tasks = hidden ? const <Item>[] : tasksOn(store.data, today, today), finished = tasks.where(isDone).length, left = [for (final task in tasks) if (!isDone(task)) task];
    final agenda = agendaOn(store.data, tomorrow), next = hidden ? const <Item>[] : [for (final task in openTasks(store.data)) if (task['due'] == dayKey(tomorrow)) task];
    return Notice('Ringkasan hari ini', onClose: () => store.closeToday('nightOn'), children: [
      Text([if (all > 0) '$done dari $all habit selesai', if (finished > 0) '$finished tugas selesai'].join(', ').replaceFirst(RegExp(r'^$'), 'Hari ini santai, tidak ada yang dijadwalkan')),
      if (left.isNotEmpty) ...[
        Text('Belum selesai: ${left.map((task) => task['title']).join(', ')}'),
        Btn('Pindah ke besok', alt: true, onTap: () => store.moveTasks(left, dayKey(tomorrow))),
      ],
      if (agenda.isEmpty && next.isEmpty)
        const Soft('Besok belum ada jadwal.')
      else
        Stacked(gap: 0, [
          Text('Besok', style: strong),
          for (final item in agenda) Text([hoursText(item), item['title'] as String].where((part) => part.isNotEmpty).join(', ')),
          for (final task in next) Text('Tenggat ${task['title']}'),
        ]),
    ]);
  }
}

/// Ajakan mulai lagi dari yang kecil, tanpa menyalahkan.
class _Comeback extends StatelessWidget {
  const _Comeback(this.habit, {required this.day});
  final Item habit;
  final String day;
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), target = (habit['target'] ?? 1) as num, step = (habit['step'] ?? 1) as num, unit = (habit['unit'] ?? '') as String, best = bestStreak(habit, store.data, fromKey(store.today));
    return Notice('Mulai lagi, sedikit saja', onClose: () => store.closeToday('comebackOn'), children: [
      Text('${habit['title']} sempat terlewat beberapa hari, dan itu biasa.${best > 1 ? ' Catatan terbaikmu $best hari beruntun tetap tersimpan.' : ''}'),
      Btn(target > 1 ? 'Mulai dengan $step $unit'.trim() : 'Sudah kulakukan', onTap: () {
        target > 1 ? store.addCount(habit, day, habitCount(habit, store.data, day) + step) : store.toggle(habit['id'] as String, day);
        store.closeToday('comebackOn');
      }),
    ]);
  }
}

/// Pita 7 hari, Senin sampai Minggu. Kotaknya terisi sebanyak habit yang selesai. Geser ke kanan untuk pekan sebelumnya.
class _WeekStrip extends StatefulWidget {
  const _WeekStrip({required this.date, required this.first, required this.onDate});
  final DateTime date;
  final String first; // tanggal habit pertama dibuat
  final void Function(DateTime date) onDate;
  @override
  State<_WeekStrip> createState() => _WeekStripState();
}

class _WeekStripState extends State<_WeekStrip> {
  late final _pages = PageController(initialPage: _back(widget.date));

  static DateTime _monday(DateTime date) => addDays(date, 1 - date.weekday);

  /// Berapa pekan sebelum pekan ini. Dibulatkan supaya pergantian jam tidak berpengaruh.
  int _back(DateTime date) => (_monday(fromKey(StoreScope.read(context).today)).difference(_monday(fromKey(dayKey(date)))).inHours / 168).round();

  @override
  void didUpdateWidget(_WeekStrip old) {
    super.didUpdateWidget(old);
    if (dayKey(old.date) != dayKey(widget.date) && _pages.hasClients) _pages.jumpToPage(_back(widget.date));
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), look = Look.of(context), colors = look.colors, today = fromKey(store.today);
    Widget day(DateTime date) {
      final key = dayKey(date), chosen = key == dayKey(widget.date), can = key.compareTo(store.today) <= 0 && key.compareTo(widget.first) >= 0;
      final rate = can ? dayRate(store.data, date) ?? 0 : 0.0, full = rate == 1;
      return Expanded(
        child: Opacity(
          opacity: can ? 1 : 0.4,
          child: Tap(
            onTap: can ? () => widget.onDate(date) : null,
            checked: chosen,
            radio: true,
            shrink: 1,
            label: '${dateText(date, 'EEEE, d MMM')}${can ? ', ${jsRound(rate * 100)}% selesai' : ''}',
            child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 4, children: [
              Text(dateText(date, 'EEE'), maxLines: 1, softWrap: false, style: type(size: 12 * look.cap, weight: key == store.today ? 750 : 600, height: 1.2, color: key == store.today ? colors.accent : colors.soft)),
              Container(
                width: 40,
                height: 40,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(color: colors.panel, borderRadius: BorderRadius.circular(12)),
                foregroundDecoration: BoxDecoration(border: Border.all(color: chosen ? colors.accent : colors.line, width: chosen ? 2 : 1), borderRadius: BorderRadius.circular(12)),
                child: Stack(fit: StackFit.expand, children: [
                  Align(alignment: Alignment.bottomCenter, child: AnimatedFractionallySizedBox(duration: touch(context, const Duration(milliseconds: 350)), curve: Curves.easeOutCubic, heightFactor: rate.toDouble(), widthFactor: 1, child: ColoredBox(color: full ? colors.accent : Color.lerp(colors.panel, colors.accent, 0.22)!))),
                  Center(child: Text('${date.day}', textScaler: TextScaler.noScaling, style: type(size: 15, weight: 700, height: 1.2, color: full ? colors.onAccent : colors.ink))),
                ]),
              ),
            ]),
          ),
        ),
      );
    }

    return SizedBox(
      height: 64,
      child: PageView.builder(
        controller: _pages,
        physics: const _LightPages(),
        reverse: true, // pekan lama ada di kiri
        itemCount: _back(fromKey(widget.first)) + 1,
        itemBuilder: (context, back) => Row(children: [for (var i = 0; i < 7; i++) day(addDays(_monday(today), i - back * 7))]),
      ),
    );
  }
}

/// Usapan pendek pun sudah memindahkan pekan.
class _LightPages extends PageScrollPhysics {
  const _LightPages({super.parent});
  @override
  _LightPages applyTo(ScrollPhysics? ancestor) => _LightPages(parent: buildParent(ancestor));
  @override
  double get minFlingDistance => 6;
}

/// Satu bagian hari di garis waktu. Ditutup, isinya diringkas menjadi satu baris nama.
class _DayPart extends StatelessWidget {
  const _DayPart({required this.name, required this.habits, required this.day, required this.now, required this.open, required this.onFold});
  final String name, day;
  final List<Item> habits;
  final bool now, open;
  final void Function(bool open) onFold;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors;
    final done = habits.where((habit) => checked(store.log, day, habit['id'])).length, all = done == habits.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
        expanded: open,
        child: Tap(
          onTap: () => onFold(!open),
          shrink: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(spacing: 12, children: [
              SizedBox(width: 20, child: Center(child: now ? PixelIcon('lentera', color: colors.gold) : Container(width: 12, height: 12, decoration: BoxDecoration(color: all ? colors.accent : null, border: Border.all(color: all ? colors.accent : colors.edge, width: 3))))),
              Expanded(child: H2(now ? '$name, sekarang' : name)),
              Soft('$done dari ${habits.length}'),
            ]),
          ),
        ),
      ),
      Container(
        margin: const EdgeInsets.only(left: 8.5),
        padding: const EdgeInsets.only(left: 20.5, bottom: 16),
        decoration: BoxDecoration(border: Border(left: BorderSide(color: colors.line, width: 3))),
        child: Smooth(
          child: open
              ? Stacked(gap: 0, [for (final habit in habits) HabitRow(habit, day: day)])
              : SizedBox(width: double.infinity, child: Text(habits.map((habit) => habit['title']).join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: type(size: 13, color: colors.soft))),
        ),
      ),
    ]);
  }
}

/// Pintu pucat tanpa warna saat berhalangan.
class _Faded extends StatelessWidget {
  const _Faded({required this.on, required this.child});
  final bool on;
  final Widget child;
  static const _gray = [0.2126, 0.7152, 0.0722, 0.0, 0.0];
  @override
  Widget build(BuildContext context) =>
      on ? Opacity(opacity: 0.4, child: ColorFiltered(colorFilter: const ColorFilter.matrix([..._gray, ..._gray, ..._gray, 0, 0, 0, 1, 0]), child: child)) : child;
}

/// Satu habit: kotaknya mencentang, namanya membuka rincian.
class HabitRow extends StatelessWidget {
  const HabitRow(this.habit, {super.key, required this.day});
  final Item habit;
  final String day;
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final title = habit['title'] as String, target = (habit['target'] ?? 1) as num, step = (habit['step'] ?? 1) as num;
    final done = checked(store.log, day, habit['id']), count = habitCount(habit, store.data, day), days = streak(habit, store.data, fromKey(store.today));
    final subs = [if (afterText(habit).isNotEmpty) afterText(habit), if (target > 1) '$count dari $target ${habit['unit'] ?? ''}'.trim(), if (days > 0) '$days hari beruntun'].join(', ');
    return Row(children: [
      CheckBox(title, on: done, onTap: () => store.toggle(habit['id'] as String, day)),
      Expanded(child: ItemRow(title, sub: subs, bold: false, arrow: target <= 1, onTap: () => openHabitDetail(context, habit, day))),
      if (target > 1) ...[const SizedBox(width: 8), StepBtn('+', label: 'Tambah $title $step', onTap: () => store.addCount(habit, day, count + step))],
    ]);
  }
}

/// Ayat acak yang sama sepanjang hari.
class VerseCard extends StatefulWidget {
  const VerseCard(this.date, {super.key, required this.open});
  final DateTime date;
  final Open open;
  @override
  State<VerseCard> createState() => _VerseCardState();
}

class _VerseCardState extends State<VerseCard> {
  (int, int)? _place;
  List<dynamic>? _verse; // arab, latin, arti

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(VerseCard old) {
    super.didUpdateWidget(old);
    _load();
  }

  Future<void> _load() async {
    final place = dailyVerse(widget.date);
    if (place == _place) return;
    _place = place;
    _verse = StoreScope.read(context).library.surahNow(place.$1)?[place.$2 - 1];
    if (_verse != null) return;
    final verses = await StoreScope.read(context).library.surah(place.$1);
    if (mounted && place == _place) setState(() => _verse = verses[place.$2 - 1]);
  }

  @override
  Widget build(BuildContext context) {
    final verse = _verse, place = _place;
    if (verse == null || place == null) return const SizedBox();
    final (surah, ayat) = place;
    return AppCard([
      Head('Ayat hari ini', end: LinkBtn('Buka surahnya', onTap: () => widget.open('read', (mode: 'ayat', surah: surah, ayat: ayat, page: 1, peek: true)))),
      Text(verse[0] as String, textDirection: TextDirection.rtl, locale: const Locale('ar'), style: arabText),
      Text(verse[2] as String),
      Soft(verseName(surah, ayat), small: true),
    ]);
  }
}
