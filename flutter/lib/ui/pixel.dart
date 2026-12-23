import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../core/reward.dart';

// Semua gambar dibuat dari kode, pixel demi pixel. Tidak ada gambar makhluk hidup.
const _sky = {
  'subuh': [0x2b2f6b, 0x5a4a8c, 0xb06a8f, 0xf0a58a],
  'dzuhur': [0x2f86c9, 0x58a9dc, 0x8ccbe8, 0xc4e6ee],
  'ashar': [0x4b93b8, 0x9cbf9f, 0xefc865, 0xf6dc92],
  'maghrib': [0x4a2a66, 0xa33d5c, 0xe2683c, 0xf7b04a],
  'isya': [0x0b0f33, 0x141b50, 0x202a6b, 0x34408a],
};
const _ink = 0x1c2350, _stone = 0xe8c98c, _stoneDark = 0xc79b57, _blue = 0x17609e, _azure = 0x7fb8e8, _gold = 0xf2bd45, _wood = 0x2f62a8, _woodDark = 0x1f4684, _cream = 0xfff3cf;

typedef _Put = void Function(int x, int y, int color, [int w, int h]);

void _disc(_Put put, int cx, int cy, int r, int color, [int cut = 0]) {
  for (var y = -r; y <= r; y++) {
    for (var x = -r; x <= r; x++) {
      if (x * x + y * y <= r * r + r * 0.6 && !(cut != 0 && (x - cut) * (x - cut) + (y + 1) * (y + 1) <= r * r)) put(cx + x, cy + y, color);
    }
  }
}

// Setengah lebar lubang pintu dari puncak ke bawah: lengkung tapal kuda yang meruncing.
const _arch = [1, 2, 3, 4, 5, 6, 7, 7, 7, 6];

/// Lubang pintu sebagai kotak (kiri, atas, lebar, tinggi) dalam piksel gambar pintu.
final archRects = [
  for (final (i, half) in _arch.indexed) (10 - half, 4 + i, half * 2, 1),
  (4, 14, 12, 15),
];

/// Pintu salat 20 x 30. step 0 = tertutup, 4 = terbuka ke langit pada waktu salatnya.
void _door(_Put put, String id, int step) {
  final gap = step * 2; // daun pintu bergeser ke samping
  put(1, 0, _ink, 18, 30);
  put(0, 1, _ink, 20, 29);
  put(1, 1, _stone, 18, 28);
  for (var x = 1; x < 19; x++) {
    put(x, 1, (x >> 1).isOdd ? _blue : _azure);
    put(x, 2, (x >> 1).isOdd ? _azure : _blue);
  }
  for (final x in const [3, 16]) {
    put(x - 1, 5, _blue, 3, 1);
    put(x, 4, _blue, 1, 3);
    put(x, 5, _gold);
  }
  for (var y = 11; y < 28; y += 4) {
    put(1, y, _stoneDark, 3, 1);
    put(16, y, _stoneDark, 3, 1);
  }
  for (var y = 4; y < 29; y++) {
    final half = y - 4 < _arch.length ? _arch[y - 4] : 6;
    put(10 - half - 1, y, _ink, half * 2 + 2, 1);
    for (var x = 10 - half; x < 10 + half; x++) {
      if ((x < 10 ? 9 - x : x - 10) < gap) {
        put(x, y, _sky[id]![min(3, (y - 4) ~/ 5)]);
      } else {
        put(x, y, x == 9 || x == 10 || y % 6 == 2 ? _woodDark : _wood);
      }
    }
  }
  if (step < 4) {
    if (step == 0) {
      for (final y in const [12, 18, 24]) {
        put(6, y - 1, _gold);
        put(13, y - 1, _gold);
      }
    }
    if (step < 3) {
      put(8 - gap, 19, _gold, 1, 2);
      put(11 + gap, 19, _gold, 1, 2);
    }
    return;
  }
  switch (id) {
    case 'isya':
      _disc(put, 12, 13, 2, _cream, 1);
    case 'subuh':
      _disc(put, 7, 12, 1, _cream);
      put(13, 10, _cream);
    default:
      _disc(put, id == 'dzuhur' ? 10 : 12, const {'dzuhur': 12, 'ashar': 15, 'maghrib': 20}[id]!, 2, id == 'maghrib' ? 0xffe08a : 0xfff0a8);
  }
  put(4, 24, _stoneDark, 12, 5);
  put(6, 23, _stoneDark, 7, 1);
  put(4, 26, _stone, 12, 3);
}

