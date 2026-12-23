import 'package:flutter/widgets.dart';

import '../store.dart';

/// Warna satu waktu langit. Yang lain (garis, tombol kedua, kotak kalender) dicampur dari sini supaya selalu selaras.
class Palette {
  Palette._({required this.sky, required this.night, required this.card, required this.ink, required this.soft, required this.accent, required this.onAccent})
      : bg = Color.lerp(card, accent, night ? 0.10 : 0.06)!,
        line = Color.lerp(card, ink, night ? 0.16 : 0.13)!,
        edge = Color.lerp(card, ink, 0.56)!,
        tint = Color.lerp(card, accent, night ? 0.22 : 0.13)!,
        mid = Color.lerp(card, accent, night ? 0.26 : 0.18)!,
        high = Color.lerp(card, accent, night ? 0.44 : 0.38)!;

  /// Warna pita teratas langit, dipakai di balik jam HP.
  final Color sky;
  final bool night;
  final Color bg, card, ink, soft, line, edge, accent, onAccent, tint, mid, high;

  Color get gold => night ? const Color(0xFFE9BE62) : const Color(0xFFB98217);
  Color get up => night ? const Color(0xFF8FD3A6) : const Color(0xFF1B6A3A);
  Color get down => night ? const Color(0xFFFF9F89) : const Color(0xFFA8321F);
  Color get off => night ? const Color(0xFF3A4068) : const Color(0xFFDDE2EF);
  Color get win => night ? const Color(0xFF23513D) : const Color(0xFFD7EBC6);
  Color get lose => night ? const Color(0xFF63303D) : const Color(0xFFF6D3C4);
  List<Color> get tones => night
      ? const [Color(0xFF86C5CC), Color(0xFFE5A79C), Color(0xFFA3B7F0), Color(0xFFD3B08F), Color(0xFFE3C07A), Color(0xFFD3A9CF), Color(0xFFACCB9C), Color(0xFFBDB4EC)] // lembut, supaya tidak menyala di latar gelap
      : const [Color(0xFF0F6B78), Color(0xFFA8321F), Color(0xFF3A55A8), Color(0xFF7A4A1D), Color(0xFF8A6100), Color(0xFF8A3D7C), Color(0xFF43692A), Color(0xFF5B4AA3)];

  /// Satu keluarga biru untuk semua waktu, dengan nada yang bergeser sedikit. Pergantian besar hanya di gambar langit.
  static final skies = {
    'subuh': Palette._(sky: const Color(0xFF2B2F6B), night: false, card: const Color(0xFFFBFBFF), ink: const Color(0xFF1B2350), soft: const Color(0xFF565E80), accent: const Color(0xFF3F539F), onAccent: const Color(0xFFFFFFFF)),
    'dzuhur': Palette._(sky: const Color(0xFF2F86C9), night: false, card: const Color(0xFFFBFDFF), ink: const Color(0xFF14284B), soft: const Color(0xFF52627F), accent: const Color(0xFF17609E), onAccent: const Color(0xFFFFFFFF)),
    'ashar': Palette._(sky: const Color(0xFF4B93B8), night: false, card: const Color(0xFFFBFDFD), ink: const Color(0xFF162B45), soft: const Color(0xFF526478), accent: const Color(0xFF215D8A), onAccent: const Color(0xFFFFFFFF)),
    'maghrib': Palette._(sky: const Color(0xFF4A2A66), night: true, card: const Color(0xFF1B1D42), ink: const Color(0xFFEEF0FA), soft: const Color(0xFFB0B6D8), accent: const Color(0xFFA9BEF5), onAccent: const Color(0xFF161A3C)),
    'isya': Palette._(sky: const Color(0xFF0B0F33), night: true, card: const Color(0xFF12183A), ink: const Color(0xFFECF0FA), soft: const Color(0xFFA9B3D6), accent: const Color(0xFF9CC0F2), onAccent: const Color(0xFF10163A)),
  };
  static final light = skies['dzuhur']!, dark = skies['isya']!;

  /// Halaman dan panel di atasnya. Siang panelnya lebih putih, malam panelnya lebih terang.
  Color get page => night ? card : bg;
  Color get panel => night ? bg : card;

  Color tone(num number) => tones[number.toInt() - 1];

  /// Hijau untuk untung, merah untuk rugi.
  Color? sign(num? value) => value == null || value == 0 ? null : (value > 0 ? up : down);
}

/// Tampilan yang berlaku: warna, banyaknya gerak, dan ukuran huruf HP.
class Look extends InheritedWidget {
  const Look({super.key, required this.colors, required this.motion, required this.zoom, required super.child});
  final Palette colors;

  /// full = lengkap, light = hanya tanggapan sentuhan, off = tanpa gerak.
  final String motion;

  /// Pembesaran huruf dari pengaturan HP, 1 = biasa.
  final double zoom;

  bool get dark => colors.night;
  bool get full => motion == 'full';
  bool get bigText => zoom > 1.3;

  /// Mengecilkan huruf di tempat yang lebarnya tetap, misalnya menu dan kotak kalender.
  double get cap => zoom > 1.15 ? 1.15 / zoom : 1;

  static Look of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<Look>()!;

  @override
  bool updateShouldNotify(Look old) => old.colors != colors || old.motion != motion || old.zoom != zoom;
}

/// Data aplikasi. Semua yang membacanya digambar ulang saat data berubah.
class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child}) : super(notifier: store);
  static Store of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  /// Untuk dipakai di dalam tombol atau initState, tanpa ikut digambar ulang.
  static Store read(BuildContext context) => context.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

/// Membuka halaman lain. Target adalah tujuan di dalam halaman itu, misalnya tanggal atau ayat.
typedef Open = void Function(String page, [Object? target]);

/// Huruf aplikasi. Tebalnya memakai font variabel, jadi ditulis sebagai angka.
TextStyle type({double? size, double? weight, double? height, double? spacing, Color? color}) =>
    TextStyle(fontSize: size, height: height, letterSpacing: spacing, color: color, fontVariations: weight == null ? null : [FontVariation('wght', weight)]);

final baseText = type(size: 15, weight: 400, height: 1.5, spacing: 0).copyWith(
  fontFamily: 'Jakarta',
  leadingDistribution: TextLeadingDistribution.even,
  fontFeatures: const [FontFeature.tabularFigures()],
);
final strong = type(weight: 700);

/// Huruf pixel untuk judul layar. Jangan untuk angka: 5 dan S di font ini terlalu mirip.
TextStyle pixelType(double size, {Color? color}) => type(size: size, weight: 600, height: 1.15, spacing: 0, color: color).copyWith(fontFamily: 'Piksel', fontFamilyFallback: const ['Jakarta'], fontFeatures: const []);
const arabText = TextStyle(fontFamily: 'Arab', fontSize: 28, height: 2.15, fontVariations: [], fontFeatures: []);
