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
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../stock/movement_history_sheet.dart' show movementWord, wasteWord;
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: DsSegment<StockReportView>(
            compact: true,
            value: _view,
            onChanged: (v) => setState(() => _view = v),
            items: [
              DsSegmentItem(
                value: StockReportView.turnover,
                label: l10n.rpStockTurnover,
              ),
              DsSegmentItem(
                value: StockReportView.balances,
                label: l10n.rpStockBalances,
              ),
              // Приход и инвентаризация — то же, что оборот, но со стороны
              // бумаг: кто привёз и кто считал (Расул, 21 дек 2026).
              DsSegmentItem(
                value: StockReportView.receipts,
                label: l10n.rpStockReceipts,
              ),
              DsSegmentItem(
                value: StockReportView.counts,
                label: l10n.rpStockCounts,
              ),
              DsSegmentItem(
                value: StockReportView.movements,
                label: l10n.rpStockMovements,
              ),
              DsSegmentItem(
                value: StockReportView.waste,
                label: l10n.rpStockWaste,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s4),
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

class _Turnover extends StatelessWidget {
  const _Turnover(this.d, {required this.waste});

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
              value: rpMoney(rpSum(items, 'closingValue')),
              hint: end == null ? null : l10n.rpStockAsOf(rpWhen(end)),
              tone: DsTone.brand,
            ),
            RpKpi(
              label: l10n.rpCameIn,
              value: rpMoney(rpSum(items, 'incomingValue')),
            ),
            RpKpi(
              label: l10n.rpWentOut,
              value: rpMoney(rpSum(items, 'outgoingValue')),
              hint:
                  '${l10n.rpWrittenOff}: ${rpMoney(rpSum(items, 'wasteValue'))}',
            ),
            RpKpi(
              label: l10n.rpStockAtStart,
              value: rpMoney(rpSum(items, 'openingValue')),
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
                  RpStrong(rpMoney(r.n('closingValue'))),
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
              rpMoney(rpSum(items, 'closingValue')),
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
class _Receipts extends StatelessWidget {
  const _Receipts(this.items);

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
              value: rpMoney(total),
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
                      : RpStrong(rpMoney(i.total)),
                ],
            ],
            totals: [
              l10n.rpTotal,
              null,
              null,
              null,
              null,
              '$lines',
              rpMoney(total),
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

class _Waste extends StatelessWidget {
  const _Waste(this.d);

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
              value: rpMoney(rpSum(d.l('byReason'), 'value')),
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
                  RpStrong(rpMoney(r.n('value'))),
                ],
            ],
            totals: [
              l10n.rpTotal,
              null,
              null,
              rpMoney(rpSum(byProduct, 'value')),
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
    return RpBody(
      children: [
        RpKpiGrid(
          children: [
            RpKpi(
              label: l10n.rpStockValue,
              value: rpMoney(rpSum(rows, 'value')),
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
                  RpStrong(rpMoney(r.n('value'))),
                ],
            ],
            totals: [
              l10n.rpTotal,
              null,
              null,
              null,
              rpMoney(rpSum(rows, 'value')),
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

class _Movements extends StatelessWidget {
  const _Movements(this.d);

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
              r.n('valueDelta') == 0 ? '—' : rpMoney(r.n('valueDelta')),
              r.o('createdByUser').s('username') ??
                  r.o('createdByUser').s('phone') ??
                  '—',
            ],
        ],
      ),
    );
  }
}
