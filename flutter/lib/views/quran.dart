import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/quran.dart';
import '../core/quran_index.dart';
import '../core/text.dart';
import '../forms/khatam_form.dart';
import '../quran/library.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/motion.dart';
import '../ui/page.dart';
import '../ui/widgets.dart';

const _parts = [('surah', 'Surah'), ('juz', 'Juz'), ('page', 'Halaman'), ('marks', 'Tersimpan')];
var quranPart = 'surah'; // daftar yang terakhir dipilih, supaya kembali dari bacaan ke daftar yang sama

class QuranView extends StatefulWidget {
  const QuranView({super.key, required this.open});
  final Open open;
  @override
  State<QuranView> createState() => _QuranViewState();
}

class _QuranViewState extends State<QuranView> {
  var part = quranPart, _from = 0;
  final query = TextEditingController(), page = TextEditingController();

  @override
  void dispose() {
    query.dispose();
    page.dispose();
    super.dispose();
  }

  void _show(ReadTarget target) => widget.open('read', target);

  /// Membuka bacaan. Cara membaca terakhir (per ayat atau per halaman) tetap dipakai.
  Future<void> _read(int surah, int ayat, {bool peek = false}) async {
    final store = StoreScope.read(context), verses = await store.library.surah(surah);
    if (mounted) _show((mode: peek ? 'ayat' : store.settings['quran']['mode'] as String, surah: surah, ayat: ayat, page: verses[ayat - 1][3] as int, peek: peek));
  }

  /// Surah dan ayatnya mengikuti halaman yang dibuka.
  void _readPage(int number) => _show((mode: 'halaman', surah: 0, ayat: 0, page: number.clamp(1, pages), peek: false));

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors;
    final last = store.settings['quran']['last'] as Item?, khatam = store.khatam;
    final progress = khatam == null ? null : khatamState(khatam, store.today);
    final finished = [for (final item in store.list('khatams')) if (item['end'] != null) item['end'] as String]..sort();
    final number = int.tryParse(page.text) ?? 0;
    String long(String key) => dateText(fromKey(key), 'd MMM y');

    return PageBody([
      BackHead("Al-Qur'an", parent: 'Ibadah', onBack: () => widget.open('worship')),
      if (last != null)
        AppCard([
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Soft('Terakhir dibaca', small: true), H2(verseName(last['surah'] as int, last['ayat'] as int)), Soft('Halaman ${last['page']}')]),
          Btn('Lanjutkan membaca', onTap: () => _show((mode: store.settings['quran']['mode'] as String, surah: last['surah'] as int, ayat: last['ayat'] as int, page: last['page'] as int, peek: false))),
        ]),
      AppCard([
        Head('Target khatam', end: progress == null ? null : LinkBtn('Ubah', onTap: () => openKhatam(context))),
        if (progress != null) ...[
          Bar(progress.percent / 100),
          Text.rich(TextSpan(text: '${progress.page} dari $pages halaman', style: strong, children: [TextSpan(text: ' (${progress.percent}%)', style: type(weight: 400, color: colors.soft))])),
          if (progress.late)
            const Soft('Tanggal targetnya sudah lewat. Ubah tanggalnya supaya bacaan harianmu lebih ringan.')
          else if (progress.todo > 0)
            Soft('Hari ini baca sampai halaman ${progress.goal}, tinggal ${progress.todo} halaman. Target selesai ${long(khatam!['due'] as String)}.')
          else
            Text('Target hari ini sudah tercapai.', style: type(color: colors.up)),
          Btn('Baca halaman ${progress.page + 1}', alt: true, onTap: () => _readPage(progress.page + 1)),
        ] else ...[
          const Soft('Tentukan tanggal selesai, lalu lihat berapa halaman yang perlu dibaca setiap hari.'),
          Btn('Buat target', alt: true, onTap: () => openKhatam(context)),
        ],
        if (finished.isNotEmpty) Soft('Sudah khatam ${finished.length} kali, terakhir ${long(finished.last)}.', small: true),
      ]),
      Segment(_parts, value: part, onPage: true, onPick: (value) {
        int at(String id) => _parts.indexWhere((item) => item.$1 == id);
        setState(() {
          _from = (at(value) - at(part)).sign;
          part = quranPart = value;
        });
      }),
      Glide(key: ValueKey(part), from: _from, child: switch (part) {
        'surah' => AppCard([
            Semantics(label: 'Cari surah', child: TextBox(query, hint: 'Cari Yasin atau 2:255', onChanged: (_) => setState(() {}))),
            _Found(query.text, onPick: _read),
          ]),
        'juz' => AppCard([
            Gradual(
              count: juzStarts.length,
              tall: 65,
              name: 'juz',
              between: const Line(),
              item: (i) => switch (juzStarts[i]) { (final surah, final ayat) => ItemRow('Juz ${i + 1}', sub: 'Mulai ${surahName(surah)} ayat $ayat', lead: NumberBadge(i + 1), arrow: false, onTap: () => _read(surah, ayat)) },
            ),
          ]),
        'page' => AppCard([
            Field('Nomor halaman mushaf', child: TextBox(page, whole: true, max: 3, hint: '1 sampai $pages', onChanged: (_) => setState(() {}))),
            Btn('Buka halaman', onTap: number == 0 ? null : () => _readPage(number)),
          ]),
        _ => AppCard([
            if (store.list('marks').isEmpty)
              const Soft('Belum ada ayat tersimpan. Saat membaca, ketuk sebuah ayat lalu pilih Simpan ayat.')
            else
              Rows([
                for (final item in store.list('marks'))
                  ItemRow(
                    verseName(item['surah'] as int, item['ayat'] as int),
                    sub: (item['note'] as String).isEmpty ? 'Tanpa catatan' : item['note'] as String,
                    subLines: 2,
                    lead: const IconBadge('simpanan'),
                    arrow: false,
                    onTap: () => _read(item['surah'] as int, item['ayat'] as int, peek: true),
                  ),
              ]),
          ]),
      }),
    ]);
  }
}

/// Daftar surah, atau hasil pencariannya.
class _Found extends StatelessWidget {
  const _Found(this.query, {required this.onPick});
  final String query;
  final void Function(int surah, int ayat) onPick;

  @override
  Widget build(BuildContext context) {
    final found = findSurah(query);
    if (found.isEmpty) return const Soft('Tidak ditemukan. Coba nama lain, nomor surah, atau tulis seperti 2:255.');
    return Gradual(
      count: found.length,
      tall: 73,
      name: found.length == 114 ? 'surah' : null,
      between: const Line(),
      item: (i) {
        final (:surah, :ayat) = found[i];
        final item = surahs[surah - 1];
        return ItemRow(
          '${item.latin}${ayat > 0 ? ': $ayat' : ''}',
          sub: '${item.arti}, ${item.count} ayat',
          lead: NumberBadge(surah),
          end: item.arab,
          endStyle: const TextStyle(fontFamily: 'Arab', fontSize: 22, height: 1.6, fontVariations: [], fontFeatures: []),
          onTap: () => onPick(surah, ayat == 0 ? 1 : ayat),
        );
      },
    );
  }
}
