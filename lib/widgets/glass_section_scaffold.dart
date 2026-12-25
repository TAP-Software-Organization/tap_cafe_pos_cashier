import 'package:flutter/material.dart';

import '../utils/colors.dart';
import '../utils/glass_layout.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Каркас раздела управления в облике «Стекло».
///
/// Раскладка по макетам `GlassStock`, `GlassMenu`, `GlassStaff`:
///
/// ```
/// [вкладки подразделов] [toolbar …………………]  │ главное │
/// ┌──────────────────────────────────────┐ │ действие│
/// │ содержимое (одна или две карточки)   │ │ плитки  │
/// └──────────────────────────────────────┘ │ …       │
/// ```
///
/// Поля экрана — 12 px ([AppLayout.screenPad]); сверху поля нет, над
/// разделом стоит полоса заголовка. Ширина колонки действий — из
/// [GlassLayout]: 128 px, на экране уже 1200 — 96.
class GlassSectionScaffold extends StatelessWidget {
  const GlassSectionScaffold({
    super.key,
    required this.child,
    this.tabs,
    this.toolbar,
    this.banner,
    this.actions = const [],
    this.bottomAction,
    this.topPadding = 0,
  });

  /// Переключатель подразделов — слева над содержимым.
  final Widget? tabs;

  /// То, что стоит в одной строке с вкладками и занимает остаток ширины:
  /// фильтр, поиск.
  final Widget? toolbar;

  /// Полоса между строкой вкладок и содержимым («сейчас на смене»).
  final Widget? banner;

  /// Плитки правой колонки, сверху вниз. Пусто — колонки нет.
  final List<Widget> actions;

  /// Плитка, прижатая к низу колонки (возврат).
  final Widget? bottomAction;

  final Widget child;

  /// Поле сверху: 0 под полосой заголовка раздела, 12 — на своём экране.
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final g = GlassLayout.of(context);
    final hasTop = tabs != null || toolbar != null;
    final hasActions = actions.isNotEmpty || bottomAction != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        g.screenPad,
        topPadding,
        g.screenPad,
        g.screenPad,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasTop) ...[
                  SizedBox(
                    height: AppLayout.control,
                    child: Row(
                      children: [
                        if (tabs != null) Flexible(child: tabs!),
                        if (tabs != null && toolbar != null)
                          const SizedBox(width: AppSpace.g5),
                        if (toolbar != null) Expanded(child: toolbar!),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.g5),
                ],
                if (banner != null) banner!,
                Expanded(child: child),
              ],
            ),
          ),
          if (hasActions) ...[
            SizedBox(width: g.screenPad),
            SizedBox(
              width: g.actionTileWideWidth,
              child: GlassActionColumn(bottom: bottomAction, children: actions),
            ),
          ],
        ],
      ),
    );
  }
}

