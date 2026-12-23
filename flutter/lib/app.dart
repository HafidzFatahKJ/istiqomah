import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/logic.dart';
import 'core/reward.dart';
import 'core/text.dart';
import 'forms/agenda_form.dart';
import 'forms/pnl_form.dart';
import 'forms/task_form.dart';
import 'forms/tx_form.dart';
import 'quran/library.dart';
import 'store.dart';
import 'ui/cheer.dart';
import 'ui/look.dart';
import 'ui/motion.dart';
import 'ui/opening.dart';
import 'ui/page.dart';
import 'ui/pixel.dart';
import 'ui/sky.dart';
import 'ui/widgets.dart';
import 'views/about.dart';
import 'views/bacaan.dart';
import 'views/backup.dart';
import 'views/calendar.dart';
import 'views/categories.dart';
import 'views/dzikir.dart';
import 'views/hafalan.dart';
import 'views/habits.dart';
import 'views/journal.dart';
import 'views/money.dart';
import 'views/more.dart';
import 'views/plan.dart';
import 'views/pnl.dart';
import 'views/qibla.dart';
import 'views/quran.dart';
import 'views/read.dart';
import 'views/recap.dart';
import 'views/setup.dart';
import 'views/sounds.dart';
import 'views/tasks.dart';
import 'views/today.dart';
import 'views/tx.dart';
import 'views/week.dart';
import 'views/worship.dart';

const _tabs = [('today', 'Hari ini', 'pintu'), ('worship', 'Ibadah', 'kubah'), ('money', 'Keuangan', 'dompet'), ('tasks', 'Jadwal', 'kalender'), ('more', 'Lainnya', 'menu')];
// Halaman di dalam menu lain. Tombol kembali dan geseran ke kanan menuju induknya.
const _parent = {'qibla': 'worship', 'quran': 'worship', 'read': 'quran', 'dzikir': 'worship', 'hafalan': 'worship', 'bacaan': 'worship', 'journal': 'more', 'tx': 'money', 'pnl': 'money', 'plan': 'money', 'limits': 'plan', 'goals': 'plan', 'debts': 'plan', 'alms': 'plan', 'zakat': 'plan', 'days': 'tasks', 'calendar': 'tasks', 'recap': 'more', 'week': 'recap', 'progress': 'recap', 'badges': 'recap', 'habits': 'more', 'categories': 'habits', 'about': 'more', 'sounds': 'more', 'backup': 'more'};

class IstiqomahApp extends StatelessWidget {
  const IstiqomahApp(this.store, {super.key});
  final Store store;

  @override
  Widget build(BuildContext context) => StoreScope(
        store: store,
        child: Builder(builder: (context) {
          final settings = StoreScope.of(context).settings, media = MediaQuery.of(context);
          final colors = switch (settings['theme']) {
            'light' => Palette.light,
            'dark' => Palette.dark,
            'phone' => media.platformBrightness == Brightness.dark ? Palette.dark : Palette.light,
            _ => Palette.skies[StoreScope.of(context).sky]!,
          };
          final dark = colors.night;
          // Pengaturan HP untuk mengurangi gerak selalu diikuti kecuali pengguna memilih Lengkap.
          final motion = settings['motion'] == 'full'
              ? 'full'
              : media.disableAnimations
                  ? 'off'
                  : (store.small || settings['motion'] == 'light' ? 'light' : 'full');
          return Look(
            colors: colors,
            motion: motion,
            zoom: media.textScaler.scale(20) / 20,
            child: MaterialApp(
              title: 'Istiqomah',
              debugShowCheckedModeBanner: false,
              themeAnimationStyle: AnimationStyle.noAnimation, // warna lain berganti seketika, jadi tulisan harus ikut
              localizationsDelegates: const [_IndonesianLabels.delegate],
              theme: ThemeData(
                brightness: dark ? Brightness.dark : Brightness.light,
                fontFamily: 'Jakarta',
                scaffoldBackgroundColor: colors.page,
                colorScheme: ColorScheme.fromSeed(seedColor: colors.accent, brightness: dark ? Brightness.dark : Brightness.light).copyWith(primary: colors.accent, onPrimary: colors.onAccent, surface: colors.card, surfaceContainerHigh: colors.card, surfaceContainerHighest: colors.bg, onSurface: colors.ink, onSurfaceVariant: colors.soft, outlineVariant: colors.line),
                textTheme: TextTheme(bodyMedium: baseText.copyWith(color: colors.ink)),
                textSelectionTheme: TextSelectionThemeData(cursorColor: colors.accent, selectionHandleColor: colors.accent, selectionColor: colors.accent.withValues(alpha: 0.3)),
              ),
              home: Opening(sky: StoreScope.of(context).sky, child: const Shell()),
            ),
          );
        }),
      );
}

