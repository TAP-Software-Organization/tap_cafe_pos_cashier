import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../providers/language_provider.dart';
import '../../services/reports_api_service.dart';
import 'report_kit.dart';

/// «Отмены» — the cabinet's CancellationsReport: cancelled orders, lines taken
/// off bills and why, and bills written off on the house.
class CancellationsReport extends StatelessWidget {
  const CancellationsReport({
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
      load: () => api.fetchPeriodReport('cancellations', query: period.query),
      builder: (context, d) => _CancellationsBody(d),
    );
  }
}

String _reason(AppLocalizations l10n, String? reason) => switch (reason) {
  'GUEST_CHANGED_MIND' => l10n.cancelReasonGuestChangedMind,
  'TOO_SLOW' => l10n.cancelReasonTooSlow,
  'WRONG_ITEM' => l10n.cancelReasonWrongItem,
  'QUALITY' => l10n.cancelReasonQuality,
  'OUT_OF_STOCK' => l10n.cancelReasonOutOfStock,
  'OTHER' => l10n.cancelReasonOther,
  _ => l10n.rpNotStated,
};

String _num(ReportJson r) =>
    '#${r.s('publicNumber') ?? r.s('number') ?? r.s('orderNumber') ?? ''}';

class _CancellationsBody extends StatelessWidget {
  const _CancellationsBody(this.d);

  final ReportJson d;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final t = d.o('totals');
    final orders = d.l('orders');
    final items = d.l('items');
    final writeOffs = d.l('writeOffs');

    return RpBody(
      children: [
        RpKpiGrid(
          children: [
            RpKpi(
              label: l10n.rpCancelledOrders,
              value: rpMoney(t.n('ordersAmount')),
              hint: l10n.rpOrdersCount(t.i('orders')),
            ),
            RpKpi(
              label: l10n.rpLinesOff,
              value: rpMoney(t.n('linesAmount')),
              hint: l10n.rpLinesCount(t.i('lines')),
            ),
            RpKpi(
              label: l10n.rpOnTheHouse,
              value: rpMoney(t.n('writeOffsAmount')),
              hint: l10n.rpBillsCount(t.i('writeOffs')),
            ),
            RpKpi(
              label: l10n.rpLostTotal,
              value: rpMoney(
                t.n('ordersAmount') +
                    t.n('linesAmount') +
                    t.n('writeOffsAmount'),
              ),
            ),
          ],
        ),
        RpPanel(
          title: l10n.rpWhyLinesOff,
          child: RpBarList(
            rows: [
              for (final r in d.l('itemReasons'))
                RpBar(
                  label: _reason(l10n, r.s('reason')),
                  value: r.n('amount'),
                  sub: '${r.i('lines')}',
                ),
            ],
          ),
        ),
        RpPanel(
          title: l10n.rpCancelledOrders,
          child: RpTable(
            empty: l10n.rpNoCancelledOrders,
            columns: [
              RpCol(l10n.rpOrder),
              RpCol(l10n.rpPlaced),
              RpCol(l10n.rpReason, flex: 4),
              RpCol(l10n.rpCancelledBy, flex: 3),
              RpCol(l10n.rpAmount, numeric: true),
            ],
            rows: [
              for (final r in orders)
                [
                  RpStrong(_num(r)),
                  rpWhen(r.at('createdAt')),
                  r.s('reason') ?? '—',
                  r.s('by') ?? '—',
                  rpMoney(r.n('total')),
                ],
            ],
            totals: [
              l10n.rpTotal,
              null,
              null,
              null,
              rpMoney(rpSum(orders, 'total')),
            ],
          ),
        ),
        RpPanel(
          title: l10n.rpLinesOff,
          child: RpTable(
            empty: l10n.rpNoLinesOff,
            columns: [
              RpCol(l10n.rpDish, flex: 4),
              RpCol(l10n.rpOrder),
              RpCol(l10n.rpReason, flex: 4),
              RpCol(l10n.rpWhen),
              RpCol(l10n.rpBy, flex: 2),
              RpCol(l10n.rpAmount, numeric: true),
            ],
            rows: [
              for (final r in items)
                [
                  RpTwoLine('${r.i('qty')}× ${r.name(lang)}', null, bold: true),
                  _num(r),
                  RpTwoLine(_reason(l10n, r.s('reason')), r.s('note')),
                  rpWhen(r.at('at')),
                  r.s('by') ?? '—',
                  rpMoney(r.n('amount')),
                ],
            ],
            totals: [
              l10n.rpTotal,
              null,
              null,
              null,
              null,
              rpMoney(rpSum(items, 'amount')),
            ],
          ),
        ),
        RpPanel(
          title: l10n.rpOnTheHouse,
          child: RpTable(
            empty: l10n.rpNoWriteOffs,
            columns: [
              RpCol(l10n.rpOrder),
              RpCol(l10n.rpWhen),
              RpCol(l10n.rpReason, flex: 4),
              RpCol(l10n.rpBy, flex: 3),
              RpCol(l10n.rpAmount, numeric: true),
            ],
            rows: [
              for (final r in writeOffs)
                [
                  RpStrong(_num(r)),
                  rpWhen(r.at('at')),
                  r.s('reason') ?? '—',
                  r.s('by') ?? '—',
                  rpMoney(r.n('amount')),
                ],
            ],
            totals: [
              l10n.rpTotal,
              null,
              null,
              null,
              rpMoney(rpSum(writeOffs, 'amount')),
            ],
          ),
        ),
      ],
    );
  }
}
