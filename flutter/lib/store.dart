import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'core/backup.dart';
import 'core/finance.dart';
import 'core/hafalan.dart';
import 'core/logic.dart';
import 'core/online.dart';
import 'core/plan.dart';
import 'core/reminders.dart';
import 'core/reward.dart';
import 'core/text.dart';
import 'phone.dart';
import 'quran/library.dart';
import 'quran/murottal.dart';

const _key = 'rutin-pips'; // nama lama dipertahankan supaya data versi sebelumnya tetap terbaca
const _undoKey = 'istiqomah-sebelum-pulih'; // salinan data sebelum pemulihan terakhir
const _onlineKey = 'istiqomah-online'; // hasil unduhan dari internet

/// Data yang ikut dicadangkan. Urutannya sama dengan 4.2 karena ikut menentukan sidik data.
const dataNames = ['habits', 'log', 'counts', 'excused', 'pnl', 'currency', 'agenda', 'categories', 'wallets', 'tx', 'moneyCats', 'debts', 'journal', 'marks', 'khatams'];
/// Data sejak 5.1. Hanya disimpan setelah dipakai, supaya data 4.2 dan sidiknya tetap sama.
const laterNames = ['qadha', 'hafalan', 'tasks'];
const everyDay = [1, 2, 3, 4, 5, 6, 7];
const salatList = [('subuh', 'Subuh'), ('dzuhur', 'Dzuhur'), ('ashar', 'Ashar'), ('maghrib', 'Maghrib'), ('isya', 'Isya')];
String salatName(String id) => salatList.firstWhere((item) => item.$1 == id).$2;
const currencies = ['USD', 'IDR', 'USC'];

List<Item> _defaultCategories() => [
      for (final (i, (id, name, icon)) in const [('ibadah', 'Ibadah', 'kubah'), ('sehat', 'Kesehatan', 'hati'), ('belajar', 'Belajar', 'buku'), ('kerja', 'Kerja', 'koper'), ('uang', 'Keuangan', 'dinar'), ('sosial', 'Keluarga dan sosial', 'pesan'), ('rumah', 'Rumah', 'rumah'), ('diri', 'Diri', 'bintang')].indexed)
        {'id': id, 'name': name, 'icon': icon, 'tone': i + 1, 'hidden': false},
    ];

Item _idea(String group, String title, {List<int> days = everyDay, int? target, String? unit, int? step}) => {'group': group, 'title': title, 'days': days, 'target': ?target, 'unit': ?unit, 'step': ?step};
final ideas = <Item>[
  _idea('ibadah', "Tilawah Al-Qur'an"), _idea('ibadah', 'Dzikir pagi'), _idea('ibadah', 'Dzikir petang'), _idea('ibadah', 'Salat Dhuha'), _idea('ibadah', 'Salat Tahajud'), _idea('ibadah', 'Salat rawatib'),
  _idea('ibadah', 'Sedekah'), _idea('ibadah', 'Puasa sunah', days: [fastDay]), _idea('ibadah', 'Baca surah Al-Kahfi', days: [5]),
  _idea('sehat', 'Minum air putih', target: 8, unit: 'gelas'), _idea('sehat', 'Jalan kaki', target: 30, unit: 'menit', step: 10), _idea('sehat', 'Olahraga', days: [2, 4, 6]), _idea('sehat', 'Makan sayur dan buah'), _idea('sehat', 'Kurangi minuman manis'), _idea('sehat', 'Tidur lebih awal'),
  _idea('belajar', 'Baca buku', target: 10, unit: 'halaman', step: 5), _idea('belajar', 'Belajar bahasa', target: 15, unit: 'menit', step: 5), _idea('belajar', 'Ulang pelajaran', days: [1, 2, 3, 4, 5]),
  _idea('kerja', 'Tulis 3 prioritas hari ini', days: [1, 2, 3, 4, 5]), _idea('kerja', 'Fokus tanpa HP', target: 60, unit: 'menit', step: 15, days: [1, 2, 3, 4, 5]),
  _idea('uang', 'Catat pengeluaran'), _idea('uang', 'Sisihkan tabungan', days: [5]), _idea('uang', 'Evaluasi trading', days: [6]),
  _idea('sosial', 'Kabari orang tua'), _idea('sosial', 'Silaturahmi', days: [7]),
  _idea('rumah', 'Rapikan kamar'), _idea('rumah', 'Bersihkan rumah', days: [6]),
  _idea('diri', 'Tulis rasa syukur'), _idea('diri', 'Batasi media sosial'),
];

Item _defaultSettings() => {
      'lock': false,
      'place': null,
      'quran': <String, dynamic>{'mode': 'ayat', 'last': null, 'latin': true, 'arti': true, 'size': 30, 'qari': 'Misyari-Rasyid-Al-Afasi'},
      'dzikir': <String, dynamic>{'day': '', 'counts': <String, dynamic>{}},
      'murajaah': 5, // batas bagian hafalan yang diulang per hari
      'matsurat': 'sughro', // Al-Ma'tsurat yang dibaca: sughro atau kubro
      'tasbih': <String, dynamic>{'count': 0, 'target': 33, 'text': 0},
      'rate': null,
      'gold': null,
      'autoSalat': false,
      'matsuratRemind': false, // pengingat Al-Ma'tsurat 15 menit setelah Subuh dan Ashar
      'motion': 'auto',
      'remindedOn': '',
      'sticky': true,
      'sounds': <String, dynamic>{'byId': <String, dynamic>{}, 'files': <dynamic>[]},
      'hijriShift': 0,
      'calendar': 'masehi',
      'theme': 'auto',
      'lastBackup': null,
      'backupMark': '',
      'snoozeUntil': '',
      // Bagian yang disembunyikan. Datanya tetap ada.
      'hideMoney': false,
      'hidePnl': false,
      'hideTasks': false,
      'comebackOn': '', // ajakan bangkit lagi ditutup pada tanggal ini
      'nightOn': '', // ringkasan malam ditutup pada tanggal ini
      'life': <dynamic>[], // keseharian yang dipilih di awal: kuliah, kerja, rumah, santai
      'onboarded': false,
    };

