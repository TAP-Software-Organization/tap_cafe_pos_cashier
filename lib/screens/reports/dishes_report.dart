import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../providers/language_provider.dart';
import '../../services/reports_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import 'category_dishes_screen.dart';
import 'report_glass.dart';
import 'report_kit.dart';

/// «Блюда» — the cabinet's DishesReport: what sold, by category, with an ABC
/// class per dish.
class DishesReport extends StatelessWidget {
  const DishesReport({
    super.key,
    required this.api,
    required this.period,
    required this.reloadKey,
  });

  final ReportsApiService api;
  final ReportPeriod period;
  final Object reloadKey;

  @override
  Widget build(BuildContext context) {
    return ReportLoader(
      reloadKey: reloadKey,
      load: () => api.fetchPeriodReport('dishes', query: period.query),
      builder: (context, d) => _DishesBody(d, period),
    );
  }
}

const _palette = [
  AppColors.primary500,
  AppColors.info500,
  AppColors.feature500,
  AppColors.success600,
  AppColors.warning600,
  AppColors.error500,
  AppColors.slate500,
  AppColors.info800,
];

DsTone _abcTone(String? abc) => switch (abc) {
  'A' => DsTone.success,
  'B' => DsTone.warning,
  _ => DsTone.neutral,
};

class _DishesBody extends StatefulWidget {
  const _DishesBody(this.d, this.period);

  final ReportJson d;

  /// Carried through only to say, on the screen the arrow leads to, which
  /// days the figures there are for.
  final ReportPeriod period;

  @override
  State<_DishesBody> createState() => _DishesBodyState();
}

/// A folder as the report shows it: the categories inside it, added up.
class _Folder {
  _Folder(this.name);

  final String name;
  final rows = <ReportJson>[];

  double get revenue => rows.fold(0, (s, c) => s + c.n('revenue'));
  int get qty => rows.fold(0, (s, c) => s + c.i('qty'));
}

/// Какая категория открыта. Только ключ: строки и название берутся из
/// текущего ответа бокса при каждой перерисовке, чтобы после смены периода
/// или «Обновить» на экране и на листе были цифры этого периода, а не
/// снимок прежнего.
class _OpenCategory {
  const _OpenCategory({
    required this.id,
    required this.category,
    required this.folder,
  });

  final String? id;
  final String? category;
  final String? folder;

  /// Matched by the category's id where the box sends one. An older box
  /// sends only the name, and a dish whose category was deleted has
  /// neither — there the nameless rows are what the nameless row opens.
  bool holds(ReportJson r) => id != null
      ? r.s('categoryId') == id
      : (r.s('category') ?? '') == (category ?? '');
}

class _DishesBodyState extends State<_DishesBody> {
  /// The category the table is narrowed to; null for all of them.
  String? _category;

  /// «По категориям»: the folders of the menu, and under each the categories
  /// inside it. A category that sits in no folder stands on its own line, so
  /// a cafe that keeps no folders sees exactly the list it saw before.
  ///
  /// Everything is ordered by money, folders and loose categories together —
  /// the question the panel answers is what brings the most.
  List<RpBar> _categoryRows(
    BuildContext context,
    List<ReportJson> cats,
    List<ReportJson> all,
  ) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    String catName(ReportJson c) => c.s('category') == null
        ? l10n.rpNoCategory
        : c.name(lang, base: 'category');

    RpBar bar(ReportJson c, Color color, {String? folder}) => RpBar(
      label: catName(c),
      value: c.n('revenue'),
      sub: l10n.reportPieces(c.i('qty')),
      color: color,
      onOpen: () => _openCategory(context, c, all, folder: folder),
    );

    // Folders keep the place of whichever of their categories earned most,
    // and loose categories keep their own: the list the box sent is already
    // sorted by money, so walking it once puts everything in order.
    final folders = <String, _Folder>{};
    final order = <Object>[];
    for (final c in cats) {
      final key = c.s('folderId') ?? c.s('folder');
      if (key == null) {
        order.add(c);
        continue;
      }
      final f = folders.putIfAbsent(key, () {
        final made = _Folder(c.name(lang, base: 'folder'));
        order.add(made);
        return made;
      });
      f.rows.add(c);
    }

