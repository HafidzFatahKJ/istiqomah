import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/online.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/motion.dart';
import '../ui/widgets.dart';

const _salatNames = {'subuh': 'Subuh', 'dzuhur': 'Dzuhur', 'ashar': 'Ashar', 'maghrib': 'Maghrib', 'isya': 'Isya'};
const _phrases = [('سُبْحَانَ اللهِ', 'Subhanallah'), ('الْحَمْدُ لِلَّهِ', 'Alhamdulillah'), ('اللهُ أَكْبَرُ', 'Allahu akbar'), ('لَا إِلَهَ إِلَّا اللهُ', 'La ilaha illallah'), ('أَسْتَغْفِرُ اللهَ', 'Astaghfirullah')];

const _kinds = [('tasbih', 'Tasbih'), ('pagi', 'Pagi'), ('petang', 'Petang'), ('salat', 'Usai salat')];

class DzikirView extends StatefulWidget {
  const DzikirView({super.key, required this.open});
  final Open open;
  @override
  State<DzikirView> createState() => _DzikirViewState();
}

class _DzikirViewState extends State<DzikirView> {
  late final store = StoreScope.read(context);
  late var part = switch (store.now.hour) { >= 3 && < 10 => 'pagi', >= 15 && < 19 => 'petang', _ => 'salat' };
  var _from = 0;
  late Item? all = store.library.dzikirNow();

  /// Salat yang terakhir lewat waktunya. Tanpa jadwal, ditebak dari jam.
  late var salat = switch (nextSalat(store.schedule, store.now)) {
    final next? => salatTimes[(salatTimes.indexOf(next.id) + 4) % 5],
    null => skyAt(store.now),
  };

  @override
  void initState() {
    super.initState();
    if (all != null) return;
    store.library.dzikir().then((value) {
      if (mounted) setState(() => all = value);
    });
  }

  void _pick(String value) {
    int at(String id) => _kinds.indexWhere((kind) => kind.$1 == id);
    setState(() {
      _from = (at(value) - at(part)).sign;
      part = value;
    });
    Scrollable.of(context).position.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    StoreScope.of(context);
    return Stacked([
      BackHead('Dzikir', parent: 'Ibadah', onBack: () => widget.open('worship')),
      Segment(_kinds, value: part, onPage: true, onPick: _pick),
      Glide(key: ValueKey(part), from: _from, child: Stacked([if (part == 'tasbih') ..._tasbih(context) else if (all != null) ..._readings(context)])),
    ]);
  }