/// Salinan utuh yang tidak berbagi isi dengan aslinya.
Item copyOf(Item data) => jsonDecode(jsonEncode(data)) as Item;

/// Sidik data yang pendek, untuk tahu apakah ada perubahan sejak cadangan terakhir. Hasilnya sama dengan 4.2.
String markOf(Item snapshot) {
  var hash = 0;
  for (final rune in jsonEncode(snapshot).runes) {
    hash = (hash * 31 + rune).toSigned(32);
  }
  return '$hash';
}

/// Kabar baik yang dirayakan di layar.
typedef Cheer = ({String icon, String title, String text});
typedef Toast = ({String text, void Function()? undo});

/// Seluruh data aplikasi dan semua cara mengubahnya. Bentuk datanya sama dengan versi 4.2.
class Store extends ChangeNotifier {
  Store(this.phone, {DateTime Function()? clock, this.get = getJson, GetBytes bytes = getBytes}) : clock = clock ?? DateTime.now, library = Library(phone.folder, bytes), murottal = Murottal(phone) {
    now = this.clock();
  }

  final Phone phone;
  final DateTime Function() clock;
  final Library library;
  final Murottal murottal;
  final GetJson get;
  late DateTime now;

  Item data = {
    'version': 3,
    'habits': <dynamic>[], // { id, title, group, days, time, created, archived, target, unit, step }
    'log': <String, dynamic>{}, // { '2026-12-14': [idHabit, ...] }
    'counts': <String, dynamic>{}, // { '2026-12-14': { idHabit: 3 } }, untuk habit dengan jumlah
    'excused': <String, dynamic>{}, // { '2026-12-14': true }
    'pnl': <String, dynamic>{}, // { '2026-12-14': { amount, note } }
    'currency': 'USD',
    'agenda': <dynamic>[], // { id, date, title, time }, sejak 7.0 juga end, place, friends, days, until, remind. Lihat plan.dart
    'categories': _defaultCategories(), // { id, name, icon, tone, hidden }
    'wallets': <dynamic>[], // { id, name, kind, start, created, archived, counted (trading), target dan due (target tabungan) }
    'tx': <String, dynamic>{}, // { id: { type, date, amount, wallet, ... } }, lihat finance.dart
    'moneyCats': moneyCategories(), // { id, name, type, icon, limit, hidden }
    'debts': <dynamic>[], // { id, person, kind: 'owe' | 'lend', amount, date, due, note }
    'journal': <String, dynamic>{}, // { '2026-12-14': { mood: 0-5, text } }
    'marks': <dynamic>[], // ayat tersimpan: { id: '2:255', surah, ayat, date, note }
    'khatams': <dynamic>[], // { id, start, due, from, log: { tanggal: halaman }, end }, yang berjalan end-nya kosong
    'settings': _defaultSettings(),
  };
  Item online = emptyCache(); // jadwal salat, hari libur, dan kurs yang tersimpan
  bool ready = false, connected = true, syncing = false, saveFailed = false, canUndoRestore = false, allowed = true, locked = false;
  String syncError = '';
  Toast? toast;
  Cheer? cheer;

  List<Item> list(String name) => (data[name] as List).cast<Item>();
  Item map(String name) => data[name] as Item;
  Item get settings => map('settings');
  Item get log => map('log');
  Item get tx => map('tx');
  Item get schedule => online['schedule'] as Item;
  String get currency => data['currency'] as String;
  String get today => dayKey(now);

  List<Item> get active => [for (final habit in list('habits')) if (((habit['archived'] ?? '') as String).isEmpty) habit];

  /// Salat dan semua kategori habit, dengan habit yang masih aktif.
  List<Item> get groups => [
        for (final group in [<String, dynamic>{'id': 'salat', 'name': 'Salat 5 waktu', 'icon': 'pintu', 'tone': 1}, ...list('categories')])
          {...group, 'habits': [for (final habit in active) if (habit['group'] == group['id']) habit]},
      ];

  /// Misalnya 'Ashar 15:12, 1 jam 20 menit lagi', atau kosong jika jadwal belum ada.
  /// Waktu langit sekarang, untuk pemandangan dan warna aplikasi.
  String get sky => skyOf(schedule, now);

  String get nextText {
    final next = nextSalat(schedule, now);
    if (next == null) return '';
    final hours = next.minutes ~/ 60;
    return '${salatName(next.id)} ${next.time}, ${hours > 0 ? '$hours jam ' : ''}${next.minutes % 60} menit lagi';
  }

  final _random = Random();
  String _newId() => '${clock().millisecondsSinceEpoch}-${_random.nextInt(0x7fffffff).toRadixString(36).padLeft(6, '0').substring(0, 6)}';
  Item _create(Item habit) => {'id': _newId(), 'time': '', 'archived': null, 'created': today, ...habit};

  // --- Memuat dan menyimpan ---

  void _assign(Item source) {
    for (final name in dataNames) {
      if (source[name] != null) data[name] = source[name];
    }
    for (final name in laterNames) {
      source[name] == null ? data.remove(name) : data[name] = source[name];
    }
  }

