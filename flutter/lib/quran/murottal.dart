import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/quran.dart';
import '../phone.dart';

const reciters = [('Misyari-Rasyid-Al-Afasi', 'Misyari Rasyid Al-Afasi'), ('Abdurrahman-as-Sudais', 'Abdurrahman As-Sudais'), ('Abdullah-Al-Juhany', 'Abdullah Al-Juhany'), ('Abdul-Muhsin-Al-Qasim', 'Abdul Muhsin Al-Qasim'), ('Ibrahim-Al-Dossari', 'Ibrahim Al-Dossari'), ('Yasser-Al-Dosari', 'Yasser Al-Dosari')];

/// Murottal ayat demi ayat, langsung dari internet. Pemutarnya ada di Android.
class Murottal extends ChangeNotifier {
  Murottal(this._phone);
  final Phone _phone;
  (int, int)? playing;
  bool paused = false;
  String error = '';
  String _voice = '', _url = '';

  static String _link(String voice, (int, int) verse) => 'https://cdn.equran.id/audio-partial/$voice/${'${verse.$1}'.padLeft(3, '0')}${'${verse.$2}'.padLeft(3, '0')}.mp3';

  void play(String voice, int surah, int ayat) {
    _voice = voice;
    _start((surah, ayat));
  }

  void _start((int, int) verse) {
    final next = nextVerse(verse.$1, verse.$2);
    playing = verse;
    paused = false;
    error = '';
    _url = _link(_voice, verse);
    notifyListeners();
    // Ayat berikutnya disiapkan lebih dulu supaya sambungannya halus.
    final url = _url;
    unawaited(_phone.recite(url, next == null ? null : _link(_voice, next)).catchError((_) => heard('error', url)));
  }

  /// Kabar dari pemutar. Kabar tentang ayat yang sudah dilewati diabaikan.
  void heard(String event, String url) {
    if (playing == null || url != _url) return;
    switch (event) {
      case 'ended':
        final next = nextVerse(playing!.$1, playing!.$2);
        next == null ? stop() : _start(next);
      case 'paused' || 'playing':
        paused = event == 'paused';
        notifyListeners();
      default:
        stop();
        error = 'Murottal tidak bisa diputar. Periksa internet, lalu coba lagi.';
        notifyListeners();
    }
  }

  void toggle() => unawaited((paused ? _phone.resumeRecite() : _phone.pauseRecite()).catchError((_) {}));

  void stop() {
    if (playing != null) unawaited(_phone.stopRecite().catchError((_) {}));
    playing = null;
    paused = false;
    error = '';
    _url = '';
    notifyListeners();
  }
}