/// Pemandangan 300 x 62. Kubah berada di tengah gambar, supaya kedua menaranya terlihat di HP sempit.
/// [stage] 1 sampai 6: musala, kubah, menara kiri, menara kanan, taman, lalu air mancur.
void _scene(_Put paint, String id, int stage) {
  void put(int x, int y, int color, [int w = 1, int h = 1]) => paint(x + 26, y, color, w, h);
  final night = id == 'isya' || id == 'subuh';
  final sky = _sky[id]!;
  for (var i = 0; i < 4; i++) {
    put(-60, i * 12, sky[i], 340, i == 3 ? 26 : 12);
  }
  for (var i = 1; i < 4; i++) {
    for (var x = -60 + i % 2; x < 280; x += 2) {
      put(x, i * 12 - 1, sky[i]);
    }
  }
  if (night) {
    for (var i = 0; i < 44; i++) {
      put(-60 + (i * 53 + 11) % 340, (i * 17 + 3) % 30, _cream);
    }
    _disc(put, 78, 13, 6, _cream, 3);
  } else {
    _disc(put, 78, const {'dzuhur': 12, 'ashar': 22, 'maghrib': 38}[id]!, 6, 0xfff0a8);
  }
  final far = night ? 0x232a63 : 0xd9a866, near = night ? 0x1a2050 : 0xc48a4a, wall = night ? 0x3a4384 : 0xf4dca6, shade = night ? 0x2c3470 : 0xd9b473, roof = night ? 0x3f6fb5 : _blue;
  for (var x = -60; x < 280; x++) {
    final h = (9 + 5 * sin(x / 19) + 3 * sin(x / 8 + 2)).round();
    put(x, 54 - h, far, 1, h + 8);
  }
  for (final x in [if (stage >= 3) 88, if (stage >= 4) 152]) {
    const top = 20;
    put(x, top, wall, 7, 56 - top);
    put(x + 5, top, shade, 2, 56 - top);
    put(x - 1, top + 9, shade, 9, 2);
    put(x, top - 2, roof, 7, 2);
    put(x + 1, top - 4, roof, 5, 2);
    put(x + 2, top - 6, roof, 3, 2);
    put(x + 3, top - 10, _gold, 1, 4);
    put(x + 3, top + 4, _ink, 1, 3);
  }
  if (stage < 2) {
    put(107, 44, wall, 34, 14);
    put(134, 44, shade, 7, 14);
    for (var i = 0; i < 5; i++) {
      put(104 + i * 3, 43 - i, roof, 40 - i * 6, 1);
    }
    put(119, 36, roof, 10, 3);
    put(121, 34, roof, 6, 2);
    put(123, 30, _gold, 2, 4);
    put(120, 47, _ink, 8, 1);
    put(119, 48, night ? _gold : _ink, 10, 10);
    for (final x in const [111, 133]) {
      put(x, 48, night ? _gold : _ink, 4, 5);
    }
  } else {
    put(98, 38, wall, 52, 18);
    put(140, 38, shade, 10, 18);
    for (final (y, half) in const [2, 5, 7, 9, 10, 11, 12, 13, 13, 14, 14, 14, 13, 12].indexed) {
      put(124 - half, 24 + y, roof, half * 2, 1);
      put(124 - half + 2, 24 + y, night ? 0x7fa9e6 : _azure, 2, 1);
    }
    // Bulan sabit menghadap ke atas
    put(123, 19, _gold, 2, 5);
    put(120, 14, _gold, 1, 3);
    put(127, 14, _gold, 1, 3);
    put(121, 16, _gold, 1, 2);
    put(126, 16, _gold, 1, 2);
    put(121, 17, _gold, 6, 1);
    put(122, 18, _gold, 4, 1);
    for (var x = 98; x < 150; x += 4) {
      put(x, 36, wall, 2, 2);
    }
    for (final x in const [104, 113, 122, 131, 140]) {
      put(x + 1, 44, _ink, 3, 1);
      put(x, 45, night ? _gold : _ink, 5, 11);
    }
  }
  for (final (x, y) in const [(70, 36), (60, 42), (168, 40)]) {
    put(x, y, night ? 0x4a3a52 : 0x8a5a30, 2, 56 - y);
    for (final (dx, dy, w) in const [(-7, 2, 3), (-6, 0, 5), (-3, -2, 8), (4, 0, 5), (6, 2, 3), (-8, 4, 2), (8, 4, 2)]) {
      put(x + dx, y + dy, night ? 0x1f6658 : 0x2f8050, w, 2);
    }
  }
  for (var x = -60; x < 280; x++) {
    final h = (5 + 3 * sin(x / 25 + 1)).round();
    put(x, 60 - h, near, 1, h + 2);
  }
  if (stage >= 5) {
    final leaf = night ? 0x1f6658 : 0x2f8050, light = night ? 0x2b8270 : 0x4a9f63;
    for (final (i, x) in const [66, 76, 98, 143, 162, 172, 182].indexed) {
      put(x, 51, leaf, 9, 6);
      put(x + 2, 49, leaf, 5, 2);
      put(x + 2, 50, light, 3, 1);
      for (final (dx, dy) in const [(1, 52), (4, 51), (7, 53)]) {
        put(x + dx, dy, i.isOdd ? _gold : 0xe58aa0, 1, 1);
      }
    }
  }
  if (stage >= 6) {
    // Garis tepi gelap memisahkan kolam dari dinding masjid.
    put(110, 53, _ink, 28, 5);
    put(111, 54, night ? 0x6a74b8 : _cream, 26, 3);
    put(112, 53, 0x3aa0d8, 24, 2);
    put(122, 46, _ink, 4, 7);
    put(123, 46, night ? 0x6a74b8 : _cream, 2, 7);
    for (final (x, y, h) in const [(123, 41, 5), (124, 41, 5), (121, 42, 2), (126, 42, 2), (119, 44, 3), (128, 44, 3), (118, 47, 6), (129, 47, 6)]) {
      put(x, y, 0x3aa0d8, 1, h);
      put(x, y, 0xdff6f6);
    }
  }
}