  Future<void> load() async {
    final value = await phone.read(_key);
    final saved = value == null ? <String, dynamic>{} : jsonDecode(value) as Item;
    _assign(saved);
    // Pengguna versi sebelumnya tidak perlu melihat panduan awal.
    settings.addAll({'onboarded': saved['version'] != null, ...?saved['settings'] as Item?});
    if (((saved['version'] ?? 0) as num) < 2) {
      for (final habit in list('habits')) {
        habit['group'] ??= 'sehat';
      }
      data['habits'] = [for (final (id, title) in salatList) _create({'id': id, 'title': title, 'group': 'salat', 'days': everyDay}), ...list('habits')];
    }
    canUndoRestore = await phone.read(_undoKey) != null;
    final cached = await phone.read(_onlineKey);
    if (cached != null) online = {...emptyCache(), ...jsonDecode(cached) as Item};
    if (settings['lock'] == true) {
      locked = true;
      _try(phone.hide(true));
    }
    await collectDone().catchError((_) {});
    settings.remove('mode'); // versi 3.1 masih memakai pilihan mode
    hijriShift = settings['hijriShift'] as int;
    ready = true;
    _unsaved = settings['backupMark'] != markOf(snapshot());
    _queueSave();
    notifyListeners();
  }

  bool small = false; // RAM 3 GB ke bawah, jadi animasi latar dimatikan
  String playing = ''; // contoh suara yang sedang diputar

  /// Dijalankan setelah layar pertama tampil, supaya aplikasi cepat terbuka.
  Future<void> start() async {
    small = await phone.small().catchError((_) => false);
    final on = await phone.listen(
      network: network,
      recite: murottal.heard,
      done: () => _try(collectDone()),
      ended: () {
        playing = '';
        notifyListeners();
      },
    ).catchError((_) => true);
    network(on);
    unawaited(library.removeOldFonts());
    refreshReminders();
  }

  void _try(Future<void> job) => unawaited(job.then((_) {}, onError: (Object error) => debugPrint('$error')));

  /// Pengingat dipasang ulang sekali sehari, dan habit yang sudah selesai tidak diingatkan lagi.
  void refreshReminders() {
    _try(collectDone());
    _try(settings['remindedOn'] != _stamp ? scheduleReminders() : _settle());
  }

  /// Dipanggil setiap menit supaya jam salat berikutnya dan pergantian hari ikut berubah.
  void tick() {
    now = clock();
    notifyListeners();
  }

  bool _unsaved = false; // ada perubahan sejak cadangan terakhir
  void _changed() {
    _unsaved = true;
    _queueSave();
    notifyListeners();
  }

  /// Mengubah pengaturan. Pengaturan tidak ikut dicadangkan, jadi tidak dihitung sebagai perubahan data.
  void set(String name, Object? value) {
    settings[name] = value;
    if (name == 'hijriShift') hijriShift = (value as num).toInt();
    _queueSave();
    notifyListeners();
  }

  Timer? _saveTimer;

