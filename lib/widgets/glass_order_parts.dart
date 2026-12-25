import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/shift/shift_bloc.dart';
import '../blocs/shift/shift_state.dart';
import '../l10n/app_l10n.dart';
import '../models/delivery_region.dart';
import '../services/delivery_regions_service.dart';
import '../utils/glass_layout.dart';
import '../utils/money.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Части чека экрана заказа в облике «Стекло» — общие для нового заказа
/// (`MenuCartSidebar`) и для правки отправленного (`OrderEditScreen`).
///
/// Здесь только вид: ни корзины, ни заказа эти виджеты не знают.

/// «− 2 +» одной белой таблеткой, как в строке чека на макете `GlassOrder`.
///
/// Каждая половина — зона нажатия 44×44. Null вместо обработчика гасит
/// знак: шаг есть, но сейчас недоступен.
class GlassQtyStepper extends StatelessWidget {
  const GlassQtyStepper({
    super.key,
    required this.quantity,
    required this.onDown,
    required this.onUp,
    this.downIcon = Icons.remove,
    this.label,
    this.downKey,
    this.upKey,
    this.dim = false,
  });

  /// Своя подпись вместо числа: «1/2» в окне «Разделить».
  final String? label;

  /// Ключи половин — для окон, где у каждой строки свои «−» и «+».
  final Key? downKey;
  final Key? upKey;

  /// Подпись потише: в строке ещё ничего не выбрано.
  final bool dim;

  final int quantity;
  final VoidCallback? onDown;
  final VoidCallback? onUp;

  /// У последней порции «−» снимает строку — тогда здесь корзина.
  final IconData downIcon;

  static const double width = 44 + 24 + 44;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      level: GlassLevel.strong,
      radius: AppLayout.touchMin / 2,
      width: label == null ? width : width + 24,
      height: AppLayout.touchMin,
      blur: false,
      child: Row(
        children: [
          _half(downIcon, onDown, downKey),
          Expanded(
            child: Text(
              label ?? '$quantity',
              textAlign: TextAlign.center,
              maxLines: 1,
              style: AppStyle.body.copyWith(
                fontSize: label == null ? 17 : 15,
                color: dim ? AppColors.ink3 : AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          _half(Icons.add, onUp, upKey),
        ],
      ),
    );
  }

  Widget _half(IconData icon, VoidCallback? onTap, [Key? key]) => InkResponse(
    key: key,
    onTap: onTap,
    radius: 24,
    child: SizedBox(
      width: AppLayout.touchMin,
      height: AppLayout.touchMin,
      child: Center(
        child: GlassGlyph.of(
          icon,
          size: 20,
          color: onTap == null ? AppColors.textFaint : AppColors.ink,
        ),
      ),
    ),
  );
}

/// Строка разбивки под чеком: «Подытог … 805,00».
class GlassSumRow extends StatelessWidget {
  const GlassSumRow({
    super.key,
    required this.label,
    required this.value,
    this.tone,
  });

  final String label;
  final String value;

  /// Цвет значения (и подписи, если значения нет): зелёный у скидки.
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppStyle.label.copyWith(
                color: value.isEmpty
                    ? (tone ?? AppColors.ink2)
                    : AppColors.ink2,
                fontWeight: FontWeight.w600,
              ),
              maxLines: value.isEmpty ? 2 : 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (value.isNotEmpty) ...[
            const SizedBox(width: AppSpace.g5),
            Text(
              value,
              maxLines: 1,
              softWrap: false,
              style: AppStyle.label.copyWith(
                color: tone ?? AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// «Итого … 845,50» — крупной строкой над главной кнопкой.
class GlassTotalRow extends StatelessWidget {
  const GlassTotalRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: AppStyle.body.copyWith(
            fontSize: 16,
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: AppSpace.g5),
        Expanded(
          // Сумма не обрезается: шестизначная ужмётся, но прочтётся целиком.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              maxLines: 1,
              style: AppStyle.total.copyWith(color: AppColors.ink),
            ),
          ),
        ),
      ],
    );
  }
}

/// Заголовок группы строк в чеке: «Новое · ещё не отправлено … 250,00».
class GlassCheckCaption extends StatelessWidget {
  const GlassCheckCaption({
    super.key,
    required this.label,
    this.value,
    this.accent = false,
  });

