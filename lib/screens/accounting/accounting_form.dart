import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_text_field.dart';
import '../reports/report_glass.dart';

/// Форма бухгалтерии во весь экран, по макету `GlassAccExpenseNew`: слева
/// карточка с выбором и комментарием (и список под ней), справа — поля с
/// числами и своя цифровая панель, у края — «Сохранить» и возврат.
///
/// Что проверять и что отправлять боксу, решает сама форма (расход,
/// регулярный расход, запись зарплаты): каркас только раскладывает поля и
/// набирает в них цифры.

/// Что набирают в поле панели.
enum AccPadKind {
  /// Сумма: цифры и одна запятая, два знака после неё.
  amount,

  /// День: «ДД.ММ.ГГГГ», точки ставятся сами.
  day,

  /// Месяц: «ММ.ГГГГ», точка ставится сама.
  month,

  /// Число месяца: одна-две цифры.
  number,
}

/// Поле правой панели.
class AccPadField {
  const AccPadField({
    required this.label,
    required this.controller,
    required this.kind,
    this.hint,
    this.error,
    this.fieldKey,
  });

  final String label;
  final TextEditingController controller;
  final AccPadKind kind;
  final String? hint;
  final String? error;
  final Key? fieldKey;
}

/// Набор цифры в поле панели: что станет текстом после клавиши [key].
String accPadAfterKey(AccPadKind kind, String text, String key) {
  String digits(String s) => s.replaceAll(RegExp(r'\D'), '');
  switch (kind) {
    case AccPadKind.amount:
      final sep = text.contains(',') || text.contains('.');
      if (key == ',') {
        if (sep) return text;
        return text.isEmpty ? '0,' : '$text,';
      }
      if (sep) {
        final at = text.indexOf(RegExp('[,.]'));
        if (text.length - at - 1 >= 2) return text;
      }
      if (text == '0') return key;
      return text.length >= 12 ? text : '$text$key';
    case AccPadKind.number:
      if (key == ',') return text;
      final d = digits(text);
      return d.length >= 2 ? d : '$d$key';
    case AccPadKind.day:
      if (key == ',') return text;
      return accPadDay('${digits(text)}$key');
    case AccPadKind.month:
      if (key == ',') return text;
      return accPadMonth('${digits(text)}$key');
  }
}

/// То же для клавиши «стереть».
String accPadAfterBackspace(AccPadKind kind, String text) {
  if (text.isEmpty) return text;
  String digits(String s) => s.replaceAll(RegExp(r'\D'), '');
  switch (kind) {
    case AccPadKind.amount:
    case AccPadKind.number:
      return text.substring(0, text.length - 1);
    case AccPadKind.day:
      final d = digits(text);
      return accPadDay(d.isEmpty ? d : d.substring(0, d.length - 1));
    case AccPadKind.month:
      final d = digits(text);
      return accPadMonth(d.isEmpty ? d : d.substring(0, d.length - 1));
  }
}

/// `25122026` → `25.12.2026`, по мере набора.
String accPadDay(String digits) {
  final d = digits.length > 8 ? digits.substring(0, 8) : digits;
  if (d.length <= 2) return d;
  if (d.length <= 4) return '${d.substring(0, 2)}.${d.substring(2)}';
  return '${d.substring(0, 2)}.${d.substring(2, 4)}.${d.substring(4)}';
}

/// `122026` → `12.2026`.
String accPadMonth(String digits) {
  final d = digits.length > 6 ? digits.substring(0, 6) : digits;
  if (d.length <= 2) return d;
  return '${d.substring(0, 2)}.${d.substring(2)}';
}

class AccFormScaffold extends StatefulWidget {
  const AccFormScaffold({
    super.key,
    required this.title,
    required this.fields,
    required this.sheet,
    required this.onSave,
    required this.onChanged,
    this.subtitle,
    this.below,
    this.busy = false,
    this.error,
    this.saveKey,
  });

  final String title;
  final String? subtitle;

  /// Поля правой панели, сверху вниз; первое — сумма.
  final List<AccPadField> fields;

  /// Левая карточка: статья, комментарий.
  final Widget sheet;

  /// Карточка под ней, до низа экрана: расходы месяца.
  final Widget? below;

  /// Null — «Сохранить» выключена: форма ещё не заполнена.
  final VoidCallback? onSave;

  /// Поле изменилось: форма пересчитывает, можно ли сохранять.
  final VoidCallback onChanged;
  final bool busy;
  final String? error;
  final Key? saveKey;

  @override
  State<AccFormScaffold> createState() => _AccFormScaffoldState();
}

class _AccFormScaffoldState extends State<AccFormScaffold> {
  int _active = 0;

  /// Поля с подставленным значением, которых ещё не касались: первая цифра
  /// заменяет подставленное, а не дописывается к нему.
  late final _fresh = <int>{
    for (var i = 0; i < widget.fields.length; i++)
      if (widget.fields[i].controller.text.isNotEmpty) i,
  };

  AccPadField get _field =>
      widget.fields[_active.clamp(0, widget.fields.length - 1)];

  void _put(String text) {
    final c = _field.controller;
    c.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    widget.onChanged();
    setState(() {});
  }

  void _key(String key) {
    final f = _field;
    final from = _fresh.remove(_active) && key != ',' ? '' : f.controller.text;
    _put(accPadAfterKey(f.kind, from, key));
  }

