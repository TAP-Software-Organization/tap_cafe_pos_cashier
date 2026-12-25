import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../l10n/app_l10n.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';

/// Кирпичи экрана отчётов «Стекла» — то, что кассир видит.
///
/// Печатный лист собирается не из них, а из прежнего набора `report_kit`
/// (RpKpi, RpPanel, RpTable, RpLine…), который лежит рядом невидимым в
/// `RpPaperOnly`. Поэтому здесь можно раскладывать цифры как на макете, не
/// трогая лист: размеры, веса и цвета взяты из исходников макета
/// (`zakazet-design-glass/src/rframe.py`, `more_reports_*.py`).

/// Текст макета: кегль, вес, цвет, высота строки.
TextStyle rgStyle(
  double size,
  FontWeight weight, {
  Color color = AppColors.ink,
  double? lh,
}) => TextStyle(
  fontFamily: AppStyle.fontFamily,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: (lh ?? (size + 4)) / size,
);

const FontWeight rgW6 = FontWeight.w600;
const FontWeight rgW7 = FontWeight.w700;
const FontWeight rgW8 = FontWeight.w800;

/// Одна строка с многоточием: название, подпись.
///
/// Дата и время («24.12 21:05», «09:00 – 18:30») многоточием не режутся:
/// «24.12 21…» — это уже не время. Им тесно — ужимаются целиком, как числа.
class RgText extends StatelessWidget {
  const RgText(
    this.text, {
    super.key,
    this.size = 15,
    this.weight = rgW7,
    this.color = AppColors.ink,
    this.lh,
    this.maxLines = 1,
    this.align,
    this.strike = false,
  });

  final String text;
  final double size;
  final FontWeight weight;
  final Color color;
  final double? lh;
  final int maxLines;
  final TextAlign? align;
  final bool strike;

  /// Только цифры с точками и двоеточиями (и тире между двумя такими):
  /// дата, время или их промежуток.
  static final _when = RegExp(
    r'^\d{1,2}[.:]\d{2}([.: ]\d{1,4})*( [–—-] (…|\d{1,2}[.:]\d{2}([.: ]\d{1,4})*))?$',
  );

  /// Дата или время — то, что нельзя обрезать.
  static bool isWhen(String text) => _when.hasMatch(text.trim());

  @override
  Widget build(BuildContext context) {
    final style = rgStyle(
      size,
      weight,
      color: color,
      lh: lh,
    ).copyWith(decoration: strike ? TextDecoration.lineThrough : null);
    if (maxLines == 1 && isWhen(text)) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: switch (align) {
          TextAlign.right || TextAlign.end => Alignment.centerRight,
          TextAlign.center => Alignment.center,
          _ => Alignment.centerLeft,
        },
        child: Text(text, maxLines: 1, softWrap: false, style: style),
      );
    }
    return Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textAlign: align,
      style: style,
    );
  }
}

/// Число или сумма: всегда одной строкой и целиком. Не входит по ширине —
/// ужимается, а не переносит «m» и не обрезает цифры.
class RgNum extends StatelessWidget {
  const RgNum(
    this.text, {
    super.key,
    this.size = 15,
    this.weight = rgW7,
    this.color = AppColors.ink,
    this.lh,
    this.right = true,
  });

  final String text;
  final double size;
  final FontWeight weight;
  final Color color;
  final double? lh;
  final bool right;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: right ? Alignment.centerRight : Alignment.centerLeft,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        style: rgStyle(size, weight, color: color, lh: lh),
      ),
    );
  }
}

/// Прочерк на месте числа, которого нет.
class RgDash extends StatelessWidget {
  const RgDash({super.key});

  @override
  Widget build(BuildContext context) =>
      const RgNum('—', weight: rgW6, color: AppColors.ink3);
}

/// Две строки в ячейке: главное и тихая подпись под ним.
class RgTwo extends StatelessWidget {
  const RgTwo(
    this.top,
    this.sub, {
    super.key,
    this.weight = rgW7,
    this.color = AppColors.ink,
    this.size = 15,
    this.subColor = AppColors.ink3,
    this.right = false,
  });

  final String top;
  final String? sub;
  final FontWeight weight;
  final Color color;
  final double size;
  final Color subColor;
  final bool right;

  @override
  Widget build(BuildContext context) {
    final s = sub;
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: right
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        RgText(top, size: size, weight: weight, color: color, lh: 19),
        if (s != null && s.isNotEmpty)
          RgText(s, size: 13, weight: rgW6, color: subColor, lh: 16),
      ],
    );
  }
}

/// Высота места под отчёт: по ней последняя карточка тянется до низа экрана.
class RgViewport extends InheritedWidget {
  const RgViewport({super.key, required this.height, required super.child});

  final double height;

  static double? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RgViewport>()?.height;

  @override
  bool updateShouldNotify(RgViewport old) => old.height != height;
}

/// Колонка карточек отчёта, как на макете: верхние — своей высоты, последняя
/// тянется до низа экрана и листается внутри.
///
/// На низком экране, где верхним карточкам и так тесно, последняя не
/// сжимается меньше [minFill] — тогда листается весь отчёт.
class RgFill extends MultiChildRenderObjectWidget {
  const RgFill({
    super.key,
    required super.children,
    this.gap = AppSpace.g4,
    this.minFill = 300,
  });

  final double gap;
  final double minFill;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRgFill(
    gap: gap,
    minFill: minFill,
    viewport: RgViewport.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderRgFill)
      ..gap = gap
      ..minFill = minFill
      ..viewport = RgViewport.of(context);
  }
}

class _RgFillData extends ContainerBoxParentData<RenderBox> {}

class _RenderRgFill extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _RgFillData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _RgFillData> {
  _RenderRgFill({
    required double gap,
    required double minFill,
    required double? viewport,
  }) : _gap = gap,
       _minFill = minFill,
       _viewport = viewport;

  double _gap;
  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  double _minFill;
  set minFill(double v) {
    if (v == _minFill) return;
    _minFill = v;
    markNeedsLayout();
  }