/// Плитка действия раздела: как [GlassActionTile.wide], но подпись может
/// занять две строки («Добавить сотрудника», «Прошлые приходы»).
///
/// Общая плитка держит подпись в одну строку и ужимает её, когда та не
/// входит; в разделах подписи длиннее, и на плитке 96 px они ужимались бы
/// мельче 13 px. Здесь подпись переносится по словам, а ужимается только
/// слово, которое не входит целиком, и не мельче 13 px.
class GlassSectionAction extends StatelessWidget {
  const GlassSectionAction({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.tone = GlassTileTone.glass,
    this.count,
    this.alert,
    this.tooltip,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final GlassTileTone tone;

  /// Число под подписью.
  final String? count;

  /// Красный кружок в правом верхнем углу.
  final String? alert;

  final String? tooltip;

  static const double _minFont = 13;

  @override
  Widget build(BuildContext context) {
    final g = GlassLayout.of(context);
    final width = g.actionTileWideWidth;
    final height = g.actionTileHeight;
    final enabled = onPressed != null;
    final primary = tone == GlassTileTone.primary && enabled;
    final selected = tone == GlassTileTone.selected;
    final Color fg;
    if (primary) {
      fg = AppColors.onBrand;
    } else if (selected) {
      fg = AppColors.onSelected;
    } else if (!enabled) {
      fg = AppColors.textFaint;
    } else if (tone == GlassTileTone.danger) {
      fg = AppColors.tintInk;
    } else {
      fg = AppColors.ink;
    }

    final base = AppStyle.label.copyWith(
      color: fg,
      fontWeight: primary || selected ? FontWeight.w800 : FontWeight.w700,
      height: 1.15,
    );
    const pad = 4.0;
    final available = width - pad * 2;

    // Самое длинное слово должно войти в плитку целиком: иначе Flutter
    // порвал бы его посреди слога. Кегль убавляется ровно настолько,
    // насколько нужно, но не ниже 13.
    var fontSize = base.fontSize ?? 14;
    var widest = 0.0;
    for (final word in label.split(RegExp(r'\s+'))) {
      final painter = TextPainter(
        text: TextSpan(text: word, style: base),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    // Слово, которое не входит и в 13 px, не рвётся посреди слога, а
    // ужимается одной строкой — как на общей плитке. До этого доводить не
    // надо: длинному слову дают короткую подпись.
    var squeeze = false;
    if (widest > available) {
      final fitted = fontSize * available / widest;
      squeeze = fitted < _minFont;
      fontSize = fitted.clamp(_minFont, fontSize);
    }
    final style = base.copyWith(fontSize: fontSize);

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: pad),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Контурный значок макета, если у значка Material есть пара.
          GlassGlyph.of(icon, size: 24, color: fg),
          const SizedBox(height: 4),
          if (squeeze)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, maxLines: 1, softWrap: false, style: style),
            )
          else
            Text(
              label,
              maxLines: count == null ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: style,
            ),
          if (count != null)
            Text(
              count!,
              maxLines: 1,
              style: AppStyle.caption.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.1,
                color: selected ? AppColors.onSelectedMuted : AppColors.ink3,
              ),
            ),
        ],
      ),
    );

    Widget tile;
    if (primary) {
      final borderRadius = BorderRadius.circular(AppRadius.tile);
      tile = Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.brandTop, AppColors.brandBottom],
          ),
          boxShadow: AppShadow.primary,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: borderRadius,
            splashColor: const Color(0x33FFFFFF),
            highlightColor: const Color(0x1AFFFFFF),
            child: content,
          ),
        ),
      );
    } else {
      tile = GlassSurface(
        level: selected ? GlassLevel.selected : GlassLevel.glass,
        radius: AppRadius.tile,
        width: width,
        height: height,
        onTap: onPressed,
        child: content,
      );
    }

    if (alert != null) {
      tile = Stack(
        clipBehavior: Clip.none,
        children: [
          tile,
          Positioned(
            top: 8,
            right: 10,
            child: GlassCountBadge(label: alert!, size: 24),
          ),
        ],
      );
    }

    tile = Semantics(
      button: true,
      enabled: enabled,
      selected: selected ? true : null,
      child: tile,
    );
    final tip = tooltip;
    return tip == null ? tile : Tooltip(message: tip, child: tile);
  }
}

/// Заголовок карточки раздела: название, подпись под ним и то, что стоит
/// справа (фильтр, кнопки). Как шапка правой карточки на `GlassStock`.
class GlassSectionHeader extends StatelessWidget {
  const GlassSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(18, 14, 14, 10),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.sum.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.caption.copyWith(color: AppColors.ink2),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpace.g5),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Строка мастер-списка: название слева, число справа, выбранная — чёрная.
/// Левая колонка на `GlassStock` (группы), `GlassHalls` (залы),
/// `GlassSettings` (разделы настроек).
class GlassMasterRow extends StatelessWidget {
  const GlassMasterRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.alert,
    this.leading,
    this.indent = 0,
    this.height = AppLayout.control,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Серое число справа: сколько внутри.
  final String? count;

