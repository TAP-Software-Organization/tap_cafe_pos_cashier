import 'package:flutter/material.dart';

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
  });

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
      width: width,
      height: AppLayout.touchMin,
      blur: false,
      child: Row(
        children: [
          _half(downIcon, onDown),
          Expanded(
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              maxLines: 1,
              style: AppStyle.body.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          _half(Icons.add, onUp),
        ],
      ),
    );
  }

  Widget _half(IconData icon, VoidCallback? onTap) => InkResponse(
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