  double? _viewport;
  set viewport(double? v) {
    if (v == _viewport) return;
    _viewport = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _RgFillData) child.parentData = _RgFillData();
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    var y = 0.0;
    var child = firstChild;
    while (child != null) {
      final data = child.parentData! as _RgFillData;
      final isLast = data.nextSibling == null;
      if (isLast) {
        final bound = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : _viewport;
        final rest = bound == null ? _minFill : bound - y;
        final h = rest < _minFill ? _minFill : rest;
        child.layout(
          BoxConstraints.tightFor(width: width, height: h),
          parentUsesSize: true,
        );
      } else {
        child.layout(
          BoxConstraints(minWidth: width, maxWidth: width),
          parentUsesSize: true,
        );
      }
      data.offset = Offset(0, y);
      y += child.size.height + (isLast ? 0 : _gap);
      child = data.nextSibling;
    }
    size = constraints.constrain(Size(width, y));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}

/// Карточка отчёта: стекло без размытия, скругление 30.
class RgCard extends StatelessWidget {
  const RgCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.height,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      blur: false,
      padding: padding,
      height: height,
      child: child,
    );
  }
}

/// Главное число отчёта: подпись 16/700, число 52/800, пояснение 13/600.
class RgHero extends StatelessWidget {
  const RgHero({
    super.key,
    required this.label,
    required this.value,
    this.note,
    this.color = AppColors.ink,
    this.lead,
    this.noteLines = 2,
  });

  final String label;
  final String value;

  /// Во сколько строк может стоять пояснение.
  final int noteLines;

  /// Пояснение под числом: строка или уже собранный текст с выделенными
  /// числами ([rgNote]).
  final InlineSpan? note;
  final Color color;

  /// Значок перед пояснением: «▲ 8%» против прошлого периода.
  final Widget? lead;

  @override
  Widget build(BuildContext context) {
    final n = note;
    return RgCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          RgText(label, size: 16, color: AppColors.ink2, lh: 20),
          const SizedBox(height: 4),
          RgNum(
            value,
            size: 52,
            weight: rgW8,
            color: color,
            lh: 58,
            right: false,
          ),
          if (n != null || lead != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                if (lead != null) ...[lead!, const SizedBox(width: 6)],
                if (n != null)
                  Flexible(
                    child: Text.rich(
                      n,
                      maxLines: noteLines,
                      overflow: TextOverflow.ellipsis,
                      style: rgStyle(13, rgW6, color: AppColors.ink3, lh: 17),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Пояснение под главным числом. Куски в `**…**` — жирнее и темнее, как
/// числа внутри серой подписи на макете.
InlineSpan rgNote(String text) {
  final parts = text.split('**');
  return TextSpan(
    children: [
      for (var i = 0; i < parts.length; i++)
        TextSpan(
          text: parts[i],
          style: i.isOdd
              ? const TextStyle(fontWeight: rgW8, color: AppColors.ink)
              : null,
        ),
    ],
  );
}

/// Два главных числа рядом, одной высоты.
class RgHeroes extends StatelessWidget {
  const RgHeroes({super.key, required this.children, this.height = 148});

  final List<Widget> children;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpace.g4),
            Expanded(child: children[i]),
          ],
        ],
      ),
    );
  }
}

/// Второе число: подпись 13/600 серым, значение 19/800.
class RgStat extends StatelessWidget {
  const RgStat({
    super.key,
    required this.label,
    required this.value,
    this.color = AppColors.ink,
    this.tail,
    this.lead,
    this.size = 19,
    this.labelLines = 1,
    this.stackLead = false,
  });

  final String label;
  final String value;
  final Color color;

  /// Сколько строк можно занять подписи.
  final int labelLines;

  /// Значок изменения — под числом, а не за ним: узкая ячейка.
  final bool stackLead;

  /// Тихое слово после числа: «2 заказа».
  final String? tail;

  /// Значок после числа: изменение к прошлому периоду.
  final Widget? lead;
  final double size;

  @override
  Widget build(BuildContext context) {
    final number = RgNum(
      value,
      size: size,
      weight: rgW8,
      color: color,
      lh: size + 5,
      right: false,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        RgText(
          label,
          size: 13,
          weight: rgW6,
          color: AppColors.ink3,
          lh: 17,
          maxLines: labelLines,
        ),
        const SizedBox(height: 2),
        if (stackLead && lead != null) ...[
          number,
          lead!,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(child: number),
              if (tail != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: RgText(
                    tail!,
                    size: 13,
                    weight: rgW6,
                    color: AppColors.ink3,
                  ),
                ),
              ],
              if (lead != null) ...[const SizedBox(width: 6), lead!],
            ],
          ),
      ],
    );
  }
}

/// Вторые числа одной строкой, в своей карточке.
class RgStats extends StatelessWidget {
  const RgStats({super.key, required this.children, this.flex});

  final List<Widget> children;

  /// Доли ширины ячеек ×100; null — поровну.
  final List<int>? flex;

  @override
  Widget build(BuildContext context) {
    return RgCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpace.g5),
            Expanded(flex: flex?[i] ?? 100, child: children[i]),
          ],
        ],
      ),
    );
  }
}

/// Шаг равенства: знак перед ним и число.
class RgStep {
  const RgStep(this.label, this.value, {this.op, this.color = AppColors.ink});

  final String label;
  final String value;
  final String? op;
  final Color color;
}

/// Равенство строкой: «выручка − в долг + погашено − возвраты = получено».
class RgBridge extends StatelessWidget {
  const RgBridge({
    super.key,
    required this.steps,
    this.title,
    this.tail,
    this.tailFlex = 100,
    this.fit = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
  });

  /// Ширина шага — по длине его подписи, подпись при нехватке места в две
  /// строки: на макете шаги стоят своей шириной, а не поровну.
  final bool fit;
  final int tailFlex;

  final List<RgStep> steps;

  /// Число рядом с равенством, но не его часть: стоит за волоском.
  final Widget? tail;

  /// Слово перед равенством: «Касса».
  final String? title;
  final EdgeInsetsGeometry padding;

  static TextStyle get _labelStyle => rgStyle(13, rgW6, lh: 17);
  static TextStyle get _valueStyle => rgStyle(19, rgW8, lh: 24);
  static TextStyle get _opStyle =>
      rgStyle(22, rgW6, color: AppColors.ink3, lh: 26);

