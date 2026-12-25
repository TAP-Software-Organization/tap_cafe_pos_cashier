import 'package:flutter/material.dart';

import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import 'glass_surface.dart';

// Кнопки, таблетки, чипы и плитки стиля «Стекло». Размеры — из макетов
// (`src/ours.py`: `primary`, `pill`, `iconbtn`, `chip`, `acol`, `chcol`,
// `inforow`).

/// Красный кружок с числом: «2 новых», непринятые заказы.
class GlassCountBadge extends StatelessWidget {
  const GlassCountBadge({super.key, required this.label, this.size = 22});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minWidth: size),
      height: size,
      padding: EdgeInsets.symmetric(horizontal: size >= 22 ? 7 : 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.brand,
        borderRadius: BorderRadius.circular(size / 2),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: AppStyle.caption.copyWith(
          color: AppColors.onBrand,
          fontWeight: FontWeight.w800,
          fontSize: size >= 22 ? 13 : 12,
          height: 1,
        ),
      ),
    );
  }
}

/// Главная кнопка экрана: красный градиент со свечением.
///
/// Одна на экран. Высота 64 px; в строке списка — 48 px
/// ([GlassPrimaryButton.compact]). Подпись — глагол и, если есть, сумма:
/// `label: 'На кухню', sub: '250,00'`.
class GlassPrimaryButton extends StatelessWidget {
  const GlassPrimaryButton({
    super.key,
    required this.label,
    this.sub,
    this.icon,
    this.onPressed,
    this.height = AppLayout.buttonPrimary,
    this.expand = true,
    this.busy = false,
    this.radius = AppRadius.tile,
  });

  /// 48 px — для строки списка и рядов, где 64 не помещается.
  const GlassPrimaryButton.compact({
    super.key,
    required this.label,
    this.sub,
    this.icon,
    this.onPressed,
    this.expand = false,
    this.busy = false,
    this.radius = AppRadius.tile,
  }) : height = AppLayout.control;

  final String label;

  /// Вторая часть подписи потише — обычно сумма.
  final String? sub;
  final IconData? icon;

  /// Null — кнопка выключена: серая, без свечения.
  final VoidCallback? onPressed;
  final double height;

  /// Во всю ширину родителя (по умолчанию) или по ширине подписи.
  final bool expand;

  /// Крутилка вместо значка, нажатия не принимаются.
  final bool busy;
  final double radius;

  bool get _enabled => onPressed != null && !busy;
  bool get _compact => height < 56;

