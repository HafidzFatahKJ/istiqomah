import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/reminders.dart';
import '../ui/look.dart';
import '../ui/page.dart';
import '../ui/widgets.dart';

class SoundsView extends StatelessWidget {
  const SoundsView({super.key, required this.open});
  final Open open;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), settings = store.settings;
    final auto = settings['autoSalat'] == true && store.schedule.isNotEmpty;
    // Jadwal, tugas, dan utang tidak punya kategori, dan jamnya selalu ada.
    bool timed(Item item) => item['group'] == null || ((item['time'] ?? '') as String).isNotEmpty || (item['group'] == 'salat' && auto);
    final groups = [
      for (final group in store.groups) (group['name'] as String, (group['habits'] as List).cast<Item>()),
      ('Jadwal dan tugas', <Item>[{'id': 'agenda', 'title': 'Jadwal'}, if (settings['hideTasks'] != true) {'id': 'tugas', 'title': 'Tugas'}]),
      ('Utang piutang', <Item>[{'id': 'utang', 'title': 'Jatuh tempo'}]),
    ];
    Future<void> choose(Item item) async {
      await openSheet(context, title: 'Suara ${item['title']}', child: _SoundChoices(item));
      store.stopSound();
    }

    void settingsPage() => unawaited(store.phone.openSettings());
    return PageBody([
      BackHead('Suara pengingat', parent: 'Lainnya', onBack: () => open('more')),
      if (!store.allowed)
        AppCard([
          const Problem('Notifikasi belum diizinkan, jadi pengingat tidak akan muncul.'),
          Btn('Izinkan notifikasi', onTap: store.askPermission),
          Btn('Buka pengaturan HP', alt: true, onTap: settingsPage),
        ]),
      AppCard([
        SwitchItem(
          'Tetap tampil sampai dikerjakan',
          on: settings['sticky'] == true,
          sub: 'Hilang setelah dikerjakan atau hari berganti.',
          onTap: () => store.setSticky(settings['sticky'] != true),
        ),
      ]),
      for (final (name, items) in groups)
        if (items.isNotEmpty)
          AppCard([
            H2(name),
            Rows([
              for (final item in items)
                ItemRow(
                  item['title'] as String,
                  bold: false,
                  sub: timed(item) ? '' : 'Belum aktif, jamnya belum diatur',
                  end: soundOf(settings['sounds'] as Item, item['id'] as String, item['group'] as String?)['soundName'] as String,
                  onTap: () => choose(item),
                ),
            ]),
          ]),
      const Soft('Jam salat mengikuti kota yang dipilih di Lainnya. Jam habit diisi di menu Habit.', small: true),
      AppCard([
        const H2('Pengingat tidak muncul?'),
        const Text('Beberapa HP menutup aplikasi untuk menghemat baterai. Buka pengaturan HP, pilih Baterai, lalu pilih Tanpa batasan.'),
        Btn('Buka pengaturan HP', alt: true, onTap: settingsPage),
      ]),
    ]);
  }
}

class _SoundChoices extends StatefulWidget {
  const _SoundChoices(this.item);
  final Item item;
  @override
  State<_SoundChoices> createState() => _SoundChoicesState();
}

class _SoundChoicesState extends State<_SoundChoices> {
  var error = '', busy = false;

  Future<void> _listen(String id) async {
    setState(() => error = '');
    final message = await StoreScope.read(context).listenTo(id);
    if (mounted) setState(() => error = message);
  }

  Future<void> _pick() async {
    setState(() {
      error = '';
      busy = true;
    });
    final message = await StoreScope.read(context).pickSound(widget.item['id'] as String);
    if (!mounted) return;
    setState(() {
      error = message;
      busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), chosen = store.settings['sounds'] as Item;
    final id = widget.item['id'] as String, current = soundOf(chosen, id, widget.item['group'] as String?)['sound'];
    return Stacked([
      Rows([
        for (final (sound, name, own) in [
          for (final (id, name) in sounds) (id, name, false),
          for (final file in chosen['files'] as List) (file['id'] as String, file['name'] as String, true),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(spacing: 6, children: [
              Expanded(child: CheckItem(name, on: current == sound, radio: true, onTap: () => store.setSound(id, sound))),
              if (sound != 'senyap') Btn(store.playing == sound ? 'Stop' : 'Dengar', alt: true, side: 10, label: '${store.playing == sound ? 'Hentikan' : 'Dengar'} $name', onTap: () => _listen(sound)),
              if (own) StepBtn('×', bad: true, label: 'Hapus $name', onTap: () => store.removeSound(sound)),
            ]),
          ),
      ]),
      if (error.isNotEmpty) Problem(error),
      Btn(busy ? 'Menyiapkan suara...' : 'Pilih dari HP', alt: true, onTap: busy ? null : _pick),
      const Soft('Punya rekaman adzan favorit, misalnya dari Makkah? Simpan filenya di HP, lalu pilih di sini.'),
      if (id == 'subuh') const Soft('Adzan bawaan sama untuk semua waktu. Untuk adzan Subuh yang lengkap, pilih rekamanmu sendiri.'),
      Btn('Selesai', onTap: () => Navigator.of(context).pop()),
    ]);
  }
}