/// Ubin 16 x 16 dengan bintang segi delapan.
void _tile(_Put put) {
  put(0, 0, _blue, 16, 16);
  put(4, 4, _cream, 8, 8);
  for (var i = 0; i < 3; i++) {
    put(8 - i - 1, 1 + i, _cream, i * 2 + 2, 1);
    put(8 - i - 1, 14 - i, _cream, i * 2 + 2, 1);
    put(1 + i, 8 - i - 1, _cream, 1, i * 2 + 2);
    put(14 - i, 8 - i - 1, _cream, 1, i * 2 + 2);
  }
  put(6, 6, _gold, 4, 4);
  put(7, 5, _gold, 2, 6);
  put(5, 7, _gold, 6, 2);
  put(7, 7, _blue, 2, 2);
  for (final x in const [0, 15]) {
    for (final y in const [0, 15]) {
      put(x, y, _gold);
    }
  }
}

/// Awan 32 x 10.
void _cloud(_Put put) {
  put(4, 6, 0xfff6df, 26, 3);
  put(8, 3, 0xfff6df, 14, 3);
  put(12, 1, 0xfff6df, 7, 2);
  put(2, 8, 0xd8e6e6, 28, 1);
}

/// Isi gambar sebagai 0xRRGGBB, atau -1 jika tembus pandang.
({int width, int height, Int32List pixels}) drawArt(String name, [String id = '', int step = 0]) {
  final (width, height) = switch (name) { 'door' => (20, 30), 'scene' => (300, 62), 'tile' => (16, 16), _ => (32, 10) };
  final pixels = Int32List(width * height)..fillRange(0, width * height, -1);
  void put(int x, int y, int color, [int w = 1, int h = 1]) {
    for (var row = max(0, y); row < min(height, y + h); row++) {
      for (var column = max(0, x); column < min(width, x + w); column++) {
        pixels[row * width + column] = color;
      }
    }
  }

  switch (name) {
    case 'door':
      _door(put, id, step);
    case 'scene':
      _scene(put, id, step == 0 ? mosqueStages.length : step);
    case 'tile':
      _tile(put);
    default:
      _cloud(put);
  }
  return (width: width, height: height, pixels: pixels);
}

final _images = <String, ui.Image>{};

Future<void> _add(String name, [String id = '', int step = 0]) async {
    if (_images.containsKey('$name$id$step')) return;
    final (:width, :height, :pixels) = drawArt(name, id, step);
    final bytes = Uint8List(pixels.length * 4);
    for (final (i, color) in pixels.indexed) {
      if (color >= 0) bytes.setAll(i * 4, [color >> 16, color >> 8 & 255, color & 255, 255]);
    }
    final ready = Completer<ui.Image>();
    ui.decodeImageFromPixels(bytes, width, height, ui.PixelFormat.rgba8888, ready.complete);
    _images['$name$id$step'] = await ready.future;
}