    var i = 0;
    Color next() => _palette[i++ % _palette.length];
    return [
      for (final row in order)
        if (row is _Folder)
          () {
            final color = next();
            return RpBar(
              label: row.name,
              value: row.revenue,
              sub: l10n.reportPieces(row.qty),
              color: color,
              children: [
                for (final c in row.rows) bar(c, color, folder: row.name),
              ],
            );
          }()
        else
          bar(row as ReportJson, next()),
    ];
  }

  void _openCategory(
    BuildContext context,
    ReportJson c,
    List<ReportJson> all, {
    String? folder,
  }) {
    // Категория открывается на месте отчёта, в той же рамке: список
    // отчётов, период и печать остаются под рукой (макет
    // GlassRepDishesCategory).
    setState(
      () => _opened = _OpenCategory(
        id: c.s('categoryId'),
        category: c.s('category'),
        folder: folder,
      ),
    );
  }

  _OpenCategory? _opened;

  /// Высота ряда «По категориям / ABC-анализ» на широком экране: заголовок
  /// и три строки категорий по 44 px.
  static const _topHeight = 200.0;

  final _catScroll = ScrollController();

  @override
  void dispose() {
    _catScroll.dispose();
    super.dispose();
  }

  /// Какие папки в «По категориям» развёрнуты, по названию.
  final _unfolded = <String>{};

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final d = widget.d;
    final totals = d.o('totals');
    final all = d.l('items');
    final cats = d.l('categories');
    List<ReportJson> abc(String k) =>
        all.where((r) => r.s('abc') == k).toList();
    String catName(ReportJson c) => c.s('category') == null
        ? l10n.rpNoCategory
        : c.name(lang, base: 'category');
    final items = _category == null
        ? all
        : all.where((r) => (r.s('category') ?? '') == _category).toList();

    final opened = _opened;
    if (opened != null) {
      final cat = cats.where(opened.holds).firstOrNull;
      if (cat == null) {
        // В новых данных этой категории нет — показываем отчёт целиком.
        _opened = null;
      } else {
        return CategoryDishesView(
          category: catName(cat),
          folder: opened.folder,
          items: all.where(opened.holds).toList(),
          periodLabel: widget.period.label,
          onBack: () => setState(() => _opened = null),
        );
      }
    }

    final picked = _category == null
        ? null
        : cats.where((c) => (c.s('category') ?? '') == _category).firstOrNull;
    final bars = _categoryRows(context, cats, all);
    final top = bars.fold<double>(0, (m, r) => r.value > m ? r.value : m);
    final abcMax = [
      for (final k in const ['A', 'B', 'C']) rpSum(abc(k), 'revenue'),
    ].fold<double>(0, (m, v) => v > m ? v : m);

    // Доля строки: категории и папки — от всей выручки списка, категории
    // внутри папки — от папки (как на прежнем экране и на листе).
    final catTotal = bars.fold<double>(0, (a, r) => a + r.value.abs());
    Widget catCell(RpBar r, double max, double total, {bool inner = false}) {
      final folder = r.children.isNotEmpty;
      final open = _unfolded.contains(r.label);
      final share = total == 0
          ? ''
          : '${(r.value / total * 100).toStringAsFixed(0)}%';
      // Ячейка — зона касания кассы, 44 px: название и сумма строкой, под
      // ними полоса, штуки и доля. Соседние ячейки друг друга не
      // перекрывают: между ними просвет.
      return _TouchRow(
        key: ValueKey('dishes-cat-${r.label}'),
        height: AppLayout.touchMin,
        tooltip: share.isEmpty ? null : '${r.label} · $share',
        onTap: folder
            ? () => setState(
                () => open ? _unfolded.remove(r.label) : _unfolded.add(r.label),
              )
            : r.onOpen,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        child: Padding(
          padding: EdgeInsets.only(left: inner ? 14 : 4, right: 2),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: RgText(
                            r.label,
                            size: 14,
                            weight: folder ? rgW8 : rgW7,
                            lh: 18,
                          ),
                        ),
                        const SizedBox(width: 8),
                        RgText(
                          rpMoney(r.value),
                          size: 14,
                          weight: rgW8,
                          lh: 18,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: RgBar(
                            share: max <= 0 ? 0 : r.value / max,
                            height: 6,
                          ),
                        ),
                        const SizedBox(width: 8),
                        RgText(
                          r.sub ?? '',
                          size: 13,
                          weight: rgW6,
                          color: AppColors.ink3,
                          lh: 16,
                        ),
                        if (share.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 34,
                            child: RgNum(
                              share,
                              size: 13,
                              weight: rgW6,
                              color: AppColors.ink3,
                              lh: 16,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              GlassGlyph.of(
                folder
                    ? (open ? Icons.expand_less : Icons.expand_more)
                    : Icons.chevron_right,
                size: 16,
                color: AppColors.ink3,
              ),
            ],
          ),
        ),
      );
    }

    // Категории — в две колонки, по порядку денег слева направо и вниз;
    // развёрнутая папка ставит свои категории следом за собой.
    final cells = <Widget>[
      for (final r in bars) ...[
        catCell(r, top, catTotal),
        if (r.children.isNotEmpty && _unfolded.contains(r.label))
          for (final c in r.children)
            catCell(
              c,
              r.children.fold<double>(0, (m, x) => x.value > m ? x.value : m),
              r.value.abs(),
              inner: true,
            ),
      ],
    ];
    Widget catGrid(double width) {
      final perRow = width >= 380 ? 2 : 1;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var from = 0; from < cells.length; from += perRow)
            Row(
              children: [
                for (var i = from; i < from + perRow; i++) ...[
                  if (i > from) const SizedBox(width: 16),
                  Expanded(
                    child: i < cells.length
                        ? cells[i]
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
        ],
      );
    }

    /// [bounded] — карточка заданной высоты: список листается внутри.
    Widget catCard({required bool bounded}) {
      final grid = bars.isEmpty
          ? Align(
              alignment: Alignment.topLeft,
              child: RgText(
                l10n.rpNoData,
                size: 14,
                weight: rgW6,
                color: AppColors.ink3,
              ),
            )
          : LayoutBuilder(
              builder: (context, box) => bounded
                  ? Scrollbar(
                      controller: _catScroll,
                      child: SingleChildScrollView(
                        controller: _catScroll,
                        child: catGrid(box.maxWidth),
                      ),
                    )
                  : catGrid(box.maxWidth),
            );
      return RgCard(
        key: const ValueKey('dishes-categories'),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
          children: [
            RgHead(
              title: l10n.rpByCategory,
              sub: l10n.repGlassTapOpensCategory,
              subRight: true,
            ),
            const SizedBox(height: 6),
            if (bounded) Expanded(child: grid) else grid,
          ],
        ),
      );
    }

    Widget abcRow(String k) => SizedBox(
      height: 26,
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Align(
              alignment: Alignment.centerLeft,
              child: DishAbcChip(k),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 70,
            child: RgText(
              l10n.rpDishesCount(abc(k).length),
              size: 14,
              color: AppColors.ink2,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RgBar(
              share: abcMax <= 0 ? 0 : rpSum(abc(k), 'revenue') / abcMax,
              color: switch (k) {
                'A' => AppColors.ok,
                'B' => AppColors.warning500,
                _ => AppColors.ink3,
              },
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 88,
            child: RgNum(rpMoney(rpSum(abc(k), 'revenue')), weight: rgW8),
          ),
        ],
      ),
    );

    Widget abcCard({required bool bounded}) {
      final hint = RgText(
        l10n.rpAbcHint,
        size: 13,
        weight: rgW6,
        color: AppColors.ink3,
        lh: 16,
        maxLines: bounded ? 4 : 6,
      );
      return RgCard(
        key: const ValueKey('dishes-abc'),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
          children: [
            RgHead(title: l10n.rpAbcTitle),
            const SizedBox(height: 6),
            for (final k in const ['A', 'B', 'C']) abcRow(k),
            const SizedBox(height: 6),
            if (bounded) Expanded(child: hint) else hint,
          ],
        ),
      );
    }

    return RgFill(
      // Заголовок, пять строк, итог и подвал таблицы блюд.
      minFill: DishTable.minHeight,
      children: [
        // Прежний экран — листу: цифры, «По категориям», ABC и таблица.
        RpPaperOnly(
          child: RpBody(
            children: [
              RpKpiGrid(
                children: [
                  RpKpi(
                    label: l10n.rpDishRevenue,
                    value: rpPaperMoney(totals.n('revenue')),
                    hint: l10n.rpAfterLineDiscounts,
                  ),
                  RpKpi(
                    label: l10n.rpPortionsSold,
                    value: '${totals.i('qty')}',
                  ),
                  RpKpi(
                    label: l10n.rpDishesSold,
                    value: '${totals.i('dishes')}',
                    hint:
                        'A ${abc('A').length} · B ${abc('B').length} · C ${abc('C').length}',
                  ),
                  RpKpi(
                    label: l10n.rpLineDiscounts,
                    value: rpPaperMoney(totals.n('discount')),
                  ),
                ],
              ),
              RpTwo(
                left: RpPanel(
                  title: l10n.rpByCategory,
                  child: RpBarList(rows: _categoryRows(context, cats, all)),
                ),
                right: RpPanel(
                  title: l10n.rpAbcTitle,
                  subtitle: l10n.rpAbcHint,
                  child: RpBarList(
                    rows: [
                      for (final k in const ['A', 'B', 'C'])
                        RpBar(
                          label: '$k · ${l10n.rpDishesCount(abc(k).length)}',
                          value: rpSum(abc(k), 'revenue'),
                          color: _abcTone(k).foreground,
                        ),
                    ],
                  ),
                ),
              ),
              RpPanel(
                title: l10n.rpDishes,
                trailing: cats.isEmpty
                    ? null
                    : SizedBox(
                        width: 260,
                        child: DsPickerField<String>(
                          label: l10n.rpCategory,
                          hint: l10n.rpAllCategories,
                          selected: _category ?? '*',
                          options: [
                            DsPickerOption(
                              value: '*',
                              label: l10n.rpAllCategories,
                            ),
                            for (final c in cats)
                              DsPickerOption(
                                value: c.s('category') ?? '',
                                label: catName(c),
                              ),
                          ],
                          onSelected: (v) =>
                              setState(() => _category = v == '*' ? null : v),
                        ),
                      ),
                child: RpTable(
                  empty: l10n.rpNoSales,
                  columns: [
                    const RpCol('ABC', flex: 1, width: 64),
                    RpCol(l10n.rpDish, flex: 4),
                    RpCol(l10n.rpCategory, flex: 3),
                    RpCol(l10n.rpQty, numeric: true),
                    RpCol(l10n.rpOrders, numeric: true),
                    RpCol(l10n.rpAvgPrice, numeric: true),
                    RpCol(l10n.reportDiscounts, numeric: true),
                    RpCol(l10n.reportTurnover, numeric: true),
                    RpCol(l10n.rpShare, numeric: true),
                  ],
                  rows: [
                    for (final r in items)
                      [
                        DsBadge(
                          label: r.s('abc') ?? '—',
                          tone: _abcTone(r.s('abc')),
                        ),
                        RpTwoLine(
                          r.name(lang),
                          r.s('kind') == 'COMBO' ? l10n.rpCombo : null,
                          bold: true,
                        ),
                        Text(catName(r)),
                        '${r.i('qty')}',
                        '${r.i('orders')}',
                        rpPaperMoney(r.n('avgPrice')),
                        r.n('discount') > 0
                            ? rpPaperMoney(r.n('discount'))
                            : '—',
                        RpStrong(rpPaperMoney(r.n('revenue'))),
                        '${(r.n('share') * 100).toStringAsFixed(1)}%',
                      ],
                  ],
                  totals: [
                    null,
                    l10n.rpTotal,
                    null,
                    '${rpSum(items, 'qty').round()}',
                    null,
                    null,
                    rpPaperMoney(rpSum(items, 'discount')),
                    rpPaperMoney(rpSum(items, 'revenue')),
                    null,
                  ],
                ),
              ),
            ],
          ),
        ),
        DishKpis(
          revenue: rpMoney(totals.n('revenue')),
          hint: l10n.rpAfterLineDiscounts,
          portions: '${totals.i('qty')}',
          dishes: '${totals.i('dishes')}',
          discount: rpMoney(totals.n('discount')),
        ),
        // Верх — одной высоты, сколько бы категорий ни было: под ним
        // таблице блюд на экране 1366×768 остаётся место на пять строк.
        LayoutBuilder(
          builder: (context, box) => box.maxWidth < 700
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    catCard(bounded: false),
                    const SizedBox(height: AppSpace.g4),
                    abcCard(bounded: false),
                  ],
                )
              : SizedBox(
                  height: _topHeight,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 125, child: catCard(bounded: true)),
                      const SizedBox(width: AppSpace.g4),
                      Expanded(flex: 100, child: abcCard(bounded: true)),
                    ],
                  ),
                ),
        ),
        DishTable(
          items: items,
          count: l10n.rpDishesCount(items.length),
          category: (r) => catName(r),
          share: (r) => '${(r.n('share') * 100).toStringAsFixed(1)}%',
          picker: cats.isEmpty
              ? null
              : RgPick<String>(
                  key: const ValueKey('dishes-category'),
                  value: picked == null
                      ? l10n.repGlassCategoryAll
                      : l10n.repGlassCategoryIs(catName(picked)),
                  selected: _category ?? '*',
                  options: [
                    RgPickOption('*', l10n.rpAllCategories),
                    for (final c in cats)
                      RgPickOption(c.s('category') ?? '', catName(c)),
                  ],
                  onSelected: (v) =>
                      setState(() => _category = v == '*' ? null : v),
                ),
        ),
      ],
    );
  }
}

