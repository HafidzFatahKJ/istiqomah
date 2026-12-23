import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/text.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/pixel.dart';
import '../ui/widgets.dart';

Future<void> openJournal(BuildContext context, String day) =>
    openSheet(context, title: 'Jurnal ${dateText(fromKey(day), 'EEEE, d MMM')}', child: _JournalForm(day));

class _JournalForm extends StatefulWidget {
  const _JournalForm(this.day);
  final String day;
  @override
  State<_JournalForm> createState() => _JournalFormState();
}

class _JournalFormState extends State<_JournalForm> {
  late final store = StoreScope.read(context);
  late final saved = store.map('journal')[widget.day] as Item?;
  late var mood = (saved?['mood'] ?? 0) as int;
  late final text = TextEditingController(text: (saved?['text'] ?? '') as String);

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  void _close(void Function() change) {
    change();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Stacked(gap: 18, [
      Stacked(gap: 8, [
        Text('Suasana hati', style: type(weight: 650)),
        Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6, children: [
          for (final (i, (name, icon, tone)) in moods.indexed)
            Expanded(
              child: PickBox(
                on: mood == i + 1,
                onTap: () => setState(() => mood = mood == i + 1 ? 0 : i + 1),
                label: name,
                minHeight: 76,
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                child: Column(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
                  PixelIcon(icon, size: 24, color: look.colors.tone(tone)),
                  Text(name, textAlign: TextAlign.center, style: type(size: 12 * look.cap, weight: 600, height: 1.25)),
                ]),
              ),
            ),
        ]),
      ]),
      Field('Catatan', child: TextBox(text, lines: 7, max: 5000, hint: 'Apa yang kamu syukuri hari ini?', onChanged: (_) => setState(() {}))),
      ButtonRow([
        Btn('Simpan', onTap: mood == 0 && text.text.trim().isEmpty ? null : () => _close(() => store.saveJournal(widget.day, mood, text.text))),
        if (saved != null) Btn('Hapus', bad: true, onTap: () => _close(() => store.removeJournal(widget.day))),
      ]),
    ]);
  }
}
