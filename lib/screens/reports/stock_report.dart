import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../providers/language_provider.dart';
import '../../models/receiving.dart';
import '../../services/reports_api_service.dart';
import '../../services/stock_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../widgets/ds/ds.dart';
import '../../utils/glass_layout.dart';
import '../stock/movement_history_sheet.dart' show movementWord, wasteWord;
import 'report_glass.dart';
import 'report_kit.dart';

/// Which of the stock reports is showing.
enum StockReportView { turnover, balances, receipts, counts, movements, waste }

/// «Склад» — the cabinet's StockReport (the turnover sheet and write-offs),
/// plus the box's balances and movement ledger, all read from the box's own
/// ledger.
class StockReport extends StatefulWidget {
  const StockReport({
    super.key,
    required this.api,
    required this.period,
    required this.reloadKey,
    this.stockApi,
  });

  final ReportsApiService api;
  final ReportPeriod period;
  final Object reloadKey;

  /// Deliveries and stocktakes come from the stock routes rather than the
  /// report ones — the box keeps them as documents, and the report is those
  /// documents counted up. Given here for the tests.
  final StockApiService? stockApi;

  @override
  State<StockReport> createState() => _StockReportState();
}

class _StockReportState extends State<StockReport> {
  StockReportView _view = StockReportView.turnover;
  late final StockApiService _stock = widget.stockApi ?? StockApiService();

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final at = widget.period.instantQuery;
    // Макет GlassRepStock: виды — сегментом под рядом периода, ниже —
    // главное число вида и его таблица до низа экрана.
    return RgFill(
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: RgSegment<StockReportView>(
                  key: const ValueKey('stock-views'),
                  padding: 16,
                  value: _view,
                  onChanged: (v) => setState(() => _view = v),
                  items: [
                    RgPill(StockReportView.turnover, l10n.rpStockTurnover),
                    RgPill(StockReportView.balances, l10n.rpStockBalances),
                    // Приход и инвентаризация — то же, что оборот, но со
                    // стороны бумаг: кто привёз и кто считал (Расул, 21 дек
                    // 2026).
                    RgPill(StockReportView.receipts, l10n.rpStockReceipts),
                    RgPill(StockReportView.counts, l10n.rpStockCounts),
                    RgPill(StockReportView.movements, l10n.rpStockMovements),
                    RgPill(StockReportView.waste, l10n.rpStockWaste),
                  ],
                ),
              ),
            ),
          ],
        ),
        switch (_view) {
          StockReportView.turnover => ReportLoader(
            key: const ValueKey('turnover'),
            reloadKey: widget.reloadKey,
            load: () async {
              final both = await Future.wait([
                widget.api.fetchReport('stock/turnover', query: at),
                widget.api.fetchReport('stock/waste', query: at),
              ]);
              return ReportJson({
                'turnover': both[0].raw,
                'waste': both[1].raw,
              });
            },
            builder: (context, d) =>
                _Turnover(d.o('turnover'), waste: d.o('waste')),
          ),
          StockReportView.balances => ReportLoader(
            key: const ValueKey('balances'),
            reloadKey: widget.reloadKey,
            load: () => widget.api.fetchReport('stock/balances'),
            builder: (context, d) => _Balances(d.l('items')),
          ),
          StockReportView.receipts => ReportLoader(
            key: const ValueKey('receipts'),
            reloadKey: widget.reloadKey,
            load: () => _pages(
              (skip) => _stock.invoices(
                from: widget.period.rangeStart,
                to: widget.period.rangeEnd,
                take: _page,
                skip: skip,
              ),
            ),
            builder: (context, items) => _Receipts(items),
          ),
          StockReportView.counts => ReportLoader(
            key: const ValueKey('counts'),
            reloadKey: widget.reloadKey,
            load: () => _pages(
              (skip) => _stock.counts(
                from: widget.period.rangeStart,
                to: widget.period.rangeEnd,
                take: _page,
                skip: skip,
              ),
            ),
            builder: (context, items) => _Counts(items),
          ),
          StockReportView.movements => ReportLoader(
            key: const ValueKey('movements'),
            reloadKey: widget.reloadKey,
            load: () => widget.api.fetchReport(
              'stock/movements',
              query: {...at, 'take': '500'},
            ),
            builder: (context, d) => _Movements(d),
          ),
          StockReportView.waste => ReportLoader(
            key: const ValueKey('waste'),
            reloadKey: widget.reloadKey,
            load: () => widget.api.fetchReport('stock/waste', query: at),
            builder: (context, d) => _Waste(d),
          ),
        },
      ],
    );
  }
}

/// Сколько документов коробка отдаёт за раз. Её собственный потолок —
/// выше не просить, иначе она откажет целиком («take must not be greater
/// than 200»), и отчёт не построится вовсе.
const int _page = 200;

/// Сколько всего документов отчёт берёт: за год приходов бывает больше,
/// чем одна страница, а за «всё время» — куда больше. Упёрлись в потолок —
/// отчёт говорит об этом сам, вместо того чтобы молча показать часть.
const int _cap = 1000;

/// Документы постранично, пока страница приходит полной.
Future<List<T>> _pages<T>(Future<List<T>> Function(int skip) ask) async {
  final all = <T>[];
  while (all.length < _cap) {
    final batch = await ask(all.length);
    all.addAll(batch);
    if (batch.length < _page) break;
  }
  return all;
}

/// Grams and millilitres read as kilos and litres; pieces stay pieces.
String _qty(AppLocalizations l10n, ReportJson product, double v) {
  if (v == 0) return '—';
  final unit = product.s('baseUnit') ?? 'PCS';
  final (div, label) = switch (unit) {
    'G' => (1000.0, l10n.rpUnitKg),
    'ML' => (1000.0, l10n.rpUnitL),
    _ => (1.0, l10n.unitPcs),
  };
  final x = v / div;
  final text = x == x.roundToDouble()
      ? x.toStringAsFixed(0)
      : x.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '');
  return '$text $label';
}

