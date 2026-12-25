import 'package:flutter/material.dart';
import 'glass_icons.dart';
import 'package:flutter/services.dart';

import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import 'ds_button.dart';
import 'glass_surface.dart';

/// Панель раздела: стеклянная карточка с необязательной шапкой и телом.
///
/// Это то же стекло, что `GlassCard`: полупрозрачная заливка, светлая
/// кромка, холодная тень, размытие фона — по настройке устройства.
class DsPanel extends StatelessWidget {
  const DsPanel({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.all(18),
    this.radius = AppRadius.card,
    this.shadow,
  });

  final Widget child;
  final String? title;
  final String? subtitle;

  /// Actions pinned to the right of the head.
  final Widget? trailing;

  final EdgeInsets padding;
  final double radius;
  final List<BoxShadow>? shadow;

  bool get _hasHead => title != null || subtitle != null || trailing != null;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      radius: radius,
      shadow: shadow,
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_hasHead) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (title != null)
                        Text(
                          title!,
                          style: AppStyle.labelMd.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpace.s3),
                  trailing!,
                ],
              ],
            ),
            const SizedBox(height: AppSpace.s4),
          ],
          Flexible(child: child),
        ],
      ),
    );
  }
}

/// Строка списка настроек: белая полоса с мягкой тенью, без рамки.
///
/// Rows are their own surface in this design rather than dividers inside one
/// big panel, which is what lets a row carry its own actions without the list
/// turning into a grid.
class DsRow extends StatelessWidget {
  const DsRow({
    super.key,
    required this.children,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpace.s4,
      vertical: AppSpace.s3,
    ),
    this.tint,
    this.minHeight = 64,
  });

  final List<Widget> children;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  /// Overrides the white fill — used for the header strip of a grouped list.
  final Color? tint;

  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: padding,
      child: Row(children: children),
    );

    // Белая полоса на карточке: строку от соседней отделяет мягкая тень,
    // а не линия. Тень — отдельным слоем под строкой: в украшении Ink она
    // легла бы поверх белой заливки и сделала строку серой.
    final radius = BorderRadius.circular(AppRadius.inner);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadow.inset,
      ),
      child: Material(
        color: tint ?? AppColors.solid,
        borderRadius: radius,
        child: onTap == null
            ? body
            : InkWell(onTap: onTap, borderRadius: radius, child: body),
      ),
    );
  }
}

/// Поле поиска: белое, со скруглением 14; в работе обведено чёрным.
class DsSearchField extends StatelessWidget {
  const DsSearchField({
    super.key,
    required this.controller,
    this.hintText,
    this.onChanged,
    this.onSubmitted,
    this.width = 260,
  });

  final TextEditingController controller;
  final String? hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: AppLayout.touchTarget,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        style: AppStyle.paraSm.copyWith(color: AppColors.textPrimary),
        cursorColor: AppColors.accentBrand,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: AppColors.backgroundTertiary,
          hintText: hintText,
          hintStyle: AppStyle.paraSm.copyWith(color: AppColors.textFaint),
          prefixIcon: const GlassGlyph.of(
            Icons.search,
            size: 18,
            color: AppColors.textFaint,
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 38),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  icon: const GlassGlyph.of(
                    Icons.close,
                    size: 16,
                    color: AppColors.textFaint,
                  ),
                  onPressed: () {
                    controller.clear();
                    onChanged?.call('');
                  },
                ),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: _border(AppColors.borderDefault),
          enabledBorder: _border(AppColors.borderDefault),
          focusedBorder: _border(AppColors.borderFocus, 2),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.inner),
        borderSide: BorderSide(color: color, width: width),
      );
}

/// A labelled text input, as used in the edit and add-staff forms.
class DsField extends StatelessWidget {
  const DsField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.keyboardType,
    this.onChanged,
    this.errorText,
    this.maxLength,
    this.enabled = true,
    this.inputFormatters,
    this.minLines,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final int? maxLength;
  final bool enabled;

