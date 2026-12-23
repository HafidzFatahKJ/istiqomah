import 'dart:convert';

import 'package:flutter/services.dart';

import 'core/logic.dart';

/// Semua yang membutuhkan Android. Di tes diganti dengan versi tiruan.
abstract class Phone {
  // Simpanan teks
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);

  // Pengingat
  Future<void> schedule(Item plan);
  Future<void> skip(Item settled);
  Future<List<dynamic>> takeDone();
  Future<bool> allowNotifications();

  // Kunci dan widget
  Future<String> verify(); // 'ok', 'no', atau 'none' jika HP tidak memakai kunci layar
  Future<void> hide(bool on);
  Future<void> widget(String data);
  Future<bool> small(); // RAM 3 GB ke bawah
  Future<String> page(); // halaman yang diminta pengingat yang diketuk, sekali saja

  // Al-Qur'an dan ibadah
  Future<String> folder(); // tempat menyimpan unduhan
  Future<void> buzz(int milliseconds);
  Future<void> recite(String url, String? next);
  Future<void> pauseRecite();
  Future<void> resumeRecite();
  Future<void> stopRecite();
  Future<(double, double)> locate(); // lintang dan bujur, atau PlatformException dengan kode izin atau lokasi
  Stream<(double, bool)> compass(); // arah atas layar dari utara, dan apakah HP terlalu miring

  // Cadangan
  Future<bool> shareFile(String name, Uint8List bytes, {String text}); // false jika menu Bagikan ditutup
  Future<Uint8List?> pickFile(); // null jika batal memilih

  // Suara
  Future<Item?> pickSound();
  Future<void> removeSound(String id);
  Future<void> play(String id);
  Future<void> stop();
  Future<void> openSettings();

  /// Kabar dari Android: sambungan internet berubah, tombol notifikasi ditekan, dan contoh suara selesai.
  /// Hasilnya keadaan internet saat ini.
  Future<bool> listen({required void Function(bool on) network, required void Function() done, required void Function() ended, required void Function(String event, String url) recite});
}

/// Pesan galat dari Android yang memang ditulis untuk pengguna.
String phoneError(Object error) => error is PlatformException ? error.message ?? 'Terjadi kesalahan. Coba lagi.' : 'Terjadi kesalahan. Coba lagi.';

class AndroidPhone implements Phone {
  static const _store = MethodChannel('istiqomah/simpanan');
  static const _reminder = MethodChannel('istiqomah/pengingat');
  static const _phone = MethodChannel('istiqomah/hp');
  static const _recite = MethodChannel('istiqomah/murottal');
  static const _backup = MethodChannel('istiqomah/cadangan');
  static const _compass = EventChannel('istiqomah/kompas');

  @override
  Future<String?> read(String key) => _store.invokeMethod<String>('read', key);
  @override
  Future<void> write(String key, String value) => _store.invokeMethod('write', {'key': key, 'value': value});
  @override
  Future<void> remove(String key) => _store.invokeMethod('remove', key);

  // Daftar pengingat dikirim sebagai JSON, karena Reminders.java memang membacanya dalam bentuk itu.
  @override
  Future<void> schedule(Item plan) => _reminder.invokeMethod('schedule', jsonEncode(plan));
  @override
  Future<void> skip(Item settled) => _reminder.invokeMethod('skip', jsonEncode(settled));
  @override
  Future<List<dynamic>> takeDone() async => jsonDecode(await _reminder.invokeMethod<String>('takeDone') ?? '[]') as List;
  @override
  Future<bool> allowNotifications() async => await _reminder.invokeMethod<bool>('allow') ?? false;

  @override
  Future<String> verify() async => await _phone.invokeMethod<String>('verify') ?? 'no';
  @override
  Future<void> hide(bool on) => _phone.invokeMethod('hide', on);
  @override
  Future<void> widget(String data) => _phone.invokeMethod('widget', data);
  @override
  Future<bool> small() async => await _phone.invokeMethod<bool>('small') ?? false;
  @override
  Future<String> page() async => await _phone.invokeMethod<String>('page') ?? '';

  @override
  Future<String> folder() async => (await _phone.invokeMethod<String>('folder'))!;
  @override
  Future<void> buzz(int milliseconds) => _phone.invokeMethod('buzz', milliseconds);
  @override
  Future<void> recite(String url, String? next) => _recite.invokeMethod('play', {'url': url, 'next': next});
  @override
  Future<void> pauseRecite() => _recite.invokeMethod('pause');
  @override
  Future<void> resumeRecite() => _recite.invokeMethod('resume');
  @override
  Future<void> stopRecite() => _recite.invokeMethod('stop');
  @override
  Future<(double, double)> locate() async {
    final place = (await _phone.invokeListMethod<double>('locate'))!;
    return (place[0], place[1]);
  }

  @override
  Stream<(double, bool)> compass() => _compass.receiveBroadcastStream().map((event) => ((event as List)[0] as double, event[1] as bool));

  @override
  Future<bool> shareFile(String name, Uint8List bytes, {String text = ''}) async => await _backup.invokeMethod<bool>('share', {'name': name, 'bytes': bytes, 'text': text}) ?? false;
  @override
  Future<Uint8List?> pickFile() => _backup.invokeMethod<Uint8List>('pick');

  @override
  Future<Item?> pickSound() => _reminder.invokeMapMethod<String, dynamic>('pickSound');
  @override
  Future<void> removeSound(String id) => _reminder.invokeMethod('removeSound', id);
  @override
  Future<void> play(String id) => _reminder.invokeMethod('play', id);
  @override
  Future<void> stop() => _reminder.invokeMethod('stop');
  @override
  Future<void> openSettings() => _reminder.invokeMethod('openSettings');

  @override
  Future<bool> listen({required void Function(bool on) network, required void Function() done, required void Function() ended, required void Function(String event, String url) recite}) async {
    _recite.setMethodCallHandler((call) async => recite(call.method, call.arguments as String));
    _reminder.setMethodCallHandler((call) async => call.method == 'done' ? done() : ended());
    _phone.setMethodCallHandler((call) async => network(call.arguments as bool));
    return await _phone.invokeMethod<bool>('watchNetwork') ?? true;
  }
}
