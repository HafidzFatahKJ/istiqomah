import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/logic.dart';
import '../core/text.dart';
import 'look.dart';
import 'widgets.dart';

// Kolom isian. Semua form memakai susunan yang sama: nama, kolom, lalu keterangan atau pesan masalah.

class Field extends StatelessWidget {
  const Field(this.label, {super.key, required this.child, this.extra, this.hint, this.problem});
  final String label;
  final Widget child;

  /// extra: keterangan kecil di samping nama, misalnya (boleh kosong).
  final String? extra, hint, problem;
  @override
  Widget build(BuildContext context) => Stacked(gap: 6, [
        ExcludeSemantics(
          child: Text.rich(
            TextSpan(
              text: label,
              style: type(weight: 650),
              children: [if (extra != null) TextSpan(text: ' ($extra)', style: type(size: 13, weight: 400, color: Look.of(context).colors.soft))],
            ),
          ),
        ),
        Semantics(label: label, child: child),
        if (problem != null) Problem(problem!, small: true) else if ((hint ?? '').isNotEmpty) Soft(hint!, small: true),
      ]);
}

InputDecoration _frame(BuildContext context, {String? hint}) {
  final colors = Look.of(context).colors;
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: colors.card,
    hintText: hint,
    hintStyle: type(color: colors.soft),
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    enabledBorder: border(colors.edge, 1),
    focusedBorder: border(colors.accent, 3),
  );
}

class TextBox extends StatelessWidget {
  const TextBox(this.controller, {super.key, this.hint, this.max = 60, this.lines = 1, this.onChanged, this.onSubmit, this.whole = false, this.money = false, this.big = false});
  final TextEditingController controller;
  final String? hint;
  final int max, lines;
  final void Function(String text)? onChanged;

  /// Tombol Enter di papan ketik. Kolomnya tetap siap diisi lagi.
  final VoidCallback? onSubmit;

  /// whole: bilangan bulat. money: angka dengan titik atau koma.
  final bool whole, money, big;
  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        onEditingComplete: onSubmit,
        maxLength: max,
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 5,
        autocorrect: false,
        textCapitalization: whole || money ? TextCapitalization.none : TextCapitalization.sentences,
        keyboardType: whole
            ? TextInputType.number
            : money
                ? const TextInputType.numberWithOptions(decimal: true)
                : (lines > 1 ? TextInputType.multiline : TextInputType.text),
        inputFormatters: whole ? [FilteringTextInputFormatter.digitsOnly] : null,
        style: big ? type(size: 24, weight: 700, height: 1.3, spacing: 0) : type(size: 16, height: 1.4, spacing: 0),
        cursorColor: Look.of(context).colors.accent,
        decoration: _frame(context, hint: hint),
      );
}

/// Isian uang. onChanged menerima angka, atau null jika belum terbaca.
class MoneyField extends StatefulWidget {
  const MoneyField(this.label, {super.key, required this.onChanged, this.value, this.currency = 'IDR', this.hint, this.optional = false, this.big = false});
  final String label, currency;
  final num? value;
  final void Function(num? value) onChanged;
  final String? hint;
  final bool optional, big;
  @override
  State<MoneyField> createState() => _MoneyFieldState();
}

class _MoneyFieldState extends State<MoneyField> {
  late final _text = TextEditingController(text: _show(widget.value));
  bool get _rupiah => widget.currency == 'IDR';
  num? get _read => _text.text.trim().isEmpty ? null : parseAmount(_text.text, widget.currency);

  /// 7.5 menjadi 7,5 dan 7 tetap 7.
  String _show(num? value) => value == null
      ? ''
      : _rupiah
          ? numberText(value)
          : numberText(value, 2).replaceFirst(RegExp(r',00$|(?<=,\d)0$'), '');

  @override
  void didUpdateWidget(MoneyField old) {
    super.didUpdateWidget(old);
    // Mata uang berganti: 7,25 terbaca di USD, tetapi tidak di rupiah.
    if (widget.currency != old.currency && widget.value == old.value && _read != widget.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onChanged(_read);
      });
      return;
    }
    // Saran dari luar, misalnya hasil kurs, ikut tampil.
    if (widget.value != old.value && widget.value != _read) _text.text = _show(widget.value);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = _read, unread = _text.text.trim().isNotEmpty && value == null;
    final name = _rupiah ? 'Rp' : widget.currency;
    return Field(
      widget.label,
      extra: widget.optional ? '$name, boleh kosong' : name,
      problem: unread ? 'Tulis angkanya saja, misalnya ${_rupiah ? '25.000' : '7,25'}' : null,
      hint: value != null && value >= 1000 ? '= ${_rupiah ? 'Rp${_show(value)}' : '${_show(value)} $name'}' : widget.hint,
      child: TextBox(
        _text,
        money: true,
        big: widget.big,
        hint: '0',
        max: 24,
        onChanged: (_) {
          setState(() {});
          widget.onChanged(_read);
        },
      ),
    );
  }
}

/// Jam '04:30', atau kosong.
class TimeField extends StatelessWidget {
  const TimeField(this.label, {super.key, required this.value, required this.onChanged});
  final String label, value;
  final void Function(String value) onChanged;