  List<Widget> _tasbih(BuildContext context) {
    final look = Look.of(context), colors = look.colors, tasbih = store.settings['tasbih'] as Item;
    final count = tasbih['count'] as int, target = tasbih['target'] as int;
    final (arab, latin) = _phrases[tasbih['text'] as int];
    final round = count ~/ target, shown = count > 0 && count % target == 0 ? target : count % target;
    return [
      Tap(
        label: 'Tambah hitungan $latin, sekarang $count',
        radius: 16,
        shrink: 1,
        onTap: () {
          store.change('tasbih', {'count': count + 1});
          store.buzz((count + 1) % target == 0 ? 250 : 15);
        },
        child: AppCard(border: colors.accent, [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(spacing: 4, children: [
              Text(arab, textAlign: TextAlign.center, textDirection: TextDirection.rtl, locale: const Locale('ar'), style: arabText.copyWith(fontSize: 34, height: 1.8)),
              Text(latin),
              Text('$shown', style: type(size: 72 * look.cap, weight: 750, height: 1.15)),
              Soft('dari $target${round > 0 ? ', sudah $round putaran' : ''}', align: TextAlign.center),
              const Soft('Ketuk di mana saja pada kotak ini', small: true, align: TextAlign.center),
            ]),
          ),
        ]),
      ),
      AppCard([
        Rows([PickRow('Target', [for (final value in const [33, 99, 100, 1000]) (value, '$value kali')], value: target, onPick: (value) => store.change('tasbih', {'target': value, 'count': 0}))]),
        Btn('Ulang dari 0', alt: true, onTap: count == 0 ? null : () => store.change('tasbih', {'count': 0})),
      ]),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (i, (_, name)) in _phrases.indexed) AppChip(name, on: tasbih['text'] == i, onPage: true, onTap: () => store.change('tasbih', {'text': i, 'count': 0})),
      ]),
    ];
  }

  List<Widget> _readings(BuildContext context) {
    final colors = Look.of(context).colors, counts = store.dzikirCounts, set = store.settings['matsurat'] as String? ?? 'sughro';
    final key = part == 'salat' ? 'salat-$salat' : '$set-$part';
    final all = (this.all![part == 'salat' ? 'salat' : key] as List).cast<Item>();
    // Bacaan khusus waktu tertentu (misalnya hanya Subuh dan Maghrib) disembunyikan di salat lain.
    final shown = [for (final (i, item) in all.indexed) if ((item['only'] as List?)?.contains(salat) ?? true) i];
    int target(int i) => ((all[i]['counts'] as Map?)?[salat] ?? all[i]['count']) as int;
    int read(int i) => ((counts['$key-$i'] ?? 0) as int).clamp(0, target(i));
    bool full(int i) => read(i) >= target(i);
    final done = shown.where(full).length;
    final name = part == 'salat' ? 'Wirid setelah ${_salatNames[salat]}' : "Al-Ma'tsurat ${set == 'kubro' ? 'Kubro' : 'Sughro'} $part";

    void add(int i) {
      final next = read(i) + 1, finished = next >= target(i);
      store.countDzikir('$key-$i', next);
      store.buzz(finished ? 120 : 15);
      if (finished && done + 1 == shown.length && part != 'salat') store.finishHabit('Dzikir $part');
    }

    void restart() => store.change('dzikir', {
          'counts': <String, dynamic>{
            for (final MapEntry(key: id, :value) in counts.entries)
              if (!id.startsWith('$key-')) id: value,
          },
        });

    return [
      Wrap(spacing: 8, runSpacing: 8, children: [
        if (part == 'salat')
          for (final MapEntry(key: id, value: label) in _salatNames.entries) AppChip(label, on: salat == id, onPage: true, onTap: () => setState(() => salat = id))
        else
          for (final (id, label) in const [('sughro', 'Sughro'), ('kubro', 'Kubro')]) AppChip(label, on: set == id, onPage: true, onTap: () => store.set('matsurat', id)),
      ]),
      AppCard([
        Head(done == shown.length ? 'Alhamdulillah, selesai' : name, end: Text('$done dari ${shown.length}', style: strong)),
        Bar(done / shown.length),
      ]),
      Gradual(key: ValueKey(key), count: shown.length, step: 2, tall: 420, between: const SizedBox(height: 16), item: (at) => switch (shown[at]) { final i => Stacked([
        if (all[i]['head'] != null) H2(all[i]['head'] as String, size: 20),
        AppCard(key: ValueKey('$key-$i'), inside: true, border: full(i) ? colors.accent : null, [
          H2(all[i]['title'] as String),
          if (all[i]['note'] != null) Soft(all[i]['note'] as String, small: true),
          Text(all[i]['arab'] as String, textDirection: TextDirection.rtl, locale: const Locale('ar'), style: arabText),
          Soft(all[i]['latin'] as String),
          Text(all[i]['arti'] as String),
          Fold(
            arrow: true,
            head: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('Sumber', style: type(weight: 650, color: colors.accent))),
            child: Soft(all[i]['source'] as String, small: true),
          ),
          Btn(full(i) ? 'Selesai' : (target(i) == 1 ? 'Sudah dibaca' : 'Baca (${read(i)} dari ${target(i)})'), alt: full(i), onTap: full(i) ? null : () => add(i)),
        ]),
      ]) }),
      // Di bawah, supaya tombol di atas tidak bergeser saat tautan ini muncul.
      if (counts.keys.any((id) => id.startsWith('$key-'))) Align(alignment: Alignment.centerLeft, child: LinkBtn('Ulangi dari awal', onTap: restart)),
      Soft(
        part == 'salat'
            ? 'Susunan wirid dan doa yang lazim di lingkungan Nahdlatul Ulama. Susunannya bisa sedikit berbeda antar mushola. Ikuti tuntunan imam atau kiai setempat.'
            : "Susunan Al-Ma'tsurat karya Hasan al-Banna yang beredar di Indonesia. Ayat Al-Qur'an memakai teks dan terjemah Kemenag. Jika bacaannya berbeda dari yang diajarkan gurumu, ikuti gurumu.",
        small: true,
      ),
    ];
  }
}