/// Menu salin, tempel, dan pemilih tanggal dalam bahasa Indonesia.
class _IndonesianLabels extends DefaultMaterialLocalizations {
  const _IndonesianLabels();
  static const LocalizationsDelegate<MaterialLocalizations> delegate = _LabelsDelegate();
  @override
  String get copyButtonLabel => 'Salin';
  @override
  String get cutButtonLabel => 'Potong';
  @override
  String get pasteButtonLabel => 'Tempel';
  @override
  String get selectAllButtonLabel => 'Pilih semua';
  @override
  String get shareButtonLabel => 'Bagikan';
  @override
  String get lookUpButtonLabel => 'Cari arti';
  @override
  String get searchWebButtonLabel => 'Cari di web';
  @override
  String get modalBarrierDismissLabel => 'Tutup';
  @override
  List<String> get narrowWeekdays => const ['M', 'S', 'S', 'R', 'K', 'J', 'S']; // mulai dari Minggu
  @override
  int get firstDayOfWeekIndex => 1;
  @override
  String formatMonthYear(DateTime date) => dateText(date, 'MMMM y');
  @override
  String formatMediumDate(DateTime date) => dateText(date, 'EEE, d MMM');
  @override
  String formatShortDate(DateTime date) => dateText(date, 'd MMM y');
  @override
  String formatFullDate(DateTime date) => dateText(date, 'EEEE, d MMMM y');
  @override
  String get previousMonthTooltip => 'Bulan sebelumnya';
  @override
  String get nextMonthTooltip => 'Bulan berikutnya';
  @override
  String get selectYearSemanticsLabel => 'Pilih tahun';
  @override
  String get selectedDateLabel => 'Dipilih';
  @override
  String get currentDateLabel => 'Hari ini';
}

