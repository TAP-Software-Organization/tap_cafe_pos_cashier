import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_json.dart';
import '../../services/reports_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_text_field.dart';
import 'report_glass.dart';
import 'report_kit.dart';

/// «Долги» — the cabinet's DebtsReport: bills closed «В долг» and what has
/// come back. A debt is a balance, not a sale of the period, so the period
/// does not narrow it: the filter is open / repaid / all, and a search by
/// name or phone. (Taking the money is the «Долги» tab's job; this only
/// reports.)
class DebtsReport extends StatefulWidget {
  const DebtsReport({
    super.key,
    required this.api,
    required this.reloadKey,
    this.searching,
  });

  final ReportsApiService api;
  final Object reloadKey;

  /// Плитка «Найти» в колонке действий: включена — в ряду фильтра стоит
  /// поле поиска. Null — поле стоит всегда.
  final ValueListenable<bool>? searching;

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
    final search = GlassTextField.search(
      key: const ValueKey('debts-search'),
      width: 260,
      controller: _search,
      hintText: l10n.rpNameOrPhone,
      onChanged: (text) {
        _debounce?.cancel();
        _debounce = Timer(const Duration(milliseconds: 400), () {
          if (mounted) setState(() => _term = text.trim());
        });
      },
    );
    final note = Text(
      l10n.rpDebtsPeriodNote,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.right,
      style: rgStyle(13, rgW6, color: AppColors.ink2, lh: 17),
    );
    final searching = widget.searching;
    return RgFill(
      children: [
        // Ряд периода у долгов — фильтр: период здесь не действует.
        SizedBox(
          height: 48,
          child: Row(
            children: [
              RgPills<String>(
                key: const ValueKey('debts-status'),
                value: _status,
                onChanged: (v) => setState(() => _status = v),
                pills: [
                  RgPill('open', l10n.rpDebtsNotRepaid),
                  RgPill('closed', l10n.rpDebtsRepaidFilter),
                  RgPill('all', l10n.rpDebtsAll),
                ],
              ),
              const SizedBox(width: AppSpace.g5),
              Expanded(
                child: searching == null
                    ? Align(alignment: Alignment.centerRight, child: search)
                    : ValueListenableBuilder<bool>(
                        valueListenable: searching,
                        builder: (context, on, _) => on || _term.isNotEmpty
                            ? Align(
                                alignment: Alignment.centerRight,
                                child: search,
                              )
                            : note,
                      ),
              ),
            ],
          ),
        ),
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

    String method(ReportJson p) =>
        p.s('type') == 'CARD' ? l10n.rpMethodCard : l10n.rpMethodCash;
    // Под суммой: когда долг закрыт («погашен 24.12 21:14») или когда и
    // чем гасили в последний раз («платёж 23.12 · Наличные»). Последний —
    // по дате, а не по месту в списке: бокс порядок не обещает.
    String? repaidNote(ReportJson r) {
      if (r.has('closedAt')) {
        return l10n.repGlassDebtClosedOn(rpWhen(r.at('closedAt')));
      }
      ReportJson? last;
      for (final p in r.l('payments')) {
        final at = p.at('createdAt');
        final best = last?.at('createdAt');
        if (last == null ||
            (at != null && (best == null || at.isAfter(best)))) {
          last = p;
        }
      }
      if (last == null) return null;
      final at = last.at('createdAt');
      return '${l10n.repGlassDebtPaymentOn(at == null ? '—' : rpDayMonth(at))}'
          ' · ${method(last)}';
    }

    final hero = RgCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RgText(
                  l10n.rpOwedToCafe,
                  size: 16,
                  color: AppColors.ink2,
                  lh: 20,
                ),
                RgNum(
                  rpMoney(d.n('totalOwed')),
                  size: 52,
                  weight: rgW8,
                  lh: 58,
                  right: false,
                ),
                RgText(
                  l10n.rpAllOpenDebts,
                  size: 13,
                  weight: rgW6,
                  color: AppColors.ink3,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.g7),
          Expanded(
            flex: 2,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: RgStat(
                    label: l10n.rpOpenDebts,
                    value: '${d.i('openCount')}',
                    // На узком экране подпись в две строки, не обрезана.
                    labelLines: 2,
                  ),
                ),
                const SizedBox(width: AppSpace.g6),
                Expanded(
                  child: RgStat(
                    label: l10n.rpRepaidShown,
                    value: rpMoney(shownRepaid),
                    color: AppColors.ok,
                    labelLines: 2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return RgFill(
      children: [
        // Прежний экран — листу.
        RpPaperOnly(
          child: RpBody(
            children: [
              RpKpiGrid(
                children: [
                  RpKpi(
                    label: l10n.rpOwedToCafe,
                    value: rpPaperMoney(d.n('totalOwed')),
                    hint: l10n.rpAllOpenDebts,
                    tone: DsTone.error,
                  ),
                  RpKpi(label: l10n.rpOpenDebts, value: '${d.i('openCount')}'),
                  RpKpi(
                    label: l10n.rpRepaidShown,
                    value: rpPaperMoney(shownRepaid),
                  ),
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
                            r.has('orderNumber')
                                ? '№${r.i('orderNumber')}'
                                : '—',
                            rpWhen(r.at('createdAt')),
                            rpPaperMoney(r.n('amount')),
                            r.n('repaidAmount') > 0
                                ? Tooltip(
                                    message: [
                                      for (final p in r.l('payments'))
                                        '${rpWhen(p.at('createdAt'))} · ${rpPaperMoney(p.n('amount'))} · ${p.s('type') == 'CARD' ? l10n.rpMethodCard : l10n.rpMethodCash}',
                                    ].join('\n'),
                                    child: Text(
                                      rpPaperMoney(r.n('repaidAmount')),
                                    ),
                                  )
                                : '—',
                            r.n('remaining') > 0
                                ? RpStrong(
                                    rpPaperMoney(r.n('remaining')),
                                    error: true,
                                  )
                                : '—',
                            r.has('closedAt') ? rpWhen(r.at('closedAt')) : '—',
                            r.s('note') ?? '—',
                          ],
                      ],
                      totals: [
                        l10n.rpTotal,
                        null,
                        null,
                        rpPaperMoney(rpSum(rows, 'amount')),
                        rpPaperMoney(shownRepaid),
                        rpPaperMoney(shownOwed),
                        null,
                        null,
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 144, child: hero),
        RgCard(
          padding: const EdgeInsets.all(18),
          child: RgTable(
            empty: l10n.rpNoDebts,
            rowHeight: 52,
            headHeight: 30,
            minFlexWidth: 150,
            columns: [
              RgCol(l10n.rpDebtor),
              RgCol('${l10n.rpOrder} · ${l10n.rpTaken}', width: 104),
              RgCol(l10n.rpNote, width: 128),
              RgCol(l10n.rpAmount, width: 92, right: true),
              RgCol(l10n.rpRepaid, width: 128, right: true),
              RgCol(l10n.rpLeftToPay, width: 100, right: true),
            ],
            rows: [
              for (final r in rows)
                RgRow([
                  RgTwo(
                    r.s('debtorName') ?? '—',
                    [
                      r.s('debtorKind') == 'STAFF'
                          ? l10n.rpStaffMember
                          : l10n.rpGuest,
                      r.s('debtorPhone'),
                    ].whereType<String>().join(' · '),
                    weight: rgW8,
                  ),
                  RgTwo(
                    r.has('orderNumber') ? '№${r.i('orderNumber')}' : '—',
                    rpWhen(r.at('createdAt')),
                  ),
                  r.s('note') == null
                      ? const RgNum(
                          '—',
                          weight: rgW6,
                          color: AppColors.ink3,
                          right: false,
                        )
                      : RgText(
                          r.s('note')!,
                          size: 13,
                          weight: rgW6,
                          color: AppColors.ink2,
                          maxLines: 2,
                        ),
                  RgNum(rpMoney(r.n('amount'))),
                  r.n('repaidAmount') > 0
                      ? Tooltip(
                          message: [
                            for (final p in r.l('payments'))
                              '${rpWhen(p.at('createdAt'))} · ${rpMoney(p.n('amount'))} · ${method(p)}',
                          ].join('\n'),
                          child: RgTwo(
                            rpMoney(r.n('repaidAmount')),
                            repaidNote(r),
                            right: true,
                          ),
                        )
                      // Долг закрыт без платежей (списан): суммы нет, а
                      // дата закрытия видна, как в прежней колонке «Погашен».
                      : r.has('closedAt')
                      ? RgTwo('—', repaidNote(r), right: true, weight: rgW6)
                      : const RgDash(),
                  r.n('remaining') > 0
                      ? RgNum(rpMoney(r.n('remaining')), weight: rgW8)
                      : const RgDash(),
                ]),
            ],
            total: [
              RgText(l10n.rpTotal, weight: rgW8),
              null,
              null,
              RgNum(rpMoney(rpSum(rows, 'amount')), weight: rgW8),
              RgNum(rpMoney(shownRepaid), weight: rgW8),
              RgNum(rpMoney(shownOwed), weight: rgW8, color: AppColors.tintInk),
            ],
          ),
        ),
      ],
    );
  }
}