String _product(ReportJson p, String lang) => p.name(lang);

// ---------------------------------------------------------------- экран
//
// Ниже — то, что кассир видит. Лист печатается из прежних [RpKpi] /
// [RpPanel] / [RpTable] (классы `…Paper` в конце файла): они лежат в
// [RpPaperOnly] и на экране не рисуются.

/// Число в ячейке таблицы; прочерк — серым.
Widget _n(String text, {Color? color, bool strong = false, double size = 15}) =>
    text == '—'
    ? const RgDash()
    : RgNum(
        text,
        size: size,
        weight: strong ? rgW8 : rgW7,
        color: color ?? AppColors.ink,
      );

/// Главное число вида: слева подпись 16/700, число 44/800 и пояснение,
/// справа — вторые числа в ряд (со знаками, когда это равенство).
class _StockHero extends StatelessWidget {
  const _StockHero({
    super.key,
    required this.label,
    required this.value,
    this.note,
    this.steps = const [],
    this.equals = false,
    this.color = AppColors.ink,
  });

  final String label;
  final String value;
  final String? note;
  final List<RgStep> steps;

  /// Вторые числа складываются в главное: перед ними «=».
  final bool equals;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final narrow = GlassLayout.of(context).narrow;
    final size = narrow ? 34.0 : 44.0;
    final n = note;
    return RgCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 92),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RgText(label, size: 16, color: AppColors.ink2, lh: 20),
                  const SizedBox(height: 2),
                  RgNum(
                    value,
                    size: size,
                    weight: rgW8,
                    color: color,
                    lh: size + 6,
                    right: false,
                  ),
                  if (n != null && n.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    RgText(
                      n,
                      size: 13,
                      weight: rgW6,
                      color: AppColors.ink3,
                      lh: 17,
                      maxLines: 3,
                    ),
                  ],
                ],
              ),
            ),
            if (steps.isNotEmpty) ...[
              SizedBox(width: narrow ? 12 : 20),
              if (equals) ...[
                Text(
                  '=',
                  style: rgStyle(22, rgW6, color: AppColors.ink3, lh: 26),
                ),
                SizedBox(width: narrow ? 10 : 14),
              ],
              Expanded(
                flex: steps.length > 2 ? 6 : 4,
                child: RgFlow(steps: steps, numberSize: 19),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Карточка с таблицей до низа экрана; над таблицей — заголовок или вкладки.
class _StockCard extends StatelessWidget {
  const _StockCard({required this.child, this.head, this.note});

  final Widget child;
  final Widget? head;

  /// Строка под заголовком: «показаны только последние записи».
  final String? note;

  @override
  Widget build(BuildContext context) {
    return RgCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (head != null) ...[head!, const SizedBox(height: 8)],
          if (note != null) ...[
            RgText(
              note!,
              size: 13,
              weight: rgW6,
              color: AppColors.waitInk,
              maxLines: 2,
            ),
            const SizedBox(height: 8),
          ],
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Полосы доли списком: причина или товар, сумма и доля от всего.
class _StockBars extends StatelessWidget {
  const _StockBars(this.rows, {super.key, this.color = AppColors.tintInk});

  /// Подпись, тихое число, сумма.
  final List<(String, String?, double)> rows;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: RgText(
            l10nOf(context).rpNoData,
            size: 14,
            weight: rgW6,
            color: AppColors.ink3,
          ),
        ),
      );
    }
    var peak = 0.0;
    var all = 0.0;
    for (final r in rows) {
      if (r.$3 > peak) peak = r.$3;
      all += r.$3;
    }
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemExtent: 48,
      itemCount: rows.length,
      itemBuilder: (context, i) => RgBarRow(
        label: rows[i].$1,
        sub: rows[i].$2,
        share: peak <= 0 ? 0 : rows[i].$3 / peak,
        value: rpMoney(rows[i].$3),
        pct: all <= 0 ? null : '${(rows[i].$3 / all * 100).round()}%',
        color: color,
      ),
    );
  }
}

class _Turnover extends StatelessWidget {
  const _Turnover(this.d, {required this.waste});

  final ReportJson d;
  final ReportJson waste;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final items = d.l('items');
    // Те же условия столбцов, что на листе.
    double other(ReportJson r) =>
        r.n('transferIn') + r.n('returns') - r.n('transferOut');
    bool used(String key) => items.any((r) => r.n(key) != 0);
    final showProduction = used('production');
    final showProductionOut = used('productionOut');
    final showOther = items.any((r) => other(r) != 0);
    final showAdjust = used('adjust');
    final end = d.at('to');
    final noBooksYet =
        rpSum(items, 'openingValue') == 0 &&
        !items.any((r) => r.n('opening') != 0);

    final opening = rpSum(items, 'openingValue');
    final incoming = rpSum(items, 'incomingValue');
    final outgoing = rpSum(items, 'outgoingValue');
    final closing = rpSum(items, 'closingValue');
    // «Начало + приход − расход = конец» — только когда суммы бокса так и
    // складываются: перемещения и инвентаризация в эти три числа не входят.
    final adds = (opening + incoming - outgoing - closing).abs() < 0.005;
    String? op(String sign) => adds ? sign : null;

    String q(ReportJson r, double v) => _qty(l10n, r.o('product'), v);
    Widget qty(ReportJson r, double v, {Color? color}) =>
        _n(q(r, v), color: v != 0 ? color : null);
    const w = 88.0;

