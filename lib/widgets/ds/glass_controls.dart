import 'package:flutter/material.dart';
import 'glass_icons.dart';

import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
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
          GlassGlyph.of(icon, size: iconSize, color: fg),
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
    this.horizontalPadding,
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

  /// Поле слева и справа от подписи. Null — по ширине экрана: 18 px, на
  /// узком (< 1200) — 12 px ([GlassLayout.pillPadding]).
  final double? horizontalPadding;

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
        if (icon != null) GlassGlyph.of(icon, size: 20, color: fg),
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
        horizontal: label == null
            ? 0
            : (horizontalPadding ?? GlassLayout.of(context).pillPadding),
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
/// Что делать, когда вкладки не входят в ширину:
///  * по умолчанию — те, что не вошли, уходят в последнюю таблетку «Ещё»
///    ([moreLabel]); касание открывает их списком. Если выбранная вкладка
///    среди ушедших, «Ещё» чёрная и подписана её названием. Горизонтальной
///    прокрутки нет;
///  * `fill: true` — вкладки делят всю ширину поровну (категории меню над
///    сеткой блюд), длинная подпись обрезается многоточием.
///
/// Ряду нужна ограниченная ширина: кладите его в `Expanded` или в колонку.
class GlassTabs<T> extends StatelessWidget {
  const GlassTabs({
    super.key,
    required this.tabs,
    required this.value,
    required this.onChanged,
    this.height = AppLayout.control,
    this.gap = AppSpace.g2,
    this.fill = false,
    this.horizontalPadding,
    this.moreLabel = 'Ещё',
    this.blur,
  });

  final List<GlassTab<T>> tabs;
  final T value;
  final ValueChanged<T> onChanged;
  final double height;
  final double gap;
  final bool fill;

  /// Поле подписи вкладки. Null — 16 px, на узком экране 12 px
  /// ([GlassLayout.tabPadding]).
  final double? horizontalPadding;

  /// Подпись таблетки с не вошедшими вкладками: `l10n.glassMore`.
  final String moreLabel;
  final bool? blur;

  Widget _pill(GlassTab<T> tab, double padding, {bool expand = false}) =>
      GlassPill(
        label: tab.label,
        icon: tab.icon,
        count: tab.count,
        alert: tab.alert,
        selected: tab.value == value,
        height: height,
        horizontalPadding: padding,
        expand: expand,
        blur: blur,
        onPressed: () => onChanged(tab.value),
      );

