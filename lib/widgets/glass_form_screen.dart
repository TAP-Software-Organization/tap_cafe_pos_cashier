import 'package:flutter/material.dart';

import '../utils/colors.dart';
import '../utils/glass_layout.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'glass_section_scaffold.dart';

/// Форма во весь экран в облике «Стекло»: приход, пересчёт, их журналы.
///
/// Раскладка макетов `GlassReceiving` и `GlassStocktake`:
///
/// ```
/// [← Склад]  Приход  Что привёз поставщик
/// ┌──────────────────────────────────┐ │ главное │
/// │ лист формы                       │ │ действие│
/// │ …                                │ │ плитки  │
/// │ [прижатый низ: итог]             │ │ К складу│
/// └──────────────────────────────────┘
/// ```
///
/// Параметры те же, что у `DsFullScreen`, которую она сменила, — форма
/// переезжает сюда, ничего внутри не переписывая; прибавились [actions]
/// (плитки правой колонки) и подписи возврата. Возврат есть дважды: слева
/// вверху и плиткой внизу справа.
class GlassFormScreen extends StatelessWidget {
  const GlassFormScreen({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.onClose,
    this.headTrailing,
    this.bodyPadding = const EdgeInsets.all(AppSpace.g6),
    this.scrollable = true,
    this.maxContentWidth = 1100,
    this.actions = const [],
    this.backLabel,
    this.backTileLabel,
    this.side,
    this.master,
    this.masterWidth = 272,
  });

  final double masterWidth;

  /// Карточка слева от листа: места и группы (макет `GlassStocktake`).
  /// 272 px; на узком экране её не дают — вкладки стоят над таблицей.
  final Widget? master;

  /// Вторая карточка между листом и плитками: выбранная строка и цифровая
  /// панель (макеты `GlassReceiving`, `GlassStocktake`, `GlassWriteOff`).
  /// Ширина — как у чека: 372 px, на экране уже 1200 — 320.
  final Widget? side;

  final String title;
  final String? subtitle;
  final Widget child;

  /// Прижатый низ листа: итог, ошибка. Кнопки проведения здесь нет — она
  /// стоит первой плиткой в [actions].
  final Widget? footer;
  final VoidCallback? onClose;

  /// То, что стоит в полосе заголовка справа.
  final Widget? headTrailing;
  final EdgeInsets bodyPadding;
  final bool scrollable;

  /// Насколько широким может стать сам лист: во весь экран поле «Сколько»
  /// растянулось бы на полметра.
  final double maxContentWidth;

  /// Плитки правой колонки, сверху вниз; первая — главное действие.
  final List<Widget> actions;

  /// Подпись кнопки возврата слева вверху («Склад»). Null — только стрелка.
  final String? backLabel;

  /// Подпись плитки возврата внизу справа («К складу»). Null — [backLabel].
  final String? backTileLabel;