  final String label;
  final String? value;

  /// Красным — то, что ещё не ушло и ждёт кассира.
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ? AppColors.tintInk : AppColors.ink3;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.caption.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (value != null) ...[
            const SizedBox(width: AppSpace.g3),
            Text(
              value!,
              style: AppStyle.caption.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Поле в полосе данных заказа (телефон, адрес, заметка): белое, 44 px,
/// со скруглением `inner`. Системную клавиатуру и фокус не трогает — это
/// обычный `TextField`.
InputDecoration glassFieldDecoration({
  required String hint,
  String? prefixText,
}) {
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.inner),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    prefixText: prefixText,
    prefixStyle: AppStyle.label.copyWith(color: AppColors.ink3),
    hintText: hint,
    hintStyle: AppStyle.label.copyWith(color: AppColors.ink3),
    filled: true,
    fillColor: AppColors.glassStrong,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: border(AppColors.hair),
    enabledBorder: border(AppColors.hair),
    focusedBorder: border(AppColors.ink, 1.5),
  );
}

/// Квадратная отметка выбора: чёрная с галочкой, когда выбрано.
class GlassTick extends StatelessWidget {
  const GlassTick({super.key, required this.on, this.size = 26});

  final bool on;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: on ? AppColors.ink : AppColors.solid,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: on ? AppColors.ink : AppColors.ink3,
          width: 1.5,
        ),
      ),
      child: on
          ? GlassGlyph.of(
              Icons.check,
              size: size - 8,
              color: AppColors.onSelected,
            )
          : null,
    );
  }
}

