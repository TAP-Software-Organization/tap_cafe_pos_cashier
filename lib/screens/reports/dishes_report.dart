import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../providers/language_provider.dart';
import '../../services/reports_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../widgets/ds/ds.dart';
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
      builder: (context, d) => _DishesBody(d),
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
  const _DishesBody(this.d);

  final ReportJson d;

  @override
  State<_DishesBody> createState() => _DishesBodyState();
}

class _DishesBodyState extends State<_DishesBody> {
  /// The category the table is narrowed to; null for all of them.
  String? _category;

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

    return RpBody(
      children: [
        RpKpiGrid(
          children: [
            RpKpi(
              label: l10n.rpDishRevenue,
              value: rpMoney(totals.n('revenue')),
              hint: l10n.rpAfterLineDiscounts,
            ),
            RpKpi(label: l10n.rpPortionsSold, value: '${totals.i('qty')}'),
            RpKpi(
              label: l10n.rpDishesSold,
              value: '${totals.i('dishes')}',
              hint:
                  'A ${abc('A').length} · B ${abc('B').length} · C ${abc('C').length}',
            ),
            RpKpi(
              label: l10n.rpLineDiscounts,
              value: rpMoney(totals.n('discount')),
            ),
          ],
        ),
        RpTwo(
          left: RpPanel(
            title: l10n.rpByCategory,
            child: RpBarList(
              rows: [
                for (var i = 0; i < cats.length; i++)
                  RpBar(
                    label: catName(cats[i]),
                    value: cats[i].n('revenue'),
                    sub: l10n.reportPieces(cats[i].i('qty')),
                    color: _palette[i % _palette.length],
                  ),
              ],
            ),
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
                      DsPickerOption(value: '*', label: l10n.rpAllCategories),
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
              const RpCol('ABC', flex: 1),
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
                  DsBadge(label: r.s('abc') ?? '—', tone: _abcTone(r.s('abc'))),
                  RpTwoLine(
                    r.name(lang),
                    r.s('kind') == 'COMBO' ? l10n.rpCombo : null,
                    bold: true,
                  ),
                  Text(
                    catName(r),
                    style: AppStyle.paraSm.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                  '${r.i('qty')}',
                  '${r.i('orders')}',
                  rpMoney(r.n('avgPrice')),
                  r.n('discount') > 0 ? rpMoney(r.n('discount')) : '—',
                  RpStrong(rpMoney(r.n('revenue'))),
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
              rpMoney(rpSum(items, 'discount')),
              rpMoney(rpSum(items, 'revenue')),
              null,
            ],
          ),
        ),
      ],
    );
  }
}