    return RgFill(
      children: [
        RpPaperOnly(child: _TurnoverPaper(d, waste: waste)),
        _StockHero(
          key: const ValueKey('stock-hero'),
          label: l10n.rpStockAtEnd,
          value: rpMoney(closing),
          note: [
            if (end != null) l10n.rpStockAsOf(rpWhen(end)),
            l10n.rpTurnoverHint,
          ].join(' · '),
          equals: adds,
          steps: [
            RgStep(
              noBooksYet
                  ? '${l10n.rpStockAtStart} · ${l10n.rpStockNoBooksYet}'
                  : l10n.rpStockAtStart,
              rpMoney(opening),
            ),
            RgStep(
              l10n.rpCameIn,
              rpMoney(incoming),
              op: op('+'),
              color: incoming != 0 ? AppColors.ok : AppColors.ink,
            ),
            RgStep(
              '${l10n.rpWentOut} · ${l10n.rpWrittenOff.toLowerCase()} '
              '${rpMoney(rpSum(items, 'wasteValue'))}',
              rpMoney(outgoing),
              op: op('−'),
            ),
          ],
        ),
        _StockCard(
          child: RgTable(
            key: const ValueKey('stock-turnover'),
            empty: l10n.rpNoStockMovements,
            rowHeight: 46,
            totalHeight: 44,
            headHeight: 30,
            minFlexWidth: 150,
            columns: [
              RgCol(l10n.rpProduct),
              RgCol(l10n.rpAtStart, width: w, right: true),
              RgCol(l10n.rpBought, width: w, right: true),
              if (showProduction) RgCol(l10n.rpProduced, width: w, right: true),
              RgCol(l10n.rpUsedInSales, width: w, right: true),
              if (showProductionOut)
                RgCol(l10n.rpIntoProduction, width: w, right: true),
              RgCol(l10n.rpWrittenOff, width: w, right: true),
              if (showOther) RgCol(l10n.rpMovesReturns, width: w, right: true),
              if (showAdjust) RgCol(l10n.rpStocktake, width: 118, right: true),
              RgCol(l10n.rpAtEnd, width: w, right: true),
              RgCol(l10n.rpValue, width: 96, right: true),
            ],
            rows: [
              for (final r in items)
                RgRow([
                  RgText(_product(r.o('product'), lang), weight: rgW8),
                  qty(r, r.n('opening')),
                  qty(r, r.n('purchase'), color: AppColors.ok),
                  if (showProduction) qty(r, r.n('production')),
                  qty(r, r.n('sale')),
                  if (showProductionOut) qty(r, r.n('productionOut')),
                  qty(r, r.n('waste'), color: AppColors.tintInk),
                  if (showOther) qty(r, other(r)),
                  if (showAdjust) qty(r, r.n('adjust')),
                  qty(r, r.n('closing')),
                  _n(rpMoney(r.n('closingValue')), strong: true),
                ]),
            ],
            total: [
              RgText(l10n.rpTotal, weight: rgW8),
              null,
              null,
              if (showProduction) null,
              null,
              if (showProductionOut) null,
              null,
              if (showOther) null,
              if (showAdjust) null,
              null,
              _n(rpMoney(closing), strong: true),
            ],
          ),
        ),
      ],
    );
  }
}

class _Balances extends StatelessWidget {
  const _Balances(this.rows);

  final List<ReportJson> rows;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final low = rows.where(_BalancesPaper._low).length;
    return RgFill(
      children: [
        RpPaperOnly(child: _BalancesPaper(rows)),
        _StockHero(
          key: const ValueKey('stock-hero'),
          label: l10n.rpStockValue,
          value: rpMoney(rpSum(rows, 'value')),
          note: l10n.rpBalancesHint,
          steps: [
            RgStep(
              l10n.rpBelowMinimum,
              '$low',
              color: low > 0 ? AppColors.tintInk : AppColors.ink,
            ),
          ],
        ),
        _StockCard(
          child: RgTable(
            key: const ValueKey('stock-balances'),
            empty: l10n.rpNoStockMovements,
            rowHeight: 46,
            totalHeight: 44,
            headHeight: 30,
            minFlexWidth: 150,
            columns: [
              RgCol(l10n.rpProduct),
              RgCol(l10n.rpStoragePlace, width: 170),
              RgCol(l10n.rpOnHand, width: 104, right: true),
              RgCol(l10n.rpMinimum, width: 104, right: true),
              RgCol(l10n.rpValue, width: 110, right: true),
            ],
            rows: [
              for (final r in rows)
                RgRow([
                  RgText(_product(r.o('product'), lang), weight: rgW8),
                  RgText(
                    r.has('place') ? r.o('place').name(lang) : '—',
                    weight: rgW6,
                    color: AppColors.ink2,
                  ),
                  _n(
                    _qty(l10n, r.o('product'), r.n('onHand')),
                    strong: _BalancesPaper._low(r),
                    color: _BalancesPaper._low(r) ? AppColors.tintInk : null,
                  ),
                  _n(
                    r.o('product').has('minQty')
                        ? _qty(l10n, r.o('product'), r.o('product').n('minQty'))
                        : '—',
                    color: AppColors.ink2,
                  ),
                  _n(rpMoney(r.n('value')), strong: true),
                ]),
            ],
            total: [
              RgText(l10n.rpTotal, weight: rgW8),
              null,
              null,
              null,
              _n(rpMoney(rpSum(rows, 'value')), strong: true),
            ],
          ),
        ),
      ],
    );
  }
}

class _Receipts extends StatefulWidget {
  const _Receipts(this.items);

  final List<SupplyInvoiceSummary> items;

  @override
  State<_Receipts> createState() => _ReceiptsState();
}

