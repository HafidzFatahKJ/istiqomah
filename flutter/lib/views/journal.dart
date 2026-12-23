import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/text.dart';
import '../forms/journal_form.dart';
import '../ui/look.dart';
import '../ui/months.dart';
import '../ui/page.dart';
import '../ui/widgets.dart';

class JournalView extends StatefulWidget {
  const JournalView({super.key, required this.open});
  final Open open;
  @override
  State<JournalView> createState() => _JournalViewState();
}

class _JournalViewState extends State<JournalView> {
  late final _now = StoreScope.read(context).now;
  late var month = DateTime(_now.year, _now.month);

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors;
    final entries = [for (final item in store.map('journal').entries) if (item.key.startsWith(dayKey(month).substring(0, 7))) item]..sort((a, b) => b.key.compareTo(a.key));
    final counts = [for (final i in moods.indexed) entries.where((item) => item.value['mood'] == i.$1 + 1).length];
    return PageBody([
      BackHead('Jurnal', parent: 'Lainnya', onBack: () => widget.open('more')),
      Btn(store.map('journal')[store.today] == null ? 'Tulis jurnal hari ini' : 'Ubah jurnal hari ini', onTap: () => openJournal(context, store.today)),
      AppCard([
        MonthNav(month, onMonth: (value) => setState(() => month = value)),
        if (counts.any((count) => count > 0))
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (i, (name, icon, tone)) in moods.indexed)
              if (counts[i] > 0) AppChip('$name ${counts[i]} hari', icon: icon, tone: colors.tone(tone)),
          ]),
        ]),
      if (entries.isEmpty)
        const AppCard([Soft('Belum ada jurnal di bulan ini.')])
      else
        AppCard([
          Rows([
            for (final MapEntry(:key, :value) in entries) _row(context, key, value as Item),
          ]),
        ]),
    ]);
  }

  Widget _row(BuildContext context, String key, Item item) {
    final index = ((item['mood'] ?? 0) as num).toInt() - 1;
    final (name, icon, tone) = index >= 0 && index < moods.length ? moods[index] : ('', 'pena', 1);
    final text = item['text'] as String? ?? '';
    return ItemRow(
      dateText(fromKey(key), 'EEEE, d MMM'),
      sub: text.isEmpty ? name : text,
      subLines: 3,
      lead: IconBadge(icon, tone: Look.of(context).colors.tone(tone)),
      arrow: false,
      onTap: () => openJournal(context, key),
    );
  }
}
