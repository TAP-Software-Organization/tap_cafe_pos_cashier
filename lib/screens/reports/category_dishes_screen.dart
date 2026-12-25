import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_json.dart';
import '../../providers/language_provider.dart';
import '../../utils/colors.dart';
import '../../widgets/ds/ds.dart';
import 'dishes_report.dart';
import 'report_glass.dart';
import 'report_kit.dart';

/// The dishes of one category, reached by the arrow beside it in «По
/// категориям».
///
/// The rows are the ones already on the dishes report — the view narrows
/// what it was given rather than asking the box again, so it opens at once
/// and always agrees with the report behind it.
///
/// Макет `GlassRepDishesCategory`: категория открывается в той же рамке
/// отчётов — сверху «Все блюда» и название, ниже свои числа и своя таблица,
/// доля считается внутри категории. Печать — та же плитка справа: лист
/// собирается из категории, со своим заголовком и периодом.
class CategoryDishesView extends StatelessWidget {
  const CategoryDishesView({
    super.key,
    required this.category,
    required this.folder,
    required this.items,
    required this.periodLabel,
    required this.onBack,
  });

  /// The category's name, as the manager sees it in their language.
  final String category;

  /// The folder it sits in, when it sits in one — shown beside the title, so
  /// a «Десерты» of one folder is not mistaken for another's.
  final String? folder;

  final List<ReportJson> items;

  /// The window the figures are for, spelled as on the report.
  final String periodLabel;

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final revenue = rpSum(items, 'revenue');
    return RgFill(
      children: [
        // Лист категории — прежний: четыре цифры и таблица без столбца
        // «Категория».
        RpPaperOnly(
          child: RpPaperHead(
            title: folder == null ? category : '$folder · $category',
            period: periodLabel,
            child: RpBody(
              children: [
                RpKpiGrid(
                  children: [
                    RpKpi(
                      label: l10n.rpDishRevenue,
                      value: rpPaperMoney(revenue),
                      hint: l10n.rpAfterLineDiscounts,
                    ),
                    RpKpi(
                      label: l10n.rpPortionsSold,
                      value: '${rpSum(items, 'qty').round()}',
                    ),
                    RpKpi(label: l10n.rpDishesSold, value: '${items.length}'),
                    RpKpi(
                      label: l10n.rpLineDiscounts,
                      value: rpPaperMoney(rpSum(items, 'discount')),
                    ),
                  ],
                ),
                RpPanel(
                  title: l10n.rpDishes,
                  child: RpTable(
                    empty: l10n.rpNoSales,
                    columns: [
                      const RpCol('ABC', flex: 1, width: 64),
                      RpCol(l10n.rpDish, flex: 4),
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
                            tone: switch (r.s('abc')) {
                              'A' => DsTone.success,
                              'B' => DsTone.warning,
                              _ => DsTone.neutral,
                            },
                          ),
                          RpTwoLine(
                            r.name(lang),
                            r.s('kind') == 'COMBO' ? l10n.rpCombo : null,
                            bold: true,
                          ),
                          '${r.i('qty')}',
                          '${r.i('orders')}',
                          rpPaperMoney(r.n('avgPrice')),
                          r.n('discount') > 0
                              ? rpPaperMoney(r.n('discount'))
                              : '—',
                          RpStrong(rpPaperMoney(r.n('revenue'))),
                          // Of the category, not of the whole report:
                          // this screen is about what sells inside it.
                          revenue == 0
                              ? '—'
                              : '${(r.n('revenue') / revenue * 100).toStringAsFixed(1)}%',
                        ],
                    ],
                    totals: [
                      null,
                      l10n.rpTotal,
                      '${rpSum(items, 'qty').round()}',
                      null,
                      null,
                      rpPaperMoney(rpSum(items, 'discount')),
                      rpPaperMoney(revenue),
                      null,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: Row(
            children: [
              GlassBackButton(
                key: const ValueKey('dishes-all'),
                label: l10n.repGlassAllDishes,
                blur: false,
                onPressed: onBack,
              ),
              const SizedBox(width: 14),
              Flexible(child: RgText(category, size: 20, weight: rgW8, lh: 24)),
              const SizedBox(width: 14),
              Expanded(
                child: RgText(
                  [
                    ?folder,
                    l10n.rpDishesCount(items.length),
                    l10n.repGlassShareInCategory,
                  ].join(' · '),
                  size: 13,
                  weight: rgW6,
                  color: AppColors.ink2,
                ),
              ),
            ],
          ),
        ),
        DishKpis(
          revenue: rpMoney(revenue),
          hint: l10n.rpAfterLineDiscounts,
          portions: '${rpSum(items, 'qty').round()}',
          dishes: '${items.length}',
          discount: rpMoney(rpSum(items, 'discount')),
        ),
        DishTable(
          items: items,
          count: l10n.rpDishesCount(items.length),
          // Of the category, not of the whole report: this view is about
          // what sells inside it.
          share: (r) => revenue == 0
              ? '—'
              : '${(r.n('revenue') / revenue * 100).toStringAsFixed(1)}%',
        ),
      ],
    );
  }
}