  /// What the box refuses while it is being typed into — digits only, two
  /// decimals. Kept here rather than in the caller so a price field looks and
  /// behaves the same wherever it turns up.
  final List<TextInputFormatter>? inputFormatters;

  /// Room for more than one line, for the few fields that are prose: what is
  /// in a dish, a note on a write-off.
  final int? minLines;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // A caller that has already said what the box is for — a row with
        // the name and a switch on it — passes no label, and gets no empty
        // line where one would have been.
        if (label.isNotEmpty) ...[
          Text(
            label,
            style: AppStyle.labelXs.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
        ],
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          enabled: enabled,
          maxLength: maxLength,
          inputFormatters: inputFormatters,
          minLines: minLines,
          maxLines: maxLines,
          style: AppStyle.paraSm.copyWith(color: AppColors.textPrimary),
          cursorColor: AppColors.accentBrand,
          decoration: InputDecoration(
            isDense: true,
            counterText: '',
            filled: true,
            fillColor: enabled
                ? AppColors.backgroundTertiary
                : AppColors.backgroundSecondary,
            hintText: hintText,
            hintStyle: AppStyle.paraSm.copyWith(color: AppColors.textFaint),
            errorText: errorText,
            errorStyle: AppStyle.caption.copyWith(color: AppColors.textError),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s3,
              vertical: 14,
            ),
            border: _border(AppColors.borderDefault),
            enabledBorder: _border(AppColors.borderDefault),
            disabledBorder: _border(AppColors.borderDefault),
            // Поле, в которое пишут, обведено чёрным: красное в «Стекле» —
            // только главное действие и ошибка.
            focusedBorder: _border(AppColors.borderFocus, 2),
            errorBorder: _border(AppColors.textError),
            focusedErrorBorder: _border(AppColors.textError, 2),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.inner),
        borderSide: BorderSide(color: color, width: width),
      );
}

/// The empty state used inside panels and drawers.
class DsEmptyState extends StatelessWidget {
  const DsEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.backgroundSecondary,
                borderRadius: BorderRadius.circular(AppRadius.r16),
              ),
              child: GlassGlyph.of(icon, size: 26, color: AppColors.textFaint),
            ),
            const SizedBox(height: AppSpace.s4),
            Text(
              title,
              style: AppStyle.labelMd.copyWith(color: AppColors.textPrimary),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpace.s5),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Shared chrome for the right-hand drawers: scrim, sheet, head with a close