  /// Menyimpan setelah jeda singkat, supaya beberapa ketukan cukup ditulis sekali.
  void _queueSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), flush);
  }

  /// Langsung menyimpan. Dipanggil juga saat aplikasi ditinggalkan.
  Future<void> flush() async {
    if (_saveTimer == null) return;
    _saveTimer!.cancel();
    _saveTimer = null;
    _try(_settle());
    _drawWidget();
    final failed = await phone.write(_key, jsonEncode(data)).then((_) => false, onError: (_) => true);
    if (failed != saveFailed) {
      saveFailed = failed;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _toastTimer?.cancel();
    super.dispose();
  }

  /// Menyelesaikan panduan awal dengan habit pilihan.
  void finishSetup(List<Item> chosen, [Item changes = const {}]) {
    list('habits').addAll(chosen.map(_create));
    settings.addAll(changes);
    settings['onboarded'] = true;
    _changed();
  }

  Timer? _toastTimer;
  void offerUndo(String text, [void Function()? undo]) {
    _toastTimer?.cancel();
    toast = (
      text: text,
      undo: undo == null
          ? null
          : () {
              undo();
              toast = null;
              _changed();
            },
    );
    _toastTimer = Timer(const Duration(seconds: 6), () {
      toast = null;
      notifyListeners();
    });
    notifyListeners();
  }

  String _drawn = '';

  /// Widget hanya dikirimi data jika isinya berubah.
  void _drawWidget() {
    final next = jsonEncode(widgetPlan(data, schedule, now));
    if (next == _drawn) return;
    _drawn = next;
    _try(phone.widget(next));
  }

  // --- Kunci aplikasi ---

  bool _checking = false;
  DateTime? _leftAt;

  Future<String> _verify() async {
    _checking = true;
    final result = await phone.verify().catchError((_) => 'no');
    _checking = false;
    _leftAt = null;
    return result;
  }

  /// Membuka kunci. HP tanpa kunci layar tidak bisa memeriksa, jadi aplikasi tetap dibuka.
  Future<void> unlock() async {
    if (_checking || await _verify() == 'no') return;
    locked = false;
    notifyListeners();
  }

  /// Mengunci lagi jika aplikasi ditinggalkan lebih dari 1 menit.
  void guard({required bool visible}) {
    if (!visible) {
      _leftAt ??= clock();
      return;
    }
    final left = _leftAt;
    _leftAt = null;
    if (settings['lock'] == true && !_checking && left != null && clock().difference(left) > const Duration(minutes: 1)) {
      locked = true;
      notifyListeners();
      unawaited(unlock());
    }
  }

  /// Menyalakan atau mematikan kunci. Mengembalikan 'ok', 'no', atau 'none'.
  Future<String> setLock(bool value) async {
    final result = await _verify();
    if (result == 'ok' || (!value && result == 'none')) {
      set('lock', value);
      _try(phone.hide(value));
    }
    return result;
  }

  /// Mengembalikan yang dihapus ke tempatnya. Daftarnya bisa memendek sebelum dibatalkan.
  void _putBack(String name, int index, Item item) {
    final items = list(name);
    items.insert(min(index, items.length), item);
  }

  // --- Internet ---

  DateTime? _lastTry;

  /// Mengikuti sambungan HP: begitu tersambung, data langsung diperbarui.
  void network(bool value) {
    connected = value;
    notifyListeners();
    if (!value) return;
    _lastTry = null;
    unawaited(sync());
  }

  /// Mengunduh data yang belum ada, dan memperbarui semuanya jika sudah lebih dari seminggu.
  Future<void> sync({bool force = false}) async {
    final wait = syncError.isEmpty ? const Duration(hours: 1) : const Duration(minutes: 5);
    if (!connected || syncing || (!force && _lastTry != null && clock().difference(_lastTry!) < wait)) return;
    syncing = true;
    _lastTry = clock();
    notifyListeners();
    final updated = DateTime.tryParse('${online['updated']}');
    final stale = updated != null && clock().difference(updated) > const Duration(days: 7);
    Object? city;
    do {
      city = online['city']?['id'];
      final (:cache, :failed) = await refreshCache(online, now, force: force || stale, rate: _needsRate, get: get);
      // Kota bisa diganti saat unduhan berjalan. Jadwal kota lama dibuang, lalu unduh lagi.
      final same = online['city']?['id'] == city;
      online = {
        ...cache,
        if (!same) ...{'city': online['city'], 'schedule': <String, dynamic>{}},
        'updated': failed.isEmpty ? clock().toUtc().toIso8601String() : cache['updated'],
      };
      syncError = failed.isEmpty ? '' : 'Gagal mengunduh: ${failed.join(', ')}. Data yang tersimpan tetap dipakai.';
    } while (online['city']?['id'] != city);
    syncing = false;
    await phone.write(_onlineKey, jsonEncode(online)).catchError((_) {
      saveFailed = true;
    });
    if (settings['autoSalat'] == true) _try(scheduleReminders());
    _drawWidget();
    notifyListeners();
  }

  Future<void> setCity(Item city) {
    online = {...online, 'city': city, 'schedule': <String, dynamic>{}};
    return sync(force: true);
  }

  /// Mengembalikan false jika izin notifikasi ditolak.
  Future<bool> setAutoSalat(bool value, [String name = 'autoSalat']) {
    set(name, value);
    return scheduleReminders();
  }

  // --- Tugas dan jadwal ---

  Future<bool> saveAgenda(Item item) {
    _put('agenda', item);
    _changed();
    return scheduleReminders();
  }

  Future<bool> removeAgenda(String id) {
    final agenda = list('agenda');
    final item = agenda.removeAt(agenda.indexWhere((entry) => entry['id'] == id));
    _changed();
    offerUndo('Jadwal dihapus.', () {
      list('agenda').add(item);
      _try(scheduleReminders());
    });
    return scheduleReminders();
  }

  List<Item> get tasks => tasksOf(data);

  /// Kelompok tugas: yang bawaan, lalu yang pernah ditulis sendiri.
  List<String> get groupNames => {for (final name in taskGroups) if (_life.isEmpty || name == 'Pribadi' || _life.any((life) => name.toLowerCase() == life)) name, for (final task in tasks) if (((task['group'] ?? '') as String).isNotEmpty) task['group'] as String}.toList();

  List<dynamic> get _life => (settings['life'] ?? const <dynamic>[]) as List;

  Future<bool> saveTask(Item item) {
    data['tasks'] ??= <dynamic>[];
    _put('tasks', {if (item['id'] == null) ...{'created': today, 'done': null}, ...item});
    _changed();
    return scheduleReminders();
  }

  /// Menandai selesai, atau membatalkannya.
  void toggleTask(String id) {
    final task = tasks.firstWhere((item) => item['id'] == id);
    final was = task['done'];
    task['done'] = isDone(task) ? null : today;
    _changed();
    if (was == null) {
      offerUndo('Tugas selesai.', () {
        task['done'] = null;
        _try(scheduleReminders());
      });
    }
    _try(scheduleReminders());
  }

  void toggleStep(Item task, int index) {
    final step = (task['steps'] as List)[index] as Item;
    step['done'] = step['done'] != true;
    _changed();
  }

  void removeTask(String id) {
    final items = list('tasks'), index = items.indexWhere((item) => item['id'] == id), item = items.removeAt(index);
    _changed();
    _try(scheduleReminders());
    offerUndo('Tugas dihapus.', () {
      _putBack('tasks', index, item);
      _try(scheduleReminders());
    });
  }

  /// Memindahkan tenggat beberapa tugas sekaligus.
  void moveTasks(List<Item> moved, String day) {
    final before = [for (final task in moved) (task, task['due'])];
    for (final task in moved) {
      task['due'] = day;
    }
    _changed();
    _try(scheduleReminders());
    offerUndo('${moved.length} tugas dipindah ke ${dateText(fromKey(day), 'EEEE')}.', () {
      for (final (task, due) in before) {
        task['due'] = due;
      }
      _try(scheduleReminders());
    });
  }

  /// Membagikan jadwal sebagai teks dan file kalender. Hasilnya pesan masalah, atau kosong.
  Future<String> shareAgenda(Item item, DateTime day) async {
    final name = (item['title'] as String).replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    try {
      await phone.shareFile('${name.isEmpty ? 'jadwal' : name}.ics', utf8.encode(icsText(item, day, clock())), text: inviteText(item, day));
      return '';
    } catch (error) {
      return phoneError(error);
    }
  }

  /// Menyembunyikan atau menampilkan satu bagian. Tugas dan utang yang disembunyikan tidak diingatkan.
  void setHidden(String name, bool value) {
    set(name, value);
    if (name != 'hidePnl') _try(scheduleReminders());
  }

  // --- Keuangan ---

  List<Item> get openWallets => [for (final wallet in list('wallets')) if (wallet['archived'] != true) wallet];
  Item? get trading => openWallets.where((wallet) => wallet['kind'] == 'trading').firstOrNull;
  bool get _needsRate => trading != null && currency != 'IDR';

  /// Rupiah untuk 1 USD: isian pengguna lebih dulu, lalu hasil unduhan. 0 jika belum ada.
  num get rate {
    final own = (settings['rate'] ?? 0) as num;
    return own != 0 ? own : (online['rate']?['value'] ?? 0) as num;
  }

  Map<String, num> get saldo => balances(data);
  ({num total, bool partial}) get total => wealth(data, rate);

  /// Mengubah yang ada atau menambah baru. Mengembalikan id-nya.
  String _put(String name, Item item) {
    final items = list(name);
    final saved = items.where((entry) => entry['id'] == item['id']).firstOrNull;
    if (saved != null) {
      saved.addAll(item);
      return saved['id'] as String;
    }
    items.add({'id': _newId(), ...{...item}..remove('id')});
    return items.last['id'] as String;
  }

  /// Dipakai dompet, target, utang, kategori uang, dan kategori habit.
  String saveItem(String name, Item item) {
    final needed = _needsRate;
    final id = _put(name, item);
    _changed();
    if (name == 'debts') _try(scheduleReminders());
    // Kurs hanya diunduh jika ada dompet Trading dalam mata uang asing.
    if (_needsRate && !needed) {
      _lastTry = null;
      unawaited(sync());
    }
    return id;
  }

  void setCurrency(String value) {
    final needed = _needsRate;
    data['currency'] = value;
    _changed();
    if (_needsRate && !needed) {
      _lastTry = null;
      unawaited(sync());
    }
  }

  /// Dompet baru. Saldo awal Trading sudah memuat PnL hari ini yang terlanjur dicatat.
  String addWallet({required String name, required String kind, required num start, num? target, String? due}) {
    if (kind == 'trading') settings['hidePnl'] = false; // akun trading butuh tempat mencatat hasilnya
    return saveItem('wallets', {
        'name': name,
        'kind': kind,
        'start': start,
        'created': today,
        'archived': false,
        if (kind == 'trading') 'counted': map('pnl').entries.where((entry) => entry.key.compareTo(today) >= 0).fold<num>(0, (sum, entry) => sum + (entry.value['amount'] as num)),
        if (kind == 'goal') ...{'target': target, 'due': due ?? ''},
      });
  }

  /// Menyesuaikan saldo dengan uang yang benar-benar ada. Selisihnya tercatat, tetapi bukan pemasukan atau pengeluaran.
  void correctBalance(String id, num value) {
    final amount = cents(value - saldo[id]!);
    if (amount != 0) saveTx({'type': 'adjust', 'date': today, 'amount': amount, 'wallet': id, 'note': 'Penyesuaian saldo'});
  }

  /// Dompet yang pernah dipakai disimpan sebagai arsip supaya riwayatnya tetap terbaca.
  void removeWallet(String id) {
    final wallets = list('wallets');
    final index = wallets.indexWhere((wallet) => wallet['id'] == id);
    final wallet = wallets[index];
    final used = tx.values.any((item) => item['wallet'] == id || item['to'] == id);
    used ? wallet['archived'] = true : wallets.removeAt(index);
    _changed();
    offerUndo('${wallet['kind'] == 'goal' ? 'Target' : 'Dompet'} dihapus.', () => used ? wallet['archived'] = false : _putBack('wallets', index, wallet));
  }

  /// Menyimpan transaksi. Pesan muncul jika batas belanja kategorinya hampir atau sudah terlewati.
  void saveTx(Item item) {
    final id = (item['id'] ?? _newId()) as String;
    tx[id] = <String, dynamic>{'note': '', 'at': tx[id]?['at'] ?? clock().millisecondsSinceEpoch, ...{...item}..remove('id')};
    _changed();
    if (item['type'] != 'out') return;
    final category = list('moneyCats').where((entry) => entry['id'] == item['category']).firstOrNull;
    final limit = (category?['limit'] ?? 0) as num, month = (item['date'] as String).substring(0, 7);
    if (limit == 0 || month != today.substring(0, 7)) return;
    final (:left, part: _, :level) = limitState(flow(tx, month).byCategory[item['category']]!, limit);
    if (level != 'ok') offerUndo(level == 'over' ? 'Batas ${category!['name']} terlewati ${rupiah(-left)}.' : 'Sisa batas ${category!['name']} tinggal ${rupiah(left)}.');
  }

  void removeTx(String id) {
    final item = tx.remove(id) as Item;
    void update() {
      _changed();
      if (item['debt'] != null) _try(scheduleReminders());
    }

    update();
    offerUndo('Catatan dihapus.', () {
      tx[id] = item;
      update();
    });
  }

  /// Utang (owe) menambah uang di dompet, piutang (lend) menguranginya. Pembayaran berlaku sebaliknya.
  String saveDebt(Item form, String? wallet) {
    final isNew = form['id'] == null;
    final id = saveItem('debts', form);
    if (isNew && (wallet ?? '').isNotEmpty) {
      saveTx({'type': 'debt', 'date': form['date'], 'amount': form['amount'], 'wallet': wallet, 'debt': id, 'dir': form['kind'] == 'owe' ? 1 : -1, 'pay': false, 'note': form['person']});
    }
    return id;
  }

  void payDebt(Item debt, {required num amount, required String wallet, required String date}) {
    saveTx({'type': 'debt', 'date': date, 'amount': amount, 'wallet': wallet, 'debt': debt['id'], 'dir': debt['kind'] == 'owe' ? -1 : 1, 'pay': true, 'note': debt['person']});
    _try(scheduleReminders());
  }

  void removeDebt(String id) {
    final debts = list('debts');
    final index = debts.indexWhere((debt) => debt['id'] == id);
    final debt = debts.removeAt(index);
    final linked = {for (final MapEntry(:key, :value) in tx.entries) if (value['debt'] == id) key: value};
    tx.removeWhere((key, _) => linked.containsKey(key));
    _changed();
    offerUndo('Utang piutang dihapus.', () {
      _putBack('debts', index, debt);
      tx.addAll(linked);
      _try(scheduleReminders());
    });
    _try(scheduleReminders());
  }

  // --- Al-Qur'an, dzikir, dan jurnal ---

  Item? get khatam => list('khatams').where((item) => item['end'] == null).firstOrNull;

  void startKhatam(String due, int from) {
    list('khatams').add({'id': _newId(), 'start': today, 'due': due, 'from': from, 'log': <String, dynamic>{}, 'end': null});
    _changed();
  }

  /// Mengubah tenggat atau halaman awal target yang sedang berjalan.
  void changeKhatam(Item changes) {
    khatam!.addAll(changes);
    _changed();
  }

  /// Mencatat halaman terakhir yang dibaca hari ini. Halaman 604 menyelesaikan khatam.
  void readTo(int page) {
    final current = khatam!, day = today, read = current['log'] as Item;
    final before = read[day];
    read[day] = page;
    if (page >= 604) current['end'] = day;
    _changed();
    offerUndo(page >= 604 ? 'Alhamdulillah, khatam.' : 'Khatam dicatat sampai halaman $page.', () {
      before == null ? read.remove(day) : read[day] = before;
      current['end'] = null;
    });
  }

  void removeKhatam(String id) => _removeItem('khatams', id, 'Target khatam dihapus.');

  void saveMark(int surah, int ayat, [String note = '']) {
    final id = '$surah:$ayat';
    final saved = list('marks').where((item) => item['id'] == id).firstOrNull;
    if (saved != null) {
      saved['note'] = note.trim();
    } else {
      list('marks').insert(0, {'id': id, 'surah': surah, 'ayat': ayat, 'date': today, 'note': note.trim()});
    }
    _changed();
  }

  void removeMark(String id) => _removeItem('marks', id, 'Ayat dihapus dari simpanan.');

  void _removeItem(String name, String id, String message) {
    final items = list(name);
    final index = items.indexWhere((item) => item['id'] == id);
    final item = items.removeAt(index);
    _changed();
    offerUndo(message, () => _putBack(name, index, item));
  }

  /// Mengubah sebagian pengaturan yang berkelompok, misalnya quran dan tasbih.
  void change(String group, Item changes) => set(group, <String, dynamic>{...settings[group] as Item, ...changes});

  /// Getaran hanya tanggapan sentuhan, jadi boleh gagal.
  void buzz(int milliseconds) => _try(phone.buzz(milliseconds));

  /// Lokasi dibulatkan sekitar 1 km dan hanya disimpan di HP. Hasilnya pesan masalah, atau kosong.
  Future<String> locate() async {
    try {
      final (lat, lon) = await phone.locate();
      set('place', <String, dynamic>{'lat': (lat * 100).round() / 100, 'lon': (lon * 100).round() / 100});
      return '';
    } catch (error) {
      return error is PlatformException && error.code == 'izin' ? 'Izin lokasi belum diberikan. Izinkan lokasi untuk Istiqomah di pengaturan Android.' : 'Lokasi belum ditemukan. Nyalakan lokasi HP, lalu coba lagi.';
    }
  }

  /// Hitungan dzikir kembali kosong setiap hari.
  Item get dzikirCounts => settings['dzikir']['day'] == today ? settings['dzikir']['counts'] as Item : <String, dynamic>{};
  void countDzikir(String id, int value) => set('dzikir', <String, dynamic>{'day': today, 'counts': <String, dynamic>{...dzikirCounts, id: value}});

  /// Mencentang habit yang namanya sama, misalnya Dzikir pagi, setelah semua bacaannya selesai.
  void finishHabit(String title) {
    final day = today;
    final habit = active.where((item) => (item['title'] as String).trim().toLowerCase() == title.toLowerCase() && isPlanned(item, now) && !checked(log, day, item['id'])).firstOrNull;
    if (habit == null) return;
    final id = habit['id'] as String;
    toggle(id, day);
    offerUndo('Habit ${habit['title']} dicentang.', () {
      if (checked(log, day, id)) toggle(id, day);
    });
  }

  /// Sisa salat dan puasa yang perlu diganti: { subuh: 3, puasa: 2, ... }. Belum ada sampai pertama kali diisi.
  Item get qadha => (data['qadha'] ?? const <String, dynamic>{}) as Item;

  void setQadha(String id, int value) {
    final before = (qadha[id] ?? 0) as int;
    data['qadha'] = <String, dynamic>{...qadha, id: max(0, value)};
    _changed();
    if (value < before) offerUndo(value <= 0 ? 'Alhamdulillah, qadha ${qadhaNames[id]} lunas.' : 'Qadha ${qadhaNames[id]} tinggal $value.', () => data['qadha'] = <String, dynamic>{...qadha, id: before});
  }

  // --- Muraja'ah hafalan ---

  List<Item> get hafalan => ((data['hafalan'] ?? const <dynamic>[]) as List).cast<Item>();

  void addHafalan(Item item) {
    data['hafalan'] = [...hafalan, {'id': _newId(), 'added': today, 'step': 0, 'due': dayKey(addDays(now, 1)), ...item}];
    _changed();
  }

  void reviewHafalan(String id, {required bool fluent}) {
    final before = hafalan;
    data['hafalan'] = [for (final item in before) item['id'] == id ? reviewed(item, fluent: fluent, today: today) : item];
    _changed();
    final next = hafalan.firstWhere((item) => item['id'] == id);
    offerUndo(fluent ? 'Lancar. Diulang lagi ${dateText(fromKey(next['due'] as String), 'EEEE, d MMM')}.' : 'Diulang lagi besok.', () => data['hafalan'] = before);
  }

  void removeHafalan(String id) {
    final before = hafalan;
    data['hafalan'] = [for (final item in before) if (item['id'] != id) item];
    _changed();
    offerUndo('Hafalan dihapus.', () => data['hafalan'] = before);
  }

  void saveJournal(String key, int mood, String text) {
    map('journal')[key] = <String, dynamic>{'mood': mood, 'text': text.trim()};
    _changed();
  }

  void removeJournal(String key) => _removeDay('journal', key, 'Jurnal dihapus.');

  void _removeDay(String name, String key, String message) {
    final entry = map(name).remove(key);
    _changed();
    offerUndo(message, () => map(name).putIfAbsent(key, () => entry));
  }

  // --- Cadangan ---

  Item snapshot() => copyOf({for (final name in dataNames) name: data[name], for (final name in laterNames) if (data[name] != null) name: data[name]});

  void markBackedUp() {
    settings.addAll({'lastBackup': now.toUtc().toIso8601String(), 'backupMark': markOf(snapshot()), 'snoozeUntil': ''});
    _unsaved = false;
    _queueSave();
    notifyListeners();
  }

  /// Sudah 14 hari sejak cadangan terakhir (atau sejak mulai dipakai) dan ada data baru.
  bool get backupDue {
    if (!_unsaved || today.compareTo(settings['snoozeUntil'] as String) < 0) return false;
    final last = DateTime.tryParse('${settings['lastBackup']}');
    final since = last != null ? dayKey(last.toLocal()) : list('habits').fold(today, (early, habit) => (habit['created'] as String).compareTo(early) < 0 ? habit['created'] as String : early);
    final hasData = log.values.any((ids) => (ids as List).isNotEmpty) || tasks.isNotEmpty || ['agenda', 'wallets', 'marks'].any((name) => list(name).isNotEmpty) || map('journal').isNotEmpty || map('pnl').isNotEmpty;
    return hasData && dayKey(addDays(fromKey(since), 14)).compareTo(today) <= 0;
  }

  void snoozeBackup() => set('snoozeUntil', dayKey(addDays(now, 7)));

  /// Memulihkan isi file. Salinan data lama disimpan lebih dulu supaya bisa dibatalkan.
  Future<bool> restore(Item file, {required bool replace}) async {
    final next = replace ? file : mergeBackup(snapshot(), file);
    await phone.write(_undoKey, jsonEncode(snapshot()));
    canUndoRestore = true;
    toast = null;
    _assign(copyOf(next));
    settings['onboarded'] = true;
    _changed();
    return scheduleReminders().catchError((_) => false); // datanya sudah kembali walau pengingat gagal dipasang
  }

  Future<bool> undoRestore() async {
    _assign(jsonDecode((await phone.read(_undoKey))!) as Item);
    _changed();
    await flush();
    await phone.remove(_undoKey);
    canUndoRestore = false;
    notifyListeners();
    return scheduleReminders().catchError((_) => false); // datanya sudah kembali walau pengingat gagal dipasang
  }

  // --- Perubahan harian ---

  /// Menjalankan satu perubahan habit, lalu merayakan jika hari ini lengkap, level naik, atau ada lencana baru.
  void _progress(void Function() change) {
    ({bool full, int level, Set<String> badges}) state() => (full: dayRate(data, now) == 1, level: level(points(data)), badges: {for (final badge in badges(data)) if (badge.won) badge.name});
    final before = state();
    change();
    final after = state(), won = badges(data).where((badge) => badge.won && !before.badges.contains(badge.name)).firstOrNull, up = after.level > before.level, full = after.full && !before.full;
    final stage = mosqueStages.where((stage) => stage.$1 > before.level && stage.$1 <= after.level).lastOrNull;
    if (up) {
      cheer = (icon: 'kubah', title: 'Level ${after.level}', text: [if (stage != null) 'Masjidmu bertambah ${stage.$2}.', if (won != null) 'Lencana ${won.name} juga kamu dapat.', if (full) 'Semua habit hari ini selesai.', if (stage == null && won == null && !full) 'Terima kasih sudah menjaga habitmu.'].join(' '));
    } else if (won != null) {
      cheer = (icon: won.icon, title: 'Lencana ${won.name}', text: '${won.rule}.${full ? ' Semua habit hari ini juga selesai.' : ''}');
    } else if (full) {
      cheer = (icon: 'bintang', title: 'Alhamdulillah', text: 'Semua habit hari ini selesai.');
    }
    _changed();
  }

  void endCheer() {
    cheer = null;
    notifyListeners();
  }

  /// Menutup ajakan atau ringkasan sampai besok.
  void closeToday(String name) => set(name, today);

  void toggle(String id, String key) {
    final habit = list('habits').firstWhere((item) => item['id'] == id);
    _progress(() => setCount(habit, data, key, checked(log, key, id) ? 0 : (habit['target'] ?? 1) as num));
  }

  /// Mencentang beberapa habit sekaligus. Dibatalkan, hitungannya kembali seperti semula.
  void checkAll(List<Item> habits, String key) {
    final before = [for (final habit in habits) (habit, habitCount(habit, data, key))];
    _progress(() {
      for (final habit in habits) {
        setCount(habit, data, key, (habit['target'] ?? 1) as num);
      }
    });
    offerUndo('${habits.length} habit dicentang.', () {
      for (final (habit, count) in before) {
        setCount(habit, data, key, count);
      }
    });
  }

  /// Mengubah hitungan satu habit.
  void addCount(Item habit, String key, num value) {
    _progress(() => setCount(habit, data, key, value));
  }

  void setExcused(String key, bool value) {
    value ? map('excused')[key] = true : map('excused').remove(key);
    _changed();
  }

  void savePnl(String key, num amount, String note) {
    map('pnl')[key] = <String, dynamic>{'amount': amount, 'note': note.trim()};
    _changed();
  }

  void removePnl(String key) => _removeDay('pnl', key, 'Catatan PnL dihapus.');

  void addIdea(Item idea) {
    list('habits').add(_create(idea));
    _changed();
  }

  Future<bool> saveHabit(Item form) {
    final habit = list('habits').where((item) => item['id'] == form['id']).firstOrNull;
    habit != null ? habit.addAll(form) : list('habits').add(_create({...form}..remove('id')));
    _changed();
    return scheduleReminders();
  }

  /// Diarsipkan, bukan dihapus, supaya rekap hari sebelumnya tetap benar.
  Future<bool> archiveHabit(String id) {
    final habit = list('habits').firstWhere((item) => item['id'] == id);
    habit['archived'] = today;
    _changed();
    offerUndo('Habit dihapus.', () {
      habit['archived'] = null;
      _try(scheduleReminders());
    });
    return scheduleReminders();
  }

  // --- Pengingat ---

  Future<bool> _queue = Future.value(true);

  /// Berurutan, supaya dua perubahan yang berdekatan tidak membuat pengingat ganda.
  /// Mengembalikan false jika izin notifikasi ditolak.
  Future<bool> scheduleReminders() => _queue = _queue.then((_) => _applyReminders(), onError: (_) => _applyReminders());

  String get _stamp => '$today $appVersion'; // versi ikut dicatat supaya pembaruan langsung memasang ulang pengingat

  Future<bool> _applyReminders() async {
    set('remindedOn', _stamp);
    final plan = buildReminders(data, online, now);
    await _settle();
    await phone.schedule(plan);
    return (plan['items'] as List).isEmpty || await askPermission();
  }

  /// Meminta izin jika belum pernah ditanya.
  Future<bool> askPermission() async {
    allowed = await phone.allowNotifications();
    notifyListeners();
    return allowed;
  }

  String _settled = '';

  /// Memberi tahu Android habit mana yang hari ini tidak perlu diingatkan lagi.
  Future<void> _settle() async {
    final next = settledToday(data, now), mark = jsonEncode(next);
    if (mark == _settled) return;
    _settled = mark;
    await phone.skip(next);
  }

  /// Mengambil tombol "Sudah" yang ditekan di notifikasi, lalu mencentang habitnya.
  Future<void> collectDone() async {
    final done = await phone.takeDone();
    if (done.isEmpty) return;
    applyDone(data, done);
    _drawn = ''; // widget sudah mengubah tampilannya sendiri, jadi selalu dikirimi lagi
    _changed();
    await flush();
    if (done.any((item) => '${item['id']}'.startsWith('tugas-'))) _try(scheduleReminders());
  }

  /// Mengganti suara satu habit. Tanpa isi, hanya memasang ulang jadwal.
  void setSound([String? id, String? sound]) {
    if (id != null) {
      settings['sounds']['byId'][id] = sound;
      _queueSave();
      notifyListeners();
    }
    _try(scheduleReminders());
  }

  /// Memutar contoh suara, atau menghentikannya jika sedang diputar. Mengembalikan pesan galat, atau kosong.
  Future<String> listenTo(String id) async {
    final stopping = playing == id;
    playing = stopping ? '' : id;
    notifyListeners();
    try {
      await (stopping ? phone.stop() : phone.play(id));
      return '';
    } catch (error) {
      playing = '';
      notifyListeners();
      return phoneError(error);
    }
  }

  void stopSound() {
    if (playing.isEmpty) return;
    playing = '';
    _try(phone.stop());
  }

  /// Memilih file suara dari HP untuk satu habit. Mengembalikan pesan galat, atau kosong.
  Future<String> pickSound(String habit) async {
    try {
      final file = await phone.pickSound();
      if (file == null) return '';
      (settings['sounds']['files'] as List).add(<String, dynamic>{'id': file['id'], 'name': file['name']});
      setSound(habit, file['id'] as String);
      return '';
    } catch (error) {
      return phoneError(error);
    }
  }

  /// Habit yang memakai suara ini kembali ke suara bawaannya.
  void removeSound(String id) {
    final sounds = settings['sounds'] as Item;
    (sounds['files'] as List).removeWhere((file) => file['id'] == id);
    (sounds['byId'] as Map).removeWhere((_, sound) => sound == id);
    playing = '';
    _queueSave();
    notifyListeners();
    setSound();
    _try(phone.removeSound(id));
  }

  void setSticky(bool value) {
    set('sticky', value);
    _try(scheduleReminders());
  }
}