class _LabelsDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const _LabelsDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<MaterialLocalizations> load(Locale locale) => SynchronousFuture(const _IndonesianLabels());
  @override
  bool shouldReload(_LabelsDelegate old) => false;
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  late final store = StoreScope.read(context);
  late DateTime date = store.now; // tanggal yang sedang dilihat di tab Hari ini
  var tab = 'today';
  ReadTarget? _place; // ayat yang akan dibuka di halaman baca
  Timer? _clock;
  var _visit = 0; // bertambah setiap halaman dibuka, jadi halaman baru tidak memakai keadaan yang lama
  var _turn = Turn.fade;
  final _spots = <String, double>{}; // gulungan terakhir setiap halaman, dipakai saat kembali

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clock = Timer.periodic(const Duration(seconds: 30), (_) => _refresh());
    if (store.locked) unawaited(store.unlock());
    unawaited(store.start().then((_) => _follow()));
  }

  /// Pengingat yang diketuk bisa meminta halaman tertentu, misalnya Al-Ma'tsurat.
  Future<void> _follow() async {
    final page = await store.phone.page().catchError((_) => '');
    if (page.isEmpty || !mounted || store.settings['onboarded'] != true) return;
    // Tombol tambah di widget membuka isian baru di atas halaman Jadwal.
    final add = page == 'tambah';
    _open(add ? 'tasks' : page);
    if (add && !store.locked) unawaited(_noTasks ? openAgenda(context, {'date': store.today}) : openTask(context));
  }

  @override
  void dispose() {
    _clock?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      store.guard(visible: true);
      unawaited(_follow());
      _refresh();
      _clock ??= Timer.periodic(const Duration(seconds: 30), (_) => _refresh());
    } else if (state == AppLifecycleState.hidden) {
      store.guard(visible: false);
      _clock?.cancel();
      _clock = null;
      unawaited(store.flush());
    }
  }

  /// Setelah lewat tengah malam, tampilan ikut pindah ke hari baru.
  void _refresh() {
    final followed = dayKey(date) == store.today;
    store.tick();
    if (followed) setState(() => date = store.now);
    unawaited(store.sync());
    store.refreshReminders();
  }

  static bool _under(String? page, String top) => page != null && (_parent[page] == top || _under(_parent[page], top));
  static String _root(String page) => switch (_parent[page]) { final up? => _root(up), _ => page };

  /// Arah perpindahan: masuk lebih dalam, kembali, atau ke tab di kiri dan kanan.
  Turn _way(String page) {
    if (page == tab || (_siblings(page) && _siblings(tab) && _root(page) == _root(tab))) return Turn.fade;
    if (_under(tab, page)) return Turn.back;
    if (_root(page) == _root(tab)) return Turn.into;
    int place(String page) => _tabs.indexWhere((item) => item.$1 == _root(page));
    return place(page) < place(tab) ? Turn.left : Turn.right;
  }

  /// Halaman yang berganti lewat pilihan di bawah judul, misalnya Ringkasan dan Riwayat.
  static bool _siblings(String page) => const ['money', 'tx', 'pnl', 'plan', 'tasks', 'days', 'calendar'].contains(page);

  var _asked = 0;

  /// Isi yang panjang disiapkan dulu, supaya halamannya sudah lengkap saat mulai bergeser.
  void _open(String page, [Object? target]) {
    final asked = ++_asked, library = store.library;
    final load = switch (page) {
      'read' when target is ReadTarget && target.mode == 'halaman' => library.pageNow(target.page) == null ? library.page(target.page) : null,
      'read' when target is ReadTarget => library.surahNow(target.surah) == null ? library.surah(target.surah) : null,
      'dzikir' => library.dzikirNow() == null ? library.dzikir() : null,
      'bacaan' => library.bacaanNow() == null ? library.bacaan() : null,
      _ => null,
    };
    if (load == null) return _go(page, target);
    unawaited(load.then((_) {}, onError: (_) {}).then((_) {
      if (mounted && asked == _asked) _go(page, target);
    }));
  }

  void _go(String page, [Object? target]) => setState(() {
        final next = page == 'tasks' && _noTasks ? 'days' : page;
        _turn = _way(next);
        if (_turn != Turn.back) {
          _spots.remove(next);
          if (next == 'quran') quranPart = 'surah';
        }
        _visit++;
        tab = next;
        _place = target is ReadTarget ? target : null;
        date = target is DateTime ? target : store.now;
      });

  bool get _noTasks => store.settings['hideTasks'] == true;

  /// Tombol kembali: ke induk halaman, lalu ke Hari ini.
  void _back() => _open(tab == 'days' && _noTasks ? 'today' : _parent[tab] ?? 'today');

  Widget _page(String tab) => switch (tab) {
        'today' => TodayView(date: date, onDate: (value) => setState(() => date = value), open: _open),
        'worship' => WorshipView(open: _open),
        'quran' => QuranView(open: _open),
        'dzikir' => DzikirView(open: _open),
        'hafalan' => HafalanView(open: _open),
        'bacaan' => BacaanView(open: _open),
        'qibla' => QiblaView(open: _open),
        'money' => MoneyView(open: _open),
        'tx' => TxView(open: _open),
        'pnl' => PnlView(open: _open),
        'plan' => PlanView(open: _open),
        'limits' || 'goals' || 'debts' || 'alms' || 'zakat' => PlanPage(tab, open: _open),
        'tasks' => TasksView(open: _open),
        'days' => DaysView(open: _open),
        'calendar' => CalendarView(open: _open),
        'recap' => RecapView(open: _open),
        'progress' => ProgressView(open: _open),
        'badges' => BadgesView(open: _open),
        'week' => WeekView(open: _open),
        'more' => MoreView(open: _open),
        'habits' => HabitsView(open: _open),
        'categories' => CategoriesView(open: _open),
        'sounds' => SoundsView(open: _open),
        'about' => AboutView(open: _open),
        'journal' => JournalView(open: _open),
        'backup' => BackupView(open: _open),
        _ => throw StateError('Layar tidak dikenal: $tab'),
      };

  /// Satu halaman lengkap dengan hiasan atasnya. Halaman berikutnya bisa dibuat lebih dulu untuk diintip saat digeser.
  Widget _frame(String tab, {required bool ready, required bool room, required bool short}) {
    final colors = Look.of(context).colors, safe = MediaQuery.viewPaddingOf(context);
    final band = Opacity(opacity: colors.night ? 0.5 : 1, child: const SizedBox(height: 12, width: double.infinity, child: PixelArt('tile', repeat: ImageRepeat.repeatX, fit: BoxFit.none, scale: 16 / 12)));
    final failed = store.saveFailed ? const AppCard([Problem('Perubahan gagal disimpan. Kosongkan sedikit penyimpanan HP, lalu coba lagi.')]) : null;
    return ColoredBox(
      color: colors.page,
      child: Column(children: [
        Container(height: safe.top, color: tab == 'today' || !ready ? Palette.skies[store.sky]!.sky : colors.sky),
        Expanded(
          // Halaman baca menggulir sendiri, karena surah panjang hanya disusun seperlunya.
          child: ready && tab == 'read'
              ? ReadView(_place, band: band, failed: failed, open: _open)
              : _Scroll(
                  start: _spots[tab] ?? 0,
                  onMove: (spot) => _spots[tab] = spot,
                  child: Column(children: [
                    if (tab == 'today')
                      ClipRect(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          heightFactor: short ? 0.65 : 1,
                          child: SkyScene(sky: store.sky, lively: Look.of(context).full, stage: mosqueStage(store.data), lit: ready && dayRate(store.data, store.now) == 1),
                        ),
                      )
                    else
                      band,
                    Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: !ready ? 560 : (_narrow.contains(tab) ? 680 : _widest)),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(16, 20, 16, (room ? 88 : 24) + (ready ? 0 : safe.bottom)),
                          child: Stacked([?failed, ready ? _page(tab) : SetupView(open: _open)]),
                        ),
                      ),
                    ),
                  ]),
                ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), look = Look.of(context), settings = store.settings;
    final ready = settings['onboarded'] == true, safe = MediaQuery.viewPaddingOf(context), size = MediaQuery.sizeOf(context);
    // Layar lebar atau HP yang direbahkan: menunya di kiri, supaya tinggi layarnya dipakai isi.
    final short = size.height < 480, rail = ready && (size.width >= 840 || (short && size.width >= 600));
    // Tombol tambah selalu di tempat yang sama di semua tab Keuangan dan Jadwal.
    final add = !ready
        ? null
        : switch (tab) {
            'money' || 'tx' || 'plan' => store.openWallets.isEmpty ? null : Btn('Catat uang', key: const ValueKey('uang'), onTap: () => openTx(context, {'type': 'out'})),
            'pnl' => Btn('Catat PnL', key: const ValueKey('pnl'), onTap: () => openPnl(context, store.today)),
            'tasks' => store.tasks.isEmpty ? null : Btn('Tugas baru', key: const ValueKey('tugas'), onTap: () => openTask(context)),
            'days' || 'calendar' => Btn('Jadwal baru', key: const ValueKey('jadwal'), onTap: () => openAgenda(context, {'date': store.today})),
            _ => null,
          };
    // Tanpa gerak, kabar baiknya cukup sebagai pesan singkat.
    if (store.cheer case final cheer? when !look.full) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (store.cheer == null) return;
        store.endCheer();
        if (store.toast?.undo == null) store.offerUndo('${cheer.title}. ${cheer.text}');
      });
    }
    final parent = _siblings(tab) ? null : _parent[tab];
    final menu = _Menu(
      tabs: [for (final item in _tabs) if (item.$1 != 'money' || settings['hideMoney'] != true) item],
      root: _root(tab), // tombol menu yang menyala
      side: rail,
      onOpen: _open,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Ikon terang di atas pita gelap, dan tombol bawah mengikuti tema.
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: look.dark ? Brightness.light : Brightness.dark,
      ),
      child: store.locked
          ? _Locked(onOpen: store.unlock)
          : PopScope(
              canPop: tab == 'today',
              onPopInvokedWithResult: (popped, _) {
                if (!popped) _back();
              },
              child: Stack(fit: StackFit.expand, children: [
                Scaffold(
                body: Padding(
                  padding: EdgeInsets.only(left: safe.left, right: safe.right),
                  child: Row(children: [
                    if (rail) menu,
                    Expanded(
                      key: const ValueKey('isi'),
                      child: Stack(children: [
                        Positioned.fill(
                          child: Pages(
                            id: '$_visit $ready',
                            turn: _turn,
                            behind: !ready || parent == null ? null : () => ('${_visit + 1} $ready', _frame(parent, ready: ready, room: false, short: short)),
                            onBack: _back,
                            build: _frame(tab, ready: ready, room: add != null, short: short),
                          ),
                        ),
                        Positioned.fill(
                          child: LayoutBuilder(
                            builder: (context, box) => Stack(children: [
                              AnimatedPositioned(
                                duration: touch(context),
                                curve: Curves.easeOutCubic,
                                right: 16 + ((box.maxWidth - _widest) / 2).clamp(0.0, double.infinity),
                                bottom: store.toast == null ? 16 : 84, // naik saat ada pesan
                                child: AnimatedSwitcher(
                                  duration: touch(context),
                                  transitionBuilder: (child, time) => ScaleTransition(scale: Tween(begin: 0.8, end: 1.0).animate(time), child: FadeTransition(opacity: time, child: child)),
                                  child: add == null
                                      ? const SizedBox()
                                      : DecoratedBox(
                                          key: add.key,
                                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Color(0x38080B24), offset: Offset(0, 4), blurRadius: 16)]),
                                          child: add,
                                        ),
                                ),
                              ),
                              Positioned(left: 12, right: 12, bottom: 12 + (ready ? 0 : safe.bottom), child: ToastSlot(store.toast)),
                            ]),
                          ),
                        ),
                      ]),
                    ),
                  ]),
                ),
                bottomNavigationBar: ready && !rail ? menu : null,
              ),
                if (store.cheer != null && look.full) CheerScene(store.cheer!, onDone: store.endCheer),
              ]),
            ),
    );
  }
}