/// Буква класса ABC в кружке: A зелёная, B жёлтая, C серая.
class DishAbcChip extends StatelessWidget {
  const DishAbcChip(this.abc, {super.key});

  final String? abc;

  @override
  Widget build(BuildContext context) {
    return GlassChip(
      label: abc ?? '—',
      kind: switch (abc) {
        'A' => GlassChipKind.ok,
        'B' => GlassChipKind.wait,
        _ => GlassChipKind.soft,
      },
    );
  }
}

/// Четыре числа блюд одной строкой: выручка крупнее, остальные рядом.
class DishKpis extends StatelessWidget {
  const DishKpis({
    super.key,
    required this.revenue,
    required this.hint,
    required this.portions,
    required this.dishes,
    required this.discount,
  });

  final String revenue;
  final String hint;
  final String portions;
  final String dishes;
  final String discount;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    Widget k(String label, String value, {String? hint, bool big = false}) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            RgText(
              hint == null ? label : '$label · $hint',
              size: 13,
              weight: rgW6,
              color: AppColors.ink3,
              lh: 17,
              // На узком экране подпись в две строки, а не обрезанная.
              maxLines: 2,
            ),
            const SizedBox(height: 2),
            RgNum(
              value,
              size: big ? 26 : 20,
              weight: rgW8,
              lh: big ? 30 : 26,
              right: false,
            ),
          ],
        );
    return RgCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            flex: 220,
            child: k(l10n.rpDishRevenue, revenue, hint: hint, big: true),
          ),
          const SizedBox(width: AppSpace.g6),
          Expanded(flex: 100, child: k(l10n.rpPortionsSold, portions)),
          const SizedBox(width: AppSpace.g6),
          Expanded(flex: 100, child: k(l10n.rpDishesSold, dishes)),
          const SizedBox(width: AppSpace.g6),
          Expanded(flex: 110, child: k(l10n.rpLineDiscounts, discount)),
        ],
      ),
    );
  }
}

