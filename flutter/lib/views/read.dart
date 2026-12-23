import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/quran.dart';
import '../core/quran_index.dart';
import '../forms/read_settings.dart';
import '../forms/verse_sheet.dart';
import '../quran/library.dart';
import '../quran/mushaf_page.dart';
import '../store.dart';
import '../ui/look.dart';
import '../ui/motion.dart';
import '../ui/pixel.dart';
import '../ui/widgets.dart';

/// Halaman baca. Surah panjang disusun seperlunya, jadi ayat yang dituju dijadikan titik awal guliran:
/// ayat sebelumnya tumbuh ke atas dan ayat sesudahnya ke bawah, sehingga letaknya selalu tepat.
class ReadView extends StatefulWidget {
  const ReadView(this.target, {super.key, required this.band, this.failed, required this.open});
  final ReadTarget? target;
  final Widget band;
  final Widget? failed;
  final Open open;
  @override
  State<ReadView> createState() => _ReadViewState();
}

class _ReadViewState extends State<ReadView> {
  late final store = StoreScope.read(context), murottal = store.murottal, library = store.library;
  late final ReadTarget _start = widget.target ?? (mode: 'ayat', surah: 1, ayat: 1, page: 1, peek: false);
  late var mode = _start.mode, surah = _start.surah < 1 ? 1 : _start.surah, ayat = _start.ayat < 1 ? 1 : _start.ayat, page = _start.page;
  late (int, int)? _heard = murottal.playing;

  List<List<dynamic>>? verses, lines; // isi surah, atau baris halaman mushaf
  var _anchor = 1, _turn = 0; // ayat di titik awal guliran, dan nomor tampilan
  var _side = 0; // arah datangnya isi baru
  var _wanted = 0; // hanya hasil muat yang terakhir dipakai
  final _keys = <int, GlobalKey>{};
  final _scroll = ScrollController(keepScrollOffset: false);
  Timer? _rest;
  double _drag = 0;

  @override
  void initState() {
    super.initState();
    murottal.addListener(_follow);
    mode == 'ayat' ? _openSurah(surah, ayat) : _openPage(page, keep: true);
  }

  @override
  void dispose() {
    _rest?.cancel();
    murottal.removeListener(_follow);
    scheduleMicrotask(murottal.stop);
    _scroll.dispose();
    super.dispose();
  }

  void _remember() {
    final last = store.settings['quran']['last'] as Item?;
    if (_start.peek || (last != null && last['surah'] == surah && last['ayat'] == ayat && last['page'] == page)) return;
    final place = <String, dynamic>{'surah': surah, 'ayat': ayat, 'page': page};
    // Isinya bisa langsung siap saat halaman baru disusun, jadi catatannya menunggu sampai selesai digambar.
    WidgetsBinding.instance.addPostFrameCallback((_) => store.change('quran', {'last': place}));
  }

  void _top(int anchor) {
    _anchor = anchor;
    _turn++;
    _keys.clear();
  }

  Future<void> _openSurah(int number, [int verse = 1]) async {
    final turn = ++_wanted, list = library.surahNow(number) ?? await library.surah(number);
    if (!mounted || turn != _wanted) return;
    setState(() {
      _side = verses == null && lines == null ? 0 : (mode == 'ayat' ? (number - surah).sign : -1);
      mode = 'ayat';
      surah = number;
      ayat = verse;
      verses = list;
      page = list[verse - 1][3] as int;
      _top(verse);
    });
    _remember();
  }