/// Pemandangan untuk satu tahap masjid, di semua waktu.
Future<void> loadScenes(int stage) => Future.wait([for (final id in _sky.keys) _add('scene', id, stage)]);

/// Menyiapkan gambar sekali di awal (sekitar 0,5 MB), supaya tampil tanpa jeda.
Future<void> loadArt(int stage) async {
  await Future.wait([
    _add('tile'),
    _add('cloud'),
    loadScenes(stage),
    for (final id in _sky.keys)
      for (var step = 0; step < 5; step++) _add('door', id, step),
  ]);
}

ui.Image artImage(String name, [String id = '', int step = 0]) => _images['$name$id$step']!;

/// Gambar pixel yang diperbesar tanpa dihaluskan.
class PixelArt extends StatelessWidget {
  const PixelArt(this.name, {super.key, this.id = '', this.step = 0, this.width, this.height, this.fit = BoxFit.fill, this.repeat = ImageRepeat.noRepeat, this.scale = 1});
  final String name, id;
  final int step;
  final double? width, height;
  final BoxFit fit;
  final ImageRepeat repeat;
  final double scale;

  @override
  Widget build(BuildContext context) => RawImage(image: _images['$name$id$step'], width: width, height: height, scale: scale, fit: fit, repeat: repeat, filterQuality: FilterQuality.none);
}