/// Таблица блюд макета: класс ABC, блюдо, (категория), количество, заказы,
/// средняя цена, скидки, выручка, доля. Карточка тянется до низа экрана.
class DishTable extends StatelessWidget {
  const DishTable({
    super.key,
    required this.items,
    required this.count,
    required this.share,
    this.category,
    this.picker,
  });

  final List<ReportJson> items;

  /// «47 блюд» рядом с заголовком.
  final String count;

  /// Доля строки — от всего отчёта или от категории.
  final String Function(ReportJson) share;

  /// Название категории строки; null — столбца нет (экран одной категории).
  final String Function(ReportJson)? category;
  final Widget? picker;

  /// Наименьшая высота карточки: заголовок, подписи столбцов, пять строк,
  /// итог и подвал со стрелками.
  static const minHeight = 14.0 + 44 + 22 + 5 * 46 + 46 + 50 + 14;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final cat = category;
    return RgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 40,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: RgHead(title: l10n.rpDishes, sub: count, trailing: picker),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: RgTable(
              empty: l10n.rpNoSales,
              rowHeight: 46,
              headHeight: 22,
              columns: [
                const RgCol('ABC', width: 34),
                RgCol(l10n.rpDish, flex: 2),
                if (cat != null) RgCol(l10n.rpCategory, width: 128),
                RgCol(l10n.rpQty, width: 58, right: true),
                RgCol(l10n.rpOrders, width: 62, right: true),
                RgCol(l10n.rpAvgPrice, width: 72, right: true),
                RgCol(l10n.reportDiscounts, width: 72, right: true),
                RgCol(l10n.reportTurnover, width: 100, right: true),
                RgCol(l10n.rpShare, width: 58, right: true),
              ],
              rows: [
                for (final (i, r) in items.indexed)
                  RgRow(key: ValueKey('dish-row-$i'), [
                    DishAbcChip(r.s('abc')),
                    Row(
                      children: [
                        Flexible(child: RgText(r.name(lang))),
                        if (r.s('kind') == 'COMBO') ...[
                          const SizedBox(width: 8),
                          GlassChip(label: l10n.rpCombo),
                        ],
                      ],
                    ),
                    if (cat != null)
                      RgText(
                        cat(r),
                        size: 14,
                        weight: rgW6,
                        color: AppColors.ink2,
                      ),
                    RgNum('${r.i('qty')}'),
                    RgNum('${r.i('orders')}', color: AppColors.ink2),
                    RgNum(rpMoney(r.n('avgPrice')), color: AppColors.ink2),
                    r.n('discount') > 0
                        ? RgNum(rpMoney(r.n('discount')), color: AppColors.ink2)
                        : const RgDash(),
                    RgNum(rpMoney(r.n('revenue')), size: 16, weight: rgW8),
                    RgNum(share(r), color: AppColors.ink2),
                  ]),
              ],
              total: [
                null,
                RgText(l10n.rpTotal, weight: rgW8),
                if (cat != null) null,
                RgNum('${rpSum(items, 'qty').round()}', weight: rgW8),
                null,
                null,
                RgNum(
                  rpMoney(rpSum(items, 'discount')),
                  weight: rgW8,
                  color: AppColors.ink2,
                ),
                RgNum(rpMoney(rpSum(items, 'revenue')), size: 16, weight: rgW8),
                null,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Строка-кнопка списка категорий: высотой в зону касания, с подсказкой.
class _TouchRow extends StatelessWidget {
  const _TouchRow({
    super.key,
    required this.height,
    required this.child,
    required this.borderRadius,
    this.onTap,
    this.tooltip,
  });

  final double height;
  final Widget child;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final row = InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: SizedBox(height: height, child: child),
    );
    return tooltip == null ? row : Tooltip(message: tooltip!, child: row);
  }
}