  Widget _capped(Widget inner) => maxContentWidth == double.infinity
      ? inner
      : Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth),
            child: inner,
          ),
        );

  @override
  Widget build(BuildContext context) {
    final g = GlassLayout.of(context);
    final close = onClose ?? () => Navigator.of(context).maybePop();
    final tileLabel =
        backTileLabel ??
        backLabel ??
        MaterialLocalizations.of(context).backButtonTooltip;

    return GlassBackground(
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassTopBar(
                title: title,
                subtitle: subtitle,
                backLabel: backLabel,
                onBack: close,
                padding: EdgeInsets.symmetric(horizontal: g.screenPad),
                actions: [?headTrailing],
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    g.screenPad,
                    0,
                    g.screenPad,
                    g.screenPad,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (master != null) ...[
                        SizedBox(
                          width: masterWidth,
                          child: GlassCard(
                            padding: const EdgeInsets.all(AppSpace.g4),
                            child: master!,
                          ),
                        ),
                        SizedBox(width: g.screenPad),
                      ],
                      Expanded(
                        child: GlassCard(
                          padding: EdgeInsets.zero,
                          clip: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _capped(
                                  scrollable
                                      ? SingleChildScrollView(
                                          padding: bodyPadding,
                                          child: child,
                                        )
                                      : Padding(
                                          padding: bodyPadding,
                                          child: child,
                                        ),
                                ),
                              ),
                              if (footer != null) ...[
                                const GlassHair(),
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    bodyPadding.left,
                                    AppSpace.g5,
                                    bodyPadding.right,
                                    AppSpace.g5,
                                  ),
                                  child: _capped(footer!),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (side != null) ...[
                        SizedBox(width: g.screenPad),
                        SizedBox(
                          width: g.checkWidth,
                          child: GlassCard(
                            padding: const EdgeInsets.all(AppSpace.g6),
                            child: side!,
                          ),
                        ),
                      ],
                      SizedBox(width: g.screenPad),
                      SizedBox(
                        width: g.actionTileWideWidth,
                        child: GlassActionColumn(
                          bottom: GlassSectionAction(
                            label: tileLabel,
                            icon: Icons.arrow_back,
                            onPressed: close,
                          ),
                          children: actions,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Таблетка выбора в листе формы: поставщик, место, группа. Выбранная —
/// чёрная (красное на экране одно, и это главное действие).
class GlassChoicePill extends StatelessWidget {
  const GlassChoicePill({
    super.key,
    required this.label,
    required this.selected,
    this.onPressed,
    this.expand = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  /// На всю ширину ячейки — причины в два столбца.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return GlassPill(
      label: label,
      selected: selected,
      tone: selected ? GlassPillTone.selected : GlassPillTone.strong,
      height: AppLayout.touchMin,
      blur: false,
      expand: expand,
      onPressed: onPressed,
    );
  }
}

/// Строка итога в прижатом низу листа: подпись слева, число справа.
class GlassFormTotal extends StatelessWidget {
  const GlassFormTotal({
    super.key,
    required this.label,
    required this.value,
    this.compact = false,
  });

  final String label;
  final String value;

  /// В шапке таблицы: подпись 13, число 18 — как на `GlassStocktake`.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: compact ? TextAlign.right : TextAlign.left,
            style: TextStyle(
              fontSize: compact ? 13 : 15,
              fontWeight: compact ? FontWeight.w700 : FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ),
        SizedBox(width: compact ? AppSpace.g3 : AppSpace.g5),
        Text(
          value,
          maxLines: 1,
          style: TextStyle(
            fontSize: compact ? 18 : 28,
            fontWeight: compact ? FontWeight.w800 : FontWeight.w900,
            color: AppColors.ink,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}

/// Ячейка таблицы формы: серое поле с числом (и единицей), в которое пишут
/// цифровой панелью. Та, в которую пишут сейчас, обведена чёрным.
class GlassFormCell extends StatelessWidget {
  const GlassFormCell({
    super.key,
    required this.value,
    this.unit,
    this.active = false,
    this.onTap,
    this.width,
    this.height = AppLayout.touchMin,
  });

  final String value;
  final String? unit;
  final bool active;
  final VoidCallback? onTap;
  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.inner);
    return SizedBox(
      width: width,
      height: height,
      child: Material(
        color: active ? AppColors.solid : AppColors.soft,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: active
              ? const BorderSide(color: AppColors.selected, width: 2)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  unit != null && value.isNotEmpty ? '$value $unit' : value,
                  maxLines: 1,
                  style: AppStyle.body.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Поле панели набора: подпись сверху, крупное число, единица серым. То, в
/// которое пишет цифровая панель, обведено чёрным. Настоящее поле ввода:
/// клавиатура и сканер пишут в него как обычно.
class GlassFormNumberField extends StatelessWidget {
  const GlassFormNumberField({
    super.key,
    required this.label,
    required this.controller,
    required this.active,
    this.onTap,
    this.unit,
    this.enabled = true,
    this.onChanged,
    this.focusNode,
  });

  final String label;
  final TextEditingController controller;
  final bool active;
  final VoidCallback? onTap;
  final String? unit;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  /// Свой фокус поля — когда экран сам решает, куда пишет клавиатура.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.r14),
      borderSide: BorderSide(color: color, width: width),
    );
    final edge = active
        ? border(AppColors.selected, 2)
        : border(Colors.transparent, 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppStyle.caption.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.ink2,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 56,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            onTap: onTap,
            onChanged: onChanged,
            textAlign: TextAlign.right,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            cursorColor: AppColors.brand,
            style: AppStyle.sum.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: active ? AppColors.solid : AppColors.soft,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 16,
              ),
              suffixText: unit,
              suffixStyle: AppStyle.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.ink3,
              ),
              border: edge,
              enabledBorder: edge,
              disabledBorder: edge,
              focusedBorder: border(AppColors.selected, 2),
            ),
          ),
        ),
      ],
    );
  }
}

/// Цифровая панель, которая занимает всю оставшуюся высоту карточки: клавиши
/// 86 px, где место есть, и ниже — на невысоком окне (1138×710).
class GlassFormNumpad extends StatelessWidget {
  const GlassFormNumpad({
    super.key,
    required this.controller,
    this.onKey,
    this.backspaceLabel = 'Backspace',
    this.enabled = true,
  });

  final TextEditingController? controller;
  final VoidCallback? onKey;
  final String backspaceLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        const gap = AppSpace.g3;
        final keyHeight = ((box.maxHeight - gap * 3) / 4).clamp(
          36.0,
          AppLayout.actionTileHeight,
        );
        return Align(
          alignment: Alignment.topCenter,
          child: IgnorePointer(
            ignoring: !enabled || controller == null,
            child: GlassNumpad(
              controller: controller,
              leftKey: ',',
              keyHeight: keyHeight,
              gap: gap,
              blur: false,
              backspaceLabel: backspaceLabel,
              onKey: (_) => onKey?.call(),
              onBackspace: onKey,
              onClear: onKey,
            ),
          ),
        );
      },
    );
  }
}