  @override
  Widget build(BuildContext context) {
    final fg = _enabled ? AppColors.onBrand : AppColors.ink3;
    final style = (_compact ? AppStyle.body : AppStyle.buttonPrimary).copyWith(
      color: fg,
      fontWeight: FontWeight.w800,
    );
    final iconSize = _compact ? 20.0 : 22.0;
    final borderRadius = BorderRadius.circular(
      radius > height / 2 ? height / 2 : radius,
    );

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy)
          SizedBox(
            width: iconSize,
            height: iconSize,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
          )
        else if (icon != null)
          Icon(icon, size: iconSize, color: fg),
        if (busy || icon != null) const SizedBox(width: 10),
        Text(label, style: style, maxLines: 1),
        if (sub != null) ...[
          const SizedBox(width: 10),
          Text(
            sub!,
            maxLines: 1,
            style: style.copyWith(
              fontWeight: FontWeight.w700,
              color: fg.withValues(alpha: 0.82),
            ),
          ),
        ],
      ],
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: _enabled
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.brandTop, AppColors.brandBottom],
                )
              : null,
          color: _enabled ? null : AppColors.soft,
          boxShadow: _enabled ? AppShadow.primary : null,
        ),
        // Светлая линия по верхней кромке: `inset 0 1px 0 rgba(255,255,255,.45)`.
        foregroundDecoration: _enabled
            ? BoxDecoration(
                borderRadius: borderRadius,
                border: const Border(top: BorderSide(color: Color(0x73FFFFFF))),
              )
            : null,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: _enabled ? onPressed : null,
            borderRadius: borderRadius,
            splashColor: const Color(0x33FFFFFF),
            highlightColor: const Color(0x1AFFFFFF),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: _compact ? 18 : 22),
              // Главную кнопку не обрезают: глагол и сумма должны читаться
              // целиком на всех трёх языках. Если подписи тесно, она
              // ужимается целиком, а не теряет хвост.
              child: Center(
                widthFactor: expand ? null : 1,
                child: FittedBox(fit: BoxFit.scaleDown, child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Как выглядит таблетка.
enum GlassPillTone {
  /// Обычная стеклянная.
  glass,

  /// Чёрная: выбранная вкладка и подсказка следующего шага («Назначить
  /// курьера»). Подсказка — не замок: соседнее действие остаётся доступным.
  selected,

  /// Стеклянная с красной подписью — только опасное: «Отменить», «Отказать».
  danger,

  /// Без заливки и тени — внутри общей стеклянной полосы.
  flat,

  /// Плотное стекло — таблетка внутри карточки («Новый гость», частая
  /// заметка).
  strong,
}

/// Кнопка-таблетка: 48 px, по ширине подписи.
///
/// Всё, что не главная кнопка и не плитка. Выбранная — чёрная
/// (`selected: true` или `tone: GlassPillTone.selected`).
class GlassPill extends StatelessWidget {
  const GlassPill({
    super.key,
    this.label,
    this.icon,
    this.onPressed,
    this.selected = false,
    this.tone = GlassPillTone.glass,
    this.height = AppLayout.control,
    this.count,
    this.alert,
    this.horizontalPadding = 18,
    this.expand = false,
    this.tooltip,
    this.blur,
  }) : assert(label != null || icon != null);

  /// Null — таблетка из одного значка (тогда нужен [tooltip]).
  final String? label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool selected;
  final GlassPillTone tone;
  final double height;

  /// Счётчик после подписи обычным весом: «Основной 9 / 20».
  final String? count;

  /// Красный кружок после подписи: то, что ждёт человека прямо сейчас.
  final String? alert;
  final double horizontalPadding;

  /// Растянуться на всю ширину, что даёт родитель (ячейка ряда вкладок).
  final bool expand;
  final String? tooltip;
  final bool? blur;

  @override
  Widget build(BuildContext context) {
    final on = selected || tone == GlassPillTone.selected;
    final enabled = onPressed != null;
    final Color fg;
    if (on) {
      fg = AppColors.onSelected;
    } else if (!enabled && tone != GlassPillTone.flat) {
      fg = AppColors.textFaint;
    } else if (tone == GlassPillTone.danger) {
      fg = AppColors.tintInk;
    } else {
      fg = AppColors.ink;
    }
    final style = (height >= 48 ? AppStyle.body : AppStyle.label).copyWith(
      color: fg,
      fontWeight: on ? FontWeight.w800 : FontWeight.w700,
    );

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) Icon(icon, size: 20, color: fg),
        if (icon != null && label != null) const SizedBox(width: 8),
        if (label != null)
          Flexible(
            child: Text(
              label!,
              style: style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        if (alert != null) ...[
          const SizedBox(width: 8),
          GlassCountBadge(label: alert!),
        ] else if (count != null) ...[
          const SizedBox(width: 8),
          Text(
            count!,
            maxLines: 1,
            style: style.copyWith(
              fontWeight: FontWeight.w600,
              color: on ? AppColors.onSelectedMuted : AppColors.ink3,
            ),
          ),
        ],
      ],
    );

    final GlassLevel level;
    if (on) {
      level = GlassLevel.selected;
    } else if (tone == GlassPillTone.strong) {
      level = GlassLevel.strong;
    } else {
      level = GlassLevel.glass;
    }
    final flat = tone == GlassPillTone.flat && !on;

    Widget pill = GlassSurface(
      level: level,
      radius: height / 2,
      height: height,
      blur: blur,
      color: flat ? Colors.transparent : null,
      shadow: flat ? const [] : null,
      edge: !flat,
      onTap: onPressed,
      padding: EdgeInsets.symmetric(
        horizontal: label == null ? 0 : horizontalPadding,
      ),
      alignment: expand ? Alignment.center : null,
      child: label == null
          ? SizedBox(
              width: height,
              child: Center(child: content),
            )
          : (expand ? content : Center(widthFactor: 1, child: content)),
    );

    pill = Semantics(
      button: true,
      selected: on ? true : null,
      enabled: enabled,
      label: label == null ? tooltip : null,
      child: pill,
    );
    if (tooltip != null) pill = Tooltip(message: tooltip!, child: pill);
    return pill;
  }
}

/// Одна вкладка ряда [GlassTabs].
class GlassTab<T> {
  const GlassTab({
    required this.value,
    required this.label,
    this.icon,
    this.count,
    this.alert,
  });

  final T value;
  final String label;
  final IconData? icon;

  /// Счётчик после подписи: «9 / 20», «14».
  final String? count;

  /// Красный кружок вместо счётчика: «2».
  final String? alert;
}

/// Ряд вкладок или фильтров таблетками; выбранная — чёрная.
///
/// Залы — крупнее (`height: 56`), фильтры и категории — 48.
///
/// Два режима ширины:
///  * `fill: false` (по умолчанию) — каждая таблетка по своей подписи; ряд
///    шире места прокручивается вбок, а не переполняется;
///  * `fill: true` — вкладки делят всю ширину поровну (категории меню над
///    сеткой блюд), длинная подпись обрезается многоточием.
class GlassTabs<T> extends StatelessWidget {
  const GlassTabs({
    super.key,
    required this.tabs,
    required this.value,
    required this.onChanged,
    this.height = AppLayout.control,
    this.gap = AppSpace.g2,
    this.fill = false,
    this.horizontalPadding = 18,
    this.blur,
  });

  final List<GlassTab<T>> tabs;
  final T value;
  final ValueChanged<T> onChanged;
  final double height;
  final double gap;
  final bool fill;
  final double horizontalPadding;
  final bool? blur;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < tabs.length; i++) {
      final tab = tabs[i];
      final pill = GlassPill(
        label: tab.label,
        icon: tab.icon,
        count: tab.count,
        alert: tab.alert,
        selected: tab.value == value,
        height: height,
        horizontalPadding: fill ? 12 : horizontalPadding,
        expand: fill,
        blur: blur,
        onPressed: () => onChanged(tab.value),
      );
      if (i > 0) children.add(SizedBox(width: gap));
      children.add(fill ? Expanded(child: pill) : pill);
    }

    if (fill) return Row(children: children);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      // Тени таблеток выходят за их края; обрезка по краю ряда резала бы
      // тень у крайних.
      clipBehavior: Clip.none,
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

/// Круглая стеклянная кнопка со значком: поиск, стрелки страниц, карандаш.
///
/// Значок без подписи допустим только здесь, поэтому [tooltip] обязателен:
/// он же имя кнопки для чтения с экрана.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.size = AppLayout.control,
    this.iconSize = 20,
    this.selected = false,
    this.level = GlassLevel.glass,
    this.color,
    this.badge,
    this.blur,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// 48 — обычная, 56 — в ряду вкладок залов.
  final double size;
  final double iconSize;

  /// Чёрная: включённый фильтр («Только занятые»).
  final bool selected;
  final GlassLevel level;

  /// Цвет значка; null — основной текст.
  final Color? color;

  /// Красный кружок с числом в правом верхнем углу.
  final String? badge;
  final bool? blur;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg = selected
        ? AppColors.onSelected
        : (enabled ? (color ?? AppColors.ink) : AppColors.textFaint);

    Widget button = GlassSurface(
      level: selected ? GlassLevel.selected : level,
      radius: size / 2,
      width: size,
      height: size,
      blur: blur,
      onTap: onPressed,
      child: Center(
        child: Icon(icon, size: iconSize, color: fg),
      ),
    );

    if (badge != null) {
      button = Stack(
        clipBehavior: Clip.none,
        children: [
          button,
          Positioned(
            top: -4,
            right: -4,
            child: GlassCountBadge(label: badge!, size: 20),
          ),
        ],
      );
    }

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        selected: selected ? true : null,
        label: tooltip,
        child: button,
      ),
    );
  }
}

