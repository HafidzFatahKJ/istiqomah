import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istiqomah/app.dart';
import 'package:istiqomah/core/backup.dart';
import 'package:istiqomah/core/logic.dart';
import 'package:istiqomah/core/reward.dart';
import 'package:istiqomah/quran/library.dart';
import 'package:istiqomah/quran/mushaf_page.dart';
import 'package:istiqomah/store.dart';
import 'package:istiqomah/ui/look.dart';
import 'package:istiqomah/ui/pixel.dart';
import 'package:istiqomah/ui/sky.dart';
import 'package:istiqomah/ui/widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_phone.dart';

/// Layar sebenarnya di ukuran HP. Dengan variabel lingkungan GAMBAR, setiap layar juga disimpan ke build/gambar.
void main() {
  final sample = jsonDecode(File('test/samples/hasil-4.2.json').readAsStringSync()) as Item;
  var time = DateTime(2026, 12, 14, 14, 37);
  final pictures = Platform.environment.containsKey('GAMBAR');
  late FakePhone phone;
  late Store store;
  late GetBytes net; // unduhan tafsir

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final (family, file) in const [('Jakarta', 'PlusJakartaSans.ttf'), ('Arab', 'LPMQ-IsepMisbah.otf'), ('Piksel', 'PixelifySans.ttf')]) {
      await (FontLoader(family)..addFont(rootBundle.load('assets/fonts/$file'))).load();
    }
  });

  Future<void> picture(WidgetTester tester, String name) async {
    if (!pictures) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/gambar/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  /// Membuka aplikasi di layar 360 x 760, ukuran HP kecil yang umum.
  Future<void> open(WidgetTester tester, {Item? data, Size size = const Size(360, 760), double zoom = 1, bool schedule = true, Brightness brightness = Brightness.light, bool opening = false}) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = zoom;
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    phone = FakePhone();
    net = (url) async => throw const SocketException('mati');
    if (data != null) phone.saved['rutin-pips'] = jsonEncode(data);
    if (schedule) {
      phone.saved['istiqomah-online'] = jsonEncode({
        ...sample['online'] as Item,
        'rate': {'value': 16250, 'date': '2026-12-12', 'day': '2026-12-14'},
        'holidays': {'2026': {'2026-12-24': {'name': 'Hari Raya Natal', 'leave': true}, '2026-12-25': {'name': 'Hari Raya Natal', 'leave': false}}},
      });
    }
    store = Store(phone, clock: () => time, bytes: (url) => net(url), get: (url) async => url.contains('kota') ? {'data': [{'id': '1219', 'lokasi': 'KOTA BANDUNG'}, {'id': '1', 'lokasi': 'KAB. GARUT'}]} : throw const SocketException('mati'));
    await tester.runAsync(() async {
      await store.load();
      await loadArt(mosqueStage(store.data));
    });
    await tester.pumpWidget(RepaintBoundary(child: IstiqomahApp(store)));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    final door = find.byKey(const ValueKey('pembuka'));
    if (!opening) {
      if (door.evaluate().isNotEmpty) await tester.tap(door); // dilewati
      return tester.pump(const Duration(milliseconds: 400));
    }
    await picture(tester, 'buka-0');
    await tester.pump(const Duration(seconds: 3)); // tersendat lama, tetapi pintunya tetap tidak terlompati
    for (var i = 1; i < 5; i++) {
      expect(door, findsOneWidget);
      for (var j = 0; j < 8; j++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      await picture(tester, 'buka-$i');
    }
  }

  /// Menutup aplikasi dan menunggu penyimpanan serta pesan singkat selesai.
  Future<void> close(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  }

  /// Semua tulisan di layar, untuk dibandingkan dengan 4.2.
  void words(WidgetTester tester, String name) {
    if (!pictures) return;
    final lines = [for (final item in find.byType(RichText).evaluate()) '${(item.widget as RichText).text.toPlainText()}\t${tester.getTopLeft(find.byElementPredicate((element) => element == item)).dy.round()}'];
    File('build/gambar/$name.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync(lines.join('\n'));
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    final cheer = find.byKey(const ValueKey('perayaan'));
    if (cheer.evaluate().isNotEmpty) {
      await tester.tap(cheer);
      await tester.pump();
    }
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Mengetuk, lalu menunggu isi Al-Qur'an dibaca dari berkasnya.
  Future<void> load(WidgetTester tester, [Finder? finder]) async {
    if (finder != null) await tap(tester, finder);
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    // Daftar panjang disusun satu bagian setiap gambar.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  /// Menggulir halaman baca ke bawah sampai bagian yang dicari tersusun.
  Future<void> reach(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200, scrollable: find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first);
    await tester.pump(const Duration(seconds: 1));
  }

  Item used() => {'version': 3, ...copyOf(sample['sets'][1]['data'] as Item), 'settings': {'onboarded': true, 'autoSalat': true}};

  test('tulisan terbaca di semua warna langit', () {
    double ratio(Color a, Color b) {
      final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
      return x > y ? x / y : y / x;
    }

    for (final MapEntry(key: name, value: look) in Palette.skies.entries) {
      for (final back in [look.card, look.bg, look.tint]) {
        for (final (part, color) in [('ink', look.ink), ('soft', look.soft), ('accent', look.accent)]) {
          expect(ratio(color, back), greaterThanOrEqualTo(4.5), reason: '$name $part');
        }
      }
      expect(ratio(look.onAccent, look.accent), greaterThanOrEqualTo(4.5), reason: '$name tombol');
      for (final color in [look.up, look.down]) {
        expect(ratio(color, look.card), greaterThanOrEqualTo(4.5), reason: name);
      }
      for (final color in [...look.tones, look.gold, look.edge]) {
        expect(ratio(color, look.card), greaterThanOrEqualTo(3), reason: '$name ikon');
      }
    }
  });

  testWidgets('warna setiap waktu', (tester) async {
    for (final (name, hour) in const [('subuh', 4), ('dzuhur', 13), ('ashar', 16), ('maghrib', 18), ('isya', 21)]) {
      time = DateTime(2026, 12, 14, hour, 40);
      await open(tester, data: used());
      expect(store.sky, name);
      await picture(tester, 'warna-$name-1');
      for (final (i, tab) in const ['Ibadah', 'Keuangan', 'Jadwal'].indexed) {
        await tap(tester, find.text(tab).last);
        await picture(tester, 'warna-$name-${i + 2}');
      }
      await close(tester);
    }
    time = DateTime(2026, 12, 14, 14, 37);
  });

  testWidgets('animasi pembuka selesai dan bisa dilewati', (tester) async {
    await open(tester, data: used(), opening: true);
    expect(find.byKey(const ValueKey('pembuka')), findsNothing);
    await tap(tester, find.text('Ibadah').last);
    expect(find.text('Dzikir dan tasbih'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Hari ini dikelompokkan menurut waktu', (tester) async {
    final data = used();
    Item habit(String title, String group, [String time = '']) => {'id': title, 'title': title, 'group': group, 'days': [1, 2, 3, 4, 5, 6, 7], 'time': time, 'archived': null, 'created': '2026-12-01', 'target': 1, 'unit': '', 'step': 1};
    (data['habits'] as List)
      ..removeWhere((item) => item['group'] != 'salat')
      ..addAll([habit('Dzikir pagi', 'ibadah'), habit('Dzikir petang', 'ibadah'), habit('Olahraga', 'sehat', '16:00'), habit('Baca buku', 'belajar', '13:00'), habit('Tidur lebih awal', 'sehat'), habit('Sedekah', 'ibadah')]);
    (data['log'] as Item)['2026-12-14'] = ['subuh', 'dzuhur', 'Baca buku'];
    await open(tester, data: data, size: const Size(360, 1300));
    await picture(tester, 'waktu');
    // Pukul 14.37: siang sedang berlangsung, pagi masih terbuka karena belum selesai, sore dan malam diringkas.
    expect(find.text('Siang, sekarang'), findsOneWidget);
    expect(find.text('Dzikir pagi'), findsOneWidget);
    expect(find.text('Dzikir petang, Olahraga'), findsOneWidget);
    await tap(tester, find.text('Sore'));
    // Kotaknya mencentang, namanya membuka rincian.
    await tap(tester, find.bySemanticsLabel('Olahraga').first);
    expect(checked(store.log, store.today, 'Olahraga'), true);
    await tap(tester, find.text('Olahraga'));
    expect(checked(store.log, store.today, 'Olahraga'), true);
    expect(find.text('1 dari 14'), findsOneWidget); // dibuat 1 Desember
    expect(find.text('16:00'), findsOneWidget);
    await picture(tester, 'rincian');
    await tap(tester, find.text('Ubah habit'));
    expect(find.text('Cara selesai'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Tutup').last);
    await tap(tester, find.text('Sore'));
    expect(find.text('Dzikir petang, Olahraga'), findsOneWidget);
    // Lewat Maghrib, langit dan warnanya ikut malam.
    store.settings['theme'] = 'auto';
    time = DateTime(2026, 12, 14, 18, 20);
    store.tick();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Malam, sekarang'), findsOneWidget);
    expect(DefaultTextStyle.of(tester.element(find.text('Sedekah'))).style.color, Palette.skies['maghrib']!.ink); // tulisan ikut berganti
    expect(Look.of(tester.element(find.text('Sore'))).colors, Palette.skies['maghrib']);
    await picture(tester, 'waktu-maghrib');
    time = DateTime(2026, 12, 14, 14, 37);
    await close(tester);
  });

  testWidgets('masjid bertambah menurut level, dan lentera menyala setelah habit terakhir', (tester) async {
    final data = used();
    (data['habits'] as List).removeWhere((item) => item['group'] != 'salat');
    data['khatams'] = <dynamic>[];
    // 39 catatan = 390 poin, level 2. Satu lagi menjadi level 3: kubahnya muncul.
    data['log'] = <String, dynamic>{'2026-12-01': [for (var i = 0; i < 35; i++) 'x$i'], '2026-12-14': ['subuh', 'ashar', 'maghrib', 'isya']};
    await open(tester, data: data);
    await picture(tester, 'masjid-kecil');
    expect(tester.widget<SkyScene>(find.byType(SkyScene)).lit, false);
    await tap(tester, find.text('Dzuhur'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    final scene = tester.widget<SkyScene>(find.byType(SkyScene));
    expect((scene.lit, scene.stage), (true, 2));
    expect(find.textContaining('Masjidmu bertambah kubah.'), findsOneWidget);
    expect(find.text('Level 3'), findsOneWidget);
    await picture(tester, 'perayaan');
    await tester.tap(find.byKey(const ValueKey('perayaan'))); // satu ketukan melewatinya
    await tester.pump();
    expect(find.text('Level 3'), findsNothing);
    expect(find.text('Alhamdulillah, semuanya selesai'), findsOneWidget);
    await picture(tester, 'lentera');
    // Semua tahap berjajar untuk dilihat.
    await tester.runAsync(() => Future.wait([for (var stage = 1; stage < 7; stage++) loadScenes(stage)]));
    tester.view.physicalSize = const Size(720, 2300);
    await tester.pumpWidget(RepaintBoundary(child: Directionality(textDirection: TextDirection.ltr, child: Look(colors: Palette.light, motion: 'off', zoom: 1, child: Column(children: [for (var stage = 1; stage < 7; stage++) SkyScene(sky: const ['dzuhur', 'ashar', 'maghrib', 'isya', 'subuh', 'dzuhur'][stage - 1], lively: false, stage: stage, lit: stage.isEven)])))));
    await picture(tester, 'tahap-masjid');
    await close(tester);
  });

  testWidgets('centang semua: pilihannya bisa diatur, diingat, dan dibatalkan', (tester) async {
    final data = used();
    Item habit(String title, [int target = 1]) => {'id': title, 'title': title, 'group': 'sehat', 'days': [1, 2, 3, 4, 5, 6, 7], 'time': '', 'archived': null, 'created': '2026-12-01', 'target': target, 'unit': target > 1 ? 'gelas' : '', 'step': 1};
    (data['habits'] as List)
      ..removeWhere((item) => item['group'] != 'salat')
      ..addAll([habit('Olahraga'), habit('Minum air', 8), habit('Baca buku')]);
    (data['log'] as Item)['2026-12-14'] = ['subuh'];
    (data['counts'] as Item)['2026-12-14'] = {'Minum air': 3};
    await open(tester, data: data);
    await picture(tester, 'centang-0');
    await tap(tester, find.text('Centang semua'));
    // Pukul 14.37: Ashar, Maghrib, dan Isya belum masuk waktunya.
    expect(find.text('Salat yang belum masuk waktunya tidak ikut.'), findsOneWidget);
    expect(find.text('Centang 4 habit'), findsOneWidget);
    await tap(tester, find.text('Olahraga').last);
    await picture(tester, 'centang-1');
    await tap(tester, find.text('Centang 3 habit'));
    expect(store.log[store.today], unorderedEquals(['subuh', 'dzuhur', 'Minum air', 'Baca buku']));
    expect(store.map('counts')[store.today]['Minum air'], 8);
    await picture(tester, 'centang-2');
    await tap(tester, find.text('Urungkan'));
    expect(store.log[store.today], ['subuh']);
    expect(store.map('counts')[store.today]['Minum air'], 3);
    // Pilihan terakhir diingat, dan bisa dikembalikan dengan satu ketukan.
    await tap(tester, find.text('Centang semua'));
    expect(find.text('Centang 3 habit'), findsOneWidget);
    await tap(tester, find.text('Pilih semua'));
    await tap(tester, find.text('Centang 4 habit'));
    expect(checked(store.log, store.today, 'Olahraga'), true);
    expect(checked(store.log, store.today, 'ashar'), false);
    expect(store.settings['bulkSkip'], isEmpty);
    expect(find.text('Centang semua'), findsNothing);
    // Daftar panjang: tombolnya tetap terlihat tanpa menggulir.
    (store.data['habits'] as List).addAll([for (var i = 0; i < 15; i++) habit('Habit $i')]);
    store.tick();
    await tester.pump(const Duration(seconds: 7));
    await tap(tester, find.text('Centang semua'));
    expect(tester.getRect(find.text('Centang 15 habit')).bottom, lessThan(760));
    await picture(tester, 'centang-3');
    await close(tester);
  });

  testWidgets('hari Ahad: rekap pekan bisa dibuka dan dibagikan', (tester) async {
    time = DateTime(2026, 12, 13, 9);
    await open(tester, data: used(), size: const Size(360, 1100));
    await tap(tester, find.text('Rekap pekanmu sudah jadi'));
    expect(find.text('Untuk pekan ini'), findsOneWidget);
    await picture(tester, 'pekan');
    await tester.tap(find.text('Bagikan gambar'));
    await tester.pump();
    for (var i = 0; i < 20 && phone.shared == null; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    }
    await tester.pump();
    expect(phone.calls.last, 'bagikan Istiqomah-pekan-2026-12-12.png');
    expect(phone.shared!.sublist(1, 4), 'PNG'.codeUnits);
    File('build/gambar/pekan-dibagikan.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(phone.shared!);
    expect(find.text('Bagikan gambar'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Rekap pekan lalu'), findsOneWidget);
    time = DateTime(2026, 12, 14, 14, 37);
    await close(tester);
  });

  testWidgets('panduan awal dari habit sampai mulai', (tester) async {
    await open(tester, schedule: false);
    await picture(tester, 'awal-1');
    expect(find.text("Assalamu'alaikum"), findsOneWidget);
    expect(find.text('Nanti saja'), findsOneWidget);
    await tap(tester, find.text('Pilih kota'));
    await tester.enterText(find.byType(EditableText), 'bandung');
    await tester.pump();
    await tap(tester, find.text('Kota Bandung'));
    expect(store.online['city']['id'], '1219');
    await picture(tester, 'awal-2');
    await tap(tester, find.text('Lanjut'));
    await tap(tester, find.text('Kuliah atau sekolah'));
    await tap(tester, find.text('Kerja'));
    await tap(tester, find.text('Kerja')); // batal
    await picture(tester, 'awal-keseharian');
    await tap(tester, find.text('Lanjut'));
    expect(find.text('Mulai dengan 2 habit'), findsOneWidget);
    await tap(tester, find.text('Baca buku'));
    expect(find.text('Baca buku'), findsOneWidget); // tetap di tempatnya
    await tap(tester, find.text('Salat Dhuha'));
    await tap(tester, find.text('Minum air putih'));
    await tap(tester, find.text('Lihat ide lainnya'));
    await tap(tester, find.text('Dzikir petang'));
    await picture(tester, 'awal-3');
    await tap(tester, find.text('Mulai dengan 4 habit'));
    expect([store.settings['life'], store.settings['hidePnl'], store.groupNames], [['kuliah'], true, ['Kuliah', 'Pribadi']]);
    expect(store.settings['onboarded'], true);
    expect(store.settings['autoSalat'], true);
    expect([for (final habit in store.active) habit['title']], containsAll(['Ulang pelajaran', 'Salat Dhuha', 'Minum air putih', 'Dzikir petang']));
    expect(find.text('Catatan hari ini'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Hari ini: pintu, hitungan, udzur, PnL, jurnal, dan pindah tanggal', (tester) async {
    await open(tester, data: used());
    await picture(tester, 'hari-ini');
    expect(find.text('Senin, 14 Des'), findsOneWidget);
    expect(find.text('Ashar 15:10', findRichText: true), findsOneWidget);
    // Jam 14.37: Ashar (15.10) belum bisa dicentang, Dzuhur bisa dicentang dan dibatalkan.
    for (final id in ['ashar', 'dzuhur']) {
      if (checked(store.log, store.today, id)) store.toggle(id, store.today);
    }
    await tap(tester, find.text('Ashar'));
    expect(checked(store.log, store.today, 'ashar'), false);
    expect(find.text('Belum masuk waktu Ashar (15:10).'), findsOneWidget);
    await tap(tester, find.text('Dzuhur'));
    expect(checked(store.log, store.today, 'dzuhur'), true);
    Future<void> excuse() async {
      await tap(tester, find.bySemanticsLabel('Pilihan untuk hari ini'));
      await tap(tester, find.text('Sedang berhalangan (udzur)'));
      await picture(tester, 'menu-hari');
      await tap(tester, find.text('×'));
    }

    await excuse();
    expect(find.textContaining('Salat dan ibadah tidak dihitung'), findsOneWidget);
    await picture(tester, 'udzur');
    await tap(tester, find.text('Dzuhur'));
    expect(checked(store.log, store.today, 'dzuhur'), false); // yang sudah dicentang tetap bisa dibatalkan
    await tap(tester, find.text('Dzuhur'));
    expect(checked(store.log, store.today, 'dzuhur'), false);
    expect(find.text('Hari ini ditandai berhalangan, jadi salat tidak dicatat.'), findsOneWidget);
    await excuse();
    expect(store.map('excused')[store.today], isNot(true));

    await tap(tester, find.text('PnL'));
    await tap(tester, find.text('Rugi'));
    await tester.enterText(find.byType(EditableText).first, '12,5');
    await tester.pump();
    await picture(tester, 'pnl');
    await tap(tester, find.text('Simpan'));
    expect(store.map('pnl')[store.today]['amount'], -12.5);

    await tap(tester, find.text('Jurnal'));
    await tap(tester, find.text('Baik'));
    await tester.enterText(find.byType(EditableText), 'Alhamdulillah');
    await tester.pump();
    await picture(tester, 'jurnal');
    await tap(tester, find.text('Simpan'));
    expect(store.map('journal')[store.today], {'mood': 4, 'text': 'Alhamdulillah'});

    // Pita: hari depan tidak bisa dibuka, dan pekan lalu ada di kiri.
    await tester.ensureVisible(find.text('Senin, 14 Des')); // bukan harinya, karena itu ikut menggeser pitanya
    await tester.pump(const Duration(seconds: 7));
    await tester.tap(find.text('15'));
    await tester.pump();
    expect(find.text('Senin, 14 Des'), findsOneWidget);
    await tester.fling(find.text('16'), const Offset(60, 0), 800);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('13'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Minggu, 13 Des'), findsOneWidget);
    expect(find.text('Ayat hari ini'), findsNothing);
    await picture(tester, 'pita');
    await tap(tester, find.bySemanticsLabel('Pilihan untuk hari ini'));
    await tap(tester, find.text('Kembali ke hari ini'));
    expect(find.text('Senin, 14 Des'), findsOneWidget);
    expect(find.text('16').hitTestable(), findsOneWidget); // pitanya ikut kembali
    await close(tester);
  });

  testWidgets('semua selesai memunculkan bintang sekali, lalu hilang', (tester) async {
    final data = used();
    (data['excused'] as Item).remove('2026-12-14');
    await open(tester, data: data);
    for (final habit in store.active) {
      if (!checked(store.log, store.today, habit['id']) && habit['id'] != 'isya') store.toggle(habit['id'] as String, store.today);
    }
    if (checked(store.log, store.today, 'isya')) store.toggle('isya', store.today);
    await tester.pump();
    expect(find.text('Alhamdulillah, semuanya selesai'), findsNothing);
    store.toggle('isya', store.today);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Alhamdulillah, semuanya selesai'), findsOneWidget);
    await picture(tester, 'selesai');
    await close(tester);
  });

  testWidgets('habit: tambah dengan jumlah, ubah, hapus, dan urungkan', (tester) async {
    await open(tester, data: used());
    await tap(tester, find.text('Lainnya'));
    await picture(tester, 'lainnya');
    await tap(tester, find.text('Habit'));
    await picture(tester, 'habit');
    await tap(tester, find.text('Tambah'));
    await tap(tester, find.text('Simpan'));
    expect(find.text('Nama belum diisi.'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).first, ' Murajaah ');
    await tap(tester, find.text('Dengan jumlah'));
    await picture(tester, 'habit-baru');
    await tap(tester, find.text('Min'));
    await tap(tester, find.text('Simpan'));
    final habit = store.active.last;
    expect([habit['title'], habit['target'], habit['unit'], habit['days']], ['Murajaah', 8, 'kali', [1, 2, 3, 4, 5, 6]]);
    expect(phone.plans, isNotEmpty);
    await tap(tester, find.text('Murajaah'));
    await tap(tester, find.text('Hapus'));
    expect(find.text('Habit dihapus.'), findsOneWidget);
    await tap(tester, find.text('Urungkan'));
    expect(store.active.last['title'], 'Murajaah');
    await close(tester);
  });

  testWidgets('kategori, suara, dan pengaturan', (tester) async {
    await open(tester, data: used());
    await tap(tester, find.text('Lainnya'));
    await tap(tester, find.text('Kategori habit'));
    await picture(tester, 'kategori');
    await tap(tester, find.text('Tambah kategori'));
    await tester.enterText(find.byType(EditableText), 'Hobi');
    await picture(tester, 'kategori-baru');
    await tap(tester, find.text('Simpan'));
    expect(store.list('categories').last['name'], 'Hobi');

    // Tombol kembali Android: Kategori, Habit, Lainnya, lalu Hari ini.
    for (final page in ['Habit', 'Lainnya', 'Catatan hari ini']) {
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(page), findsWidgets);
    }

    await tap(tester, find.text('Lainnya'));
    await tap(tester, find.text('Suara pengingat'));
    await picture(tester, 'suara');
    await tap(tester, find.text('Subuh'));
    await tap(tester, find.text('Dengar').first);
    expect(phone.calls.last, 'putar adzan');
    expect(find.text('Stop'), findsOneWidget);
    phone.file = {'id': 'file:9.mp3', 'name': 'Makkah'};
    await tap(tester, find.text('Pilih dari HP'));
    expect(store.settings['sounds']['byId']['subuh'], 'file:9.mp3');
    await picture(tester, 'suara-pilih');
    await tap(tester, find.text('×').last);
    expect(store.settings['sounds']['files'], isEmpty);
    expect(phone.calls.last, 'hapus file:9.mp3');
    await tap(tester, find.text('Selesai'));

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tap(tester, find.text('Mengikuti langit'));
    await picture(tester, 'pilihan');
    await tap(tester, find.text('Malam (gelap)').last);
    expect(store.settings['theme'], 'dark');
    expect(DefaultTextStyle.of(tester.element(find.text('Kunci aplikasi'))).style.color, Palette.dark.ink);
    await picture(tester, 'pengaturan-gelap');
    await tap(tester, find.text('Kunci aplikasi'));
    expect(store.settings['lock'], true);
    await tap(tester, find.text('Kota'));
    await load(tester);
    await tester.enterText(find.byType(EditableText), 'garut');
    await tester.pump(const Duration(seconds: 1));
    await picture(tester, 'kota');
    await tap(tester, find.textContaining('Garut'));
    expect(store.online['city']['id'], '1');
    expect(find.byType(BottomSheet), findsNothing);
    await tap(tester, find.text('Data internet'));
    expect(find.text('Terakhir diperbarui'), findsOneWidget);
    await tap(tester, find.text('×'));
    await tap(tester, find.text('Tentang Istiqomah'));
    expect(find.textContaining('Dibuat oleh Hafidz'), findsOneWidget);
    await picture(tester, 'tentang');
    await tap(tester, find.text('Semua lisensi'));
    expect(find.text('Versi $appVersion'), findsWidgets);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Privasi'), findsOneWidget);
    await close(tester);
  });

  testWidgets('terkunci sampai diperiksa', (tester) async {
    final data = used();
    (data['settings'] as Item)['lock'] = true;
    await open(tester, data: data); // HP tiruan langsung menjawab ok
    expect(find.text('Catatan hari ini'), findsOneWidget);
    store.locked = true;
    store.tick();
    await tester.pump();
    expect(find.text('Catatan hari ini'), findsNothing);
    await picture(tester, 'terkunci');
    await tap(tester, find.text('Buka'));
    expect(find.text('Catatan hari ini'), findsOneWidget);
    await close(tester);
  });

  testWidgets('isi Keuangan dan Kalender untuk data contoh 4.2', (tester) async {
    await open(tester, data: {'version': 3, ...copyOf(sample['sets'][0]['data'] as Item), 'settings': {'onboarded': true, 'autoSalat': true, 'gold': 1500000}}, size: const Size(360, 6000));
    for (final (menu, tab, name) in const [('Keuangan', '', 'uang'), ('Keuangan', 'Riwayat', 'riwayat'), ('Keuangan', 'PnL', 'pnl-bulan'), ('Keuangan', 'Rencana', 'rencana'), ('Jadwal', 'Kalender', 'kalender'), ('Lainnya', 'Rekap habit', 'rekap')]) {
      await tap(tester, find.text(menu).last);
      if (tab.isNotEmpty) await tap(tester, find.text(tab).first);
      await picture(tester, name);
      words(tester, name);
    }
    await close(tester);
  });

  testWidgets('Keuangan: dompet, catatan, kurs, batas, target, utang, dan zakat', (tester) async {
    final data = <String, dynamic>{'version': 3, 'habits': <dynamic>[], 'settings': <String, dynamic>{'onboarded': true}};
    await open(tester, data: data);
    Future<void> field(int index, String text) async {
      final sheet = find.descendant(of: find.byType(BottomSheet), matching: find.byType(EditableText));
      await tester.enterText((sheet.evaluate().isEmpty ? find.byType(EditableText) : sheet).at(index), text);
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200)); // menunggu layar selesai bergulir ke kolomnya
      }
    }

    num saldo(String name) => store.saldo[store.list('wallets').firstWhere((wallet) => wallet['name'] == name)['id']]!;
    await tap(tester, find.text('Keuangan'));
    await picture(tester, 'uang-awal');
    await field(0, '500.000');
    await tap(tester, find.text('Akun trading'));
    await field(1, '100');
    await tap(tester, find.text('Buat dompet'));
    expect(find.text('Rp2.125.000'), findsOneWidget); // 500.000 + 100 USD x 16.250

    // Keluar: kategori wajib dipilih, dan saldo minus diberi tahu.
    await tap(tester, find.text('Catat uang'));
    await field(0, '600.000');
    expect(find.text('Uangnya kurang. Saldo Uang tunai akan menjadi -Rp100.000.'), findsOneWidget);
    await tap(tester, find.text('Simpan'));
    expect(store.tx, isEmpty);
    await field(0, '25.000');
    await tap(tester, find.text('Makan dan minum'));
    await picture(tester, 'catat-uang');
    await tap(tester, find.text('Simpan'));
    expect(saldo('Uang tunai'), 475000);

    // Pindah dari trading: yang diterima diperkirakan dari kurs, lalu bisa diganti.
    await tap(tester, find.text('Tarik uang dari trading'));
    await field(0, '10,5');
    expect(find.text('170.625'), findsOneWidget);
    await field(1, '170.000');
    await picture(tester, 'tarik');
    await tap(tester, find.text('Simpan'));
    expect([saldo('Akun trading'), saldo('Uang tunai')], [89.5, 645000]);

    // Mengubah dompet asal mengganti mata uang, jadi angka berkoma tidak lagi terbaca.
    await tap(tester, find.text('Tarik uang dari trading'));
    await field(0, '7,25');
    await tap(tester, find.text('Akun trading').last);
    await tap(tester, find.text('Uang tunai').last);
    expect(find.text('Tulis angkanya saja, misalnya 25.000'), findsOneWidget);
    expect(tester.widget<Btn>(find.widgetWithText(Btn, 'Simpan')).onTap, isNull);
    await tap(tester, find.text('×'));

    // Menyamakan saldo menjadi penyesuaian, bukan pengeluaran.
    await tap(tester, find.text('Uang tunai').first);
    await field(1, '640.000');
    await picture(tester, 'ubah-dompet');
    expect(find.text('Hapus'), findsNothing); // dompet bersaldo tidak bisa dihapus
    expect(find.textContaining('pindahkan dulu uangnya'), findsOneWidget);
    await tap(tester, find.text('Simpan'));
    expect(saldo('Uang tunai'), 640000);
    await tap(tester, find.text('Riwayat'));
    await tap(tester, find.text('Penyesuaian saldo'));
    await picture(tester, 'penyesuaian');
    await tap(tester, find.text('Hapus catatan'));
    expect(saldo('Uang tunai'), 645000);
    await tap(tester, find.text('Urungkan'));
    expect(saldo('Uang tunai'), 640000);
    await tap(tester, find.text('Makan dan minum'));
    await tap(tester, find.text('Hapus'));
    expect(saldo('Uang tunai'), 665000);

    Future<void> plan(String name) async {
      if (find.text('Batas belanja').evaluate().isEmpty || find.text('Rencana').evaluate().isEmpty) {
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }
      await tap(tester, find.text(name));
    }

    await tap(tester, find.text('Rencana'));
    await plan('Batas belanja');
    await tap(tester, find.text('Atur'));
    await picture(tester, 'rencana-atur');
    await tap(tester, find.text('Belanja'));
    await field(1, '50.000');
    await tap(tester, find.text('Simpan'));
    await tap(tester, find.text('Selesai'));
    expect(find.text('Sisa Rp50.000'), findsOneWidget);
    await picture(tester, 'batas');

    await plan('Target tabungan');
    await tap(tester, find.text('Tambah'));
    await tap(tester, find.text('Simpan'));
    expect(find.text('Nama belum diisi.'), findsOneWidget);
    await field(0, 'Umrah');
    await field(1, '1.000.000');
    await tap(tester, find.text('Pilih tanggal'));
    expect(find.text('Desember 2026'), findsOneWidget);
    await picture(tester, 'pilih-tanggal');
    await tap(tester, find.descendant(of: find.byType(DatePickerDialog), matching: find.text('31')).hitTestable());
    await tap(tester, find.text('Pilih'));
    expect(find.text('31 Des 2026'), findsOneWidget);
    await tap(tester, find.text('Simpan'));
    await tap(tester, find.text('Tabung'));
    await field(0, '250.000');
    await tap(tester, find.text('Simpan'));
    expect([saldo('Umrah'), saldo('Uang tunai')], [250000, 415000]);
    expect(find.text('25%'), findsOneWidget);

    await picture(tester, 'target');
    await plan('Utang piutang');
    await tap(tester, find.text('Tambah'));
    await field(0, 'Budi');
    await field(1, '100.000');
    await picture(tester, 'utang-baru');
    await tap(tester, find.text('Simpan'));
    expect(saldo('Uang tunai'), 515000);
    await tap(tester, find.text('Budi'));
    await field(0, '150.000');
    expect(find.text('Jumlahnya lebih besar dari sisa Rp100.000.'), findsOneWidget);
    await field(0, '40.000');
    await picture(tester, 'utang-bayar');
    await tap(tester, find.text('Catat pembayaran'));
    expect(saldo('Uang tunai'), 475000);
    expect(find.text('Rp60.000'), findsWidgets);
    await picture(tester, 'utang');

    await plan('Zakat mal');
    await field(0, '20.000'); // nisab 1.700.000
    expect(find.text('Zakat 2,5%'), findsOneWidget);
    await tap(tester, find.text('Catat pembayaran zakat'));
    await picture(tester, 'zakat');
    await tap(tester, find.text('Simpan'));
    expect(store.tx.values.last['category'], 'zakat');

    await plan('Sedekah');
    await tap(tester, find.text('Catat sedekah'));
    await tap(tester, find.text('×'));
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await picture(tester, 'rencana-ringkas');

    // Dari Hari ini, Pengeluaran langsung membuka formnya.
    await tap(tester, find.text('Hari ini'));
    await tap(tester, find.text('Pengeluaran'));
    expect(find.text('Catat uang'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Kalender: pindah bulan, Hijriah, lembar hari, dan jadwal', (tester) async {
    await open(tester, data: used());
    await tap(tester, find.text('Jadwal').last);
    await tap(tester, find.text('Kalender'));
    expect(find.text('Desember 2026'), findsOneWidget);
    expect(find.text('Jumadilakhir - Rajab 1448 H'), findsOneWidget);
    await tester.fling(find.text('15').first, const Offset(-200, 0), 800);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Januari 2027'), findsOneWidget);
    await tap(tester, find.text('Kembali ke bulan ini'));
    await tap(tester, find.text('Tanggal utama'));
    await tap(tester, find.text('Hijriah'));
    expect(find.text('Rajab 1448 H'), findsOneWidget);
    await picture(tester, 'kalender-hijriah');
    await tap(tester, find.text('Tanggal utama'));
    await tap(tester, find.text('Masehi').last);

    await tap(tester, find.text('14').first);
    await picture(tester, 'hari');
    expect(find.text('Senin, 14 Desember 2026'), findsOneWidget);
    await tap(tester, find.text('+ Tambah'));
    await picture(tester, 'tambah');
    await tap(tester, find.text('Jadwal').last);
    await tap(tester, find.text('Simpan'));
    expect(find.text('Nama belum diisi.'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).first, 'Kajian Subuh');
    await picture(tester, 'agenda');
    await tap(tester, find.text('14 Des 2026'));
    await tap(tester, find.descendant(of: find.byType(DatePickerDialog), matching: find.text('25')).hitTestable());
    await tap(tester, find.text('Pilih'));
    await tap(tester, find.text('Simpan'));
    // Lembarnya ikut pindah ke tanggal jadwalnya.
    expect(find.text('Jumat, 25 Desember 2026'), findsOneWidget);
    expect(find.text('Umat Kristiani merayakan kelahiran Yesus Kristus.'), findsOneWidget);
    await picture(tester, 'hari-depan');
    await tap(tester, find.text('Kajian Subuh').last);
    await tap(tester, find.text('Ubah').last);
    await tap(tester, find.text('Hapus'));
    expect(store.list('agenda').any((item) => item['title'] == 'Kajian Subuh'), false);
    await tap(tester, find.text('×'));

    await tap(tester, find.text('Lainnya').last);
    await tap(tester, find.text('Rekap habit'));
    await tap(tester, find.text('11').first);
    expect(find.text('Jumat, 11 Des'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7)); // pesan singkatnya hilang
    for (final (page, part) in const [('Kemajuan tiap habit', 'Kemajuan habit'), ('Level dan lencana', 'Lencana')]) {
      await tap(tester, find.text('Lainnya').last);
      await tap(tester, find.text('Rekap habit'));
      await tap(tester, find.text(page));
      expect(find.text(part), findsOneWidget);
      await picture(tester, part.toLowerCase().replaceAll(' ', '-'));
    }
    await close(tester);
  });

  testWidgets('Tugas dan jadwal: tulis, langkah, selesai, pindah, berulang, dan bagikan', (tester) async {
    await open(tester, data: {...used(), 'agenda': <dynamic>[]});
    await tap(tester, find.text('Tambah'));
    await tap(tester, find.text('Tugas').last);
    await tap(tester, find.text('Simpan'));
    expect(find.text('Nama belum diisi.'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).first, 'Laporan basis data');
    await tap(tester, find.text('Kelompok, langkah, dan lainnya'));
    await tap(tester, find.text('Kuliah'));
    for (final step in ['Kumpulkan data', 'Tulis bab 1']) {
      await tester.enterText(find.byType(EditableText).at(1), step);
      await tap(tester, find.bySemanticsLabel('Tambah langkah'));
    }
    await tap(tester, find.text('Penting'));
    await picture(tester, 'tugas-form');
    await tap(tester, find.text('Simpan'));
    final task = store.tasks.single;
    expect([task['title'], task['due'], task['group'], task['star'], (task['steps'] as List).length], ['Laporan basis data', '2026-12-14', 'Kuliah', true, 2]);
    expect(find.text('Hari ini, Kuliah, 0 dari 2 langkah'), findsOneWidget);
    await tap(tester, find.text('Laporan basis data'));
    await tap(tester, find.text('Kumpulkan data'));
    await picture(tester, 'tugas-rincian');
    await tap(tester, find.text('Pindah ke besok'));
    expect(task['due'], '2026-12-15');
    expect(find.text('Laporan basis data'), findsNothing); // bukan urusan hari ini lagi
    await tap(tester, find.text('Urungkan'));
    expect(task['due'], '2026-12-14');
    await tap(tester, find.bySemanticsLabel('Laporan basis data').first);
    expect(task['done'], '2026-12-14');

    // Jadwal kuliah setiap Selasa dan Kamis.
    await tap(tester, find.text('Jadwal').last);
    expect(find.text('Semua tugas selesai'), findsOneWidget);
    await tap(tester, find.text('Pekan'));
    await tap(tester, find.text('Jadwal baru'));
    await tester.enterText(find.byType(EditableText).first, 'Pemrograman Desktop');
    await tap(tester, find.text('Sel').last);
    await tap(tester, find.text('Kam').last);
    await tap(tester, find.text('Pilih jam'));
    await tap(tester, find.text('Pilih').last);
    await tap(tester, find.text('Tempat, teman, dan pengingat'));
    await tester.enterText(find.byType(EditableText).at(1), 'Lab 3');
    await tester.enterText(find.byType(EditableText).at(2), 'Budi, Ani');
    await picture(tester, 'jadwal-form');
    await tap(tester, find.text('Simpan'));
    final item = store.list('agenda').single;
    expect([item['date'], item['time'], item['days'], item['friends'], item['remind']], ['2026-12-15', '07:00', [2, 4], ['Budi', 'Ani'], 30]);
    expect(find.text('Pemrograman Desktop'), findsNWidgets(2));
    await picture(tester, 'pekan-jadwal');
    await tap(tester, find.text('Pemrograman Desktop').last);
    await picture(tester, 'jadwal-rincian');
    await tap(tester, find.text('Bagikan ke teman'));
    expect(phone.calls.last, 'bagikan Pemrograman-Desktop.ics');
    expect(phone.sharedText, contains('Setiap Selasa, Kamis, mulai 17 Desember 2026'));
    await tap(tester, find.text('Ubah'));
    await tap(tester, find.text('Hapus'));
    expect(store.list('agenda'), isEmpty);
    await tester.pump(const Duration(seconds: 7));
    await tap(tester, find.bySemanticsLabel('Pekan berikutnya'));
    expect(find.text('Pekan depan'), findsOneWidget);

    // Tugas disembunyikan: tab Jadwal langsung ke Pekan, dan tombol kembali tetap ke Hari ini.
    store.setHidden('hideTasks', true);
    await tester.pump();
    await tap(tester, find.text('Jadwal').last);
    expect(find.text('Tugas'), findsNothing);
    expect(find.text('Pekan ini'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Catatan hari ini'), findsOneWidget);
    await close(tester);
  });

  testWidgets('bangkit lagi, setelah apa, ringkasan malam, dan bagian yang disembunyikan', (tester) async {
    final data = used();
    Item habit(String title, [Item more = const {}]) => {'id': title, 'title': title, 'group': 'sehat', 'days': [1, 2, 3, 4, 5, 6, 7], 'time': '', 'archived': null, 'created': '2026-12-01', 'target': 1, 'unit': '', 'step': 1, ...more};
    (data['habits'] as List)
      ..removeWhere((item) => item['group'] != 'salat')
      ..addAll([habit('Lari pagi', {'target': 30, 'unit': 'menit', 'step': 10}), habit('Baca buku', {'after': 'Isya'})]);
    data
      ..['log'] = <String, dynamic>{for (var i = 5; i < 11; i++) '2026-12-0$i'.replaceAll('010', '10'): ['Lari pagi', 'Baca buku']}
      ..['counts'] = <String, dynamic>{}
      ..['agenda'] = <dynamic>[{'id': 'a', 'date': '2026-12-15', 'title': 'Rapat BEM', 'time': '09:00', 'end': '10:00'}]
      ..['tasks'] = <dynamic>[{'id': 't', 'title': 'Laporan', 'due': '2026-12-14', 'time': '', 'group': 'Kuliah', 'star': false, 'steps': <dynamic>[], 'note': '', 'remind': 'auto', 'created': '2026-12-13', 'done': null}];
    await open(tester, data: data, size: const Size(360, 1700));
    expect(find.text('Mulai lagi, sedikit saja'), findsOneWidget);
    expect(find.textContaining('Catatan terbaikmu 6 hari beruntun'), findsOneWidget);
    await picture(tester, 'bangkit');
    await tap(tester, find.text('Mulai dengan 10 menit'));
    expect(store.map('counts')[store.today]['Lari pagi'], 10);
    expect(find.text('Mulai lagi, sedikit saja'), findsNothing);
    // Habit yang menempel pada Isya ada di bagian Malam.
    await tap(tester, find.text('Malam'));
    expect(find.textContaining('Setelah Isya'), findsOneWidget);

    time = DateTime(2026, 12, 14, 20, 30);
    store.tick();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Ringkasan hari ini'), findsOneWidget);
    expect(find.text('09:00 sampai 10:00, Rapat BEM'), findsOneWidget);
    await picture(tester, 'malam');
    await tap(tester, find.text('Pindah ke besok'));
    expect(store.tasks.single['due'], '2026-12-15');
    await tap(tester, find.bySemanticsLabel('Tutup Ringkasan hari ini'));
    expect(find.text('Ringkasan hari ini'), findsNothing);

    await tap(tester, find.text('Lainnya'));
    await tap(tester, find.text('PnL trading'));
    expect(find.text('Keuangan'), findsNWidgets(2));
    await tap(tester, find.text('Dompet, catatan, dan rencana uang'));
    expect(find.text('Keuangan'), findsOneWidget); // tinggal pengaturannya, menunya hilang
    await tap(tester, find.text('Hari ini'));
    expect((find.text('PnL').evaluate().length, find.text('Pengeluaran').evaluate().length, find.text('Jurnal').evaluate().length), (0, 0, 1));
    time = DateTime(2026, 12, 14, 14, 37);
    await close(tester);
  });

  testWidgets('halaman rincian bisa digeser untuk kembali, dan tempat gulirnya diingat', (tester) async {
    await open(tester, data: used());
    await tap(tester, find.text('Lainnya'));
    await tap(tester, find.text('Tentang Istiqomah'));
    expect(find.text('Privasi'), findsOneWidget);
    expect(find.text('Catatanku'), findsNothing);
    // Digeser sedikit lalu dilepas: halamannya kembali ke tempat semula.
    var drag = await tester.startGesture(const Offset(40, 400));
    for (var i = 0; i < 5; i++) {
      await drag.moveBy(const Offset(20, 0));
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(find.text('Catatanku'), findsOneWidget); // halaman sebelumnya mengintip
    await picture(tester, 'geser-kembali');
    await tester.pump(const Duration(milliseconds: 300));
    await drag.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect((find.text('Privasi').evaluate().length, find.text('Catatanku').evaluate().length), (1, 0));
    drag = await tester.startGesture(const Offset(40, 400));
    for (var i = 0; i < 12; i++) {
      await drag.moveBy(const Offset(22, 0));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await drag.up();
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect((find.text('Privasi').evaluate().length, find.text('Catatanku').evaluate().length), (0, 1));
    expect(find.text('Tentang Istiqomah').hitTestable(), findsOneWidget); // masih di bawah, seperti saat ditinggalkan
    // Tab yang diketuk lagi mulai dari atas.
    await tap(tester, find.text('Lainnya').last);
    expect(find.text('Catatanku').hitTestable(), findsOneWidget);
    // Di tengah perpindahan antar tab.
    await tester.tap(find.text('Ibadah'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    await picture(tester, 'pindah-tab');
    await tester.pump(const Duration(milliseconds: 400));
    await close(tester);
  });

  testWidgets('susunan di HP lipat, tablet, dan HP yang direbahkan', (tester) async {
    for (final (name, size, columns, side) in const [('lipat', Size(674, 840), 2, false), ('lipat-luar', Size(320, 780), 1, false), ('tablet-rebah', Size(1280, 800), 3, true), ('tablet-tegak', Size(800, 1280), 2, false), ('hp-rebah', Size(780, 360), 2, true)]) {
      await open(tester, data: used(), size: size);
      final lefts = {for (final item in find.byType(AppCard).evaluate()) tester.getTopLeft(find.byElementPredicate((element) => element == item)).dx.round()};
      expect(lefts.length, columns, reason: name);
      expect(tester.getCenter(find.text('Ibadah').last).dx < 90, side, reason: name);
      await picture(tester, 'susun-$name-hari-ini');
      for (final tab in ['Ibadah', 'Keuangan', 'Jadwal', 'Lainnya']) {
        await tester.tap(find.text(tab).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        if (tab == 'Jadwal') await tap(tester, find.text('Kalender'));
        await picture(tester, 'susun-$name-${tab.toLowerCase()}');
      }
      await close(tester);
    }
  });

  testWidgets('isi Ibadah untuk data contoh 4.2', (tester) async {
    await open(tester, data: {'version': 3, ...copyOf(sample['sets'][0]['data'] as Item), 'settings': {'onboarded': true}}, size: const Size(360, 9000));
    store.change('quran', {'last': {'surah': 36, 'ayat': 5, 'page': 440}});
    await load(tester, find.text('Ibadah').last);
    words(tester, 'ibadah');
    await load(tester, find.text("Al-Qur'an").first);
    words(tester, 'quran');
    for (final part in ['Juz', 'Tersimpan']) {
      await tap(tester, find.text(part).first);
      words(tester, 'quran-${part.toLowerCase()}');
    }
    await load(tester, find.text('Surah').first);
    await load(tester, find.text("Al-A'la"));
    words(tester, 'baca');
    expect(find.text('Ayat 19'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await load(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await load(tester);
    await load(tester, find.text('Dzikir dan tasbih'));
    words(tester, 'tasbih');
    for (final part in ['Pagi', 'Petang', 'Usai salat']) {
      await tap(tester, find.text(part));
      words(tester, 'dzikir-${part.split(' ').last.toLowerCase()}');
    }
    await close(tester);
  });

  testWidgets("Al-Qur'an: cari, baca, ingat posisi, simpan ayat, dan tafsir", (tester) async {
    await open(tester);
    store.settings['onboarded'] = true;
    store.tick();
    await tester.pump();
    await load(tester, find.text('Ibadah').last);
    await picture(tester, 'ibadah');
    expect(find.text('Jadwal salat Kota Bandung (Barat)'), findsOneWidget);
    await load(tester, find.text("Al-Qur'an"));
    await picture(tester, 'quran');
    expect(find.text('An-Nas', skipOffstage: false), findsOneWidget);
    await load(tester, find.text('Juz'));
    expect(find.text("Mulai An-Naba' ayat 1"), findsOneWidget);
    await tap(tester, find.text('Surah'));
    await tester.enterText(find.byType(EditableText), '2:255');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Al-Baqarah: 255'), findsOneWidget);
    await load(tester, find.text('Al-Baqarah: 255'));
    // Ayat yang dituju tepat di atas layar, dan hanya sebagian surah yang disusun.
    final verse = find.textContaining((jsonDecode(File('assets/quran/surah/2.json').readAsStringSync()) as List)[254][0] as String);
    expect(tester.getTopLeft(verse).dy, inInclusiveRange(0, 30));
    expect(find.text('Ayat 1'), findsNothing);
    expect(store.settings['quran']['last'], {'surah': 2, 'ayat': 255, 'page': 42});
    await picture(tester, 'baca');
    // Menggulir ke atas memperlihatkan ayat sebelumnya, dan posisinya ikut diingat.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(store.settings['quran']['last']['ayat'], lessThan(255));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(store.settings['quran']['last']['ayat'], 255);

    // Lembar ayat
    await load(tester, find.text('Ayat 255'));
    expect(find.text('QS Al-Baqarah: 255'), findsOneWidget);
    await tap(tester, find.text('Simpan ayat'));
    await tap(tester, find.text('Tulis catatan'));
    await tester.enterText(find.byType(EditableText), 'Ayat Kursi');
    await tester.pump(const Duration(seconds: 1));
    await tap(tester, find.text('Simpan catatan'));
    expect(store.list('marks').single, {'id': '2:255', 'surah': 2, 'ayat': 255, 'date': '2026-12-14', 'note': 'Ayat Kursi'});
    await load(tester, find.text('Baca tafsir'));
    expect(find.textContaining('Tafsir belum bisa diunduh'), findsOneWidget);
    var asked = 0;
    net = (url) async {
      asked++;
      expect(url, 'https://equran.id/api/v2/tafsir/2');
      return utf8.encode(jsonEncode({'data': {'tafsir': [{'ayat': 254, 'teks': 'lain'}, {'ayat': 255, 'teks': 'Allah <i>Maha Esa</i>.\n\nSifat”sifat-Nya.'}]}}));
    };
    await load(tester, find.text('Coba lagi'));
    expect(find.text('Allah Maha Esa.'), findsOneWidget);
    expect(find.text('Sifat - sifat-Nya.'), findsOneWidget);
    await picture(tester, 'ayat');
    await tap(tester, find.text('×'));
    net = (url) async => throw const SocketException('mati'); // sesudahnya dibaca dari simpanan
    Directory('${phone.place.path}/mushaf').createSync(recursive: true); // huruf mushaf unduhan 5.0
    await tester.runAsync(store.library.removeOldFonts); // berkas sungguhan, di luar jam palsu tes
    expect(Directory('${phone.place.path}/mushaf').existsSync(), false);
    await load(tester, find.text('Ayat 255'));
    await load(tester, find.text('Baca tafsir'));
    expect(find.text('Allah Maha Esa.'), findsOneWidget);
    expect(asked, 1);
    await tap(tester, find.text('×'));

    // Kembali: daftar simpanan, dan lanjut membaca
    await tester.binding.handlePopRoute();
    await tester.pump();
    await load(tester);
    await tap(tester, find.text('Tersimpan'));
    expect(find.text('Ayat Kursi'), findsOneWidget);
    await load(tester, find.text('Lanjutkan membaca'));
    expect(find.text('Ayat ${store.settings['quran']['last']['ayat']}', skipOffstage: false), findsOneWidget);
    await close(tester);
  });

  testWidgets('Per halaman: huruf pengganti, huruf unduhan, geser, dan khatam', (tester) async {
    await open(tester);
    store.settings['onboarded'] = true;
    store.tick();
    await tester.pump();
    await tap(tester, find.text('Ibadah').last);
    await load(tester, find.text("Al-Qur'an"));
    await tap(tester, find.text('Buat target'));
    expect(find.text('Sekitar 21 halaman setiap hari.'), findsOneWidget);
    await tap(tester, find.text('60 hari'));
    await picture(tester, 'khatam');
    await tap(tester, find.text('Simpan'));
    expect(store.khatam!['due'], '2027-02-11');
    await tester.enterText(find.byType(EditableText), 'xyz');
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Tidak ditemukan'), findsOneWidget);
    await tap(tester, find.text('Halaman'));
    await tester.enterText(find.byType(EditableText), '50');
    await tester.pump(const Duration(seconds: 1));
    await load(tester, find.text('Buka halaman'));
    expect(find.text('Halaman 50'), findsOneWidget);
    expect(find.text("Ali 'Imran, juz 3"), findsOneWidget);
    await picture(tester, 'halaman');
    expect(store.settings['quran']['last'], {'surah': 3, 'ayat': 1, 'page': 50});
    await reach(tester, find.text('Sudah dibaca sampai halaman 50'));
    await load(tester, find.text('Sudah dibaca sampai halaman 50'));
    expect(store.khatam!['log'], {'2026-12-14': 50});

    // Halaman ditarik dari kiri ke kanan = halaman berikutnya
    await tester.drag(find.byType(MushafPage), const Offset(150, 0));
    await load(tester);
    expect(find.text('Halaman 51'), findsOneWidget);
    await tester.drag(find.byType(MushafPage), const Offset(-150, 0));
    await load(tester);
    expect(find.text('Halaman 50'), findsOneWidget);
    await load(tester, find.bySemanticsLabel('Tampilan dan qari'));
    await picture(tester, 'tampilan-qari');
    await tap(tester, find.text('Tampilkan bacaan latin'));
    expect(store.settings['quran']['latin'], false);
    await tap(tester, find.text('×'));
    await load(tester, find.text('Per ayat'));
    expect(find.text("Ali 'Imran"), findsWidgets);
    await close(tester);
  });

  testWidgets('Murottal: urut, jeda, lanjut ke surah berikutnya, galat, dan berhenti saat keluar', (tester) async {
    await open(tester);
    store.settings['onboarded'] = true;
    store.tick();
    await tester.pump();
    await tap(tester, find.text('Ibadah').last);
    await load(tester, find.text("Al-Qur'an"));
    await tester.enterText(find.byType(EditableText), '1:6');
    await tester.pump(const Duration(seconds: 1));
    await load(tester, find.text('Al-Fatihah: 6'));
    const base = 'https://cdn.equran.id/audio-partial/Misyari-Rasyid-Al-Afasi';
    await reach(tester, find.textContaining('Putar murottal dari ayat'));
    store.murottal.play('Misyari-Rasyid-Al-Afasi', 1, 6);
    await tester.pump();
    expect(phone.calls.last, 'baca 001006.mp3 001007.mp3');
    await picture(tester, 'murottal');
    await tap(tester, find.bySemanticsLabel('Jeda'));
    expect(phone.calls.last, 'jeda');
    phone.heard('paused', '$base/001006.mp3');
    await tester.pump();
    await tap(tester, find.bySemanticsLabel('Lanjutkan'));
    phone.heard('playing', '$base/001006.mp3');
    phone.heard('ended', '$base/001006.mp3');
    phone.heard('ended', '$base/001006.mp3'); // kabar yang terlambat tidak melompati ayat
    await load(tester);
    expect(find.text('Al-Fatihah ayat 7'), findsOneWidget);
    phone.heard('ended', '$base/001007.mp3');
    await load(tester);
    expect(find.text('Al-Baqarah ayat 1'), findsOneWidget);
    expect(find.text('Sapi, 286 ayat'), findsOneWidget); // tampilannya ikut pindah surah
    expect(phone.calls.last, 'baca 002001.mp3 002002.mp3');
    phone.heard('error', '$base/002001.mp3');
    await tester.pump();
    expect(find.text('Murottal tidak bisa diputar. Periksa internet, lalu coba lagi.'), findsOneWidget);
    store.murottal.play('Yasser-Al-Dosari', 2, 1);
    await tester.pump();
    await tap(tester, find.text('Hari ini').last);
    expect(store.murottal.playing, null);
    expect(phone.calls.last, 'berhenti');
    await close(tester);
  });

  testWidgets('Dzikir dan tasbih', (tester) async {
    await open(tester);
    store.finishSetup([{'group': 'ibadah', 'title': 'Dzikir pagi', 'days': everyDay}]);
    await tester.pump();
    await tap(tester, find.text('Ibadah').last);
    await load(tester, find.text('Dzikir dan tasbih'));
    expect(find.text('Wirid setelah Dzuhur'), findsOneWidget); // jam 14.37, sesudah Dzuhur
    await tap(tester, find.text('Tasbih').first);
    final box = find.bySemanticsLabel(RegExp('Tambah hitungan Subhanallah'));
    for (var i = 0; i < 33; i++) {
      await tester.tap(box);
      await tester.pump();
    }
    expect(find.text('33'), findsOneWidget);
    expect(find.text('dari 33, sudah 1 putaran'), findsOneWidget);
    expect(phone.buzzes.last, 250);
    await tester.tap(box);
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
    await picture(tester, 'tasbih');
    await tap(tester, find.text('Alhamdulillah'));
    expect(store.settings['tasbih'], {'count': 0, 'target': 33, 'text': 1});

    await tap(tester, find.text('Pagi'));
    await picture(tester, 'dzikir');
    expect(find.text("Al-Ma'tsurat Sughro pagi"), findsOneWidget);
    expect(find.text('0 dari 33'), findsOneWidget);
    await tap(tester, find.text('Sumber').first);
    final items = (jsonDecode(File('assets/dzikir.json').readAsStringSync())['sughro-pagi'] as List).cast<Item>();
    for (final (i, item) in items.indexed) {
      for (var n = 0; n < (item['count'] as int) - (i == items.length - 1 ? 1 : 0); n++) {
        store.countDzikir('sughro-pagi-$i', n + 1);
      }
    }
    await tester.pump();
    expect(find.text('32 dari 33'), findsOneWidget);
    final id = store.active.firstWhere((habit) => habit['title'] == 'Dzikir pagi')['id'];
    expect(checked(store.log, store.today, id), false);
    final last = find.byKey(ValueKey('sughro-pagi-${items.length - 1}'));
    await load(tester);
    final button = find.descendant(of: last, matching: find.textContaining(RegExp('^(Baca \\(|Sudah dibaca)')));
    await tester.ensureVisible(button);
    await tap(tester, button);
    await tester.ensureVisible(find.text('Alhamdulillah, selesai'));
    await tester.pump();
    expect(find.text('Alhamdulillah, selesai'), findsOneWidget);
    expect(checked(store.log, store.today, id), true); // habit dengan nama yang sama ikut tercentang
    await tap(tester, find.text('Ulangi dari awal'));
    expect(find.text('0 dari 33'), findsOneWidget);
    await tap(tester, find.text('Kubro'));
    expect(store.settings['matsurat'], 'kubro');
    expect(find.text('0 dari 44'), findsOneWidget);

    // Wirid usai salat: tahlil 10 kali dan doa khusus hanya setelah Subuh dan Maghrib
    await tap(tester, find.text('Usai salat'));
    await tap(tester, find.text('Subuh').last);
    expect(find.text('Wirid setelah Subuh'), findsOneWidget);
    expect(find.text('0 dari 15'), findsOneWidget);
    expect(find.text('Baca (0 dari 10)'), findsOneWidget);
    await tap(tester, find.text('Dzuhur').last);
    expect(find.text('0 dari 14'), findsOneWidget);
    expect(find.text('Baca (0 dari 10)'), findsNothing);
    await picture(tester, 'wirid');
    await close(tester);
  });

  testWidgets("5.1: qadha, hari puasa sunah, dan pengingat Al-Ma'tsurat", (tester) async {
    await open(tester, data: used(), size: const Size(360, 3000));
    await tap(tester, find.text('Ibadah').last);
    await tap(tester, find.text('Qadha'));
    await tap(tester, find.bySemanticsLabel('Tambah satu Subuh yang perlu diganti'));
    await tap(tester, find.bySemanticsLabel('Tambah satu Subuh yang perlu diganti'));
    await tap(tester, find.bySemanticsLabel('Sudah mengganti satu Subuh'));
    expect(store.qadha['subuh'], 1);
    expect(find.text('Qadha Subuh tinggal 1.'), findsWidgets);
    await picture(tester, 'qadha');
    await tap(tester, find.text('×'));
    expect(find.text('1 salat atau puasa perlu diganti'), findsOneWidget);

    await tap(tester, find.text('Lainnya').last);
    await tap(tester, find.text('Habit'));
    await tap(tester, find.text('Tambah'));
    await tester.enterText(find.byType(EditableText).first, 'Puasa');
    for (final day in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']) {
      await tap(tester, find.text(day).last);
    }
    await tap(tester, find.text('Hari puasa sunah'));
    await picture(tester, 'habit-puasa');
    await tap(tester, find.text('Simpan'));
    expect(store.active.last['days'], [fastDay]);
    expect(find.text('hari puasa sunah'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tap(tester, find.text("Pengingat Al-Ma'tsurat"));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect(store.settings['matsuratRemind'], true);
    expect(phone.plans.last['items'].where((item) => item['id'] == 'matsurat-pagi'), isNotEmpty);

    // Pengingat yang diketuk membuka Al-Ma'tsurat.
    phone.asked = 'dzikir';
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await load(tester);
    expect(find.text('Dzikir'), findsOneWidget);
    expect(phone.asked, 'dzikir');
    await close(tester);
  });

  testWidgets('Bacaan: tahlil, Asmaul Husna, doa, imsakiyah, dan Yasin', (tester) async {
    await open(tester, data: used(), size: const Size(360, 3000));
    await tap(tester, find.text('Ibadah').last);
    await load(tester, find.text('Bacaan'));
    expect(find.text('Dibaca 160 kali'), findsOneWidget);
    expect(find.textContaining('QS Al-Baqarah: 255'), findsNothing); // sumber terlipat
    await load(tester, find.text('Asmaul Husna'));
    expect(find.text('1. Ar-Raḥmān'), findsOneWidget);
    await load(tester, find.text('Doa'));
    expect(find.text('Berbuka puasa'), findsOneWidget);
    (store.online['schedule'] as Item)['2027-02-20'] = {'imsak': '04:22', 'subuh': '04:32', 'maghrib': '18:20'};
    await tap(tester, find.text('Imsakiyah'));
    expect(find.textContaining(' Ramadhan'), findsWidgets);
    expect(find.text('Imsak 04:22'), findsOneWidget);
    await picture(tester, 'bacaan');
    await load(tester, find.text('Tahlil'));
    await load(tester, find.text('Surah Yasin'));
    expect(find.text('Yasin'), findsWidgets);
    await close(tester);
  });

  testWidgets("Muraja'ah: tambah surah dan bagian halaman, lalu ulang dari Hari ini", (tester) async {
    await open(tester, data: used(), size: const Size(360, 3000));
    await tap(tester, find.text('Ibadah').last);
    await tap(tester, find.text("Muraja'ah hafalan"));
    await tap(tester, find.text('Tambah').last);
    await tap(tester, find.text('Simpan'));
    expect(store.hafalan.single['surah'], 114);
    await tap(tester, find.text('Tambah').last);
    await tap(tester, find.text('Halaman').last);
    await tester.enterText(find.byType(EditableText).first, '2');
    await tester.pump();
    await tap(tester, find.text('½ halaman'));
    await tap(tester, find.text('Bagian 2'));
    await load(tester, find.text('Simpan')); // isi halaman dibaca dari berkasnya
    expect(store.hafalan.last, containsPair('to', '2:5'));
    await picture(tester, 'hafalan');

    // Sudah waktunya diulang: muncul di Hari ini.
    store.data['hafalan'] = [for (final item in store.hafalan) {...item, 'due': store.today}];
    await tap(tester, find.text('Hari ini').last);
    expect(find.text('2 bagian'), findsOneWidget);
    await tap(tester, find.text("Muraja'ah"));
    await tap(tester, find.text('Lancar').first);
    expect(store.hafalan.first['step'], 1);
    expect(find.textContaining('Lancar. Diulang lagi'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Arah kiblat', (tester) async {
    await open(tester);
    store.settings['onboarded'] = true;
    store.tick();
    await tester.pump();
    await tap(tester, find.text('Ibadah').last);
    await tap(tester, find.text('Arah kiblat'));
    phone.lost = PlatformException(code: 'izin');
    await tap(tester, find.text('Gunakan lokasi HP'));
    expect(find.textContaining('Izin lokasi belum diberikan'), findsOneWidget);
    phone.lost = null;
    await tap(tester, find.text('Gunakan lokasi HP'));
    expect(store.settings['place'], {'lat': -6.92, 'lon': 107.62});
    expect(find.text('295° dari utara'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('tidak punya kompas'), findsOneWidget);
    await picture(tester, 'kiblat-tanpa-kompas');
    phone.compassEvents.add((270, false));
    await tester.pump();
    await tester.pump();
    expect(find.text('Putar ke kanan 25°'), findsOneWidget);
    await picture(tester, 'kiblat');
    for (var i = 0; i < 40; i++) {
      phone.compassEvents.add((296, true));
      await tester.pump();
    }
    await tester.pump();
    expect(find.text('Kamu sudah menghadap kiblat'), findsOneWidget);
    expect(find.textContaining('Letakkan HP mendatar'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(phone.compassEvents.hasListener, false); // sensornya mati setelah keluar
    await close(tester);
  });

  testWidgets('isi Jurnal, Cadangan, dan Lainnya untuk data contoh 4.2', (tester) async {
    await open(tester, data: {'version': 3, ...copyOf(sample['sets'][0]['data'] as Item), 'settings': {'onboarded': true}}, size: const Size(360, 5000));
    await tap(tester, find.text('Lainnya').last);
    words(tester, 'lainnya');
    await tap(tester, find.text('Jurnal'));
    words(tester, 'jurnal-bulan');
    await tap(tester, find.bySemanticsLabel('Bulan sebelumnya'));
    words(tester, 'jurnal-lalu');
    await tap(tester, find.text('Lainnya').last);
    await tap(tester, find.text('Cadangan data'));
    words(tester, 'cadangan');
    await close(tester);
  });

  testWidgets('Jurnal: tulis, ubah, pindah bulan, dan hapus', (tester) async {
    final data = used();
    data['journal'] = {'2026-12-02': {'mood': 2, 'text': 'Satu\ndua\ntiga\nempat'}, '2026-12-05': {'mood': 4, 'text': ''}, '2026-11-30': {'mood': 0, 'text': 'November'}};
    await open(tester, data: data);
    await tap(tester, find.text('Lainnya').last);
    await tap(tester, find.text('Jurnal'));
    expect(find.text('Baik 1 hari'), findsOneWidget);
    expect(find.text('November'), findsNothing);
    await tap(tester, find.text('Tulis jurnal hari ini'));
    await tap(tester, find.text('Baik').last);
    await tester.enterText(find.byType(EditableText), 'Alhamdulillah');
    await tester.pump(const Duration(seconds: 1));
    await tap(tester, find.text('Simpan'));
    expect(find.text('Baik 2 hari'), findsOneWidget);
    expect(find.text('Ubah jurnal hari ini'), findsOneWidget);
    await picture(tester, 'jurnal-daftar');
    await tap(tester, find.textContaining('Satu'));
    await tap(tester, find.text('Hapus'));
    expect(store.map('journal').containsKey('2026-12-02'), false);
    await tap(tester, find.text('Urungkan'));
    expect(find.textContaining('Satu'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Bulan sebelumnya'));
    expect(find.text('November'), findsOneWidget);
    expect(find.text('Suasana hati bulan ini'), findsNothing);
    await tap(tester, find.bySemanticsLabel('Bulan sebelumnya'));
    expect(find.text('Belum ada jurnal di bulan ini.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Cadangan data'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Cadangan: buat, batal, tolak file lain, gabung, ganti, dan batalkan', (tester) async {
    await open(tester, data: used());
    await tap(tester, find.text('Lainnya').last);
    await tap(tester, find.text('Cadangan data'));
    await picture(tester, 'cadangan');
    expect(find.text('Terakhir: belum pernah'), findsOneWidget);

    phone.shares = false;
    await load(tester, find.text('Buat file Excel'));
    expect(phone.calls.last, 'bagikan istiqomah-cadangan-2026-12-14-1437.xlsx');
    expect(store.settings['lastBackup'], null); // menu Bagikan ditutup, jadi belum dianggap dicadangkan
    expect(find.text('Sebentar, file sedang diproses.'), findsNothing);
    phone.shares = true;
    await load(tester, find.text('Buat file Excel'));
    expect(find.text('Terakhir: 14 Des 2026'), findsOneWidget);
    expect(find.textContaining('Cadangan dibuat.'), findsOneWidget);
    var before = jsonEncode(store.snapshot());
    expect(jsonEncode(readBackup(phone.shared!, time).data['wallets']), jsonEncode(store.data['wallets']));

    phone.picked = null;
    await load(tester, find.text('Pilih file'));
    expect(find.text('Isi file yang dipilih'), findsNothing);
    phone.picked = Uint8List.fromList(utf8.encode('bukan excel'));
    await load(tester, find.text('Pilih file'));
    expect(find.textContaining('File ini bukan cadangan Istiqomah.'), findsOneWidget);
    expect(find.textContaining('Data di HP tidak berubah.'), findsOneWidget);
    await picture(tester, 'cadangan-ditolak');
    phone.picked = Uint8List(20000001);
    await load(tester, find.text('Pilih file'));
    expect(find.textContaining('File terlalu besar'), findsOneWidget);
    expect(jsonEncode(store.snapshot()), before);

    phone.picked = File('test/samples/cadangan-1.xlsx').readAsBytesSync();
    final file = readBackup(phone.picked!, time).data;
    await load(tester, find.text('Pilih file'));
    await picture(tester, 'cadangan-isi');
    await load(tester, find.text('Kembalikan'));
    expect(find.textContaining('Mata uang berbeda: HP memakai USC, file memakai USD.'), findsOneWidget);
    expect(jsonEncode(store.snapshot()), before);
    store.data['currency'] = 'USD';
    before = jsonEncode(store.snapshot());
    final merged = mergeBackup(store.snapshot(), file);
    await load(tester, find.text('Kembalikan')); // bawaannya Gabungkan, karena HP sudah berisi
    expect(store.snapshot(), copyOf(merged));
    await picture(tester, 'cadangan-selesai');
    await load(tester, find.text('Batalkan pengembalian terakhir'));
    expect(jsonEncode(store.snapshot()), before);
    expect(find.text('Batalkan pengembalian terakhir'), findsNothing);

    await load(tester, find.text('Pilih file'));
    await tap(tester, find.text('Ganti semua'));
    await load(tester, find.text('Kembalikan'));
    expect(jsonEncode(store.data['journal']), jsonEncode(file['journal']));
    expect(jsonEncode(store.data['habits']), jsonEncode(file['habits']));
    await close(tester);
  });

  testWidgets('HP baru langsung disarankan Ganti semua', (tester) async {
    await open(tester, data: {'version': 3, 'habits': <dynamic>[], 'settings': {'onboarded': true}});
    phone.picked = File('test/samples/cadangan-2.xlsx').readAsBytesSync();
    await tap(tester, find.text('Lainnya').last);
    await tap(tester, find.text('Cadangan data'));
    await load(tester, find.text('Pilih file'));
    expect(tester.widget<CheckItem>(find.byWidgetPredicate((item) => item is CheckItem && item.title == 'Ganti semua')).on, true);
    await close(tester);
  });

  // Tulisan yang keluar dari tempatnya membuat tes ini gagal dengan sendirinya.
  for (final (name, size, zoom, brightness) in const [
    ('kecil-huruf-besar', Size(320, 640), 1.6, Brightness.light),
    ('huruf-200', Size(360, 760), 2.0, Brightness.dark),
    ('tablet', Size(800, 1200), 1.0, Brightness.dark),
  ]) {
    testWidgets('tampilan $name', (tester) async {
      await open(tester, data: used(), size: size, zoom: zoom, brightness: brightness);
      await picture(tester, '$name-hari-ini');
      await tap(tester, find.bySemanticsLabel('Pilihan untuk hari ini'));
      await tap(tester, find.text('×'));
      for (final page in ['Habit', 'Suara pengingat', 'Tentang Istiqomah', 'Kategori habit']) {
        await tap(tester, find.text('Lainnya').last);
        await tap(tester, find.text(page).first);
        await picture(tester, '$name-${page.toLowerCase().replaceAll(' ', '-')}');
      }
      await tap(tester, find.text('Lainnya').last);
      await tap(tester, find.text('Jurnal'));
      await picture(tester, '$name-jurnal');
      await tap(tester, find.text('Lainnya').last);
      await tap(tester, find.text('Cadangan data'));
      await picture(tester, '$name-cadangan');
      phone.picked = File('test/samples/cadangan-1.xlsx').readAsBytesSync();
      await load(tester, find.text('Pilih file'));
      await picture(tester, '$name-cadangan-isi');
      for (final (menu, tab) in const [('Keuangan', ''), ('Keuangan', 'Riwayat'), ('Keuangan', 'PnL'), ('Keuangan', 'Rencana'), ('Jadwal', 'Tugas'), ('Jadwal', 'Pekan'), ('Jadwal', 'Kalender'), ('Lainnya', 'Rekap habit')]) {
        await tap(tester, find.text(menu).last);
        if (tab.isNotEmpty) await tap(tester, find.text(tab).first);
        await picture(tester, '$name-${'$menu $tab'.trim().toLowerCase().replaceAll(' ', '-')}');
      }
      for (final (menu, tab, page) in const [('Keuangan', 'Rencana', 'Batas belanja'), ('Keuangan', 'Rencana', 'Target tabungan'), ('Keuangan', 'Rencana', 'Utang piutang'), ('Keuangan', 'Rencana', 'Sedekah'), ('Keuangan', 'Rencana', 'Zakat mal'), ('Lainnya', 'Rekap habit', 'Kemajuan tiap habit'), ('Lainnya', 'Rekap habit', 'Level dan lencana')]) {
        await tap(tester, find.text(menu).last);
        await tap(tester, find.text(tab).first);
        await tap(tester, find.text(page));
        await picture(tester, '$name-${page.toLowerCase().replaceAll(' ', '-')}');
      }
      await tap(tester, find.text('Lainnya').last);
      await picture(tester, '$name-lainnya');
      await load(tester, find.text('Ibadah').last);
      await picture(tester, '$name-ibadah');
      await load(tester, find.text("Al-Qur'an").first);
      await picture(tester, '$name-quran');
      await load(tester, find.textContaining('Al-Fatihah').first);
      await picture(tester, '$name-baca');
      await reach(tester, find.text('Ayat 1'));
      await load(tester, find.text('Ayat 1'));
      await picture(tester, '$name-ayat');
      await tester.binding.handlePopRoute();
      await tester.pump();
      await load(tester);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 3000));
      await load(tester);
      await load(tester, find.text('Per halaman'));
      await picture(tester, '$name-halaman');
      await load(tester, find.bySemanticsLabel('Tampilan dan qari'));
      await picture(tester, '$name-tampilan-qari');
      await tester.binding.handlePopRoute();
      await tester.pump();
      await load(tester);
      await tap(tester, find.text('Ibadah').last);
      await load(tester, find.text('Dzikir dan tasbih'));
      await picture(tester, '$name-tasbih');
      for (final part in ['Pagi', 'Petang', 'Usai salat']) {
        await tap(tester, find.text(part));
      }
      await picture(tester, '$name-dzikir');
      await tap(tester, find.text('Ibadah').last);
      await tap(tester, find.text('Arah kiblat'));
      await load(tester, find.text('Gunakan lokasi HP'));
      await picture(tester, '$name-kiblat');
      await tap(tester, find.text('Jadwal').last);
      await tap(tester, find.text('Kalender'));
      await tap(tester, find.text('14').first);
      await picture(tester, '$name-hari');
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tap(tester, find.text('Keuangan').last);
      await tap(tester, find.text('Tarik uang dari trading'));
      await picture(tester, '$name-tarik');
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tap(tester, find.text('Lainnya').last);
      await tap(tester, find.text('Kategori habit').first);
      await tap(tester, find.text('Tambah kategori'));
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tap(tester, find.text('Lainnya').last);
      await tap(tester, find.text('Habit').first);
      await tap(tester, find.text('Tambah'));
      await tap(tester, find.text('Dengan jumlah'));
      await picture(tester, '$name-habit-baru');
      await close(tester);
    });
    testWidgets('panduan awal $name', (tester) async {
      await open(tester, schedule: false, size: size, zoom: zoom, brightness: brightness);
      await tap(tester, find.text('Nanti saja'));
      await picture(tester, '$name-awal-2');
      await tap(tester, find.text('Lanjut'));
      await picture(tester, '$name-awal-3');
      await tap(tester, find.text('Mulai dengan salat saja'));
      expect(store.settings['onboarded'], true);
      await tap(tester, find.text('Keuangan').last);
      await tap(tester, find.text('Akun trading'));
      await tap(tester, find.text('Buat dompet'));
      expect(store.openWallets.length, 2);
      await close(tester);
    });
  }
}
