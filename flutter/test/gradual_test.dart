import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istiqomah/ui/motion.dart';

void main() {
  testWidgets('Daftar panjang menunggu halaman diam, dan yang terlihat selalu tersusun', (tester) async {
    final moving = ValueNotifier(true), scroll = ScrollController(initialScrollOffset: 3000);
    addTearDown(moving.dispose);
    addTearDown(scroll.dispose);
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: SingleChildScrollView(
        controller: scroll,
        child: Moving(now: moving, child: Gradual(count: 100, tall: 50, between: const SizedBox(), item: (i) => SizedBox(height: 50, child: Text('baris $i')))),
      ),
    ));
    expect(scroll.offset, 3000); // tempat terakhir tidak bergeser walau isinya belum tersusun
    await tester.pump();
    expect(find.text('baris 62'), findsOneWidget);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('baris 99', skipOffstage: false), findsNothing);
    moving.value = false;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('baris 99', skipOffstage: false), findsOneWidget);
    expect(find.text('baris 30', skipOffstage: false), findsOneWidget);
    expect(scroll.offset, 3000);
  });
}