  /// Число с жёлтой точкой: сколько требует внимания.
  final String? alert;
  final Widget? leading;
  final double indent;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.onSelected : AppColors.ink;
    final radius = BorderRadius.circular(AppRadius.inner);
    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: Semantics(
        button: true,
        selected: selected ? true : null,
        child: Material(
          color: selected ? AppColors.selected : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Container(
              constraints: BoxConstraints(minHeight: height),
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.g6),
              child: Row(
                children: [
                  if (leading != null) ...[
                    IconTheme.merge(
                      data: IconThemeData(color: fg, size: 20),
                      child: leading!,
                    ),
                    const SizedBox(width: AppSpace.g3),
                  ],
                  Expanded(
                    // Длинное название («Пароль планшетов меню») в узком
                    // списке встаёт в две строки, а не обрывается.
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.body.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                  if (alert != null) ...[
                    const SizedBox(width: AppSpace.g3),
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppColors.stateWait,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      alert!,
                      style: AppStyle.label.copyWith(
                        color: selected
                            ? AppColors.onSelected
                            : AppColors.waitInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                  if (count != null) ...[
                    const SizedBox(width: AppSpace.g4),
                    Text(
                      count!,
                      style: AppStyle.label.copyWith(
                        color: selected
                            ? AppColors.onSelectedMuted
                            : AppColors.ink3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Две карточки раздела: слева мастер-список (дерево, группы, залы), справа
/// то, что в нём выбрано. Раскладка `GlassMenu`, `GlassStock`, `GlassHalls`.
///
/// Левая карточка — 312 px по макету; на экране уже 1200 — 232, чтобы
/// строкам справа хватило места.
class GlassMasterDetail extends StatelessWidget {
  const GlassMasterDetail({
    super.key,
    required this.master,
    required this.detail,
    this.masterWidth,
    this.masterPadding = const EdgeInsets.all(AppSpace.g4),
  });

  final Widget master;
  final Widget detail;
  final double? masterWidth;
  final EdgeInsetsGeometry masterPadding;

  @override
  Widget build(BuildContext context) {
    final g = GlassLayout.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: masterWidth ?? (g.narrow ? 232 : 312),
          child: GlassCard(padding: masterPadding, child: master),
        ),
        SizedBox(width: g.screenPad),
        Expanded(
          child: GlassCard(padding: EdgeInsets.zero, clip: true, child: detail),
        ),
      ],
    );
  }
}

/// Пустое место в карточке: одна серая строка по центру.
class GlassSectionEmpty extends StatelessWidget {
  const GlassSectionEmpty(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpace.g7),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppStyle.body.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.ink3,
        ),
      ),
    ),
  );
}

/// Таблетка «Изменить» в строке списка: белая, с контурным карандашом.
class GlassRowEditPill extends StatelessWidget {
  const GlassRowEditPill({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.edit_outlined,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => GlassPill(
    label: label,
    icon: icon,
    tone: GlassPillTone.strong,
    height: AppLayout.touchMin,
    horizontalPadding: AppSpace.g6,
    blur: false,
    onPressed: onPressed,
  );
}

/// «⋯» в строке списка: действия, которым на макете нет своей кнопки.
class GlassRowMore extends StatelessWidget {
  const GlassRowMore({super.key, required this.tooltip, required this.items});

  final String tooltip;

  /// Подпись, действие и «опасное ли» (красным текстом).
  final List<(String, VoidCallback, bool)> items;

  @override
  Widget build(BuildContext context) => PopupMenuButton<int>(
    tooltip: tooltip,
    icon: const GlassGlyph(GlassIcons.more, size: 20),
    onSelected: (i) => items[i].$2(),
    itemBuilder: (_) => [
      for (final (i, item) in items.indexed)
        PopupMenuItem<int>(
          value: i,
          height: AppLayout.control,
          child: Text(
            item.$1,
            style: AppStyle.body.copyWith(
              color: item.$3 ? AppColors.tintInk : AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
    ],
  );
}