class _ReceiptsState extends State<_Receipts> {
  /// Открыты поставщики, а не сами накладные.
  bool _suppliers = false;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final items = widget.items;
    // Отменённая накладная стоит в списке, но в деньги не входит — как на
    // листе.
    final live = [
      for (final i in items)
        if (i.cancelled == null) i,
    ];
    final total = live.fold<double>(0, (sum, i) => sum + i.total);
    final lines = live.fold<int>(0, (sum, i) => sum + i.lines);
    final bySupplier = <String, double>{};
    for (final i in live) {
      final name = i.supplier ?? l10n.rpNoSupplier;
      bySupplier[name] = (bySupplier[name] ?? 0) + i.total;
    }
    final suppliers = bySupplier.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    Widget who(String? text) => RgText(
      text ?? '—',
      weight: rgW6,
      color: text == null ? AppColors.ink3 : AppColors.ink2,
    );

    return RgFill(
      children: [
        RpPaperOnly(child: _ReceiptsPaper(items)),
        _StockHero(
          key: const ValueKey('stock-hero'),
          label: l10n.invoicesHistoryTotal,
          value: rpMoney(total),
          steps: [
            RgStep(l10n.rpReceiptsCount, '${live.length}'),
            RgStep(l10n.rpReceiptLines, '$lines'),
          ],
        ),
        _StockCard(
          note: items.length >= _cap ? l10n.rpJournalTruncated : null,
          head: Row(
            children: [
              RgPills<bool>(
                key: const ValueKey('stock-receipts-tabs'),
                flat: true,
                value: _suppliers,
                onChanged: (v) => setState(() => _suppliers = v),
                pills: [
                  RgPill(false, l10n.rpStockReceipts, count: '${items.length}'),
                  RgPill(true, l10n.rpBySupplier, count: '${suppliers.length}'),
                ],
              ),
              const Spacer(),
            ],
          ),
          child: _suppliers
              ? _StockBars(key: const ValueKey('stock-suppliers'), [
                  for (final e in suppliers) (e.key, null, e.value),
                ], color: AppColors.ok)
              : RgTable(
                  key: const ValueKey('stock-receipts'),
                  empty: l10n.rpNoReceipts,
                  rowHeight: 46,
                  totalHeight: 44,
                  headHeight: 30,
                  minFlexWidth: 140,
                  columns: [
                    RgCol(l10n.rpDate, width: 96),
                    RgCol(l10n.rpReceiptNumber, width: 80),
                    RgCol(l10n.receivingSupplier),
                    RgCol(l10n.rpStoragePlace, width: 130),
                    RgCol(l10n.rpReceivedBy, width: 120),
                    RgCol(l10n.rpReceiptLines, width: 70, right: true),
                    RgCol(l10n.rpAmount, width: 104, right: true),
                  ],
                  rows: [
                    for (final i in items)
                      RgRow([
                        RgText(rpWhen(i.receivedAt), color: AppColors.ink2),
                        who(i.number),
                        RgText(
                          i.supplier ?? '—',
                          weight: rgW8,
                          color: i.cancelled != null
                              ? AppColors.ink3
                              : AppColors.ink,
                        ),
                        who(i.place(lang)),
                        who(i.receivedBy),
                        _n('${i.lines}'),
                        i.cancelled != null
                            ? RgText(
                                l10n.rpCancelledReceipt,
                                weight: rgW6,
                                color: AppColors.ink3,
                                strike: true,
                              )
                            : _n(rpMoney(i.total), strong: true),
                      ]),
                  ],
                  total: [
                    RgText(l10n.rpTotal, weight: rgW8),
                    null,
                    null,
                    null,
                    null,
                    _n('$lines', strong: true),
                    _n(rpMoney(total), strong: true),
                  ],
                ),
        ),
      ],
    );
  }
}

class _Counts extends StatelessWidget {
  const _Counts(this.items);

  final List<StockCountSummary> items;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final counted = [
      for (final c in items)
        if (c.isPosted) c,
    ];
    final lines = counted.fold<int>(0, (sum, c) => sum + c.typedLines);
    final diffs = counted.fold<int>(0, (sum, c) => sum + c.differences);
    return RgFill(
      children: [
        RpPaperOnly(child: _CountsPaper(items)),
        _StockHero(
          key: const ValueKey('stock-hero'),
          label: l10n.rpCountsMade,
          value: '${counted.length}',
          steps: [
            RgStep(l10n.rpCountedLines, '$lines'),
            RgStep(
              l10n.rpCountDiffs,
              '$diffs',
              color: diffs > 0 ? AppColors.tintInk : AppColors.ok,
            ),
          ],
        ),
        _StockCard(
          note: items.length >= _cap ? l10n.rpJournalTruncated : null,
          child: RgTable(
            key: const ValueKey('stock-counts'),
            empty: l10n.rpNoCounts,
            rowHeight: 46,
            totalHeight: 44,
            headHeight: 30,
            minFlexWidth: 140,
            columns: [
              RgCol(l10n.rpDate, width: 150),
              RgCol(l10n.rpStoragePlace),
              RgCol(l10n.rpCountedBy, width: 150),
              RgCol(l10n.countsHistoryLines, width: 80, right: true),
              RgCol(l10n.rpCountDiffs, width: 120, right: true),
            ],
            rows: [
              for (final c in items)
                RgRow([
                  c.isPosted
                      ? RgText(rpWhen(c.countedAt), color: AppColors.ink2)
                      : RgText(
                          '${rpWhen(c.countedAt)} · ${l10n.rpCountOpen}',
                          weight: rgW6,
                          color: AppColors.ink3,
                        ),
                  RgText(
                    c.place(lang) ?? l10n.countsHistoryAllPlaces,
                    weight: rgW8,
                  ),
                  RgText(
                    c.countedBy ?? '—',
                    weight: rgW6,
                    color: AppColors.ink2,
                  ),
                  _n('${c.typedLines}'),
                  c.differences == 0
                      ? RgNum(l10n.rpCountAgreed, color: AppColors.ok)
                      : _n(
                          '${c.differences}',
                          strong: true,
                          color: AppColors.tintInk,
                        ),
                ]),
            ],
            total: [
              RgText(l10n.rpTotal, weight: rgW8),
              null,
              null,
              _n('$lines', strong: true),
              _n('$diffs', strong: true),
            ],
          ),
        ),
      ],
    );
  }
}