  void _backspace() {
    _fresh.remove(_active);
    _put(accPadAfterBackspace(_field.kind, _field.controller.text));
  }

  void _clear() {
    _fresh.remove(_active);
    _put('');
  }

  void _back() => Navigator.of(context).pop(false);

  Widget _padField(int i) {
    final f = widget.fields[i];
    final big = i == 0;
    return GlassTextField(
      key: f.fieldKey,
      label: f.label,
      controller: f.controller,
      hintText: f.hint,
      errorText: f.error,
      keyboard: GlassFieldKeyboard.inline,
      highlighted: _active == i,
      textAlign: TextAlign.right,
      radius: AppRadius.tile,
      // Пустое поле с подсказкой — подсказка обычным текстом, не цифрами.
      style: f.controller.text.isEmpty && f.hint != null
          ? rgStyle(15, rgW6, lh: 24)
          : rgStyle(big ? 30 : 20, rgW8, lh: big ? 36 : 24),
      contentPadding: EdgeInsets.symmetric(
        horizontal: big ? 20 : 16,
        vertical: big ? 18 : 16,
      ),
      onTouch: () => setState(() => _active = i),
      onChanged: (_) {
        _fresh.remove(i);
        widget.onChanged();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final g = GlassLayout.of(context);
    final error = widget.error;

    final pad = RgCard(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, box) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < widget.fields.length; i++) ...[
                      if (i > 0) const SizedBox(height: AppSpace.g5),
                      _padField(i),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: AppSpace.g4),
                      RgText(
                        error,
                        size: 14,
                        weight: rgW6,
                        color: AppColors.tintInk,
                        maxLines: 4,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.g5),
            GlassNumpad(
              onKey: _key,
              onBackspace: _backspace,
              onClear: _clear,
              leftKey: _field.kind == AccPadKind.amount ? ',' : null,
              // Низкому окну (710) — клавиши пониже, чтобы поля над ними
              // не листались.
              keyHeight: box.maxHeight >= 640
                  ? 72
                  : box.maxHeight >= 560
                  ? 60
                  : AppLayout.key,
              blur: false,
              backspaceLabel: l10n.kbBackspace,
            ),
          ],
        ),
      ),
    );

    return GlassBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              g.screenPad,
              0,
              g.screenPad,
              g.screenPad,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GlassTopBar(
                  title: widget.title,
                  subtitle: widget.subtitle,
                  backLabel: l10n.accTab,
                  onBack: _back,
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final sheetCard = RgCard(
                              padding: EdgeInsets.all(g.narrow ? 16 : 24),
                              child: SingleChildScrollView(child: widget.sheet),
                            );
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Карточка формы — своей высоты (не больше 62 %
                                // экрана, дальше листается внутри), список под
                                // ней — до низа экрана, как на макете.
                                if (widget.below == null)
                                  Flexible(child: sheetCard)
                                else ...[
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxHeight: box.maxHeight * 0.62,
                                    ),
                                    child: sheetCard,
                                  ),
                                  const SizedBox(height: AppSpace.g4),
                                  Expanded(child: widget.below!),
                                ],
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpace.g4),
                      SizedBox(width: g.narrow ? 300 : 348, child: pad),
                      const SizedBox(width: AppSpace.g5),
                      SizedBox(
                        width: g.actionTileWideWidth,
                        child: GlassActionColumn(
                          bottom: GlassActionTile.wide(
                            key: const ValueKey('acc-form-back'),
                            label: l10n.repGlassToAccounting,
                            icon: Icons.arrow_back,
                            onPressed: _back,
                          ),
                          children: [
                            GlassActionTile.wide(
                              key: widget.saveKey,
                              label: l10n.save,
                              icon: Icons.check,
                              tone: GlassTileTone.primary,
                              onPressed: widget.busy ? null : widget.onSave,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Подпись над блоком формы: 14/700 серым, справа — счётчик или пояснение.
class AccFormLabel extends StatelessWidget {
  const AccFormLabel(this.text, {super.key, this.note});

  final String text;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: RgText(text, size: 14, color: AppColors.ink2)),
        if (note != null)
          RgText(note!, size: 13, weight: rgW6, color: AppColors.ink3),
      ],
    );
  }
}

/// Плитка выбора в форме.
class AccChoice<T> {
  const AccChoice(this.value, this.label);

  final T value;
  final String label;
}

/// Сетка плиток выбора: пять в ряд, на узком экране три. Выбранная — чёрная.
class AccChoiceGrid<T> extends StatelessWidget {
  const AccChoiceGrid({
    super.key,
    required this.choices,
    required this.selected,
    required this.onSelected,
  });

  final List<AccChoice<T>> choices;
  final T? selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final cols = box.maxWidth < 560 ? 3 : 5;
        const gap = 10.0;
        final w = (box.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final c in choices)
              Semantics(
                button: true,
                selected: c.value == selected,
                child: GlassSurface(
                  key: ValueKey('acc-choice-${c.value}'),
                  width: w.floorToDouble(),
                  height: 86,
                  blur: false,
                  radius: AppRadius.tile,
                  level: c.value == selected
                      ? GlassLevel.selected
                      : GlassLevel.strong,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  onTap: () => onSelected(c.value),
                  child: Text(
                    c.label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: rgStyle(
                      15,
                      c.value == selected ? rgW8 : rgW7,
                      color: c.value == selected
                          ? AppColors.onSelected
                          : AppColors.ink,
                      lh: 19,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