  /// Ширина ячейки [fit]: число целиком, подпись — в одну строку, а когда
  /// ряду тесно ([tight]) — в две. Раньше ширину делили по числу букв
  /// подписи, и на экране 1024 короткой подписи с длинным числом («Получено
  /// денег 11930.00 m») доставалось меньше, чем нужно числу: оно ужималось
  /// вдвое мельче соседних.
  static double _need(
    BuildContext context,
    String label,
    String value, {
    required bool tight,
  }) {
    final v = RgFlow._width(context, value, _valueStyle);
    var l = RgFlow._width(context, label, _labelStyle);
    if (tight) {
      // Две строки: лучший перенос по словам — тот, где длинная из двух
      // строк короче всего.
      final words = label.split(' ');
      var best = l;
      for (var cut = 1; cut < words.length; cut++) {
        final a = RgFlow._width(
          context,
          words.sublist(0, cut).join(' '),
          _labelStyle,
        );
        final b = RgFlow._width(
          context,
          words.sublist(cut).join(' '),
          _labelStyle,
        );
        final longer = a > b ? a : b;
        if (longer < best) best = longer;
      }
      l = best;
    }
    return (v > l ? v : l) + 2;
  }

  @override
  Widget build(BuildContext context) {
    if (!fit) return RgCard(padding: padding, child: _row(context, null));
    return RgCard(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, box) => _row(context, box.maxWidth),
      ),
    );
  }

  Widget _row(BuildContext context, double? width) {
    final t = tail;
    // Что [fit] знает про ячейку за чертой: её подпись и число.
    final tailStat = t is RgStat ? t : null;
    var flex = <int>[for (final _ in steps) 100];
    var tailF = tailFlex;
    // Поля ячейки и просвет у знака; совсем тесно — вдвое уже.
    var pad = 6.0;
    var opPad = 4.0;
    if (fit && width != null) {
      var fixed = title == null
          ? 0.0
          : RgFlow._width(context, title!, rgStyle(15, rgW8)) + AppSpace.g6;
      for (final s in steps) {
        fixed += 12;
        if (s.op != null) {
          fixed += 8 + RgFlow._width(context, s.op!, _opStyle);
        }
      }
      if (t != null) fixed += 21 + 12;
      List<double> needs(bool tight) => [
        for (final s in steps) _need(context, s.label, s.value, tight: tight),
        if (tailStat != null)
          _need(context, tailStat.label, tailStat.value, tight: tight),
      ];
      var n = needs(false);
      if (n.fold<double>(fixed, (a, b) => a + b) > width) {
        n = needs(true);
        if (n.fold<double>(fixed, (a, b) => a + b) > width) {
          pad = 3;
          opPad = 2;
        }
      }
      flex = [for (var i = 0; i < steps.length; i++) n[i].ceil()];
      if (tailStat != null) {
        tailF = n.last.ceil();
      } else if (t != null) {
        // Чужая ячейка: её долю задал тот, кто её поставил (в десятых
        // буквы подписи) — переводим в те же единицы, пиксели.
        tailF = (tailFlex * 0.72).ceil();
      }
    }
    return Row(
      children: [
        if (title != null) ...[
          RgText(title!, weight: rgW8),
          const SizedBox(width: AppSpace.g6),
        ],
        for (var i = 0; i < steps.length; i++) ...[
          if (steps[i].op != null)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: opPad),
              child: Text(steps[i].op!, style: _opStyle),
            ),
          Expanded(
            flex: flex[i],
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: RgStat(
                label: steps[i].label,
                value: steps[i].value,
                color: steps[i].color,
                labelLines: fit ? 2 : 1,
              ),
            ),
          ),
        ],
        if (t != null) ...[
          Container(
            width: 1,
            height: 40,
            margin: EdgeInsets.symmetric(horizontal: pad < 6 ? 6 : 10),
            color: AppColors.hair,
          ),
          Expanded(
            flex: tailF,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: t,
            ),
          ),
        ],
      ],
    );
  }
}

/// Числа в ряд, как полоса «Касса» и строка «из чего сложилась прибыль»:
/// подпись 13/600 серым, число 18/800; у равенства перед числом знак, а
/// число, которое в равенство не входит, стоит за чертой ([tail]).
///
/// Ячейки стоят своей шириной, ряд растянут на всю ширину. Не входит в одну
/// строку — становится в две ([twoRows]; null — решает сама по ширине).
class RgFlow extends StatelessWidget {
  const RgFlow({
    super.key,
    required this.steps,
    this.title,
    this.tail,
    this.twoRows,
    this.split,
    this.numberSize = 18,
    this.gap = AppSpace.g6,
    this.dividerKey,
  });

  final List<RgStep> steps;
  final String? title;
  final RgStep? tail;
  final bool? twoRows;

  /// Сколько шагов в первой строке, когда строк две; null — половина.
  final int? split;
  final double numberSize;

  /// Просвет между числом и знаком.
  final double gap;
  final Key? dividerKey;

  /// Поля карточки, в которой обычно стоит ряд.
  static const cardPad = 20.0;

  static double _width(BuildContext context, String text, TextStyle style) {
    final p = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = p.width;
    p.dispose();
    return w;
  }

  static double _cellWidth(BuildContext context, RgStep s, double size) {
    final label = _width(context, s.label, rgStyle(13, rgW6, lh: 17));
    final value = _width(context, s.value, rgStyle(size, rgW8, lh: size + 4));
    return label > value ? label : value;
  }

  /// Входит ли ряд в одну строку шириной [width] без обрезанных подписей.
  static bool fits(
    BuildContext context,
    double width, {
    String? title,
    required List<RgStep> steps,
    RgStep? tail,
    double numberSize = 18,
    double gap = AppSpace.g6,
  }) {
    var need = title == null ? -gap : _width(context, title, rgStyle(15, rgW8));
    for (final s in steps) {
      need += gap + _cellWidth(context, s, numberSize);
      if (s.op != null) {
        need += gap + _width(context, s.op!, rgStyle(20, rgW6, lh: 24));
      }
    }
    if (tail != null) {
      need += 1 + 2 * gap + _cellWidth(context, tail, numberSize);
    }
    return need <= width;
  }

