import 'package:flutter/material.dart';

import '../utils/colors.dart';
import '../utils/glass_layout.dart';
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
  });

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
  });

  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return GlassPill(
      label: label,
      selected: selected,
      tone: selected ? GlassPillTone.selected : GlassPillTone.strong,
      height: AppLayout.touchMin,
      blur: false,
      onPressed: onPressed,
    );
  }
}

/// Строка итога в прижатом низу листа: подпись слева, число справа.
class GlassFormTotal extends StatelessWidget {
  const GlassFormTotal({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ),
        const SizedBox(width: AppSpace.g5),
        Text(
          value,
          maxLines: 1,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: AppColors.ink,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}