/// Вид чипа состояния.
enum GlassChipKind {
  /// Красный сплошной — только то, что ждёт человека прямо сейчас.
  brand,

  /// Зелёный: готовится, оплачено.
  ok,

  /// Бирюзовый: идёт время.
  time,

  /// Фиолетовый: бронь, в пути.
  book,

  /// Жёлтый: просит счёт.
  wait,

  /// Бледно-красный: «Стоп», ошибка.
  tint,

  /// Серый: всё остальное.
  soft,
}

/// Чип — короткая метка состояния высотой 24 px. Не кнопка: на чип не
/// нажимают.
class GlassChip extends StatelessWidget {
  const GlassChip({
    super.key,
    required this.label,
    this.kind = GlassChipKind.soft,
    this.icon,
  });

  final String label;
  final GlassChipKind kind;
  final IconData? icon;

  static (Color, Color) colorsOf(GlassChipKind kind) => switch (kind) {
    GlassChipKind.brand => (AppColors.brand, AppColors.onBrand),
    GlassChipKind.ok => (AppColors.okSoft, AppColors.ok),
    GlassChipKind.time => (AppColors.timeSoft, AppColors.time),
    GlassChipKind.book => (AppColors.bookedSoft, AppColors.booked),
    GlassChipKind.wait => (AppColors.waitSoft, AppColors.waitInk),
    GlassChipKind.tint => (AppColors.tint, AppColors.tintInk),
    GlassChipKind.soft => (AppColors.soft2, AppColors.ink2),
  };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = colorsOf(kind);
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.caption.copyWith(
                color: fg,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Как выглядит плитка действия.
enum GlassTileTone {
  /// Обычная стеклянная.
  glass,

  /// Красная: главное действие экрана, если главной кнопки в чеке нет.
  primary,

  /// Чёрная: выбранный тип заказа.
  selected,

  /// Стеклянная, значок и подпись красные: «Отменить», «Отказать».
  danger,
}

/// Плитка действия — крупная почти квадратная кнопка правой колонки.
///
/// 108×86 px на экране заказа, 128×86 px в разделах
/// ([GlassActionTile.wide]); значок 26 px над подписью.
class GlassActionTile extends StatelessWidget {
  const GlassActionTile({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.tone = GlassTileTone.glass,
    this.width = AppLayout.actionTileWidth,
    this.height = AppLayout.actionTileHeight,
    this.count,
    this.alert,
    this.blur,
  });

  /// 128×86 — в разделах и для типов заказа.
  const GlassActionTile.wide({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.tone = GlassTileTone.glass,
    this.height = AppLayout.actionTileHeight,
    this.count,
    this.alert,
    this.blur,
  }) : width = AppLayout.actionTileWideWidth;

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final GlassTileTone tone;

  /// Null — на всю ширину родителя (ячейка сетки).
  final double? width;
  final double height;

  /// Число под подписью: «14 / 48», «5».
  final String? count;

  /// Красный кружок в правом верхнем углу: «2».
  final String? alert;
  final bool? blur;

  @override
  Widget build(BuildContext context) {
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
    final strong = primary || selected;

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: count == null ? 26 : 24, color: fg),
          SizedBox(height: count == null ? 8 : 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppStyle.label.copyWith(
              color: fg,
              fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
          if (count != null) ...[
            const SizedBox(height: 4),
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
        blur: blur,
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

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected ? true : null,
      child: tile,
    );
  }
}

/// Правая колонка действий экрана.
///
/// Плитки сверху вниз с зазором 8 px; [bottom] прижата к низу — это возврат
/// («К столам», «К заказам»). Если плитки не помещаются по высоте, колонка
/// листается, а возврат остаётся на месте.
class GlassActionColumn extends StatelessWidget {
  const GlassActionColumn({
    super.key,
    required this.children,
    this.bottom,
    this.gap = AppSpace.g3,
  });

  final List<Widget> children;

  /// Последняя плитка внизу колонки — возврат.
  final Widget? bottom;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) tiles.add(SizedBox(height: gap));
      tiles.add(children[i]);
    }
    return Column(
      mainAxisSize: MainAxisSize.max,
      children: [
        Expanded(
          child: SingleChildScrollView(
            // Тени и красные кружки выходят за край плитки.
            clipBehavior: Clip.none,
            child: Column(mainAxisSize: MainAxisSize.min, children: tiles),
          ),
        ),
        if (bottom != null) ...[SizedBox(height: gap), bottom!],
      ],
    );
  }
}

/// Строка гостя в чеке: телефон, адрес, курьер, оплата.
///
/// Плотное стекло 46 px со значком слева и карандашом справа; касание
/// открывает правку. Без [onTap] карандаша нет — строка только показывает.
class GlassInfoRow extends StatelessWidget {
  const GlassInfoRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.editIcon = Icons.edit_outlined,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  /// Вместо карандаша: чип, сумма.
  final Widget? trailing;
  final IconData editIcon;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      level: GlassLevel.strong,
      radius: AppRadius.inner,
      height: AppLayout.infoRow,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.ink2),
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
                  style: AppStyle.label.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                    height: subtitle == null ? null : 17 / 14,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.caption.copyWith(
                      color: AppColors.ink3,
                      height: 16 / 13,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ] else if (onTap != null) ...[
            const SizedBox(width: 8),
            Icon(editIcon, size: 16, color: AppColors.ink3),
          ],
        ],
      ),
    );
  }
}

/// Волосок между строками списка — единственная линия в системе.
class GlassHair extends StatelessWidget {
  const GlassHair({super.key, this.indent = 0});

  final double indent;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: EdgeInsets.symmetric(horizontal: indent),
      color: AppColors.hair,
    );
  }
}