  /// keep: ayat yang sedang dipilih tetap diingat jika memang ada di halaman ini.
  Future<void> _openPage(int number, {bool keep = false}) async {
    if (number < 1 || number > pages) return;
    final turn = ++_wanted;
    final list = library.pageNow(number) ?? await library.page(number);
    if (!mounted || turn != _wanted) return;
    // Halaman sebelah disiapkan, supaya membaliknya tidak menunggu.
    for (final near in [number - 1, number + 1]) {
      if (near >= 1 && near <= pages) unawaited(library.page(near));
    }
    final parts = [
      for (final line in list)
        for (final part in line)
          if (part case [final int surah, final int ayat, ...]) (surah, ayat),
    ];
    setState(() {
      _side = verses == null && lines == null ? 0 : (mode == 'halaman' ? (page - number).sign : 1); // mushaf dibuka dari kanan
      mode = 'halaman';
      page = number;
      if (!keep || !parts.contains((surah, ayat))) {
        surah = parts.first.$1;
        ayat = parts.first.$2;
      }
      lines = list;
      _top(1);
    });
    _remember();
  }

  void _change(String next) {
    if (mode == next) return;
    store.change('quran', {'mode': next});
    next == 'ayat' ? _openSurah(surah, ayat) : _openPage(page, keep: true);
  }

  /// Ayat pertama yang masih terlihat di bagian atas layar menjadi posisi bacaan terakhir.
  void _seen() {
    if (!mounted || mode != 'ayat' || verses == null) return;
    final view = context.findRenderObject()!;
    int? first;
    for (final MapEntry(key: number, value: key) in _keys.entries) {
      if (key.currentContext?.findRenderObject() case final RenderBox box when box.hasSize) {
        if (box.localToGlobal(Offset(0, box.size.height), ancestor: view).dy > 90 && (first == null || number < first)) first = number;
      }
    }
    if (first == null || first == ayat) return;
    setState(() {
      ayat = first!;
      page = verses![ayat - 1][3] as int;
    });
    _remember();
  }

  bool _scrolled(ScrollUpdateNotification note) {
    if (note.depth == 0) {
      _rest?.cancel();
      _rest = Timer(const Duration(milliseconds: 250), _seen);
    }
    return false;
  }

