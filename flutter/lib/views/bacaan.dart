import 'package:flutter/widgets.dart';

import '../core/hijri.dart';
import '../core/logic.dart';
import '../core/text.dart';
import '../ui/look.dart';
import '../ui/motion.dart';
import '../ui/widgets.dart';

const _kinds = [('tahlil', 'Tahlil'), ('asmaul', 'Asmaul Husna'), ('doa', 'Doa'), ('imsak', 'Imsakiyah')];

/// Bacaan NU: Tahlil, Yasin, Asmaul Husna, doa harian, dan imsakiyah Ramadhan.
class BacaanView extends StatefulWidget {
  const BacaanView({super.key, required this.open});
  final Open open;
  @override
  State<BacaanView> createState() => _BacaanViewState();
}

class _BacaanViewState extends State<BacaanView> {
  late final store = StoreScope.read(context);
  var part = 'tahlil';
  var _from = 0;
  late Item? all = store.library.bacaanNow();

  @override
  void initState() {
    super.initState();
    if (all != null) return;
    store.library.bacaan().then((value) {
      if (mounted) setState(() => all = value);
    });
  }

  @override
  Widget build(BuildContext context) {
    StoreScope.of(context);
    return Stacked([
      BackHead('Bacaan', parent: 'Ibadah', onBack: () => widget.open('worship')),
      Segment(_kinds, value: part, onPage: true, onPick: (value) {
        int at(String id) => _kinds.indexWhere((kind) => kind.$1 == id);
        setState(() {
          _from = (at(value) - at(part)).sign;
          part = value;
        });
        Scrollable.of(context).position.jumpTo(0);
      }),
      Glide(key: ValueKey(part), from: _from, child: Stacked([if (part == 'imsak') ..._imsak(context) else if (all != null) ..._readings(context)])),
    ]);
  }

  List<Widget> _readings(BuildContext context) {
    final colors = Look.of(context).colors, list = (all![part] as List).cast<Item>();
    return [
      if (part == 'tahlil')
        AppCard([
          ItemRow('Surah Yasin', sub: "Biasa dibaca sebelum tahlil. Teks Al-Qur'an Kemenag.", onTap: () => widget.open('read', (mode: 'ayat', surah: 36, ayat: 1, page: 1, peek: false))),
        ]),
      Gradual(
        count: list.length,
        step: 2,
        tall: 330,
        between: const SizedBox(height: 16),
        item: (i) => switch (list[i]) { final item => AppCard(inside: true, [
          H2(item['title'] as String),
          if ((item['count'] as int) > 1) Soft('Dibaca ${item['count']} kali', small: true),
          Text(item['arab'] as String, textDirection: TextDirection.rtl, locale: const Locale('ar'), style: arabText),
          if ((item['latin'] as String).isNotEmpty) Soft(item['latin'] as String),
          Text(item['arti'] as String),
          Fold(
            arrow: true,
            head: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('Sumber', style: type(weight: 650, color: colors.accent))),
            child: Soft(item['source'] as String, small: true),
          ),
        ]) },
      ),
      Soft(
        part == 'tahlil'
            ? 'Susunan tahlil yang lazim di lingkungan Nahdlatul Ulama. Susunannya bisa sedikit berbeda antar daerah. Ikuti tuntunan kiai setempat.'
            : 'Jika bacaannya berbeda dari yang diajarkan gurumu, ikuti gurumu.',
        small: true,
      ),
    ];
  }

  /// Jadwal imsak, subuh, dan maghrib untuk hari Ramadhan yang jadwalnya sudah tersimpan.
  List<Widget> _imsak(BuildContext context) {
    final schedule = store.schedule, shift = store.settings['hijriShift'] as int;
    final days = [
      for (final key in schedule.keys.toList()..sort())
        if (toHijri(fromKey(key), shift).month == 9) key,
    ];
    return [
      AppCard([
        Head('Imsakiyah Ramadhan'),
        if (days.isEmpty)
          Soft(store.online['city'] == null
              ? 'Pilih kota di Lainnya dulu. Jadwal Ramadhan muncul di sini setelah diunduh.'
              : 'Jadwal Ramadhan muncul di sini saat bulannya sudah dekat dan jadwalnya terunduh.')
        else
          Rows([
            for (final key in days)
              ItemRow(
                '${toHijri(fromKey(key), shift).day} Ramadhan',
                sub: dateText(fromKey(key), 'EEEE, d MMM'),
                end: 'Imsak ${schedule[key]['imsak']}',
                endSub: 'Maghrib ${schedule[key]['maghrib']}',
                arrow: false,
                bold: key == store.today,
              ),
          ]),
      ]),
      const Soft('Waktu imsak 10 menit sebelum subuh, dari jadwal Kemenag di kota pilihanmu.', small: true),
    ];
  }
}