/// Ikon 10 x 10. Warnanya mengikuti teks jika tidak disebut.
class PixelIcon extends StatelessWidget {
  const PixelIcon(this.name, {super.key, this.size = 20, this.color});
  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _IconPainter(name, color ?? DefaultTextStyle.of(context).style.color!));
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.name, this.color);
  final String name;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 10;
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    for (final (y, row) in (_icons[name] ?? _icons['titik']!).indexed) {
      for (final run in RegExp('#+').allMatches(row)) {
        canvas.drawRect(Rect.fromLTRB(run.start * unit, y * unit, run.end * unit, (y + 1) * unit), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.name != name || old.color != color;
}

/// Ikon yang bisa dipilih untuk kategori.
const categoryIcons = ['kubah', 'hati', 'buku', 'koper', 'dinar', 'pesan', 'rumah', 'bintang', 'makan', 'jalan', 'tas', 'struk', 'kado', 'grafik', 'lentera', 'target'];

/// Ikon yang punya gambar gerak sendiri, beserta banyaknya gambar.
const iconMoves = {'pintu': 3, 'kubah': 4, 'dompet': 4, 'kalender': 4, 'menu': 3, 'lonceng': 4, 'centang': 3};

const _icons = {
  // Pintu terbuka dari tengah.
  'pintu-1': ['....##....', '...####...', '..######..', '.########.', '.########.', '.########.', '.########.', '.########.', '.########.', '##########'],
  'pintu-2': ['....##....', '...####...', '..##..##..', '.###..###.', '.###..###.', '.###..###.', '.###..###.', '.###..###.', '.###..###.', '##########'],
  'pintu-3': ['....##....', '...####...', '..##..##..', '.##....##.', '.##....##.', '.##....##.', '.##....##.', '.##....##.', '.##....##.', '##########'],
  // Cahaya menyebar dari puncak kubah.
  'kubah-1': ['....##....', '....##....', '...####...', '..######..', '.########.', '.########.', '..........', '.########.', '.########.', '.########.'],
  'kubah-2': ['..#.##.#..', '....##....', '..#.##.#..', '..######..', '.########.', '.########.', '..........', '.########.', '.##.##.##.', '.##.##.##.'],
  'kubah-3': ['#...##...#', '.#..##..#.', '...####...', '#.######.#', '.########.', '.########.', '..........', '.########.', '.########.', '.########.'],
  'kubah-4': ['#...##...#', '....##....', '#..####..#', '..######..', '.########.', '.########.', '..........', '.########.', '.##.##.##.', '.##.##.##.'],
  // Koin muncul dari dompet, lalu masuk lagi.
  'dompet-1': ['..........', '..####....', '#########.', '##########', '##########', '######...#', '######.#.#', '######...#', '##########', '##########'],
  'dompet-2': ['...##.....', '..####....', '..####....', '##########', '##########', '######...#', '######.#.#', '######...#', '##########', '##########'],
  'dompet-3': ['..####....', '..####....', '...##.....', '##########', '##########', '######...#', '######...#', '######...#', '##########', '##########'],
  'dompet-4': ['..........', '..####....', '#########.', '##########', '##########', '######...#', '######.#.#', '######...#', '##########', '##########'],
  // Lembar kalender terangkat dan berganti.
  'kalender-1': ['.#......#.', '##########', '##########', '#........#', '#.##.##..#', '#........#', '#.##.##..#', '##########', '..........', '..........'],
  'kalender-2': ['.#......#.', '##########', '##########', '#........#', '#.##.##..#', '##########', '..........', '..........', '..........', '..........'],
  'kalender-3': ['.#......#.', '##########', '##########', '##########', '#........#', '#........#', '#........#', '#........#', '##########', '..........'],
  'kalender-4': ['.#......#.', '##########', '##########', '#........#', '#..##.##.#', '#........#', '#..##....#', '#........#', '##########', '..........'],
  // Empat kotak merapat, lalu menyebar.
  'menu-1': ['..........', '..........', '..###.###.', '..###.###.', '..###.###.', '..........', '..###.###.', '..###.###.', '..###.###.', '..........'],
  'menu-2': ['###....###', '###....###', '###....###', '..........', '..........', '..........', '..........', '###....###', '###....###', '###....###'],
  'menu-3': ['###....###', '###....###', '..........', '..........', '..........', '..........', '..........', '..........', '###....###', '###....###'],
  // Lonceng berayun ke kiri dan kanan.
  'lonceng-1': ['...##.....', '..#####...', '.######...', '.#######..', '.########.', '.########.', '#########.', '.#########', '..........', '......##..'],
  'lonceng-2': ['....##....', '..######..', '..######..', '.########.', '.########.', '.########.', '.########.', '##########', '..........', '....##....'],
  'lonceng-3': ['.....##...', '...#####..', '...######.', '..#######.', '.########.', '.########.', '.#########', '#########.', '..........', '..##......'],
  'lonceng-4': ['....##....', '..######..', '..######..', '.########.', '.########.', '.########.', '.########.', '##########', '..........', '...##.....'],
  // Tanda centang tergambar.
  'centang-1': ['##########', '#........#', '#........#', '#........#', '#........#', '#........#', '#........#', '#........#', '##########', '..........'],
  'centang-2': ['##########', '#........#', '#........#', '#........#', '#.##.....#', '#..##....#', '#...#....#', '#........#', '##########', '..........'],
  'centang-3': ['##########', '#........#', '#........#', '#.....#..#', '#.##.##..#', '#..####..#', '#...##...#', '#........#', '##########', '..........'],
  'pintu': ['....##....', '...####...', '..##..##..', '.##....##.', '.#......#.', '.#......#.', '.#......#.', '.#......#.', '.#......#.', '##########'],
  'kalender': ['.#......#.', '##########', '##########', '#........#', '#.##.##..#', '#........#', '#.##.##..#', '#........#', '##########', '..........'],
  'grafik': ['..........', '.......##.', '.......##.', '....##.##.', '....##.##.', '.##.##.##.', '.##.##.##.', '.##.##.##.', '..........', '##########'],
  'dinar': ['...####...', '..#....#..', '.#..##..#.', '#..####..#', '#.######.#', '#.######.#', '#..####..#', '.#..##..#.', '..#....#..', '...####...'],
  'lentera': ['....##....', '...#..#...', '...####...', '..######..', '.#......#.', '.#..##..#.', '.#.####.#.', '.#..##..#.', '..######..', '...####...'],
  'kubah': ['....##....', '....##....', '...####...', '..######..', '.########.', '.########.', '..........', '.########.', '.##.##.##.', '.##.##.##.'],
  'hati': ['..........', '.###..###.', '##########', '##########', '##########', '.########.', '..######..', '...####...', '....##....', '..........'],
  'buku': ['..........', '####..####', '#...##...#', '#.#.##.#.#', '#...##...#', '#.#.##.#.#', '#...##...#', '#...##...#', '##########', '....##....'],
  'koper': ['...####...', '...#..#...', '##########', '##########', '####..####', '#..#..#..#', '####..####', '##########', '##########', '..........'],
  'pesan': ['..........', '.########.', '#........#', '#.##..##.#', '#........#', '#.######.#', '#........#', '.########.', '..##......', '..#.......'],
  'rumah': ['....##....', '...####...', '..######..', '.########.', '##########', '.########.', '.###..###.', '.###..###.', '.###..###.', '..........'],
  'bintang': ['....##....', '....##....', '.########.', '.########.', '####..####', '####..####', '.########.', '.########.', '....##....', '....##....'],
  'makan': ['...#..#...', '....#..#..', '...#..#...', '..........', '##########', '##########', '.########.', '..######..', '...####...', '.########.'],
  'jalan': ['.########.', '##########', '#..#..#..#', '#..#..#..#', '##########', '##########', '#.######.#', '##########', '.##....##.', '.##....##.'],
  'tas': ['...####...', '..#....#..', '..#....#..', '##########', '##.####.##', '##########', '##########', '##########', '##########', '##########'],
  'struk': ['.########.', '.########.', '.#......#.', '.########.', '.#....###.', '.########.', '.#......#.', '.########.', '.########.', '.#.#..#.#.'],
  'kotak': ['....##....', '....##....', '..........', '##########', '###....###', '##########', '##########', '##########', '##########', '##########'],
  'titik': ['..........', '..........', '..........', '..........', '##..##..##', '##..##..##', '..........', '..........', '..........', '..........'],
  'kado': ['.##....##.', '..##..##..', '##########', '####..####', '####..####', '..........', '####..####', '####..####', '####..####', '####..####'],
  'dompet': ['..........', '########..', '#########.', '##########', '##########', '######...#', '######.#.#', '######...#', '##########', '##########'],
  'menu': ['..........', '.###..###.', '.###..###.', '.###..###.', '..........', '..........', '.###..###.', '.###..###.', '.###..###.', '..........'],
  'pindah': ['......#...', '......##..', '#########.', '......##..', '......#...', '...#......', '..##......', '.#########', '..##......', '...#......'],
  'target': ['..######..', '.#......#.', '#..####..#', '#.#....#.#', '#.#.##.#.#', '#.#.##.#.#', '#.#....#.#', '#..####..#', '.#......#.', '..######..'],
  'lonceng': ['....##....', '..######..', '..######..', '.########.', '.########.', '.########.', '.########.', '##########', '..........', '....##....'],
  'simpan': ['#########.', '#..####.##', '#..####..#', '#..####..#', '#........#', '#.######.#', '#.#....#.#', '#.#....#.#', '#.######.#', '##########'],
  'tasbih': ['..##.##...', '.#.....#..', '#.......#.', '#.......#.', '#.......#.', '.#.....#..', '..##.##...', '....#.....', '...###....', '...###....'],
  'kiblat': ['...####...', '.##....##.', '.#..##..#.', '#...##...#', '#..####..#', '#..####..#', '#.######.#', '.#......#.', '.##....##.', '...####...'],
  'kunci': ['...####...', '..#....#..', '..#....#..', '..#....#..', '.########.', '.########.', '.###..###.', '.###..###.', '.########.', '.########.'],
  'pena': ['.......##.', '......####', '.....####.', '....####..', '...####...', '..####....', '.####.....', '.###......', '##........', '..........'],
  'simpanan': ['.########.', '.########.', '.########.', '.########.', '.########.', '.########.', '.########.', '.###..###.', '.##....##.', '.#......#.'],
  'putar': ['..##......', '..####....', '..######..', '..#######.', '..########', '..########', '..#######.', '..######..', '..####....', '..##......'],
  'jeda': ['..........', '.###..###.', '.###..###.', '.###..###.', '.###..###.', '.###..###.', '.###..###.', '.###..###.', '.###..###.', '..........'],
  'hujan': ['...####...', '..######..', '.########.', '##########', '##########', '..........', '.#..#..#..', '..#..#..#.', '.#..#..#..', '..........'],
  'awan': ['..........', '....###...', '...#####..', '.########.', '##########', '##########', '##########', '.########.', '..........', '..........'],
  'cerah': ['......#.#.', '.......#..', '....##.###', '...####...', '..#######.', '.#########', '##########', '##########', '.########.', '..........'],
  'surya': ['....##....', '.#......#.', '...####...', '..######..', '#.######.#', '#.######.#', '..######..', '...####...', '.#......#.', '....##....'],
  'centang': ['##########', '#........#', '#.......##', '#......##.', '#.##..##.#', '#..####..#', '#...##...#', '#........#', '##########', '..........'],
  'roda': ['....##....', '.#.####.#.', '..######..', '.###..###.', '###....###', '###....###', '.###..###.', '..######..', '.#.####.#.', '....##....'],
};
