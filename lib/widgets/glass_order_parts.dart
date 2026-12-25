import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/shift/shift_bloc.dart';
import '../blocs/shift/shift_state.dart';
import '../l10n/app_l10n.dart';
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

  static const double width = 44 + 32 + 44;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      level: GlassLevel.solid,
      radius: AppLayout.touchMin / 2,
      width: label == null ? width : width + 16,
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
      child: Icon(
        icon,
        size: 20,
        color: onTap == null ? AppColors.textFaint : AppColors.ink,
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
              style: AppStyle.caption.copyWith(
                color: value.isEmpty
                    ? (tone ?? AppColors.ink2)
                    : AppColors.ink2,
                fontWeight: FontWeight.w700,
              ),
              maxLines: value.isEmpty ? 2 : 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (value.isNotEmpty) ...[
            const SizedBox(width: AppSpace.g5),
            Text(
              value,
              style: AppStyle.label.copyWith(
                color: tone ?? AppColors.ink,
                fontWeight: FontWeight.w800,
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
            color: AppColors.ink,
            fontWeight: FontWeight.w800,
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
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (value != null) ...[
            const SizedBox(width: AppSpace.g3),
            Text(
              value!,
              style: AppStyle.caption.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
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
          ? Icon(Icons.check, size: size - 8, color: AppColors.onSelected)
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
                Icon(icon, size: 20, color: fg),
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
                const Icon(Icons.check, size: 20, color: AppColors.onSelected),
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