  /// Tampilan mengikuti ayat yang sedang diputar.
  Future<void> _follow() async {
    setState(() {});
    final before = _heard, verse = _heard = murottal.playing;
    if (verse == null || before == null || verse == before) return;
    if (mode == 'halaman') {
      final at = (await library.surah(verse.$1))[verse.$2 - 1][3] as int;
      if (mounted && at != page) unawaited(_openPage(at));
    } else if (verse.$1 != surah) {
      unawaited(_openSurah(verse.$1, verse.$2));
    } else if (_keys[verse.$2]?.currentContext case final target?) {
      unawaited(Scrollable.ensureVisible(target, alignment: 0.5, duration: Duration(milliseconds: Look.of(context).motion == 'off' ? 1 : 300), curve: Curves.easeOut));
    } else {
      setState(() {
        _side = 0;
        _top(verse.$2);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), playing = murottal.playing;
    final byVerse = mode == 'ayat' && verses != null;
    Widget box(String key, Widget child) => SliverToBoxAdapter(key: ValueKey(key), child: child);
    return Column(children: [
      Expanded(
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: _scrolled,
          child: Glide(key: ValueKey(_turn), from: _side, child: CustomScrollView(
            controller: _scroll,
            center: ValueKey(byVerse && _anchor > 1 ? 'after' : 'head'),
            slivers: [
              box('head', Column(children: [widget.band, _Page(top: 20, child: _head(context))])),
              if (byVerse) ..._verses(context),
              if (mode == 'ayat' && verses == null) box('wait', const _Page(top: 16, child: Soft('Menyiapkan ayat...'))),
              if (mode == 'halaman' && lines != null) box('sheet', _Page(top: 16, side: 4, child: _sheet(context, lines!))),
              box('foot', _Page(top: 16, bottom: 24, child: _foot(context, store))),
            ],
          )),
        ),
      ),
      // Galatnya tampil di tempat pemutar, karena ujung surah bisa sangat jauh.
      if (playing != null || murottal.error.isNotEmpty) _player(context, playing),
    ]);
  }

  Widget _head(BuildContext context) {
    final title = mode == 'ayat' ? surahName(surah) : 'Halaman $page', item = surahs[surah - 1];
    return Stacked([
      ?widget.failed,
      Row(spacing: 12, children: [
        StepBtn('‹', label: "Kembali ke Al-Qur'an", onPage: true, onTap: () => widget.open('quran')),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [H1(title), Soft(mode == 'ayat' ? '${item.arti}, ${item.count} ayat' : '${item.latin}, juz ${juzOf(surah, ayat)}')])),
        StepBtn('', icon: 'roda', label: 'Tampilan dan qari', onPage: true, onTap: () => openReadSettings(context)),
      ]),
      Segment(const [('ayat', 'Per ayat'), ('halaman', 'Per halaman')], value: mode, onPage: true, onPick: _change),
    ]);
  }

  // --- Per ayat ---

  List<Widget> _verses(BuildContext context) {
    final colors = Look.of(context).colors, line = BorderSide(color: colors.line), count = verses!.length;
    const round = Radius.circular(16);
    final side = 16 + ((MediaQuery.sizeOf(context).width - _wide) / 2).clamp(0.0, double.infinity);
    // Satu kartu yang terbagi dua di titik awal guliran.
    Widget part(String key, {required bool first, required bool last, required int length, required int Function(int index) number}) => SliverPadding(
          key: ValueKey(key),
          padding: EdgeInsets.fromLTRB(side, first ? 16 : 0, side, 0),
          sliver: DecoratedSliver(
            decoration: BoxDecoration(
              color: colors.panel,
              border: Border(left: line, right: line, top: first ? line : BorderSide.none, bottom: last ? line : BorderSide.none),
              borderRadius: BorderRadius.vertical(top: first ? round : Radius.zero, bottom: last ? round : Radius.zero),
            ),
            sliver: SliverPadding(
              padding: EdgeInsets.fromLTRB(9, first ? 5 : 0, 9, last ? 5 : 0),
              sliver: SliverList.builder(itemCount: length, itemBuilder: (context, i) => _verse(context, number(i))),
            ),
          ),
        );
    return [
      // Sebelum titik awal urutannya terbalik: yang pertama paling dekat dengan titik awal.
      if (_anchor > 1) part('before', first: true, last: false, length: _anchor - 1, number: (i) => _anchor - 1 - i),
      part('after', first: _anchor == 1, last: true, length: count - _anchor + 1, number: (i) => _anchor + i),
    ];
  }

  Widget _verse(BuildContext context, int number) {
    final colors = Look.of(context).colors, quran = store.settings['quran'] as Item, verse = verses![number - 1];
    final style = arabText.copyWith(fontSize: (quran['size'] as num).toDouble()), on = murottal.playing == (surah, number);
    final marked = store.list('marks').any((item) => item['id'] == '$surah:$number');
    return Column(key: _keys.putIfAbsent(number, GlobalKey.new), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (number == 1 && surah != 1 && surah != 9)
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
          child: Text('بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ', textAlign: TextAlign.center, textDirection: TextDirection.rtl, locale: const Locale('ar'), style: style),
        ),
      if (number > 1) const Line(),
      Tap(
        onTap: () => openVerse(context, surah, number),
        shrink: 1,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 4),
          decoration: BoxDecoration(color: on ? colors.tint : null, borderRadius: BorderRadius.circular(12)),
          child: Stacked(gap: 10, [
            Text.rich(
              TextSpan(text: '${verse[0]} ', children: [TextSpan(text: '﴿${arabic(number)}﴾', style: TextStyle(color: colors.tones[4]))]),
              textDirection: TextDirection.rtl,
              locale: const Locale('ar'),
              style: style,
            ),
            if (quran['latin'] == true) Soft(verse[1] as String),
            if (quran['arti'] == true) Text(verse[2] as String),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(spacing: 8, children: [
                if (marked) PixelIcon('simpanan', size: 18, color: colors.accent),
                Text('Ayat $number', style: type(size: 13, weight: 650, color: colors.accent)),
              ]),
            ),
          ]),
        ),
      ),
    ]);
  }

  // --- Per halaman ---

  /// Mushaf dibaca dari kanan, jadi halaman berikutnya ditarik dari kiri ke kanan.
  Widget _sheet(BuildContext context, List<List<dynamic>> lines) {
    final colors = Look.of(context).colors;
    return GestureDetector(
      onHorizontalDragStart: (_) => _drag = 0,
      onHorizontalDragUpdate: (move) => _drag += move.delta.dx,
      onHorizontalDragEnd: (_) {
        if (_drag.abs() > 60) _openPage(page + (_drag > 0 ? 1 : -1));
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 500),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        decoration: BoxDecoration(color: colors.panel, border: Border.all(color: colors.line), borderRadius: BorderRadius.circular(16)),
        child: MushafPage(page: page, lines: lines, active: murottal.playing, onVerse: (surah, ayat) => openVerse(context, surah, ayat)),
      ),
    );
  }

  // --- Bagian bawah ---

  Widget _foot(BuildContext context, Store store) {
    final khatam = store.khatam, read = khatam == null ? pages : khatamState(khatam, store.today).page;
    return Stacked([
      if (mode == 'ayat')
        Columns([
          Btn('‹ ${surah > 1 ? surahName(surah - 1) : 'Awal'}', alt: true, onPage: true, onTap: surah == 1 ? null : () => _openSurah(surah - 1)),
          Btn('${surah < 114 ? surahName(surah + 1) : 'Akhir'} ›', alt: true, onPage: true, onTap: surah == 114 ? null : () => _openSurah(surah + 1)),
        ])
      else ...[
        Columns([
          Btn('‹ Berikutnya', alt: true, onPage: true, onTap: page == pages ? null : () => _openPage(page + 1)),
          Btn('Sebelumnya ›', alt: true, onPage: true, onTap: page == 1 ? null : () => _openPage(page - 1)),
        ]),
        if (page > read) Btn('Sudah dibaca sampai halaman $page', onTap: () => store.readTo(page)),
      ],
      if (murottal.playing == null)
        Btn('Putar murottal dari ayat $ayat', alt: true, onPage: true, onTap: () => murottal.play(store.settings['quran']['qari'] as String, surah, ayat)),
    ]);
  }

  Widget _player(BuildContext context, (int, int)? verse) {
    final colors = Look.of(context).colors;
    return Center(
      heightFactor: 1,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 528),
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        decoration: BoxDecoration(
          color: colors.card,
          border: Border.all(color: colors.line),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [BoxShadow(color: Color(0x38080B24), offset: Offset(0, 4), blurRadius: 16)],
        ),
        child: Row(spacing: 8, children: [
          Expanded(child: verse == null ? Problem(murottal.error) : Text('${surahName(verse.$1)} ayat ${verse.$2}', style: strong)),
          if (verse != null) StepBtn('', icon: murottal.paused ? 'putar' : 'jeda', label: murottal.paused ? 'Lanjutkan' : 'Jeda', main: true, onTap: murottal.toggle),
          StepBtn('×', label: verse == null ? 'Tutup' : 'Hentikan murottal', onTap: murottal.stop),
        ]),
      ),
    );
  }
}

const _wide = 560.0;

/// Isi selebar halaman lain: paling lebar 560 dengan tepi 16.
class _Page extends StatelessWidget {
  const _Page({required this.child, this.top = 0, this.bottom = 0, this.side = 16});
  final Widget child;
  final double top, bottom, side;
  @override
  Widget build(BuildContext context) => Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _wide),
          child: Padding(padding: EdgeInsets.fromLTRB(side, top, side, bottom), child: child),
        ),
      );
}
