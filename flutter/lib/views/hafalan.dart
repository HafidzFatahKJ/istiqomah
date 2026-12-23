import 'package:flutter/widgets.dart';

import '../core/hafalan.dart';
import '../core/logic.dart';
import '../core/quran.dart';
import '../core/quran_index.dart';
import '../core/text.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';

/// Muraja'ah: yang perlu diulang hari ini, menambah hafalan, dan daftar semuanya.
class HafalanView extends StatefulWidget {
  const HafalanView({super.key, required this.open});
  final Open open;
  @override
  State<HafalanView> createState() => _HafalanViewState();
}

class _HafalanViewState extends State<HafalanView> {
  late final store = StoreScope.read(context);
  var kind = 'surah', surah = 114, parts = 1, part = 1;
  final page = TextEditingController(text: '1');
  var adding = false;

  @override
  void dispose() {
    page.dispose();
    super.dispose();
  }

  int get _page => (int.tryParse(page.text) ?? 0);

  Future<void> _add() async {
    if (kind == 'surah') {
      store.addHafalan({'kind': 'surah', 'surah': surah, 'page': null, 'part': 1, 'parts': 1, 'from': '$surah:1', 'to': '$surah:${surahs[surah - 1].count}'});
    } else {
      final number = _page, range = pagePart(await store.library.page(number), part, parts);
      store.addHafalan({'kind': 'page', 'surah': null, 'page': number, 'part': part, 'parts': parts, 'from': range.from, 'to': range.to});
    }
    if (mounted) setState(() => adding = false);
  }

  void _read(Item item) => widget.open('read', (mode: 'halaman', surah: 0, ayat: 0, page: hafalanPage(item), peek: false));

  @override
  Widget build(BuildContext context) {
    StoreScope.of(context);
    final all = store.hafalan, limit = store.settings['murajaah'] as int, today = store.today;
    final due = dueToday(all, today, limit), waiting = all.where((item) => (item['due'] as String).compareTo(today) <= 0).length - due.length;
    final validPage = _page >= 1 && _page <= pages;
    return Stacked([
      BackHead("Muraja'ah", parent: 'Ibadah', onBack: () => widget.open('worship'), end: adding ? null : Btn('Tambah', onTap: () => setState(() => adding = true))),
      if (adding)
        AppCard([
          const H2('Tambah hafalan'),
          Segment(const [('surah', 'Surah'), ('page', 'Halaman')], value: kind, onPick: (value) => setState(() => kind = value)),
          if (kind == 'surah')
            SelectField('Surah', [for (final (i, item) in surahs.indexed) (i + 1, '${i + 1}. ${item.latin}')], value: surah, onPick: (value) => setState(() => surah = value))
          else ...[
            Field('Halaman (1 sampai 604)', problem: validPage ? null : 'Isi halaman 1 sampai 604.', child: TextBox(page, whole: true, max: 3, onChanged: (_) => setState(() {}))),
            ChipGroup('Bagian', [
              for (final (value, label) in const [(1, 'Satu halaman'), (2, '½ halaman'), (4, '¼ halaman')]) AppChip(label, on: parts == value, onTap: () => setState(() {
                parts = value;
                part = 1;
              })),
            ]),
            if (parts > 1) ChipGroup('Yang dihafal', [for (var i = 1; i <= parts; i++) AppChip('Bagian $i', on: part == i, onTap: () => setState(() => part = i))]),
          ],
          ButtonRow([Btn('Simpan', onTap: kind == 'page' && !validPage ? null : _add), Btn('Batal', alt: true, onTap: () => setState(() => adding = false))]),
        ]),
      AppCard([
        Head('Ulang hari ini', end: Text('${due.length}', style: strong)),
        if (all.isEmpty) const Soft('Catat surah atau halaman yang sudah kamu hafal. Aplikasi mengatur kapan mengulangnya.'),
        if (all.isNotEmpty && due.isEmpty) const Soft('Alhamdulillah, tidak ada yang perlu diulang hari ini.'),
        for (final item in due)
          Stacked(gap: 8, [
            ItemRow(hafalanName(item), sub: ayatRange(item), onTap: () => _read(item)),
            Columns([
              Btn('Lancar', onTap: () => store.reviewHafalan(item['id'] as String, fluent: true)),
              Btn('Perlu ulang', alt: true, onTap: () => store.reviewHafalan(item['id'] as String, fluent: false)),
            ]),
          ]),
        if (waiting > 0) Soft('$waiting bagian lagi menunggu giliran besok, supaya bebannya tidak menumpuk.', small: true),
      ]),
      if (all.isNotEmpty)
        AppCard([
          Head('Semua hafalan', end: Text('${all.length}', style: strong)),
          Rows([
            PickRow('Paling banyak per hari', [for (final value in const [3, 5, 10, 20]) (value, '$value bagian')], value: limit, onPick: (value) => store.set('murajaah', value)),
            for (final item in all)
              Row(spacing: 8, children: [
                Expanded(child: ItemRow(hafalanName(item), sub: '${ayatRange(item)}. Ulang ${dateText(fromKey(item['due'] as String), 'd MMM')}', arrow: false, onTap: () => _read(item))),
                LinkBtn('Hapus', onTap: () => store.removeHafalan(item['id'] as String)),
              ]),
          ]),
          const Soft('Ketuk hafalan untuk membuka halamannya.', small: true),
        ]),
    ]);
  }
}