class _Movements extends StatelessWidget {
  const _Movements(this.d);

  final ReportJson d;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final rows = d.l('rows');
    final total = d.i('total');
    return RgFill(
      children: [
        RpPaperOnly(child: _MovementsPaper(d)),
        _StockCard(
          head: RgHead(
            title: l10n.rpStockMovements,
            sub: total > rows.length
                ? l10n.rpShownOf(rows.length, total)
                : null,
          ),
          child: RgTable(
            key: const ValueKey('stock-movements'),
            empty: l10n.rpNoStockMovements,
            rowHeight: 52,
            headHeight: 30,
            minFlexWidth: 180,
            columns: [
              RgCol(l10n.rpWhen, width: 96),
              RgCol(l10n.rpProduct),
              RgCol(l10n.rpStoragePlace, width: 120),
              RgCol(l10n.rpReason, width: 150),
              RgCol(l10n.rpQty, width: 88, right: true),
              RgCol(l10n.rpValue, width: 92, right: true),
              RgCol(l10n.rpBy, width: 100),
            ],
            rows: [
              for (final r in rows)
                RgRow([
                  RgText(rpWhen(r.at('occurredAt')), color: AppColors.ink2),
                  RgTwo(
                    _product(r.o('product'), lang),
                    r.s('note'),
                    weight: rgW8,
                  ),
                  RgText(
                    r.has('storagePlace')
                        ? r.o('storagePlace').name(lang)
                        : '—',
                    weight: rgW6,
                    color: AppColors.ink2,
                  ),
                  RgTwo(
                    movementWord(l10n, r.s('reason') ?? '', r.n('qtyDelta')),
                    r.s('wasteReason') == null
                        ? null
                        : wasteWord(l10n, r.s('wasteReason')!),
                    weight: rgW6,
                  ),
                  RgNum(
                    '${r.n('qtyDelta') > 0 ? '+' : ''}'
                    '${_qty(l10n, r.o('product'), r.n('qtyDelta'))}',
                    weight: rgW8,
                    color: r.n('qtyDelta') < 0
                        ? AppColors.tintInk
                        : AppColors.ok,
                  ),
                  _n(r.n('valueDelta') == 0 ? '—' : rpMoney(r.n('valueDelta'))),
                  RgText(
                    r.o('createdByUser').s('username') ??
                        r.o('createdByUser').s('phone') ??
                        '—',
                    weight: rgW6,
                    color: AppColors.ink2,
                  ),
                ]),
            ],
          ),
        ),
      ],
    );
  }
}

class _Waste extends StatefulWidget {
  const _Waste(this.d);

  final ReportJson d;

  @override
  State<_Waste> createState() => _WasteState();
}