/// Строка выбора в окне: выбранная — чёрная, остальные — светлые. Высота
/// не меньше 52 px.
class GlassChoiceRow extends StatelessWidget {
  const GlassChoiceRow({
    super.key,
    required this.title,
    required this.selected,
    this.subtitle,
    this.icon,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? AppColors.onSelected
        : (onTap == null ? AppColors.ink3 : AppColors.ink);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.g2),
      child: GlassSurface(
        level: selected ? GlassLevel.selected : GlassLevel.soft,
        radius: AppRadius.inner,
        blur: false,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Row(
            children: [
              if (icon != null) ...[
                GlassGlyph.of(icon, size: 20, color: fg),
                const SizedBox(width: AppSpace.g4),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.body.copyWith(color: fg),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.caption.copyWith(
                          color: selected
                              ? AppColors.onSelectedMuted
                              : AppColors.ink3,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppSpace.g3),
                trailing!,
              ] else if (selected) ...[
                const SizedBox(width: AppSpace.g3),
                const GlassGlyph.of(
                  Icons.check,
                  size: 20,
                  color: AppColors.onSelected,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Состояние смены в верхней полосе экрана заказа — только чтобы видеть.
///
/// Не кнопка: открыть и закрыть смену отсюда нельзя, сеть она не
/// спрашивает, а читает то, что уже знает `ShiftBloc`. Если блока над
/// экраном нет, не рисует ничего — экран от него не зависит.
class GlassShiftNote extends StatelessWidget {
  const GlassShiftNote({super.key});

  @override
  Widget build(BuildContext context) {
    final ShiftBloc bloc;
    try {
      bloc = context.read<ShiftBloc>();
    } on ProviderNotFoundException {
      return const SizedBox.shrink();
    }
    final l10n = l10nOf(context);
    return BlocBuilder<ShiftBloc, ShiftState>(
      bloc: bloc,
      builder: (context, state) => GlassStatusDot(
        label: state.isOpen ? l10n.shiftOpen : l10n.shiftClosed,
        color: state.isOpen ? AppColors.ok : AppColors.textFaint,
      ),
    );
  }
}

/// Строка чека, которую кухня уже видела: «2 × Шашлык … 190,00» и под
/// именем — что с ней сейчас. Как `sent_line` макета `GlassOrder`.
class GlassSentLine extends StatelessWidget {
  const GlassSentLine({
    super.key,
    required this.quantity,
    required this.name,
    required this.price,
    this.status,
    this.statusColor,
    this.note,
    this.struck = false,
    this.selected = false,
    this.onTap,
  });

  final int quantity;
  final String name;
  final String price;

  /// Вторая строка: «Готовится», «Подано», причина снятия.
  final String? status;
  final Color? statusColor;

  /// Третья строка, тише: причина снятия.
  final String? note;

  /// Строку снимут: имя зачёркнуто и приглушено.
  final bool struck;

  /// Строка раскрыта — под ней её действия.
  final bool selected;
  final VoidCallback? onTap;

  static const double height = 48;

  @override
  Widget build(BuildContext context) {
    final ink = struck ? AppColors.ink3 : AppColors.ink;
    return Material(
      color: selected ? AppColors.glassStrong : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.inner),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: height),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    '$quantity ×',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: AppStyle.body.copyWith(
                      color: AppColors.ink2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.body.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w600,
                          height: 19 / 15,
                          decoration: struck
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      if (status != null && status!.isNotEmpty)
                        Text(
                          status!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppStyle.caption.copyWith(
                            color: statusColor ?? AppColors.ink3,
                            fontWeight: FontWeight.w600,
                            height: 16 / 13,
                          ),
                        ),
                      if (note != null && note!.isNotEmpty)
                        Text(
                          note!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppStyle.caption.copyWith(
                            color: AppColors.ink3,
                            fontWeight: FontWeight.w600,
                            height: 16 / 13,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  price,
                  maxLines: 1,
                  softWrap: false,
                  style: AppStyle.body.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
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

/// Строка чека, которая ещё не ушла: имя, под ним цена порции и справа
/// «− n +». Как `new_line` макета `GlassOrder`.
class GlassNewLine extends StatelessWidget {
  const GlassNewLine({
    super.key,
    required this.name,
    required this.sub,
    required this.quantity,
    required this.onDown,
    required this.onUp,
    this.onTap,
    this.detail,
  });

  /// Что выбрано: порция, добавки, состав комбо — до трёх строк.
  final String? detail;

  final String name;
  final String sub;
  final int quantity;
  final VoidCallback? onDown;
  final VoidCallback? onUp;
  final VoidCallback? onTap;

  static const double height = 60;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: height),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.body.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                        height: 19 / 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.caption.copyWith(
                        color: AppColors.ink3,
                        fontWeight: FontWeight.w600,
                        height: 16 / 13,
                      ),
                    ),
                    if (detail != null && detail!.isNotEmpty)
                      Text(
                        detail!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.caption.copyWith(
                          color: AppColors.ink2,
                          fontWeight: FontWeight.w600,
                          height: 16 / 13,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            GlassQtyStepper(quantity: quantity, onDown: onDown, onUp: onUp),
          ],
        ),
      ),
    );
  }
}

/// Шапка чека: слева заголовок или статус, справа тихая отметка.
class GlassCheckHead extends StatelessWidget {
  const GlassCheckHead({super.key, required this.title, this.chip});

  final String title;
  final String? chip;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 28,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.sum.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (chip != null) ...[
            const SizedBox(width: AppSpace.g3),
            Flexible(child: GlassChip(label: chip!)),
          ],
        ],
      ),
    );
  }
}

/// Пустой чек: сумка и «Корзина пуста» посередине.
class GlassCheckEmpty extends StatelessWidget {
  const GlassCheckEmpty({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const GlassGlyph(GlassIcons.bag, size: 30, color: AppColors.ink3),
          const SizedBox(height: 10),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppStyle.body.copyWith(
              color: AppColors.ink3,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Подпись над полем панели деталей.
class GlassFieldLabel extends StatelessWidget {
  const GlassFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: AppStyle.label.copyWith(
      color: AppColors.ink2,
      fontWeight: FontWeight.w700,
      height: 18 / 14,
    ),
  );
}

/// Поле панели деталей заказа: подпись сверху, под ней светлая плашка
/// 56 px со значком и местом для набора. Поле, в которое пишут, обведено
/// чёрным. Как `fld` макета `GlassNewDelivery`.
///
/// Внутри — [GlassTextField]: по касанию пальцем выезжает своя клавиатура
/// кассы (буквы или цифровая панель — по [keyboardType]), системная не
/// появляется. Мышь и настоящая клавиатура работают как в обычном поле.
/// Полю, у которого цифровая панель стоит на самом экране (телефон в
/// «Деталях»), ставят [inline]: оно ничего не выдвигает.
///
/// Своя клавиатура фокуса не даёт: «поле сейчас правят» спрашивайте у
/// `GlassKeyboardController.instance.isEditing(controller)`, а не у
/// [focusNode].
class GlassField extends StatelessWidget {
  const GlassField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.label,
    this.hint,
    this.icon,
    this.focusNode,
    this.prefixText,
    this.keyboardType,
    this.inputFormatters,
    this.height = 56,
    this.big = false,
    this.keyboardMark = false,
    this.active,
    this.enabled = true,
    this.textCapitalization = TextCapitalization.none,
    this.inline = false,
    this.keyboardLabel,
  });

  final TextCapitalization textCapitalization;

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? label;
  final String? hint;
  final IconData? icon;
  final FocusNode? focusNode;
  final String? prefixText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final double height;

  /// Крупный набор — телефон под цифровой панелью.
  final bool big;

  /// Значок клавиатуры справа: поле набирают буквами.
  final bool keyboardMark;

  /// Обвести как «то, в которое пишут», даже без фокуса (поле под панелью).
  final bool? active;
  final bool enabled;

  /// Цифровая панель этого поля стоит на самом экране: своя клавиатура не
  /// выдвигается, а подключённая настоящая после касания пишет сюда.
  final bool inline;

  /// Что написать в строке клавиатуры; по умолчанию — [label], потом [hint].
  final String? keyboardLabel;

  @override
  Widget build(BuildContext context) {
    final size = big ? 19.0 : 16.0;
    final text = AppStyle.body.copyWith(
      fontSize: size,
      fontWeight: big ? FontWeight.w800 : FontWeight.w700,
      color: AppColors.ink,
    );
    final hintStyle = AppStyle.body.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: AppColors.ink3,
    );
    // Набор занимает плашку целиком: касание в любом её месте — касание по
    // полю. Строка текста встаёт по середине высоты.
    final line = size * (text.height ?? 1.2);
    final vertical = ((height - line) / 2).clamp(0.0, height).toDouble();

    final box = GlassTextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      onChanged: onChanged,
      keyboardType: keyboardType,
      keyboard: inline ? GlassFieldKeyboard.inline : GlassFieldKeyboard.auto,
      keyboardLabel: keyboardLabel ?? label ?? hint,
      inputFormatters: inputFormatters,
      textCapitalization: textCapitalization,
      capitalizeFirst: textCapitalization != TextCapitalization.none,
      highlighted: active,
      style: text,
      hintText: hint,
      hintStyle: hintStyle,
      prefixText: prefixText,
      prefixStyle: text,
      prefixIcon: icon == null
          ? null
          : Padding(
              // Ещё 4 px между значком и набором добавляет само поле.
              padding: const EdgeInsets.only(left: 16, right: 6),
              child: GlassGlyph.of(icon, size: 20, color: AppColors.ink3),
            ),
      prefixIconConstraints: const BoxConstraints(),
      contentPadding: EdgeInsets.fromLTRB(
        16,
        vertical,
        keyboardMark ? 46 : 16,
        vertical,
      ),
      frame: (context, on, field) => GlassSurface(
        level: GlassLevel.strong,
        radius: AppRadius.tile,
        height: height,
        blur: false,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.tile),
            border: on ? Border.all(color: AppColors.ink, width: 2) : null,
          ),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              field,
              if (keyboardMark)
                const Positioned(
                  right: 16,
                  top: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: GlassGlyph(
                        GlassIcons.kbd,
                        size: 20,
                        color: AppColors.ink3,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (label == null) return box;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [GlassFieldLabel(label!), const SizedBox(height: 6), box],
    );
  }
}

/// Способ подачи одной светлой таблеткой: выбранный — чёрный.
class GlassSegments<T> extends StatelessWidget {
  const GlassSegments({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
  });

  final List<(T, String)> items;
  final T value;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      level: GlassLevel.strong,
      radius: 28,
      height: 56,
      blur: false,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (final (item, label) in items)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Material(
                  color: item == value
                      ? AppColors.selected
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: onChanged == null ? null : () => onChanged!(item),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: AppStyle.body.copyWith(
                              color: item == value
                                  ? AppColors.onSelected
                                  : AppColors.ink,
                              fontWeight: item == value
                                  ? FontWeight.w800
                                  : FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Районы курьерской службы плитками: «Без района» и тарифы, выбранный —
/// чёрный. Как блок «Район» макета `GlassNewDelivery`.
///
/// Службы нет (районов нет и ничего не выбрано) — блока нет вовсе. Районов
/// больше, чем входит, — остальные находят кнопкой «Найти район».
class GlassRegionGrid extends StatefulWidget {
  const GlassRegionGrid({
    super.key,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final DeliveryRegion? selected;
  final ValueChanged<DeliveryRegion?> onChanged;
  final bool enabled;

  @override
  State<GlassRegionGrid> createState() => _GlassRegionGridState();
}

class _GlassRegionGridState extends State<GlassRegionGrid> {
  late List<DeliveryRegion> _regions = DeliveryRegionsService.instance.regions;
  final TextEditingController _query = TextEditingController();
  bool _searching = false;

  /// «Ещё N» нажали: видны все районы, панель листается.
  bool _showAll = false;

  /// Сколько плиток районов видно без поиска (вместе с «Без района» — шесть).
  static const _shown = 5;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final regions = await DeliveryRegionsService.instance.load();
    if (mounted) setState(() => _regions = regions);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    if (_regions.isEmpty && selected == null) return const SizedBox.shrink();
    final l10n = l10nOf(context);
    final query = _query.text.trim().toLowerCase();
    final all = [
      ..._regions,
      if (selected != null && !_regions.any((r) => r.id == selected.id))
        selected,
    ];
    // Без поиска — пять районов и плитка «Ещё N»; с открытым поиском или
    // после «Ещё N» — все (панель листается); с запросом — найденные.
    final List<DeliveryRegion> found;
    var more = 0;
    if (_searching && query.isNotEmpty) {
      found = all.where((r) => r.name.toLowerCase().contains(query)).toList();
    } else if (_searching || _showAll || all.length <= _shown) {
      found = all;
    } else {
      found = all.take(_shown).toList();
      if (selected != null && !found.any((r) => r.id == selected.id)) {
        found.add(selected);
      }
      more = all.length - found.length;
    }
    final nothingFound = _searching && query.isNotEmpty && found.isEmpty;
    final columns = GlassLayout.of(context).narrow ? 2 : 3;
    final tiles = <Widget>[
      _tile(
        key: const ValueKey('region-none'),
        name: l10n.deliveryRegionNone,
        sub: l10n.orderGlassRegionOwnPrice,
        money: false,
        on: selected == null,
        onTap: () => widget.onChanged(null),
      ),
      for (final region in found)
        _tile(
          key: ValueKey('region-${region.id}'),
          name: region.name,
          sub: Money.amount(region.fee),
          money: true,
          on: region.id == selected?.id,
          onTap: () => widget.onChanged(region),
        ),
      if (more > 0)
        _tile(
          key: const ValueKey('region-more'),
          name: l10n.orderGlassMoreRegions(more),
          sub: l10n.deliveryRegionSearch,
          money: false,
          on: false,
          onTap: () => setState(() => _showAll = true),
        ),
    ];

    return Column(
      key: const ValueKey('delivery-region'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlassFieldLabel(l10n.deliveryRegion),
                  Text(
                    l10n.deliveryRegionHint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.caption.copyWith(
                      color: AppColors.ink3,
                      fontWeight: FontWeight.w600,
                      height: 16 / 13,
                    ),
                  ),
                ],
              ),
            ),
            if (all.isNotEmpty) ...[
              const SizedBox(width: 8),
              GlassPill(
                key: const ValueKey('region-search-toggle'),
                label: l10n.deliveryRegionSearch,
                icon: Icons.search,
                tone: GlassPillTone.strong,
                height: AppLayout.touchMin,
                horizontalPadding: 14,
                selected: _searching,
                onPressed: () => setState(() {
                  _searching = !_searching;
                  if (!_searching) _query.clear();
                }),
              ),
            ],
          ],
        ),
        if (_searching) ...[
          const SizedBox(height: 8),
          GlassField(
            key: const ValueKey('region-search'),
            controller: _query,
            hint: l10n.deliveryRegionSearch,
            icon: Icons.search,
            height: 48,
            onChanged: (_) => setState(() {}),
          ),
        ],
        const SizedBox(height: 8),
        if (nothingFound)
          Padding(
            key: const ValueKey('region-not-found'),
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              l10n.deliveryRegionNotFound,
              style: AppStyle.label.copyWith(
                color: AppColors.ink3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        LayoutBuilder(
          builder: (context, box) {
            final width = (box.maxWidth - 8 * (columns - 1)) / columns;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tile in tiles) SizedBox(width: width, child: tile),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _tile({
    required Key key,
    required String name,
    required String sub,
    required bool money,
    required bool on,
    required VoidCallback onTap,
  }) {
    final fg = on ? AppColors.onSelected : AppColors.ink;
    return GlassSurface(
      key: key,
      level: on ? GlassLevel.selected : GlassLevel.strong,
      radius: AppRadius.tile,
      height: 64,
      blur: false,
      onTap: widget.enabled ? onTap : null,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppStyle.body.copyWith(
              color: fg,
              fontWeight: on ? FontWeight.w800 : FontWeight.w700,
              height: 19 / 15,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppStyle.body.copyWith(
              fontSize: money ? 16 : 13,
              height: 19 / (money ? 16 : 13),
              color: money
                  ? fg
                  : (on ? AppColors.onSelectedMuted : AppColors.ink3),
              fontWeight: money ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Знакомый гость под полем телефона: кружок с буквой, имя и сколько раз
/// заказывал, под ними — адрес. Как `hit` макета `GlassNewDelivery`.
class GlassGuestHit extends StatelessWidget {
  const GlassGuestHit({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final letter = title.trim().isEmpty ? '?' : title.trim().characters.first;
    return GlassSurface(
      level: GlassLevel.strong,
      radius: AppRadius.tile,
      height: 60,
      blur: false,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.soft2,
              shape: BoxShape.circle,
            ),
            child: Text(
              letter.toUpperCase(),
              style: AppStyle.body.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.body.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                    height: 19 / 15,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.caption.copyWith(
                    color: AppColors.ink3,
                    fontWeight: FontWeight.w600,
                    height: 16 / 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const GlassGlyph(GlassIcons.chevR, size: 20, color: AppColors.ink3),
        ],
      ),
    );
  }
}

/// Панель «Детали заказа»: встаёт на место меню, чек справа остаётся виден.
/// Слева — поля, справа — телефон с цифровой панелью и красная «Готово».
/// Как лист макета `GlassNewDelivery`.
///
/// Когда места по высоте мало (поднята системная клавиатура), цифровая
/// панель уходит, а всё остальное листается одной прокруткой.
class GlassDetailsPanel extends StatefulWidget {
  const GlassDetailsPanel({
    super.key,
    required this.title,
    required this.subtitle,
    required this.fields,
    required this.doneLabel,
    required this.onDone,
    this.phone,
    this.hits = const [],
    this.onDigit,
    this.onBackspace,
    this.backspaceLabel = 'Backspace',
  });

  final String title;
  final String subtitle;

  /// Левая колонка, сверху вниз.
  final List<Widget> fields;

  /// Поле телефона над цифровой панелью; null — правая колонка без набора.
  final Widget? phone;
  final List<Widget> hits;
  final ValueChanged<String>? onDigit;
  final VoidCallback? onBackspace;
  final String backspaceLabel;
  final String doneLabel;
  final VoidCallback onDone;

  @override
  State<GlassDetailsPanel> createState() => _GlassDetailsPanelState();
}

class _GlassDetailsPanelState extends State<GlassDetailsPanel> {
  final GlobalKey _leftKey = GlobalKey();
  final GlobalKey _phoneKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final g = GlassLayout.of(context);
    final pad = g.narrow ? 16.0 : 24.0;
    final rightWidth = g.narrow ? 216.0 : 296.0;

    final head = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppStyle.title.copyWith(
            fontSize: 24,
            height: 30 / 24,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppStyle.body.copyWith(
            color: AppColors.ink2,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );

    // Как на макете, поля разнесены по высоте панели: первое вверху,
    // последнее (комментарий) внизу; когда места нет — идут подряд.
    final left = Column(
      key: _leftKey,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.fields.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          widget.fields[i],
        ],
      ],
    );

    final phone = widget.phone == null
        ? null
        : KeyedSubtree(key: _phoneKey, child: widget.phone!);

    final done = GlassPrimaryButton(
      key: const ValueKey('order-glass-details-done'),
      label: widget.doneLabel,
      icon: Icons.check,
      onPressed: widget.onDone,
    );

    return GlassSurface(
      key: const ValueKey('order-glass-details-panel'),
      radius: AppRadius.card,
      clip: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final tight = box.maxHeight < 540;
          if (tight) {
            return SingleChildScrollView(
              padding: EdgeInsets.all(pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  head,
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: left),
                      SizedBox(width: pad),
                      SizedBox(
                        width: rightWidth,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ?phone,
                            for (final hit in widget.hits) ...[
                              const SizedBox(height: 8),
                              hit,
                            ],
                            const SizedBox(height: 12),
                            done,
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }
          // Клавиши панели — 66 px, как на макете; на низком окне ниже.
          final keyHeight = box.maxHeight >= 640 ? 66.0 : 54.0;
          return Padding(
            padding: EdgeInsets.all(pad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                head,
                const SizedBox(height: 16),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, column) => SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: column.maxHeight,
                              ),
                              child: left,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: pad),
                      SizedBox(
                        width: rightWidth,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ?phone,
                            Expanded(
                              child: ListView(
                                padding: EdgeInsets.zero,
                                children: [
                                  for (final hit in widget.hits) ...[
                                    const SizedBox(height: 8),
                                    hit,
                                  ],
                                ],
                              ),
                            ),
                            // Пока есть знакомые гости, место цифр отдано их списку.
                            if (phone != null &&
                                widget.onDigit != null &&
                                widget.hits.isEmpty) ...[
                              const SizedBox(height: 12),
                              _PhonePad(
                                keyHeight: keyHeight,
                                backspaceLabel: widget.backspaceLabel,
                                onKey: widget.onDigit!,
                                onBackspace: widget.onBackspace,
                              ),
                            ],
                            const SizedBox(height: 12),
                            done,
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Цифры под полем телефона: 1–9, ноль и «стереть», как на телефоне —
/// панель макета `GlassNewDelivery`.
class _PhonePad extends StatelessWidget {
  const _PhonePad({
    required this.keyHeight,
    required this.backspaceLabel,
    required this.onKey,
    required this.onBackspace,
  });

  final double keyHeight;
  final String backspaceLabel;
  final ValueChanged<String> onKey;
  final VoidCallback? onBackspace;

  @override
  Widget build(BuildContext context) {
    Widget key(String? digit) => Expanded(
      child: digit == null
          ? const SizedBox.shrink()
          : Semantics(
              button: true,
              label: digit == '<' ? backspaceLabel : null,
              child: GlassSurface(
                level: GlassLevel.strong,
                radius: AppRadius.tile,
                height: keyHeight,
                blur: false,
                alignment: Alignment.center,
                onTap: digit == '<' ? onBackspace : () => onKey(digit),
                child: digit == '<'
                    ? const GlassGlyph(GlassIcons.bksp, size: 24)
                    : Text(
                        digit,
                        style: AppStyle.body.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
              ),
            ),
    );
    return Column(
      key: const ValueKey('order-glass-phone-pad'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, row) in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          [null, '0', '<'],
        ].indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            children: [
              for (final (j, digit) in row.indexed) ...[
                if (j > 0) const SizedBox(width: 8),
                key(digit),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// «‹ 1 / 2 ›» — листание страниц сетки блюд, справа от вкладок разделов.
class GlassPager extends StatelessWidget {
  const GlassPager({
    super.key,
    required this.page,
    required this.pages,
    required this.onPage,
    required this.prevLabel,
    required this.nextLabel,
  });

  /// С нуля.
  final int page;
  final int pages;
  final ValueChanged<int> onPage;
  final String prevLabel;
  final String nextLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassIconButton(
          key: const ValueKey('order-glass-page-prev'),
          icon: Icons.chevron_left,
          tooltip: prevLabel,
          blur: false,
          onPressed: page > 0 ? () => onPage(page - 1) : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            '${page + 1} / $pages',
            key: const ValueKey('order-glass-page'),
            maxLines: 1,
            softWrap: false,
            style: AppStyle.label.copyWith(
              color: AppColors.ink2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        GlassIconButton(
          key: const ValueKey('order-glass-page-next'),
          icon: Icons.chevron_right,
          tooltip: nextLabel,
          blur: false,
          onPressed: page < pages - 1 ? () => onPage(page + 1) : null,
        ),
      ],
    );
  }
}
