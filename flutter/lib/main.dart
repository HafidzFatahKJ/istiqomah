import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/reward.dart';
import 'phone.dart';
import 'store.dart';
import 'ui/pixel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final store = Store(AndroidPhone());
  try {
    await store.load();
    await loadArt(mosqueStage(store.data));
    runApp(IstiqomahApp(store));
  } catch (error) {
    // Data yang tidak terbaca tidak boleh ditimpa dengan data kosong, jadi aplikasi berhenti di sini.
    debugPrint('$error');
    runApp(const _LoadFailed());
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed();
  @override
  Widget build(BuildContext context) => const Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: Color(0xFFFBFDFF),
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Catatanmu belum bisa dibuka.\n\nTutup aplikasi, kosongkan sedikit penyimpanan HP, lalu buka lagi. Jangan hapus aplikasinya, karena catatanmu masih tersimpan.',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Jakarta', fontSize: 16, height: 1.5, color: Color(0xFF1C2350)),
              ),
            ),
          ),
        ),
      );
}