class _WasteState extends State<_Waste> {
  /// 0 — список списаний, 1 — по причинам, 2 — больше всего списано.
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final d = widget.d;
    final byProduct = d.l('byProduct');
    final byReason = d.l('byReason');
    String reason(ReportJson r) => r.s('reason') == null
        ? l10n.rpNotStated
        : wasteWord(l10n, r.s('reason')!);
    final total = rpSum(byReason, 'value');
    return RgFill(
      children: [
        RpPaperOnly(child: _WastePaper(d)),
        _StockHero(
          key: const ValueKey('stock-hero'),
          label: l10n.rpWrittenOff,
          value: rpMoney(total),
          color: total > 0 ? AppColors.tintInk : AppColors.ink,
        ),
        _StockCard(
          head: Row(
            children: [
              Expanded(
                child: RgPills<int>(
                  key: const ValueKey('stock-waste-tabs'),
                  flat: true,
                  value: _tab,
                  onChanged: (v) => setState(() => _tab = v),
                  pills: [
                    RgPill(0, l10n.rpStockWaste),
                    RgPill(1, l10n.rpWasteByReason),
                    RgPill(2, l10n.rpMostWrittenOff),
                  ],
                ),
              ),
            ],
          ),
          child: switch (_tab) {
            1 => _StockBars(key: const ValueKey('stock-waste-reasons'), [
              for (final r in byReason) (reason(r), null, r.n('value')),
            ]),
            // Столько же строк, сколько на листе.
            2 => _StockBars(key: const ValueKey('stock-waste-top'), [
              for (final r in byProduct.take(8))
                (
                  _product(r.o('product'), lang),
                  _qty(l10n, r.o('product'), r.n('quantity')),
                  r.n('value'),
                ),
            ]),
            _ => RgTable(
              key: const ValueKey('stock-waste'),
              empty: l10n.rpNoData,
              rowHeight: 46,
              totalHeight: 44,
              headHeight: 30,
              minFlexWidth: 150,
              columns: [
                RgCol(l10n.rpProduct),
                RgCol(l10n.rpReason, width: 170),
                RgCol(l10n.rpQty, width: 104, right: true),
                RgCol(l10n.rpValue, width: 110, right: true),
              ],
              rows: [
                for (final r in byProduct)
                  RgRow([
                    RgText(_product(r.o('product'), lang), weight: rgW8),
                    RgText(reason(r), weight: rgW6, color: AppColors.ink2),
                    _n(_qty(l10n, r.o('product'), r.n('quantity'))),
                    _n(rpMoney(r.n('value')), strong: true),
                  ]),
              ],
              total: [
                RgText(l10n.rpTotal, weight: rgW8),
                null,
                null,
                _n(rpMoney(rpSum(byProduct, 'value')), strong: true),
              ],
            ),
          },
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------- лист

class _TurnoverPaper extends StatelessWidget {
  const _TurnoverPaper(this.d, {required this.waste});

  final ReportJson d;
  final ReportJson waste;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final items = d.l('items');
    // Transfers and sale returns net, so every row adds up:
    // start + bought + produced − sold − into production − written off
    // ± other ± stocktake = end.
    double other(ReportJson r) =>
        r.n('transferIn') + r.n('returns') - r.n('transferOut');
    bool used(String key) => items.any((r) => r.n(key) != 0);
    final showProduction = used('production');
    final showProductionOut = used('productionOut');
    final showOther = items.any((r) => other(r) != 0);
    final showAdjust = used('adjust');

    // Границы периода пришли с самим отчётом: ими и подписаны карточки.
    final start = d.at('from');
    final end = d.at('to');
    // Ноль на начало бывает двух родов: склад был пуст — и склада ещё не
    // было вовсе. Второй случай виден по тому, что до начала периода по
    // позициям нет ни одного движения.
    final noBooksYet =
        rpSum(items, 'openingValue') == 0 &&
        !items.any((r) => r.n('opening') != 0);

    String q(ReportJson r, double v) => _qty(l10n, r.o('product'), v);
    Widget tinted(String text, double v, Color color) => Text(
      text,
      textAlign: TextAlign.right,
      style: AppStyle.paraSm.copyWith(
        color: v != 0 ? color : AppColors.textPrimary,
      ),
    );

    return RpBody(
      children: [
        // Карточки подписаны датами, и первой идёт та, за которой кафе
        // следит: сколько на складе сейчас. Расул (17 дек 2026) смотрел
        // «Склад на начало» и не понимал, почему у «30 дней» там ноль, —
        // ноль там оттого, что месяц назад склада ещё не вели, и теперь
        // карточка так и говорит, вместо голого нуля.
        RpKpiGrid(
          children: [
            RpKpi(
              label: l10n.rpStockAtEnd,
              value: rpPaperMoney(rpSum(items, 'closingValue')),
              hint: end == null ? null : l10n.rpStockAsOf(rpWhen(end)),
              tone: DsTone.brand,
            ),
            RpKpi(
              label: l10n.rpCameIn,
              value: rpPaperMoney(rpSum(items, 'incomingValue')),
            ),
            RpKpi(
              label: l10n.rpWentOut,
              value: rpPaperMoney(rpSum(items, 'outgoingValue')),
              hint:
                  '${l10n.rpWrittenOff}: ${rpPaperMoney(rpSum(items, 'wasteValue'))}',
            ),
            RpKpi(
              label: l10n.rpStockAtStart,
              value: rpPaperMoney(rpSum(items, 'openingValue')),
              hint: noBooksYet
                  ? l10n.rpStockNoBooksYet
                  : start == null
                  ? null
                  : l10n.rpStockAsOf(rpWhen(start)),
            ),
          ],
        ),
        RpPanel(
          title: l10n.rpTurnoverByProduct,
          subtitle: l10n.rpTurnoverHint,
          child: RpTable(
            empty: l10n.rpNoStockMovements,
            columns: [
              RpCol(l10n.rpProduct, flex: 4),
              RpCol(l10n.rpAtStart, numeric: true),
              RpCol(l10n.rpBought, numeric: true),
              if (showProduction) RpCol(l10n.rpProduced, numeric: true),
              RpCol(l10n.rpUsedInSales, numeric: true),
              if (showProductionOut)
                RpCol(l10n.rpIntoProduction, numeric: true),
              RpCol(l10n.rpWrittenOff, numeric: true),
              if (showOther) RpCol(l10n.rpMovesReturns, numeric: true),
              if (showAdjust) RpCol(l10n.rpStocktake, numeric: true),
              RpCol(l10n.rpAtEnd, numeric: true),
              RpCol(l10n.rpValue, numeric: true),
            ],
            rows: [
              for (final r in items)
                [
                  RpTwoLine(_product(r.o('product'), lang), null, bold: true),
                  q(r, r.n('opening')),
                  tinted(
                    q(r, r.n('purchase')),
                    r.n('purchase'),
                    AppColors.textSuccess,
                  ),
                  if (showProduction) q(r, r.n('production')),
                  q(r, r.n('sale')),
                  if (showProductionOut) q(r, r.n('productionOut')),
                  tinted(q(r, r.n('waste')), r.n('waste'), AppColors.textError),
                  if (showOther) q(r, other(r)),
                  if (showAdjust) q(r, r.n('adjust')),
                  q(r, r.n('closing')),
                  RpStrong(rpPaperMoney(r.n('closingValue'))),
                ],
            ],
            totals: [
              l10n.rpTotal,
              null,
              null,
              if (showProduction) null,
              null,
              if (showProductionOut) null,
              null,
              if (showOther) null,
              if (showAdjust) null,
              null,
              rpPaperMoney(rpSum(items, 'closingValue')),
            ],
          ),
        ),
        _WasteBars(waste),
      ],
    );
  }
}

class _WasteBars extends StatelessWidget {
  const _WasteBars(this.waste);

  final ReportJson waste;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final byProduct = waste.l('byProduct');
    return RpTwo(
      left: RpPanel(
        title: l10n.rpWasteByReason,
        child: RpBarList(
          rows: [
            for (final r in waste.l('byReason'))
              RpBar(
                label: r.s('reason') == null
                    ? l10n.rpNotStated
                    : wasteWord(l10n, r.s('reason')!),
                value: r.n('value'),
                color: AppColors.error500,
              ),
          ],
        ),
      ),
      right: RpPanel(
        title: l10n.rpMostWrittenOff,
        child: RpBarList(
          rows: [
            for (final r in byProduct.take(8))
              RpBar(
                label: _product(r.o('product'), lang),
                value: r.n('value'),
                sub: _qty(l10n, r.o('product'), r.n('quantity')),
                color: AppColors.error500,
              ),
          ],
        ),
      ),
    );
  }
}

/// «Приход» — what the branch took in over the period, from the delivery
/// notes themselves (Rasul, 21 Dec 2026).
///
/// The turnover sheet already says how much came in; this says where from
/// and on which paper, which is the question an owner asks when the figure
/// looks wrong. A cancelled note is kept in the table and left out of the
/// money: it happened, and hiding it would leave a gap in the numbering
/// nobody could explain.
class _ReceiptsPaper extends StatelessWidget {
  const _ReceiptsPaper(this.items);

  final List<SupplyInvoiceSummary> items;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final live = [
      for (final i in items)
        if (i.cancelled == null) i,
    ];
    final total = live.fold<double>(0, (sum, i) => sum + i.total);
    final lines = live.fold<int>(0, (sum, i) => sum + i.lines);

    final bySupplier = <String, double>{};
    for (final i in live) {
      final name = i.supplier ?? l10n.rpNoSupplier;
      bySupplier[name] = (bySupplier[name] ?? 0) + i.total;
    }
    final suppliers = bySupplier.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return RpBody(
      children: [
        RpKpiGrid(
          children: [
            RpKpi(
              label: l10n.invoicesHistoryTotal,
              value: rpPaperMoney(total),
              tone: DsTone.brand,
            ),
            RpKpi(label: l10n.rpReceiptsCount, value: '${live.length}'),
            RpKpi(label: l10n.rpReceiptLines, value: '$lines'),
          ],
        ),
        if (suppliers.isNotEmpty)
          RpPanel(
            title: l10n.rpBySupplier,
            child: RpBarList(
              rows: [
                for (final e in suppliers)
                  RpBar(
                    label: e.key,
                    value: e.value,
                    color: AppColors.success600,
                  ),
              ],
            ),
          ),
        if (items.length >= _cap)
          Text(
            l10n.rpJournalTruncated,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        RpPanel(
          title: l10n.rpStockReceipts,
          child: RpTable(
            empty: l10n.rpNoReceipts,
            columns: [
              RpCol(l10n.rpDate, flex: 2),
              RpCol(l10n.rpReceiptNumber),
              RpCol(l10n.receivingSupplier, flex: 3),
              RpCol(l10n.rpStoragePlace, flex: 2),
              RpCol(l10n.rpReceivedBy, flex: 2),
              RpCol(l10n.rpReceiptLines, numeric: true),
              RpCol(l10n.rpAmount, numeric: true),
            ],
            rows: [
              for (final i in items)
                [
                  rpWhen(i.receivedAt),
                  i.number ?? '—',
                  i.supplier ?? '—',
                  i.place(lang) ?? '—',
                  i.receivedBy ?? '—',
                  '${i.lines}',
                  i.cancelled != null
                      ? Text(
                          l10n.rpCancelledReceipt,
                          textAlign: TextAlign.right,
                          style: AppStyle.paraSm.copyWith(
                            color: AppColors.textTertiary,
                            decoration: TextDecoration.lineThrough,
                          ),
                        )
                      : RpStrong(rpPaperMoney(i.total)),
                ],
            ],
            totals: [
              l10n.rpTotal,
              null,
              null,
              null,
              null,
              '$lines',
              rpPaperMoney(total),
            ],
          ),
        ),
      ],
    );
  }
}

/// «Инвентаризация» — the counts made over the period and what they found.
///
/// The number that matters is how much disagreed with the books: a count
/// where everything agreed is a good night, and a count that moved a lot of
/// lines is where the shortage was.
class _CountsPaper extends StatelessWidget {
  const _CountsPaper(this.items);

  final List<StockCountSummary> items;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final counted = [
      for (final c in items)
        if (c.isPosted) c,
    ];
    final lines = counted.fold<int>(0, (sum, c) => sum + c.typedLines);
    final diffs = counted.fold<int>(0, (sum, c) => sum + c.differences);

    return RpBody(
      children: [
        RpKpiGrid(
          children: [
            RpKpi(label: l10n.rpCountsMade, value: '${counted.length}'),
            RpKpi(label: l10n.rpCountedLines, value: '$lines'),
            RpKpi(
              label: l10n.rpCountDiffs,
              value: '$diffs',
              tone: diffs > 0 ? DsTone.error : DsTone.success,
            ),
          ],
        ),
        if (items.length >= _cap)
          Text(
            l10n.rpJournalTruncated,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        RpPanel(
          title: l10n.rpStockCounts,
          child: RpTable(
            empty: l10n.rpNoCounts,
            columns: [
              RpCol(l10n.rpDate, flex: 2),
              RpCol(l10n.rpStoragePlace, flex: 3),
              RpCol(l10n.rpCountedBy, flex: 2),
              RpCol(l10n.countsHistoryLines, numeric: true),
              RpCol(l10n.rpCountDiffs, numeric: true),
            ],
            rows: [
              for (final c in items)
                [
                  c.isPosted
                      ? rpWhen(c.countedAt)
                      : Text(
                          '${rpWhen(c.countedAt)} · ${l10n.rpCountOpen}',
                          style: AppStyle.paraSm.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                  c.place(lang) ?? l10n.countsHistoryAllPlaces,
                  c.countedBy ?? '—',
                  '${c.typedLines}',
                  c.differences == 0
                      ? Text(
                          l10n.rpCountAgreed,
                          textAlign: TextAlign.right,
                          style: AppStyle.paraSm.copyWith(
                            color: AppColors.textSuccess,
                          ),
                        )
                      : Text(
                          '${c.differences}',
                          textAlign: TextAlign.right,
                          style: AppStyle.paraSm.copyWith(
                            color: AppColors.textError,
                          ),
                        ),
                ],
            ],
            totals: [l10n.rpTotal, null, null, '$lines', '$diffs'],
          ),
        ),
      ],
    );
  }
}

class _WastePaper extends StatelessWidget {
  const _WastePaper(this.d);

  final ReportJson d;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final byProduct = d.l('byProduct');
    return RpBody(
      children: [
        RpKpiGrid(
          children: [
            RpKpi(
              label: l10n.rpWrittenOff,
              value: rpPaperMoney(rpSum(d.l('byReason'), 'value')),
              tone: DsTone.error,
            ),
          ],
        ),
        _WasteBars(d),
        RpPanel(
          title: l10n.rpStockWaste,
          child: RpTable(
            empty: l10n.rpNoData,
            columns: [
              RpCol(l10n.rpProduct, flex: 4),
              RpCol(l10n.rpReason, flex: 2),
              RpCol(l10n.rpQty, numeric: true),
              RpCol(l10n.rpValue, numeric: true),
            ],
            rows: [
              for (final r in byProduct)
                [
                  RpTwoLine(_product(r.o('product'), lang), null, bold: true),
                  r.s('reason') == null
                      ? l10n.rpNotStated
                      : wasteWord(l10n, r.s('reason')!),
                  _qty(l10n, r.o('product'), r.n('quantity')),
                  RpStrong(rpPaperMoney(r.n('value'))),
                ],
            ],
            totals: [
              l10n.rpTotal,
              null,
              null,
              rpPaperMoney(rpSum(byProduct, 'value')),
            ],
          ),
        ),
      ],
    );
  }
}

class _BalancesPaper extends StatelessWidget {
  const _BalancesPaper(this.rows);

  final List<ReportJson> rows;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    return RpBody(
      children: [
        RpKpiGrid(
          children: [
            RpKpi(
              label: l10n.rpStockValue,
              value: rpPaperMoney(rpSum(rows, 'value')),
              tone: DsTone.brand,
            ),
            RpKpi(
              label: l10n.rpBelowMinimum,
              value: '${rows.where(_low).length}',
              tone: rows.any(_low) ? DsTone.error : DsTone.neutral,
            ),
          ],
        ),
        RpPanel(
          title: l10n.rpStockBalances,
          subtitle: l10n.rpBalancesHint,
          child: RpTable(
            empty: l10n.rpNoStockMovements,
            columns: [
              RpCol(l10n.rpProduct, flex: 4),
              RpCol(l10n.rpStoragePlace, flex: 3),
              RpCol(l10n.rpOnHand, numeric: true),
              RpCol(l10n.rpMinimum, numeric: true),
              RpCol(l10n.rpValue, numeric: true),
            ],
            rows: [
              for (final r in rows)
                [
                  RpTwoLine(_product(r.o('product'), lang), null, bold: true),
                  r.has('place') ? r.o('place').name(lang) : '—',
                  _low(r)
                      ? RpStrong(
                          _qty(l10n, r.o('product'), r.n('onHand')),
                          error: true,
                        )
                      : _qty(l10n, r.o('product'), r.n('onHand')),
                  r.o('product').has('minQty')
                      ? _qty(l10n, r.o('product'), r.o('product').n('minQty'))
                      : '—',
                  RpStrong(rpPaperMoney(r.n('value'))),
                ],
            ],
            totals: [
              l10n.rpTotal,
              null,
              null,
              null,
              rpPaperMoney(rpSum(rows, 'value')),
            ],
          ),
        ),
      ],
    );
  }

  /// Under the product's minimum. The minimum is the product's across the
  /// branch, so a place row only flags when it is the whole story — still
  /// useful: a minimum is set to be noticed.
  static bool _low(ReportJson r) {
    final min = r.o('product');
    return min.has('minQty') &&
        min.n('minQty') > 0 &&
        r.n('onHand') < min.n('minQty');
  }
}

class _MovementsPaper extends StatelessWidget {
  const _MovementsPaper(this.d);