  /// Ячейка шириной по своему тексту; тесно — ужимаются все в равной доле,
  /// а не длинная подпись одна.
  Widget _cell(BuildContext context, RgStep s) {
    return Flexible(
      flex: _cellWidth(context, s, numberSize).ceil().clamp(1, 100000),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RgText(
            s.label,
            size: 13,
            weight: rgW6,
            color: AppColors.ink3,
            lh: 17,
          ),
          const SizedBox(height: 1),
          RgNum(
            s.value,
            size: numberSize,
            weight: rgW8,
            color: s.color,
            lh: numberSize + 4,
            right: false,
          ),
        ],
      ),
    );
  }

  /// Шаги одной строки: знак, затем подпись с числом.
  List<Widget> _line(
    BuildContext context,
    Iterable<RgStep> part, {
    required bool lead,
  }) {
    final out = <Widget>[];
    for (final s in part) {
      if (out.isNotEmpty || lead) out.add(SizedBox(width: gap));
      if (s.op != null) {
        out
          ..add(
            Text(
              s.op!,
              style: rgStyle(20, rgW6, color: AppColors.ink3, lh: 24),
            ),
          )
          ..add(SizedBox(width: gap));
      }
      out.add(_cell(context, s));
    }
    return out;
  }

  List<Widget> _tail(BuildContext context) {
    final t = tail;
    if (t == null) return const [];
    return [
      Container(
        key: dividerKey,
        width: 1,
        height: 36,
        margin: EdgeInsets.symmetric(horizontal: gap),
        color: AppColors.hair,
      ),
      _cell(context, t),
    ];
  }

  Widget _build(BuildContext context, bool two) {
    final name = title == null ? null : RgText(title!, weight: rgW8);
    if (!two) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ?name,
          ..._line(context, steps, lead: name != null),
          ..._tail(context),
        ],
      );
    }
    final first = (split ?? (steps.length + 1) ~/ 2).clamp(1, steps.length);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            ?name,
            ..._line(context, steps.take(first), lead: name != null),
          ],
        ),
        const SizedBox(height: AppSpace.g3),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            ..._line(context, steps.skip(first), lead: false),
            ..._tail(context),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final two = twoRows;
    if (two != null) return _build(context, two);
    return LayoutBuilder(
      builder: (context, box) => _build(
        context,
        !fits(
          context,
          box.maxWidth,
          title: title,
          steps: steps,
          tail: tail,
          numberSize: numberSize,
          gap: gap,
        ),
      ),
    );
  }
}

/// Полоса доли.
class RgBar extends StatelessWidget {
  const RgBar({
    super.key,
    required this.share,
    this.color = AppColors.time,
    this.height = 12,
  });

  /// 0…1.
  final double share;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(height / 2);
    final f = share.isNaN ? 0.0 : share.clamp(0.0, 1.0);
    return Container(
      height: height,
      decoration: BoxDecoration(color: AppColors.soft2, borderRadius: r),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: f,
        child: Container(
          constraints: BoxConstraints(minWidth: f > 0 ? height : 0),
          decoration: BoxDecoration(color: color, borderRadius: r),
        ),
      ),
    );
  }
}

/// Заголовок внутри карточки: название 16/800 и тихая подпись.
class RgHead extends StatelessWidget {
  const RgHead({
    super.key,
    required this.title,
    this.sub,
    this.trailing,
    this.subRight = false,
  });

  final String title;
  final String? sub;
  final Widget? trailing;

  /// Подпись у правого края, а не сразу за названием.
  final bool subRight;

  @override
  Widget build(BuildContext context) {
    final s = sub == null
        ? null
        : RgText(sub!, size: 13, weight: rgW6, color: AppColors.ink3);
    final name = RgText(title, size: 16, weight: rgW8, lh: 20);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (s != null && subRight) ...[
          // Название — своей ширины, подпись — всё остальное, у правого
          // края.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: name,
          ),
          const SizedBox(width: AppSpace.g4),
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: s),
          ),
        ] else
          Expanded(
            child: s == null
                ? name
                : Row(
                    children: [
                      Flexible(child: name),
                      const SizedBox(width: AppSpace.g4),
                      Flexible(child: s),
                    ],
                  ),
          ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpace.g4),
          trailing!,
        ],
      ],
    );
  }
}

/// Одна таблетка [RgPills].
class RgPill<T> {
  const RgPill(this.value, this.label, {this.count});

  final T value;
  final String label;
  final String? count;
}

/// Ряд таблеток в одну строку. Что не вошло по ширине — уходит в последнюю
/// таблетку-список; туда же сразу кладётся [extra] — то, чему в ряду места
/// нет по замыслу. Выбранное из списка — таблетка чёрная и названа им.
class RgPills<T> extends StatelessWidget {
  const RgPills({
    super.key,
    required this.pills,
    required this.value,
    required this.onChanged,
    this.extra = const [],
    this.moreLabel,
    this.height = 44,
    this.padding = 16,
    this.gap = 6,
    this.flat = false,
    this.moreKey,
  });

  final List<RgPill<T>> pills;
  final List<RgPill<T>> extra;
  final T value;
  final ValueChanged<T> onChanged;

  /// Подпись таблетки-списка; null — «Ещё».
  final String? moreLabel;
  final double height;
  final double padding;
  final double gap;

  /// Невыбранные — без подложки: вкладки внутри карточки.
  final bool flat;
  final Key? moreKey;