  static double _textWidth(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  /// Сколько места займёт таблетка. Считается по самому жирному начертанию
  /// (выбранная вкладка шире), с запасом в пару пикселей.
  double _pillWidth(
    BuildContext context,
    double padding, {
    required String label,
    IconData? icon,
    String? count,
    String? alert,
    bool chevron = false,
  }) {
    final style = (height >= 48 ? AppStyle.body : AppStyle.label).copyWith(
      fontWeight: FontWeight.w800,
    );
    var width = padding * 2 + _textWidth(context, label, style) + 2;
    if (icon != null) width += 20 + 8;
    if (chevron) width += 20 + 4;
    if (alert != null) {
      final badge =
          _textWidth(
            context,
            alert,
            AppStyle.caption.copyWith(fontWeight: FontWeight.w800),
          ) +
          14;
      width += 8 + (badge < 22 ? 22 : badge);
    } else if (count != null) {
      width += 8 + _textWidth(context, count, style);
    }
    return width;
  }

  Future<void> _openMore(BuildContext anchor, List<GlassTab<T>> hidden) async {
    final box = anchor.findRenderObject()! as RenderBox;
    final overlay = Overlay.of(anchor).context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(
      Offset(0, box.size.height + 6),
      ancestor: overlay,
    );
    final picked = await showMenu<int>(
      context: anchor,
      position: RelativeRect.fromRect(
        origin & box.size,
        Offset.zero & overlay.size,
      ),
      items: [
        for (var i = 0; i < hidden.length; i++)
          PopupMenuItem<int>(
            value: i,
            height: AppLayout.control,
            child: Row(
              children: [
                if (hidden[i].icon != null) ...[
                  GlassGlyph.of(hidden[i].icon, size: 20, color: AppColors.ink),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    hidden[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.body.copyWith(
                      color: AppColors.ink,
                      fontWeight: hidden[i].value == value
                          ? FontWeight.w800
                          : FontWeight.w700,
                    ),
                  ),
                ),
                if (hidden[i].alert != null) ...[
                  const SizedBox(width: 8),
                  GlassCountBadge(label: hidden[i].alert!),
                ] else if (hidden[i].count != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    hidden[i].count!,
                    style: AppStyle.label.copyWith(color: AppColors.ink3),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
    if (picked != null) onChanged(hidden[picked].value);
  }

  @override
  Widget build(BuildContext context) {
    if (fill) {
      return Row(
        children: [
          for (var i = 0; i < tabs.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(child: _pill(tabs[i], 12, expand: true)),
          ],
        ],
      );
    }

    final padding = horizontalPadding ?? GlassLayout.of(context).tabPadding;

    return LayoutBuilder(
      builder: (context, box) {
        final widths = [
          for (final tab in tabs)
            _pillWidth(
              context,
              padding,
              label: tab.label,
              icon: tab.icon,
              count: tab.count,
              alert: tab.alert,
            ),
        ];
        final total =
            widths.fold<double>(0, (a, b) => a + b) +
            gap * (tabs.isEmpty ? 0 : tabs.length - 1);

        // Сколько вкладок показать. Все — если входят или если ширину нам
        // не ограничили (тогда и переносить некуда).
        var shown = tabs.length;
        if (box.maxWidth.isFinite && total > box.maxWidth) {
          final selectedAt = tabs.indexWhere((t) => t.value == value);
          shown = 0;
          var used = 0.0;
          for (var i = 0; i < tabs.length; i++) {
            // Места под «Ещё» нужно столько, сколько займёт её подпись, если
            // выбранная вкладка окажется среди ушедших.
            final hiddenSelected = selectedAt > i;
            final more = _pillWidth(
              context,
              padding,
              label: hiddenSelected ? tabs[selectedAt].label : moreLabel,
              chevron: true,
            );
            final next = used + (i > 0 ? gap : 0) + widths[i];
            if (next + gap + more > box.maxWidth) break;
            used = next;
            shown = i + 1;
          }
        }

        final hidden = tabs.sublist(shown);
        final hiddenSelected = hidden
            .where((t) => t.value == value)
            .firstOrNull;

        return Row(
          children: [
            for (var i = 0; i < shown; i++) ...[
              if (i > 0) SizedBox(width: gap),
              _pill(tabs[i], padding),
            ],
            if (hidden.isNotEmpty) ...[
              if (shown > 0) SizedBox(width: gap),
              // Последняя таблетка забирает всё, что осталось, и сама
              // ужимается: ряд не выходит за край ни при какой ширине.
              Flexible(
                child: Builder(
                  builder: (anchor) => GlassPill(
                    label: hiddenSelected?.label ?? moreLabel,
                    icon: Icons.expand_more,
                    selected: hiddenSelected != null,
                    height: height,
                    horizontalPadding: padding,
                    alert:
                        hidden.any((t) => t.alert != null) &&
                            hiddenSelected == null
                        ? '${hidden.where((t) => t.alert != null).length}'
                        : null,
                    blur: blur,
                    onPressed: () => _openMore(anchor, hidden),
                  ),
                ),
              ),
            ],
          ],
        );
      },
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
        child: GlassGlyph.of(icon, size: iconSize, color: fg),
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
            GlassGlyph.of(icon, size: 14, color: fg),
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
/// ([GlassActionTile.wide]); значок 26 px над подписью. На узком экране
/// (< 1200) обе — 96×80: размер берётся из [GlassLayout], если не задан
/// явно.
class GlassActionTile extends StatelessWidget {
  const GlassActionTile({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.tone = GlassTileTone.glass,
    this.width,
    this.height,
    this.expand = false,
    this.count,
    this.alert,
    this.blur,
    this.labelLines = 1,
  }) : _wide = false;

  /// 128×86 — в разделах и для типов заказа.
  const GlassActionTile.wide({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.tone = GlassTileTone.glass,
    this.width,
    this.height,
    this.expand = false,
    this.count,
    this.alert,
    this.blur,
    this.labelLines = 1,
  }) : _wide = true;

  final bool _wide;

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final GlassTileTone tone;

  /// Null — по экрану: 108 (широкая 128), на узком 96.
  final double? width;

  /// Null — по экрану: 86, на узком 80.
  final double? height;

  /// На всю ширину родителя (ячейка сетки); [width] тогда не действует.
  final bool expand;

  /// Число под подписью: «14 / 48», «5».
  final String? count;

  /// Красный кружок в правом верхнем углу: «2».
  final String? alert;
  final bool? blur;

  /// Во сколько строк можно писать подпись: 1 или 2. По умолчанию одна, и
  /// длинная подпись ужимается. С двумя подпись, не вошедшая в строку
  /// кеглем 14, переносится по пробелу и пишется кеглем [twoLineLabelSize]
  /// — мельче 13 px подпись под палец не читается («Отменить оплату»,
  /// «Курьер оплатил»). Слово без пробела ужимается, как раньше.
  final int labelLines;

  /// Кегль подписи, перенесённой на вторую строку.
  static const double twoLineLabelSize = 13;

  /// Подпись плитки: в одну строку, а если разрешено и в строку она не
  /// входит — в две.
  Widget _label(Color fg, bool strong) {
    final style = AppStyle.label.copyWith(
      color: fg,
      fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
    );
    final oneLine = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        label,
        maxLines: 1,
        textAlign: TextAlign.center,
        style: style,
      ),
    );
    if (labelLines < 2 || count != null || !label.trim().contains(' ')) {
      return oneLine;
    }
    return LayoutBuilder(
      builder: (context, box) {
        final scaler = MediaQuery.textScalerOf(context);
        double widthOf(String text, TextStyle style) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width;
        }

        if (widthOf(label, style) <= box.maxWidth) return oneLine;
        final small = style.copyWith(
          fontSize: twoLineLabelSize,
          height: 15 / twoLineLabelSize,
        );
        // Слово, которое и кеглем 13 шире плитки, перенос не спасёт.
        final fits = label
            .trim()
            .split(RegExp(r'\s+'))
            .every((word) => widthOf(word, small) <= box.maxWidth);
        if (!fits) return oneLine;
        return Text(
          label,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: small,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final layout = GlassLayout.of(context);
    final double? width = expand
        ? null
        : (this.width ??
              (_wide ? layout.actionTileWideWidth : layout.actionTileWidth));
    final height = this.height ?? layout.actionTileHeight;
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
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GlassGlyph.of(icon, size: count == null ? 26 : 24, color: fg),
          SizedBox(height: count == null ? (height < 86 ? 6 : 8) : 3),
          // Подпись плитки не обрезают: в плитке 96 px «Новый заказ»
          // чуть ужимается, но читается целиком.
          _label(fg, strong),
          if (count != null) ...[
            const SizedBox(height: 3),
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
          GlassGlyph.of(icon, size: 18, color: AppColors.ink2),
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
            GlassGlyph.of(editIcon, size: 16, color: AppColors.ink3),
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