  final ReportJson d;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final rows = d.l('rows');
    final total = d.i('total');
    return RpPanel(
      title: l10n.rpStockMovements,
      subtitle: total > rows.length ? l10n.rpShownOf(rows.length, total) : null,
      child: RpTable(
        empty: l10n.rpNoStockMovements,
        columns: [
          RpCol(l10n.rpWhen, flex: 2),
          RpCol(l10n.rpProduct, flex: 4),
          RpCol(l10n.rpStoragePlace, flex: 3),
          RpCol(l10n.rpReason, flex: 3),
          RpCol(l10n.rpQty, numeric: true),
          RpCol(l10n.rpValue, numeric: true),
          RpCol(l10n.rpBy, flex: 2),
        ],
        rows: [
          for (final r in rows)
            [
              rpWhen(r.at('occurredAt')),
              RpTwoLine(
                _product(r.o('product'), lang),
                r.s('note'),
                bold: true,
              ),
              r.has('storagePlace') ? r.o('storagePlace').name(lang) : '—',
              RpTwoLine(
                movementWord(l10n, r.s('reason') ?? '', r.n('qtyDelta')),
                r.s('wasteReason') == null
                    ? null
                    : wasteWord(l10n, r.s('wasteReason')!),
              ),
              Text(
                '${r.n('qtyDelta') > 0 ? '+' : ''}${_qty(l10n, r.o('product'), r.n('qtyDelta'))}',
                textAlign: TextAlign.right,
                style: AppStyle.paraSm.copyWith(
                  color: r.n('qtyDelta') < 0
                      ? AppColors.textError
                      : AppColors.textSuccess,
                ),
              ),
              r.n('valueDelta') == 0 ? '—' : rpPaperMoney(r.n('valueDelta')),
              r.o('createdByUser').s('username') ??
                  r.o('createdByUser').s('phone') ??
                  '—',
            ],
        ],
      ),
    );
  }
}
