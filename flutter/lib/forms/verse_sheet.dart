import 'package:flutter/widgets.dart';

import '../core/quran.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';

Future<void> openVerse(BuildContext context, int surah, int ayat) => openSheet(context, title: verseName(surah, ayat), child: _VerseSheet(surah, ayat));

class _VerseSheet extends StatefulWidget {
  const _VerseSheet(this.surah, this.ayat);
  final int surah, ayat;
  @override
  State<_VerseSheet> createState() => _VerseSheetState();
}

class _VerseSheetState extends State<_VerseSheet> {
  late final store = StoreScope.read(context), id = '${widget.surah}:${widget.ayat}';
  final note = TextEditingController();
  List<dynamic>? verse;
  var noting = false, loading = false, failed = false;
  List<String>? tafsir;

  @override
  void initState() {
    super.initState();
    store.library.surah(widget.surah).then((verses) {
      if (mounted) setState(() => verse = verses[widget.ayat - 1]);
    });
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> _explain() async {
    setState(() => loading = true);
    List<String>? text;
    try {
      text = await store.library.tafsir(widget.surah, widget.ayat);
    } catch (_) {
      // Tanpa internet: tampil tombol coba lagi.
    }
    if (!mounted) return;
    setState(() {
      loading = false;
      tafsir = text;
      failed = text == null;
    });
  }

  void _listen() {
    store.murottal.play(store.settings['quran']['qari'] as String, widget.surah, widget.ayat);
    Navigator.of(context).pop();
  }

  void _keep(bool marked) {
    if (!marked) return store.saveMark(widget.surah, widget.ayat);
    setState(() => noting = false);
    store.removeMark(id);
  }

  void _write(String written) => setState(() {
        note.text = written;
        noting = true;
      });

  void _save() {
    store.saveMark(widget.surah, widget.ayat, note.text);
    setState(() => noting = false);
  }

  @override
  Widget build(BuildContext context) {
    final mark = StoreScope.of(context).list('marks').where((item) => item['id'] == id).firstOrNull, written = (mark?['note'] ?? '') as String;
    return Stacked([
      if (verse case [final String arab, final String latin, final String arti, ...]) ...[
        Text(arab, textDirection: TextDirection.rtl, locale: const Locale('ar'), style: arabText),
        Soft(latin),
        Text(arti),
      ],
      ButtonRow([Btn('Putar murottal', onTap: _listen), Btn(mark == null ? 'Simpan ayat' : 'Hapus simpanan', alt: true, onTap: () => _keep(mark != null))]),
      if (noting) ...[
        Field('Catatan', child: TextBox(note, lines: 3, max: 1000)),
        Btn('Simpan catatan', onTap: _save),
      ] else
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (written.isNotEmpty) Text(written),
          LinkBtn(written.isEmpty ? 'Tulis catatan' : 'Ubah catatan', onTap: () => _write(written)),
        ]),
      Stacked(gap: 10, [
        if (loading)
          Semantics(liveRegion: true, child: const Soft('Mengunduh tafsir...'))
        else if (tafsir case final text?) ...[
          const H2('Tafsir Kemenag', size: 15),
          for (final part in text) Text(part),
        ] else ...[
          if (failed) Semantics(liveRegion: true, child: const Soft('Tafsir belum bisa diunduh. Sambungkan internet, lalu coba lagi.')),
          Btn(failed ? 'Coba lagi' : 'Baca tafsir', alt: true, onTap: _explain),
        ],
      ]),
    ]);
  }
}
