import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';

import '../core/logic.dart';
import '../core/online.dart';
import '../core/quran.dart';

/// Tempat di Al-Qur'an yang akan dibuka. peek: sekadar melihat, tidak mengubah posisi bacaan terakhir.
typedef ReadTarget = ({String mode, int surah, int ayat, int page, bool peek});
typedef GetBytes = Future<List<int>> Function(String url);

const _tafsirUrl = 'https://equran.id/api/v2/tafsir';

dynamic _decode(Uint8List bytes) => jsonDecode(utf8.decode(bytes));
Future<dynamic> _decodeAway(Uint8List bytes) => Isolate.run(() => _decode(bytes));

/// Isi Al-Qur'an dari dalam aplikasi, serta tafsir yang diunduh lalu disimpan di HP.
class Library {
  Library(this._folder, [this._get = getBytes]);
  final Future<String> Function() _folder;
  final GetBytes _get;

  final _files = <String, Future<dynamic>>{};
  final _ready = <String, dynamic>{};

  /// Isi yang sudah ada di memori, atau null. Dipakai supaya halaman langsung lengkap saat dibuka.
  List<List<dynamic>>? surahNow(int number) => (_ready['quran/surah/$number.json'] as List?)?.cast();
  List<List<dynamic>>? pageNow(int number) => (_ready['quran/page/$number.json'] as List?)?.cast();
  Item? dzikirNow() => _ready['dzikir.json'] as Item?;
  Item? bacaanNow() => _ready['bacaan.json'] as Item?;

  /// Hanya beberapa berkas terakhir yang disimpan di memori.
  Future<dynamic> _asset(String path) {
    final kept = _files[path];
    if (kept != null) return kept;
    final load = rootBundle.load('assets/$path').then((data) async {
      final bytes = Uint8List.sublistView(data);
      // Berkas besar diurai di latar belakang, supaya gerak di layar tidak tertahan.
      final value = bytes.length < 40000 ? _decode(bytes) : await _decodeAway(bytes);
      if (_files.containsKey(path)) _ready[path] = value;
      return value;
    });
    _files[path] = load;
    if (_files.length > 6) {
      final oldest = _files.keys.first;
      _files.remove(oldest);
      _ready.remove(oldest);
    }
    return load;
  }

  /// [[arab, latin, terjemah, halaman], ...]
  Future<List<List<dynamic>>> surah(int number) async => ((await _asset('quran/surah/$number.json')) as List).cast();

  /// Baris mushaf: [[surah, ayat, teks], ...], ['h', surah] untuk judul, atau ['b'] untuk basmalah.
  Future<List<List<dynamic>>> page(int number) async => ((await _asset('quran/page/$number.json')) as List).cast();
  Future<Map<String, dynamic>> dzikir() async => await _asset('dzikir.json') as Map<String, dynamic>;
  Future<Map<String, dynamic>> bacaan() async => await _asset('bacaan.json') as Map<String, dynamic>;

  // --- Unduhan ---

  Future<Directory> _place(String name) async => Directory('${await _folder()}/$name');

  /// Membaca simpanan, atau mengunduh lalu menyimpannya. [check] menolak isi yang rusak sebelum disimpan.
  Future<T> _keep<T>(String folder, String name, String url, T Function(Uint8List bytes) check) async {
    final place = await _place(folder), file = File('${place.path}/$name');
    try {
      if (await file.exists()) return check(await file.readAsBytes());
    } catch (_) {
      // Simpanan rusak: unduh ulang.
    }
    final bytes = Uint8List.fromList(await _get(url)), result = check(bytes);
    try {
      await place.create(recursive: true);
      // Ditulis ke file lain dulu, supaya file yang terpotong tidak dianggap sudah lengkap.
      final part = File('${file.path}.part');
      await part.writeAsBytes(bytes, flush: true);
      await part.rename(file.path);
    } on FileSystemException {
      // Penyimpanan penuh: tetap bisa dibaca sekarang.
    }
    return result;
  }

  /// Huruf mushaf per halaman yang diunduh versi 5.0 sudah tidak dipakai, jadi dihapus supaya HP lega.
  Future<void> removeOldFonts() async {
    try {
      final place = await _place('mushaf');
      if (await place.exists()) await place.delete(recursive: true);
    } on FileSystemException {
      // Dicoba lagi saat aplikasi dibuka berikutnya.
    }
  }

  /// Tafsir Kemenag satu ayat, dibagi per paragraf. Satu surah diunduh sekali lalu disimpan.
  Future<List<String>> tafsir(int surah, int ayat) => _keep('tafsir', '$surah.json', '$_tafsirUrl/$surah', (bytes) {
        final items = (jsonDecode(utf8.decode(bytes))['data']?['tafsir'] ?? const []) as List;
        final text = items.where((item) => item['ayat'] == ayat).firstOrNull?['teks'];
        if (text is! String || text.isEmpty) throw const FormatException('Tafsir kosong');
        return tafsirText(text);
      });
}