  double _width(BuildContext context, String label, String? count) {
    final style = rgStyle(height >= 48 ? 15 : 14, rgW8);
    final p = TextPainter(
      text: TextSpan(
        text: count == null ? label : '$label $count',
        style: style,
      ),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final w = p.width;
    p.dispose();
    return w + padding * 2 + (count == null ? 2 : 6);
  }

  Future<void> _open(BuildContext anchor, List<RgPill<T>> items) async {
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
        for (var i = 0; i < items.length; i++)
          PopupMenuItem<int>(
            value: i,
            height: AppLayout.control,
            child: Text(
              items[i].label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: rgStyle(15, items[i].value == value ? rgW8 : rgW7),
            ),
          ),
      ],
    );
    if (picked != null) onChanged(items[picked].value);
  }

  Widget _pill(RgPill<T> p) => GlassPill(
    label: p.label,
    count: p.count,
    selected: p.value == value,
    tone: flat ? GlassPillTone.flat : GlassPillTone.glass,
    height: height,
    horizontalPadding: padding,
    blur: false,
    onPressed: () => onChanged(p.value),
  );

  @override
  Widget build(BuildContext context) {
    final more = moreLabel ?? l10nOf(context).glassMore;
    return LayoutBuilder(
      builder: (context, box) {
        final widths = [
          for (final p in pills) _width(context, p.label, p.count),
        ];
        var shown = pills.length;
        final all =
            widths.fold<double>(0, (a, b) => a + b) +
            gap * (pills.isEmpty ? 0 : pills.length - 1);
        final needMore = extra.isNotEmpty;
        double moreWidth(int from) {
          final hidden = [...pills.sublist(from), ...extra];
          final sel = hidden.where((p) => p.value == value).firstOrNull;
          return _width(context, sel?.label ?? more, null);
        }

        if (box.maxWidth.isFinite &&
            all + (needMore ? gap + moreWidth(pills.length) : 0) >
                box.maxWidth) {
          shown = 0;
          var used = 0.0;
          for (var i = 0; i < pills.length; i++) {
            final next = used + (i > 0 ? gap : 0) + widths[i];
            if (next + gap + moreWidth(i + 1) > box.maxWidth) break;
            used = next;
            shown = i + 1;
          }
        }
        final hidden = [...pills.sublist(shown), ...extra];
        final sel = hidden.where((p) => p.value == value).firstOrNull;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < shown; i++) ...[
              if (i > 0) SizedBox(width: gap),
              _pill(pills[i]),
            ],
            if (hidden.isNotEmpty) ...[
              if (shown > 0) SizedBox(width: gap),
              () {
                final pill = Builder(
                  builder: (anchor) => GlassPill(
                    key: moreKey,
                    label: sel?.label ?? more,
                    selected: sel != null,
                    tone: flat ? GlassPillTone.flat : GlassPillTone.glass,
                    height: height,
                    horizontalPadding: padding,
                    blur: false,
                    onPressed: () => _open(anchor, hidden),
                  ),
                );
                return box.maxWidth.isFinite ? Flexible(child: pill) : pill;
              }(),
            ],
          ],
        );
      },
    );
  }
}

/// Вариант выбора в [RgPick].
class RgPickOption<T> {
  const RgPickOption(this.value, this.label, {this.caption});

  final T value;
  final String label;

  /// Тихая строка под названием: роль сотрудника.
  final String? caption;
}

/// Список вариантов под таблеткой-фильтром.
Future<T?> rgPickMenu<T>(
  BuildContext anchor,
  List<RgPickOption<T>> options,
  T selected,
) {
  final box = anchor.findRenderObject()! as RenderBox;
  final overlay = Overlay.of(anchor).context.findRenderObject()! as RenderBox;
  final origin = box.localToGlobal(
    Offset(0, box.size.height + 6),
    ancestor: overlay,
  );
  return showMenu<T>(
    context: anchor,
    position: RelativeRect.fromRect(
      origin & box.size,
      Offset.zero & overlay.size,
    ),
    constraints: BoxConstraints(minWidth: box.size.width.clamp(200, 420)),
    items: [
      for (final o in options)
        PopupMenuItem<T>(
          value: o.value,
          height: AppLayout.control,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              RgText(
                o.label,
                weight: o.value == selected ? rgW8 : rgW7,
                lh: 19,
              ),
              if (o.caption != null)
                RgText(
                  o.caption!,
                  size: 13,
                  weight: rgW6,
                  color: AppColors.ink3,
                  lh: 16,
                ),
            ],
          ),
        ),
    ],
  );
}

/// Фильтр-таблетка: касание открывает список значений.
///
/// С [label] — поле в две строки («Сотрудник / Все сотрудники», 56 px),
/// без него — таблетка 40 px со стрелкой («Категория: все»).
class RgPick<T> extends StatelessWidget {
  const RgPick({
    super.key,
    this.label,
    required this.value,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String? label;

  /// Что написано на таблетке сейчас.
  final String value;
  final List<RgPickOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  Future<void> _open(BuildContext context) async {
    final picked = await rgPickMenu<T>(context, options, selected);
    if (picked != null) onSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    if (label == null) {
      return GlassPill(
        label: value,
        icon: Icons.expand_more,
        height: 40,
        horizontalPadding: 16,
        blur: false,
        onPressed: () => _open(context),
      );
    }
    return Semantics(
      button: true,
      child: GlassSurface(
        blur: false,
        radius: AppRadius.tile,
        height: 56,
        padding: const EdgeInsets.only(left: 18, right: 16),
        onTap: () => _open(context),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RgText(
                    label!,
                    size: 13,
                    weight: rgW6,
                    color: AppColors.ink3,
                    lh: 16,
                  ),
                  RgText(value, lh: 19),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.g4),
            const GlassGlyph.of(
              Icons.expand_more,
              size: 20,
              color: AppColors.ink3,
            ),
          ],
        ),
      ),
    );
  }
}

/// Столбец [RgTable].
class RgCol {
  const RgCol(
    this.label, {
    this.width,
    this.right = false,
    this.flex = 1,
    this.strong = false,
  });

  final String label;

  /// Подпись — название таблицы («Кассиры»): 15/800 чёрным.
  final bool strong;

  /// Ширина в px; null — столбец тянется.
  final double? width;
  final bool right;
  final int flex;
}

/// Строка [RgTable]: ячейки по столбцам и то, что бывает у строки.
class RgRow {
  const RgRow(this.cells, {this.onTap, this.key, this.selected = false});

  final List<Widget?> cells;
  final VoidCallback? onTap;
  final Key? key;

  /// Выбранная строка: мягкая подложка в чёрной рамке, как на макете
  /// «Зарплаты».
  final bool selected;
}

