import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istiqomah/ui/pixel.dart';

/// Gambar pintu untuk widget Android, dibuat dari gambar yang sama dengan aplikasi. Jalankan dengan BUAT=1 jika gambarnya berubah.
void main() {
  testWidgets('gambar pintu widget sama dengan aplikasi', (tester) async {
    await tester.runAsync(() async {
      await loadArt(1);
      for (final id in ['subuh', 'dzuhur', 'ashar', 'maghrib', 'isya']) {
        for (final (name, step) in [('door_$id', 0), ('door_${id}_open', 4)]) {
          final image = artImage('door', id, step), recorder = ui.PictureRecorder();
          ui.Canvas(recorder).drawImageRect(image, const Rect.fromLTWH(0, 0, 20, 30), const Rect.fromLTWH(0, 0, 120, 180), Paint()..filterQuality = FilterQuality.none);
          final large = await recorder.endRecording().toImage(120, 180);
          final file = File('android/app/src/main/res/drawable-nodpi/$name.png');
          if (Platform.environment['BUAT'] == '1') {
            file
              ..createSync(recursive: true)
              ..writeAsBytesSync((await large.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
          }
          final saved = (await (await ui.instantiateImageCodec(file.readAsBytesSync())).getNextFrame()).image;
          expect((await saved.toByteData())!.buffer.asUint8List(), (await large.toByteData())!.buffer.asUint8List(), reason: name);
        }
      }
    });
  });
}