const _widest = 1240.0; // lebar isi paling besar
const _narrow = ['read', 'bacaan', 'dzikir', 'hafalan', 'qibla', 'week', 'limits', 'goals', 'debts', 'alms', 'zakat']; // tersusun satu kolom

/// Gulungan satu halaman, yang tempat terakhirnya diingat.
class _Scroll extends StatefulWidget {
  const _Scroll({required this.start, required this.onMove, required this.child});
  final double start;
  final void Function(double spot) onMove;
  final Widget child;
  @override
  State<_Scroll> createState() => _ScrollState();
}

class _ScrollState extends State<_Scroll> {
  late final _scroll = ScrollController(initialScrollOffset: widget.start);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => widget.onMove(_scroll.offset));
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(controller: _scroll, child: widget.child);
}

/// Menu di bawah, atau di kiri pada layar lebar. Penandanya meluncur ke tab yang dipilih.
class _Menu extends StatelessWidget {
  const _Menu({required this.tabs, required this.root, required this.side, required this.onOpen});
  final List<(String, String, String)> tabs;
  final String root;
  final bool side;
  final Open onOpen;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), colors = look.colors, safe = MediaQuery.viewPaddingOf(context), index = tabs.indexWhere((item) => item.$1 == root), spot = tabs.length < 2 ? 0.0 : index * 2 / (tabs.length - 1) - 1;
    Widget item(String id, String name, String icon) => Tap(
          onTap: () => onOpen(id),
          checked: root == id,
          radio: true,
          radius: 14,
          shrink: 1,
          child: Container(
            constraints: BoxConstraints(minHeight: 58, maxHeight: side ? 58 : double.infinity),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, spacing: 4, children: [
              LiveIcon(icon, on: root == id, size: 22, color: root == id ? colors.accent : colors.soft),
              FittedBox(fit: BoxFit.scaleDown, child: Text(name, maxLines: 1, style: type(size: 11.5 * look.cap, weight: root == id ? 750 : 600, height: 1.2, color: root == id ? colors.accent : colors.soft))),
            ]),
          ),
        );
    final marker = Positioned.fill(
      child: AnimatedAlign(
        duration: touch(context, calm),
        curve: Curves.easeOutCubic,
        alignment: side ? Alignment(0, spot) : Alignment(spot, 0),
        child: FractionallySizedBox(
          widthFactor: side ? 1 : 1 / tabs.length,
          heightFactor: side ? 1 / tabs.length : 1,
          child: DecoratedBox(decoration: BoxDecoration(color: index < 0 ? null : colors.tint, borderRadius: BorderRadius.circular(14))),
        ),
      ),
    );
    if (side) {
      return Container(
        width: 88,
        decoration: BoxDecoration(color: colors.card, border: Border(right: BorderSide(color: colors.line))),
        padding: EdgeInsets.fromLTRB(4, safe.top + 4, 4, safe.bottom + 4),
        child: Center(
          child: SingleChildScrollView(
            child: Stack(children: [marker, Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final (id, name, icon) in tabs) item(id, name, icon)])]),
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(color: colors.card, border: Border(top: BorderSide(color: colors.line))),
      padding: EdgeInsets.fromLTRB(4, 4, 4, 4 + safe.bottom),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Stack(children: [marker, Row(children: [for (final (id, name, icon) in tabs) Expanded(child: item(id, name, icon))])]),
        ),
      ),
    );
  }
}

class _Locked extends StatelessWidget {
  const _Locked({required this.onOpen});
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 12, children: [
              PixelIcon('kunci', size: 56, color: Look.of(context).colors.accent),
              const H1('Istiqomah terkunci'),
              const Soft('Gunakan sidik jari, wajah, atau kunci layar HP.', align: TextAlign.center),
              Btn('Buka', onTap: onOpen),
            ]),
          ),
        ),
      );
}