/// Шапка таблицы формы: серые подписи колонок над строками.
class GlassFormTableHead extends StatelessWidget {
  const GlassFormTableHead({super.key, required this.cells});

  /// Подпись и ширина колонки; null — колонка занимает остаток.
  final List<(String, double?)> cells;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
      child: Row(
        children: [
          for (final (i, (label, width)) in cells.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpace.g5),
            if (width == null)
              Expanded(child: _text(label, TextAlign.left))
            else
              SizedBox(width: width, child: _text(label, TextAlign.right)),
          ],
        ],
      ),
    );
  }

  Widget _text(String label, TextAlign align) => Text(
    label,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    textAlign: align,
    style: AppStyle.caption.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.ink2,
    ),
  );
}

/// Строка таблицы формы: волосок сверху; выбранная обведена чёрным.
class GlassFormTableRow extends StatelessWidget {
  const GlassFormTableRow({
    super.key,
    required this.children,
    this.selected = false,
    this.onTap,
  });

  final List<Widget> children;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.inner);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: selected
            ? null
            : const Border(top: BorderSide(color: AppColors.hair, width: 1)),
      ),
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: selected
              ? const BorderSide(color: AppColors.selected, width: 2)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            constraints: const BoxConstraints(minHeight: 66),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(children: children),
          ),
        ),
      ),
    );
  }
}

/// Название и серая вторая строка — левая ячейка строки таблицы формы.
class GlassFormRowTitle extends StatelessWidget {
  const GlassFormRowTitle({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppStyle.body.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        if (subtitle != null && subtitle!.isNotEmpty)
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppStyle.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.ink2,
            ),
          ),
      ],
    );
  }
}
