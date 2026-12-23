import 'package:flutter/widgets.dart';

import '../forms/category_form.dart';
import '../ui/look.dart';
import '../ui/page.dart';
import '../ui/widgets.dart';

class CategoriesView extends StatelessWidget {
  const CategoriesView({super.key, required this.open});
  final Open open;
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), colors = Look.of(context).colors;
    return PageBody([
      BackHead('Kategori habit', parent: 'Habit', onBack: () => open('habits')),
      const Text('Ketuk kategori untuk mengganti nama, ikon, atau warnanya. Yang tidak dipakai bisa disembunyikan.'),
      AppCard([
        Rows([
          for (final item in store.list('categories'))
            ItemRow(
              item['name'] as String,
              sub: item['hidden'] == true ? 'Disembunyikan' : '${store.active.where((habit) => habit['group'] == item['id']).length} habit',
              lead: IconBadge(item['icon'] as String, tone: colors.tone(item['tone'] as num)),
              onTap: () => openCategory(context, 'categories', item: item),
            ),
        ]),
      ]),
      Btn('Tambah kategori', onTap: () => openCategory(context, 'categories')),
    ]);
  }
}