  Future<void> _pick(BuildContext context) async {
    final start = value.isEmpty ? const TimeOfDay(hour: 7, minute: 0) : TimeOfDay(hour: int.parse(value.substring(0, 2)), minute: int.parse(value.substring(3)));
    final time = await showTimePicker(
      context: context,
      initialTime: start,
      helpText: label,
      cancelText: 'Batal',
      confirmText: 'Pilih',
      hourLabelText: 'Jam',
      minuteLabelText: 'Menit',
      errorInvalidText: 'Jam tidak terbaca',
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (time != null) onChanged('${pad2(time.hour)}:${pad2(time.minute)}');
  }

  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors;
    return Field(
      label,
      extra: 'boleh kosong',
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Tap(
              onTap: () => _pick(context),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: colors.card, border: Border.all(color: colors.edge), borderRadius: BorderRadius.circular(12)),
                child: Align(
                  alignment: Alignment.centerLeft,
                  heightFactor: 1,
                  child: Text(value.isEmpty ? 'Pilih jam' : value, style: type(size: 16, color: value.isEmpty ? colors.soft : colors.ink)),
                ),
              ),
            ),
          ),
          if (value.isNotEmpty) StepBtn('×', label: 'Kosongkan jam', onTap: () => onChanged('')),
        ],
      ),
    );
  }
}

/// Tanggal '2026-12-14', atau kosong jika optional.
class DateField extends StatelessWidget {
  const DateField(this.label, {super.key, required this.value, required this.onChanged, this.first = '2000-01-01', this.last = '2076-12-31', this.optional = false});
  final String label, value, first, last;
  final void Function(String value) onChanged;
  final bool optional;

  Future<void> _pick(BuildContext context) async {
    final from = fromKey(first), to = fromKey(last), start = value.isEmpty ? StoreScope.read(context).now : fromKey(value);
    final date = await showDatePicker(
      context: context,
      initialDate: start.isBefore(from) ? from : (start.isAfter(to) ? to : start),
      firstDate: from,
      lastDate: to,
      currentDate: StoreScope.read(context).now,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: label,
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (date != null) onChanged(dayKey(date));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors;
    return Field(
      label,
      extra: optional ? 'boleh kosong' : null,
      child: Container(
        decoration: BoxDecoration(color: colors.card, border: Border.all(color: colors.edge), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Expanded(
            child: Tap(
              onTap: () => _pick(context),
              shrink: 1,
              child: Container(
                constraints: const BoxConstraints(minHeight: 46),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                alignment: Alignment.centerLeft,
                child: Text(value.isEmpty ? 'Pilih tanggal' : dateText(fromKey(value), 'd MMM y'), style: type(size: 16, color: value.isEmpty ? colors.soft : colors.ink)),
              ),
            ),
          ),
          if (optional && value.isNotEmpty)
            Tap(
              onTap: () => onChanged(''),
              label: 'Kosongkan tanggal',
              child: SizedBox(width: 40, height: 46, child: Center(child: Text('×', textScaler: TextScaler.noScaling, style: type(size: 20, weight: 650, color: colors.soft)))),
            ),
        ]),
      ),
    );
  }
}

/// Pilihan sebagai satu baris: nilainya di kanan, dan daftarnya terbuka di lembar bawah.
class PickRow<T> extends StatelessWidget {
  const PickRow(this.label, this.options, {super.key, required this.value, required this.onPick, this.hint});
  final String label;
  final List<(T, String)> options;
  final T value;
  final void Function(T value) onPick;
  final String? hint;
  @override
  Widget build(BuildContext context) => ItemRow(
        label,
        end: options.where((option) => option.$1 == value).firstOrNull?.$2 ?? '',
        onTap: () => openSheet(
          context,
          title: label,
          child: Builder(
            builder: (context) => Stacked([
              if (hint != null) Soft(hint!),
              Rows([
                for (final (id, name) in options)
                  CheckItem(name, on: id == value, radio: true, onTap: () {
                    onPick(id);
                    Navigator.of(context).pop();
                  }),
              ]),
            ]),
          ),
        ),
      );
}

/// Pilihan hari dalam sepekan.
class DayPick extends StatelessWidget {
  const DayPick(this.days, {super.key, required this.onTap});
  final Set<int> days;
  final void Function(int day) onTap;
  @override
  Widget build(BuildContext context) {
    final look = Look.of(context), colors = look.colors;
    return Row(spacing: 4, children: [
      for (final (i, name) in dayNames.indexed)
        Expanded(
          child: Tap(
            onTap: () => onTap(i + 1),
            checked: days.contains(i + 1),
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: days.contains(i + 1) ? colors.accent : colors.bg,
                border: Border.all(color: days.contains(i + 1) ? colors.accent : colors.line),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(name, style: type(size: 13 * look.cap, weight: 650, color: days.contains(i + 1) ? colors.onAccent : colors.ink)),
            ),
          ),
        ),
    ]);
  }
}

class SelectField<T> extends StatelessWidget {
  const SelectField(this.label, this.options, {super.key, required this.value, required this.onPick, this.hint});
  final String label;
  final List<(T, String)> options;
  final T value;
  final void Function(T value) onPick;
  final String? hint;
  @override
  Widget build(BuildContext context) {
    final colors = Look.of(context).colors;
    return Field(
      label,
      hint: hint,
      child: DropdownButtonFormField<T>(
        key: ValueKey(value),
        initialValue: options.any((option) => option.$1 == value) ? value : null,
        isExpanded: true,
        dropdownColor: colors.card,
        iconEnabledColor: colors.ink,
        borderRadius: BorderRadius.circular(12),
        style: baseText.merge(type(size: 16, height: 1.4, color: colors.ink)),
        decoration: _frame(context),
        items: [for (final (id, name) in options) DropdownMenuItem(value: id, child: Text(name))],
        onChanged: (value) => onPick(value as T),
      ),
    );
  }
}
