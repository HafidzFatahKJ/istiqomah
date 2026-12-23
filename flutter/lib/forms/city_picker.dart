import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/logic.dart';
import '../core/online.dart';
import '../ui/fields.dart';
import '../ui/look.dart';
import '../ui/widgets.dart';

/// Mengganti kota dari mana saja, tanpa pindah halaman.
Future<void> openCity(BuildContext context) => openSheet(context, title: 'Kota', child: Builder(builder: (context) => CityPicker(onDone: () => Navigator.of(context).pop())));

class CityPicker extends StatefulWidget {
  const CityPicker({super.key, this.onDone});

  /// Diisi jika berada di lembar: daftar kotanya langsung terbuka, dan lembarnya menutup setelah selesai.
  final VoidCallback? onDone;
  @override
  State<CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<CityPicker> {
  List<Item> cities = const [];
  var choosing = false, failed = false;
  final query = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.onDone != null && StoreScope.read(context).connected) unawaited(_choose());
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    failed = false;
    choosing = true;
    if (mounted) setState(() {});
    if (cities.isNotEmpty) return;
    try {
      final all = await fetchCities(StoreScope.read(context).get);
      if (mounted) setState(() => cities = all);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        choosing = false;
        failed = true;
      });
    }
  }

  void _pick(Item city) {
    query.clear();
    setState(() => choosing = false);
    unawaited(StoreScope.read(context).setCity(city));
    widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context), city = store.online['city'] as Item?;
    if (!choosing) {
      return Stacked(gap: 10, [
        if (city != null) Text(cityName(city)),
        if (city != null && store.syncing) const Soft('Mengambil jadwal salat...'),
        Btn(city == null ? 'Pilih kota' : 'Ganti kota', alt: city != null, onTap: store.connected && !store.syncing ? _choose : null),
        if (!store.connected) Soft('Sambungkan internet untuk ${city == null ? 'memilih' : 'mengganti'} kota.'),
        if (failed) const Problem('Daftar kota gagal diambil. Periksa internet, lalu coba lagi.'),
      ]);
    }
    final words = query.text.toLowerCase().split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
    final found = words.isEmpty ? const <Item>[] : cities.where((city) => words.every((word) => (city['name'] as String).toLowerCase().contains(word))).take(8).toList();
    return Stacked(gap: 10, [
      if (cities.isEmpty)
        const Soft('Mengambil daftar kota...')
      else
        Field('Ketik nama kota atau kabupaten', child: TextBox(query, hint: 'misalnya Bandung', onChanged: (_) => setState(() {}))),
      if (found.isNotEmpty)
        Rows([for (final city in found) ItemRow(cityName(city), end: 'Pilih', bold: false, onTap: () => _pick(city))])
      else if (cities.isNotEmpty && words.isNotEmpty)
        const Text('Kota tidak ditemukan. Coba nama lain.'),
      Btn('Batal', alt: true, onTap: widget.onDone ?? () => setState(() => choosing = false)),
    ]);
  }
}