/// Таблица отчёта, как на макете: подписи столбцов 13/700 серым, строки
/// одной высоты с волоском между ними, итог под чертой, внизу — сколько
/// строк видно и стрелки.
///
/// С [fill] таблица занимает всю высоту, что ей дали (карточка, которая
/// тянется до низа экрана), и листается внутри. Без него — стоит во весь
/// рост, листается отчёт.
class RgTable extends StatefulWidget {
  const RgTable({
    super.key,
    required this.columns,
    required this.rows,
    this.total,
    this.rowHeight = 46,
    this.headHeight = 24,
    this.gap = 10,
    this.fill = true,
    this.empty,
    this.minFlexWidth = 120,
    this.totalHeight = 46,
    this.rowPad = 6,
    this.softTotal = false,
    this.headLines = 2,
  });

  final List<RgCol> columns;
  final List<RgRow> rows;
  final List<Widget?>? total;
  final double rowHeight;
  final double headHeight;
  final double gap;
  final bool fill;
  final String? empty;

  /// Наименьшая ширина тянущегося столбца: уже — таблица листается вбок.
  final double minFlexWidth;
  final double totalHeight;
  final double rowPad;

  /// Итог плашкой (как у «Сотрудников»), а не под чертой.
  final bool softTotal;

  /// Во сколько строк может стоять подпись столбца.
  final int headLines;

  @override
  State<RgTable> createState() => _RgTableState();
}

class _RgTableState extends State<RgTable> {
  final _scroll = ScrollController();
  final _side = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    _side.dispose();
    super.dispose();
  }

  double get _minWidth {
    var w = widget.rowPad * 2 + widget.gap * (widget.columns.length - 1);
    for (final c in widget.columns) {
      w += c.width ?? widget.minFlexWidth * c.flex;
    }
    return w;
  }

  /// Таблица листается вбок: первый столбец стоит на месте.
  bool _pin = false;

  Widget _line(
    List<Widget?> cells, {
    bool head = false,
    Color fill = AppColors.solid,
  }) {
    final cross = head ? CrossAxisAlignment.end : CrossAxisAlignment.center;
    Widget cell(int i) =>
        _cell(widget.columns[i], i < cells.length ? cells[i] : null);
    if (!_pin) {
      return Row(
        crossAxisAlignment: cross,
        children: [
          for (var i = 0; i < widget.columns.length; i++) ...[
            if (i > 0) SizedBox(width: widget.gap),
            cell(i),
          ],
        ],
      );
    }
    // Ряд собран справа налево, чтобы первый столбец рисовался последним —
    // поверх уезжающих под него. Он едет вместе с прокруткой и потому
    // стоит на месте.
    Widget ltr(Widget w) =>
        Directionality(textDirection: TextDirection.ltr, child: w);
    return Row(
      textDirection: TextDirection.rtl,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = widget.columns.length - 1; i >= 1; i--) ...[
          ltr(
            Align(
              alignment: head ? Alignment.bottomCenter : Alignment.center,
              child: cell(i),
            ),
          ),
          SizedBox(width: widget.gap),
        ],
        Expanded(
          flex: widget.columns.first.width == null
              ? widget.columns.first.flex
              : 0,
          child: ltr(
            AnimatedBuilder(
              animation: _side,
              builder: (context, child) => Transform.translate(
                offset: Offset(
                  _side.hasClients && _side.offset > 0 ? _side.offset : 0,
                  0,
                ),
                child: child,
              ),
              child: ColoredBox(
                key: const ValueKey('rg-pinned'),
                // Того же цвета, что строка под ним: у итога-плашки — её.
                color: fill,
                // Подпись первого столбца — на одной линии с остальными
                // (они стоят по середине высоты шапки).
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: widget.columns.first.width,
                    child: cells.isEmpty ? null : cells.first,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// На сколько ужаты жёсткие столбцы: экрану 1138 не хватает десятка
  /// пикселей, и листать из-за них таблицу вбок незачем.
  double _scale = 1;

  Widget _cell(RgCol c, Widget? child) {
    final aligned = Align(
      alignment: c.right ? Alignment.centerRight : Alignment.centerLeft,
      child: child ?? const SizedBox.shrink(),
    );
    if (c.width != null) {
      return SizedBox(width: c.width! * _scale, child: aligned);
    }
    // Таблица листается вбок: её ширина — ровно сумма наименьших ширин, и
    // тянущийся столбец (кроме первого, он стоит на месте) занимает свою.
    if (_pin) {
      return SizedBox(width: widget.minFlexWidth * c.flex, child: aligned);
    }
    return Expanded(flex: c.flex, child: aligned);
  }

  Widget _row(int i) {
    final r = widget.rows[i];
    final last = i == widget.rows.length - 1;
    Widget line = Container(
      key: r.key,
      height: widget.rowHeight,
      padding: EdgeInsets.symmetric(horizontal: widget.rowPad),
      decoration: r.selected
          ? BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(AppRadius.inner),
            )
          : BoxDecoration(
              border: last
                  ? null
                  : const Border(bottom: BorderSide(color: AppColors.hair)),
            ),
      // Рамка — поверх строки, чтобы не сдвигать ячейки.
      foregroundDecoration: r.selected
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.inner),
              border: Border.all(color: AppColors.selected, width: 2),
            )
          : null,
      child: _line(r.cells),
    );
    if (r.onTap != null) {
      line = InkWell(
        onTap: r.onTap,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        child: line,
      );
    }
    return line;
  }

  void _page(int dir) {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    final step = (p.viewportDimension - widget.rowHeight).clamp(
      widget.rowHeight,
      double.infinity,
    );
    _scroll.animateTo(
      (p.pixels + dir * step).clamp(0.0, p.maxScrollExtent),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    if (widget.rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        child: RgText(
          widget.empty ?? l10n.rpNoData,
          size: 14,
          weight: rgW6,
          color: AppColors.ink3,
          maxLines: 3,
        ),
      );
    }
    Widget head() => Container(
      height: widget.headHeight,
      padding: EdgeInsets.symmetric(horizontal: widget.rowPad),
      child: _line([
        for (final c in widget.columns)
          Text(
            c.label,
            maxLines: widget.headLines,
            overflow: TextOverflow.ellipsis,
            textAlign: c.right ? TextAlign.right : TextAlign.left,
            style: c.strong
                ? rgStyle(15, rgW8, lh: 17)
                : rgStyle(13, rgW7, color: AppColors.ink3, lh: 15),
          ),
      ], head: true),
    );
    Widget? total() => widget.total == null
        ? null
        : Container(
            height: widget.totalHeight,
            padding: EdgeInsets.symmetric(horizontal: widget.rowPad),
            decoration: widget.softTotal
                ? BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                  )
                : const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: AppColors.soft2, width: 2),
                    ),
                  ),
            child: _line(
              widget.total!,
              fill: widget.softTotal ? AppColors.soft : AppColors.solid,
            ),
          );

    // [sideways] — ширина, на которую таблица листается вбок; null — она
    // входит целиком. Вбок едут шапка, строки и итог; подвал со стрелками
    // стоит под ними на месте, чтобы его было видно при любой прокрутке.
    Widget table(double? height, {double? sideways}) {
      Widget wide(Widget grid) {
        if (sideways == null) return grid;
        return Scrollbar(
          key: const ValueKey('rg-table-sidebar'),
          controller: _side,
          // Полоса видна всегда: по ней понятно, что справа есть ещё столбцы.
          thumbVisibility: true,
          thickness: 6,
          radius: const Radius.circular(3),
          child: SingleChildScrollView(
            key: const ValueKey('rg-table-sideways'),
            controller: _side,
            scrollDirection: Axis.horizontal,
            // Место под полосу, чтобы она не лежала на последней строке.
            padding: const EdgeInsets.only(bottom: 10),
            child: SizedBox(width: sideways, child: grid),
          ),
        );
      }

      if (!widget.fill || height == null) {
        return wide(
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              head(),
              for (var i = 0; i < widget.rows.length; i++) _row(i),
              ?total(),
            ],
          ),
        );
      }
      return SizedBox(
        height: height,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: wide(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    head(),
                    Expanded(
                      child: ListView.builder(
                        controller: _scroll,
                        padding: EdgeInsets.zero,
                        itemExtent: widget.rowHeight,
                        itemCount: widget.rows.length,
                        itemBuilder: (context, i) => _row(i),
                      ),
                    ),
                    ?total(),
                  ],
                ),
              ),
            ),
            RgMore(
              controller: _scroll,
              total: widget.rows.length,
              rowHeight: widget.rowHeight,
              onUp: () => _page(-1),
              onDown: () => _page(1),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final h = box.maxHeight.isFinite ? box.maxHeight : null;
        final need = _minWidth;
        _scale = 1;
        _pin = false;
        if (box.maxWidth.isFinite && box.maxWidth < need) {
          var fixed = 0.0;
          for (final c in widget.columns) {
            fixed += c.width ?? 0;
          }
          final scale = fixed <= 0
              ? 0.0
              : (box.maxWidth - (need - fixed)) / fixed;
          if (scale >= 0.74) {
            _scale = scale;
            _pin = false;
            return table(h);
          }
          _pin = widget.columns.first.width == null;
          // Столбцам тесно: таблица листается вбок, суммы не ужимаются.
          return table(h, sideways: need);
        }
        return table(h);
      },
    );
  }
}