/// button, scrolling body and a pinned footer.
class DsDrawerSheet extends StatelessWidget {
  const DsDrawerSheet({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.width = AppLayout.drawerWidth,
    this.onClose,
    this.headTrailing,
    this.bodyPadding = const EdgeInsets.all(AppSpace.s5),
    this.scrollable = true,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  final double width;
  final VoidCallback? onClose;

  /// Extra actions next to the close button.
  final Widget? headTrailing;

  final EdgeInsets bodyPadding;

  /// Кто крутит содержимое — панель или оно само.
  ///
  /// По умолчанию панель: почти всякая форма короткая, и обернуть её в один
  /// скролл проще всего. Но лист на сотни строк так строится целиком, со
  /// всеми полями ввода разом, и прокрутка превращается в кашу: на складе
  /// Кристалла 718 позиций, в приходе у каждой два поля — полторы тысячи
  /// полей ввода на один кадр. Такой панели ставят `scrollable: false` и
  /// кладут внутрь ленивый список, который строит только видимое.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    // Левый край панели скруглён, как у карточки; правый уходит в край
    // экрана. Обрезка — чтобы прижатый низ не торчал из-под скругления.
    const shape = BorderRadius.horizontal(
      left: Radius.circular(AppRadius.card),
    );
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        width: width,
        height: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
          color: AppColors.backgroundTertiary,
          borderRadius: shape,
          boxShadow: AppShadow.overlay,
        ),
        // The ink surface sits inside the painted box, not around it. A
        // ListTile draws its selection and its tap ripple on the nearest
        // Material above it, so a Material outside this decoration would
        // have the decoration paint straight over both — rows that do not
        // answer the finger, and an assertion in a debug build.
        child: Material(
          type: MaterialType.transparency,
          child: SheetFrame(
            title: title,
            subtitle: subtitle,
            footer: footer,
            onClose: onClose,
            headTrailing: headTrailing,
            bodyPadding: bodyPadding,
            scrollable: scrollable,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Каркас панели: шапка с заголовком и крестиком, тело и прижатый низ.
///
/// Общий у боковой панели и у полноэкранной: это одна и та же форма, разница
/// только в том, сколько ей дали места.
class SheetFrame extends StatelessWidget {
  const SheetFrame({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.onClose,
    this.headTrailing,
    this.bodyPadding = const EdgeInsets.all(AppSpace.s5),
    this.scrollable = true,
    this.maxContentWidth = double.infinity,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  final VoidCallback? onClose;
  final Widget? headTrailing;
  final EdgeInsets bodyPadding;
  final bool scrollable;

  /// Насколько широкой может стать сама форма. Во весь экран планшета поле
  /// «Сколько» растянулось бы на полметра, поэтому содержимое держат в
  /// читаемой колонке посередине, а шапка и низ остаются во всю ширину.
  final double maxContentWidth;

  Widget _capped(Widget inner) => maxContentWidth == double.infinity
      ? inner
      : Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth),
            child: inner,
          ),
        );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s5,
            AppSpace.s4,
            AppSpace.s3,
            AppSpace.s4,
          ),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.borderDefault)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: AppStyle.h5Bold.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: AppStyle.paraXs.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (headTrailing != null) headTrailing!,
              DsIconButton(
                icon: Icons.close,
                onPressed: onClose ?? () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
        Expanded(
          child: _capped(
            scrollable
                ? SingleChildScrollView(padding: bodyPadding, child: child)
                : Padding(padding: bodyPadding, child: child),
          ),
        ),
        if (footer != null)
          Container(
            padding: const EdgeInsets.all(AppSpace.s5),
            decoration: const BoxDecoration(
              color: AppColors.backgroundTertiary,
              border: Border(top: BorderSide(color: AppColors.borderDefault)),
            ),
            child: _capped(footer!),
          ),
      ],
    );
  }
}

/// Панель во весь экран — для форм, которым боковой полосы мало.
///
/// Приход, списание и пересчёт — это листы в сотни строк, у каждой свои поля
/// ввода. В панели шириной 640 такой лист читается через щёлку, а рядом
/// простаивает весь экран планшета. Устроена так же, как [DsDrawerSheet]:
/// та же шапка, тот же прижатый низ, — поэтому форма переезжает в неё, ничего
/// внутри не переписывая.
class DsFullScreen extends StatelessWidget {
  const DsFullScreen({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.onClose,
    this.headTrailing,
    this.bodyPadding = const EdgeInsets.all(AppSpace.s5),
    this.scrollable = true,
    this.maxContentWidth = 1100,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  final VoidCallback? onClose;
  final Widget? headTrailing;
  final EdgeInsets bodyPadding;
  final bool scrollable;
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    // Сияние под почти белой вуалью — то же «стекло без размытия», только
    // во весь экран: фон угадывается, а текст читается как на белом.
    return GlassBackground(
      child: Material(
        color: AppColors.glassFallback,
        child: SafeArea(
          child: SheetFrame(
            title: title,
            subtitle: subtitle,
            footer: footer,
            onClose: onClose,
            headTrailing: headTrailing,
            bodyPadding: bodyPadding,
            scrollable: scrollable,
            maxContentWidth: maxContentWidth,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Открывает [builder] во весь экран.
///
/// Без затемнения и без выезда сбоку: это не панель поверх страницы, а другой
/// экран. Короткое проявление, чтобы переход читался, но не заставлял ждать —
/// кассир открывает приход, когда водитель уже стоит у стойки.
Future<T?> showDsFullScreen<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: false,
    barrierColor: AppColors.ground,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, _, _) => builder(context),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Opens [sheet] as a right-hand drawer over a dimmed page.
Future<T?> showDsDrawer<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppLayout.scrim,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, _, _) => builder(context),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}
