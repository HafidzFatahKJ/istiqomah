import 'package:material_ui/material_ui.dart';

import '../core/logic.dart';
import '../quran/murottal.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';

Future<void> openReadSettings(BuildContext context) => openSheet(context, title: 'Tampilan dan qari', child: const _ReadSettings());

class _ReadSettings extends StatelessWidget {
  const _ReadSettings();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors, quran = store.settings['quran'] as Item;
    final size = (quran['size'] as num).toDouble(), latin = quran['latin'] == true, arti = quran['arti'] == true;
    void setReciter(String value) {
      store.murottal.stop();
      store.change('quran', {'qari': value});
    }

    return Stacked([
      Field(
        'Ukuran huruf Arab per ayat',
        child: Slider(value: size.clamp(22, 48), min: 22, max: 48, divisions: 13, activeColor: colors.accent, inactiveColor: colors.line, onChanged: (value) => store.change('quran', {'size': value.round()})),
      ),
      Text('اَلْحَمْدُ لِلّٰهِ رَبِّ الْعٰلَمِيْنَ', textDirection: TextDirection.rtl, locale: const Locale('ar'), style: arabText.copyWith(fontSize: size)),
      SwitchItem('Tampilkan bacaan latin', on: latin, onTap: () => store.change('quran', {'latin': !latin})),
      SwitchItem('Tampilkan terjemahan', on: arti, onTap: () => store.change('quran', {'arti': !arti})),
      SelectField('Qari murottal', reciters, value: quran['qari'] as String, hint: 'Murottal diputar langsung dari internet.', onPick: setReciter),
      const Soft("Teks, terjemahan, dan tafsir: Kementerian Agama RI melalui EQuran.id. Susunan baris 604 halaman: Kompleks Percetakan Al-Qur'an Raja Fahd melalui Quran Foundation. Huruf: LPMQ Isep Misbah, Lajnah Pentashihan Mushaf Al-Qur'an Kemenag RI.", small: true),
    ]);
  }
}
