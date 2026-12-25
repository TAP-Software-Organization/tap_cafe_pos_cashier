import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_json.dart';
import '../../services/reports_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_text_field.dart';
import 'report_kit.dart';

/// «Долги» — the cabinet's DebtsReport: bills closed «В долг» and what has
/// come back. A debt is a balance, not a sale of the period, so the period
/// does not narrow it: the filter is open / repaid / all, and a search by
/// name or phone. (Taking the money is the «Долги» tab's job; this only
/// reports.)
class DebtsReport extends StatefulWidget {
  const DebtsReport({super.key, required this.api, required this.reloadKey});

  final ReportsApiService api;
  final Object reloadKey;

  @override
  State<DebtsReport> createState() => _DebtsReportState();
}

class _DebtsReportState extends State<DebtsReport> {
  String _status = 'open';
  String _term = '';
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpace.s3,
          runSpacing: AppSpace.s3,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DsSegment<String>(
              value: _status,
              onChanged: (v) => setState(() => _status = v),
              items: [
                DsSegmentItem(value: 'open', label: l10n.rpDebtsNotRepaid),
                DsSegmentItem(value: 'closed', label: l10n.rpDebtsRepaidFilter),
                DsSegmentItem(value: 'all', label: l10n.rpDebtsAll),
              ],
            ),
            GlassTextField.search(
              width: 260,
              controller: _search,
              hintText: l10n.rpNameOrPhone,
              onChanged: (text) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 400), () {
                  if (mounted) setState(() => _term = text.trim());
                });
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        ReportLoader(
          reloadKey: Object.hash(widget.reloadKey, _status, _term),
          load: () => widget.api.fetchReport(
            'debts',
            query: {'status': _status, if (_term.isNotEmpty) 'q': _term},
          ),
          builder: (context, d) => _DebtsBody(d, status: _status),
        ),
      ],
    );
  }
}

class _DebtsBody extends StatelessWidget {
  const _DebtsBody(this.d, {required this.status});

  final ReportJson d;
  final String status;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final rows = d.l('debts');
    final shownOwed = rpSum(rows, 'remaining');
    final shownRepaid = rpSum(rows, 'repaidAmount');

    return RpBody(
      children: [
        RpKpiGrid(
          children: [
            RpKpi(
              label: l10n.rpOwedToCafe,
              value: rpMoney(d.n('totalOwed')),
              hint: l10n.rpAllOpenDebts,
              tone: DsTone.error,
            ),
            RpKpi(label: l10n.rpOpenDebts, value: '${d.i('openCount')}'),
            RpKpi(label: l10n.rpRepaidShown, value: rpMoney(shownRepaid)),
          ],
        ),
        RpPanel(
          title: l10n.debtsTab,
          subtitle: l10n.rpDebtsPeriodNote,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RpTable(
                empty: l10n.rpNoDebts,
                columns: [
                  RpCol(l10n.rpDebtor, flex: 4),
                  RpCol(l10n.rpOrder),
                  RpCol(l10n.rpTaken),
                  RpCol(l10n.rpAmount, numeric: true),
                  RpCol(l10n.rpRepaid, numeric: true),
                  RpCol(l10n.rpLeftToPay, numeric: true),
                  RpCol(l10n.rpRepaidOn),
                  RpCol(l10n.rpNote, flex: 3),
                ],
                rows: [
                  for (final r in rows)
                    [
                      RpTwoLine(
                        r.s('debtorName') ?? '—',
                        [
                          r.s('debtorKind') == 'STAFF'
                              ? l10n.rpStaffMember
                              : l10n.rpGuest,
                          r.s('debtorPhone'),
                        ].whereType<String>().join(' · '),
                        bold: true,
                      ),
                      r.has('orderNumber') ? '№${r.i('orderNumber')}' : '—',
                      rpWhen(r.at('createdAt')),
                      rpMoney(r.n('amount')),
                      r.n('repaidAmount') > 0
                          ? Tooltip(
                              message: [
                                for (final p in r.l('payments'))
                                  '${rpWhen(p.at('createdAt'))} · ${rpMoney(p.n('amount'))} · ${p.s('type') == 'CARD' ? l10n.rpMethodCard : l10n.rpMethodCash}',
                              ].join('\n'),
                              child: Text(
                                rpMoney(r.n('repaidAmount')),
                                style: AppStyle.paraSm.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            )
                          : '—',
                      r.n('remaining') > 0
                          ? RpStrong(rpMoney(r.n('remaining')), error: true)
                          : '—',
                      r.has('closedAt') ? rpWhen(r.at('closedAt')) : '—',
                      r.s('note') ?? '—',
                    ],
                ],
                totals: [
                  l10n.rpTotal,
                  null,
                  null,
                  rpMoney(rpSum(rows, 'amount')),
                  rpMoney(shownRepaid),
                  rpMoney(shownOwed),
                  null,
                  null,
                ],
              ),
              if (rows.isNotEmpty && status != 'closed')
                Padding(
                  padding: const EdgeInsets.only(top: AppSpace.s3),
                  child: Text(
                    '${l10n.rpLeftInList}: ${rpMoney(shownOwed)}',
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
