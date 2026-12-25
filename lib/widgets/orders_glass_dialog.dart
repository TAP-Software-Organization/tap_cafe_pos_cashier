import 'package:flutter/material.dart';

import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Окно раздела «Заказы» в облике «Стекло»: белая карточка со скруглением
/// 30, заголовок, пояснение, содержимое и ряд кнопок внизу.
///
/// Имя гостя, причина отмены, новая бронь, выбор дат и стола — все они
/// собраны на ней, чтобы окна раздела выглядели одинаково. Содержимое
/// листается, если окну не хватает высоты (касса на Windows открывается и
/// в 710 px), а кнопки остаются на виду.
class OrdersGlassDialog extends StatelessWidget {
  const OrdersGlassDialog({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.actions = const [],
    this.width = 440,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  /// Кнопки внизу, поровну по ширине. Главная — последней.
  final List<Widget> actions;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(AppSpace.g7),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: GlassSurface(
          level: GlassLevel.solid,
          radius: AppRadius.card,
          padding: const EdgeInsets.all(AppSpace.g7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: AppStyle.title.copyWith(color: AppColors.ink),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: AppStyle.label.copyWith(
                    color: AppColors.ink2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: AppSpace.g6),
              Flexible(child: SingleChildScrollView(child: child)),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: AppSpace.g7),
                Row(
                  children: [
                    for (final (i, action) in actions.indexed) ...[
                      if (i > 0) const SizedBox(width: AppSpace.g3),
                      Expanded(child: action),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Поле ввода в окне раздела — как строка набора на макете клавиатуры:
/// светлая плашка, а у поля, в которое пишут, чёрная обводка 2 px.
///
/// Своя экранная клавиатура подключается заменой `TextField` на
/// `GlassTextField` (ветка c/glass-pay) — вид поля при этом тот же.
InputDecoration ordersGlassInput({
  String? label,
  String? hint,
  Widget? suffix,
}) {
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.inner),
    borderSide: BorderSide(color: color, width: width),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    counterText: '',
    suffixIcon: suffix,
    filled: true,
    fillColor: AppColors.soft,
    labelStyle: AppStyle.label.copyWith(
      color: AppColors.ink2,
      fontWeight: FontWeight.w600,
    ),
    floatingLabelStyle: AppStyle.caption.copyWith(color: AppColors.ink2),
    hintStyle: AppStyle.body.copyWith(
      color: AppColors.ink3,
      fontWeight: FontWeight.w600,
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: border(Colors.transparent, 0),
    enabledBorder: border(Colors.transparent, 0),
    disabledBorder: border(Colors.transparent, 0),
    focusedBorder: border(AppColors.ink, 2),
  );
}

/// Текст в поле окна: 15 px, вес 700.
TextStyle get ordersGlassInputText =>
    AppStyle.body.copyWith(color: AppColors.ink);

/// Поле поиска над списком: стеклянная таблетка 48 px с лупой, как на
/// макете «Всех заказов».
class OrdersGlassSearchField extends StatefulWidget {
  const OrdersGlassSearchField({
    super.key,
    this.fieldKey = const ValueKey('orders-search'),
    required this.controller,
    required this.hintText,
    required this.width,
    required this.onChanged,
    this.onClose,
    this.autofocus = false,
  });

  /// Ключ самого поля ввода — по нему его находят тесты.
  final Key fieldKey;
  final TextEditingController controller;
  final String hintText;
  final double width;
  final ValueChanged<String> onChanged;

  /// Свернуть поле обратно в лупу. Null — поле на экране всегда, и крестик
  /// только стирает набранное.
  final VoidCallback? onClose;
  final bool autofocus;

  @override
  State<OrdersGlassSearchField> createState() => _OrdersGlassSearchFieldState();
}

class _OrdersGlassSearchFieldState extends State<OrdersGlassSearchField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant OrdersGlassSearchField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final hasText = widget.controller.text.isNotEmpty;
    final material = MaterialLocalizations.of(context);
    return GlassSurface(
      level: GlassLevel.glass,
      radius: AppRadius.pill,
      width: widget.width,
      height: AppLayout.control,
      padding: const EdgeInsets.only(left: 16, right: 4),
      child: Row(
        children: [
          const GlassGlyph(GlassIcons.search, size: 20, color: AppColors.ink2),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              key: widget.fieldKey,
              controller: widget.controller,
              autofocus: widget.autofocus,
              onChanged: widget.onChanged,
              textInputAction: TextInputAction.search,
              style: AppStyle.body.copyWith(color: AppColors.ink),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                hintText: widget.hintText,
                hintStyle: AppStyle.body.copyWith(
                  color: AppColors.ink2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (hasText || widget.onClose != null)
            IconButton(
              key: const ValueKey('orders-search-clear'),
              tooltip: widget.onClose == null
                  ? material.deleteButtonTooltip
                  : material.closeButtonTooltip,
              constraints: const BoxConstraints.tightFor(
                width: AppLayout.touchMin,
                height: AppLayout.touchMin,
              ),
              padding: EdgeInsets.zero,
              icon: const GlassGlyph(
                GlassIcons.x,
                size: 18,
                color: AppColors.ink2,
              ),
              onPressed:
                  widget.onClose ??
                  () {
                    widget.controller.clear();
                    widget.onChanged('');
                  },
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}