/// Подвал листаемого списка: «Показаны N из M · остальные листаются» и
/// стрелки. Когда всё входит, подвала нет.
class RgMore extends StatefulWidget {
  const RgMore({
    super.key,
    required this.controller,
    required this.total,
    required this.rowHeight,
    required this.onUp,
    required this.onDown,
  });

  final ScrollController controller;
  final int total;
  final double rowHeight;
  final VoidCallback onUp;
  final VoidCallback onDown;

  @override
  State<RgMore> createState() => _RgMoreState();
}

class _RgMoreState extends State<RgMore> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => _changed());
  }

  @override
  void didUpdateWidget(RgMore old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _changed());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  int _shown = 0;
  bool _up = false;
  bool _down = false;

  void _changed() {
    if (!mounted || !widget.controller.hasClients) return;
    final p = widget.controller.position;
    if (!p.hasContentDimensions) return;
    final shown = (p.viewportDimension / widget.rowHeight).floor().clamp(
      0,
      widget.total,
    );
    final up = p.pixels > 0.5;
    final down = p.pixels < p.maxScrollExtent - 0.5;
    if (shown == _shown && up == _up && down == _down) return;
    setState(() {
      _shown = shown;
      _up = up;
      _down = down;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    if (_shown >= widget.total) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            Expanded(
              child: RgText(
                l10n.repGlassShown(_shown, widget.total),
                size: 13,
                weight: rgW6,
                color: AppColors.ink3,
              ),
            ),
            GlassIconButton(
              icon: Icons.keyboard_arrow_up,
              tooltip: l10n.repGlassScrollUp,
              size: 44,
              blur: false,
              onPressed: _up ? widget.onUp : null,
            ),
            const SizedBox(width: 8),
            GlassIconButton(
              icon: Icons.keyboard_arrow_down,
              tooltip: l10n.repGlassScrollDown,
              size: 44,
              blur: false,
              onPressed: _down ? widget.onDown : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Строка полосы доли, как на макете «Продаж»: название 15/700 серым,
/// полоса 22 px, тихое число (сколько заказов), сумма 16/800 и доля.
class RgBarRow extends StatelessWidget {
  const RgBarRow({
    super.key,
    required this.label,
    required this.share,
    required this.value,
    this.color = AppColors.time,
    this.sub,
    this.pct,
    this.height = 48,
    this.onTap,
  });

  final String label;

  /// Длина полосы, 0…1 — от самой длинной в списке.
  final double share;
  final String value;
  final Color color;
  final String? sub;
  final String? pct;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = LayoutBuilder(
      builder: (context, box) {
        // На узкой карточке подпись и числа теснее, полоса остаётся.
        final tight = box.maxWidth < 620;
        return SizedBox(
          height: height,
          child: Row(
            children: [
              SizedBox(
                width: tight ? 104 : 120,
                // Название в две строки: «Говядина вырезка» и «Говядина
                // лопатка» в одну строку этой ширины неразличимы. Что не
                // вошло и в две — целиком в подсказке: по касанию, а где
                // строка сама нажимается — по долгому.
                child: Tooltip(
                  message: label,
                  triggerMode: onTap == null
                      ? TooltipTriggerMode.tap
                      : TooltipTriggerMode.longPress,
                  child: RgText(
                    label,
                    color: AppColors.ink2,
                    maxLines: height >= 40 ? 2 : 1,
                    lh: 18,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: RgBar(share: share, color: color, height: 22),
              ),
              if (sub != null) ...[
                SizedBox(width: tight ? 8 : 14),
                SizedBox(
                  width: tight ? 76 : 96,
                  child: RgNum(
                    sub!,
                    size: 13,
                    weight: rgW6,
                    color: AppColors.ink3,
                  ),
                ),
              ],
              SizedBox(width: tight ? 8 : 14),
              SizedBox(
                width: tight ? 92 : 104,
                child: RgNum(value, size: 16, weight: rgW8),
              ),
              if (pct != null) ...[
                SizedBox(width: tight ? 6 : 14),
                SizedBox(
                  width: tight ? 36 : 44,
                  child: RgNum(
                    pct!,
                    size: 13,
                    weight: rgW6,
                    color: AppColors.ink3,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.chip),
      child: row,
    );
  }
}

/// Один столбик [RgColumns].
class RgColumn {
  const RgColumn(this.label, this.value, {this.text});

  final String label;
  final double value;

  /// Число над столбиком.
  final String? text;
}

/// Столбики во всю высоту карточки, как на макете «Продажи · по часам»:
/// число над столбиком, самый высокий — чёрный, под волоском подписи.
class RgColumns extends StatelessWidget {
  const RgColumns({super.key, required this.data, this.empty});

  final List<RgColumn> data;
  final String? empty;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty || data.every((c) => c.value <= 0)) {
      return Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: RgText(
            empty ?? l10nOf(context).rpNoData,
            size: 14,
            weight: rgW6,
            color: AppColors.ink3,
            maxLines: 3,
          ),
        ),
      );
    }
    var peakAt = 0;
    for (var i = 1; i < data.length; i++) {
      if (data[i].value > data[peakAt].value) peakAt = i;
    }
    final peak = data[peakAt].value;
    return LayoutBuilder(
      builder: (context, box) {
        final cell = box.maxWidth / data.length;
        final barW = (cell * 0.56).clamp(6.0, 40.0);
        // Числа над всеми столбиками, пока им хватает ширины; теснее —
        // только над самым высоким. Подписи тогда через одну или реже.
        var widestValue = 0;
        var widestLabel = 0;
        for (final c in data) {
          final t = c.text?.length ?? 0;
          if (t > widestValue) widestValue = t;
          for (final part in c.label.split('\n')) {
            if (part.length > widestLabel) widestLabel = part.length;
          }
        }
        final allValues = cell >= widestValue * 9.5 + 8;
        final lines = data.any((c) => c.label.contains('\n')) ? 2 : 1;
        final every = ((widestLabel * 8.5 + 10) / cell).ceil().clamp(1, 1000);
        Widget over(Widget child) => SizedBox(
          width: cell,
          child: OverflowBox(
            minWidth: 0,
            maxWidth: double.infinity,
            minHeight: 0,
            maxHeight: double.infinity,
            child: child,
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, area) {
                  const labelH = 23.0;
                  final room = (area.maxHeight - labelH).clamp(4.0, 4000.0);
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < data.length; i++)
                        SizedBox(
                          width: cell,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SizedBox(
                                height: labelH,
                                child:
                                    (allValues || i == peakAt) &&
                                        data[i].text != null &&
                                        data[i].value > 0
                                    ? over(
                                        Text(
                                          data[i].text!,
                                          maxLines: 1,
                                          softWrap: false,
                                          style: rgStyle(
                                            14,
                                            i == peakAt ? rgW8 : rgW7,
                                            color: i == peakAt
                                                ? AppColors.ink
                                                : AppColors.ink2,
                                            lh: 18,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                              Container(
                                width: barW,
                                height: data[i].value <= 0
                                    ? 0
                                    : (room * data[i].value / peak).clamp(
                                        4.0,
                                        room,
                                      ),
                                decoration: BoxDecoration(
                                  color: i == peakAt
                                      ? AppColors.selected
                                      : AppColors.time.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(barW < 20 ? 4 : 10),
                                    bottom: const Radius.circular(4),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Container(height: 1, color: AppColors.hair),
            const SizedBox(height: 8),
            SizedBox(
              height: 17.0 * lines,
              child: Row(
                children: [
                  for (var i = 0; i < data.length; i++)
                    SizedBox(
                      width: cell,
                      child: i % every == 0
                          ? over(
                              Text(
                                data[i].label,
                                maxLines: lines,
                                softWrap: false,
                                textAlign: TextAlign.center,
                                style: rgStyle(
                                  13,
                                  rgW6,
                                  color: AppColors.ink3,
                                  lh: 17,
                                ),
                              ),
                            )
                          : null,
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Сегмент макета: одна стеклянная таблетка, внутри — варианты без подложки,
/// выбранный чёрный («Сегодня / Неделя / Месяц», вкладки бухгалтерии).
class RgSegment<T> extends StatelessWidget {
  const RgSegment({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.extra = const [],
    this.moreKey,
    this.padding,
  });

  final List<RgPill<T>> items;
  final List<RgPill<T>> extra;
  final T value;
  final ValueChanged<T> onChanged;
  final Key? moreKey;

  /// Поля подписи варианта; null — 20, на узком экране 13.
  final double? padding;

  @override
  Widget build(BuildContext context) {
    final narrow = GlassLayout.of(context).narrow;
    return GlassSurface(
      blur: false,
      radius: AppRadius.pill,
      padding: const EdgeInsets.all(4),
      child: RgPills<T>(
        flat: true,
        height: 44,
        padding: narrow ? 13 : (padding ?? 20),
        gap: 4,
        value: value,
        onChanged: onChanged,
        pills: items,
        extra: extra,
        moreKey: moreKey,
      ),
    );
  }
}
