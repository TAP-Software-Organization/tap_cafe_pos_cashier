import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../services/reports_api_service.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import 'report_kit.dart';

/// «Касса за день / смену» — the cabinet's ShiftCashTab, read from the box
/// (`/reports/shift-cash`, box 1.1.20 on). Per shift: who opened and closed
/// it, what the system took by method, the till's own money, what the drawer
/// and the terminal should hold, what was counted, the difference — explained
/// and not — and the real money of the shift; then each day and the period.
///
/// Правило сверки (Rasul, 8 Dec 2026): необъяснённая разница фиксируется как
/// реальные деньги сразу при закрытии смены; объяснения пишет админ в
/// кабинете, на кассе они только видны.
///
/// An older box answers 404: the screen says which box version has it.
class ShiftCashReport extends StatelessWidget {
  const ShiftCashReport({
    super.key,
    required this.api,
    required this.period,
    required this.reloadKey,
  });

  final ReportsApiService api;
  final ReportPeriod period;
  final Object reloadKey;

  /// Shifts are picked by the day they opened on; hours do not cut a shift.
  Map<String, String> get _query => {
    for (final e in period.query.entries)
      if (!e.key.startsWith('time')) e.key: e.value,
  };

  Future<ReportJson> _load() async {
    try {
      return await api.fetchReport('shift-cash', query: _query);
    } on BoxTooOld {
      return const ReportJson({_tooOld: true});
    }
  }

  static const _tooOld = '__boxTooOld';

  @override
  Widget build(BuildContext context) {
    return ReportLoader(
      reloadKey: reloadKey,
      load: _load,
      builder: (context, d) =>
          d.has(_tooOld) ? const _NeedsNewerBox() : ShiftCashBody(d),
    );
  }
}

class _NeedsNewerBox extends StatelessWidget {
  const _NeedsNewerBox();

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return RpPanel(
      title: l10n.rpShiftCash,
      child: RpEmpty(l10n.rpShiftCashNeedsBox),
    );
  }
}

/// «Смена 08.12 10:02 – 09.12 01:40, кассир Аман».
String shiftCashLabel(AppLocalizations l10n, ReportJson s) {
  final opened = s.at('openedAt');
  final closed = s.at('closedAt');
  final start = rpWhen(opened);
  final String end;
  if (closed == null) {
    end = l10n.rpShiftStillOpen;
  } else if (opened != null &&
      closed.year == opened.year &&
      closed.month == opened.month &&
      closed.day == opened.day) {
    end =
        '${closed.hour.toString().padLeft(2, '0')}:${closed.minute.toString().padLeft(2, '0')}';
  } else {
    end = rpWhen(closed);
  }
  final who = s.o('openedBy').s('name') ?? s.o('closedBy').s('name');
  return l10n.rpShiftLabel(start, end) +
      (who == null ? '' : ', ${l10n.rpShiftCashier(who)}');
}

String _kind(AppLocalizations l10n, String? kind) => switch (kind) {
  'LATE_PAYMENT' => l10n.reconKindLatePayment,
  'WRONG_METHOD' => l10n.reconKindWrongMethod,
  'UNRECORDED_EXPENSE' => l10n.reconKindUnrecordedExpense,
  'COUNT_ERROR' => l10n.reconKindCountError,
  _ => l10n.reconKindOther,
};

/// Signed money: `+12.00 m` / `−12.00 m` / `0.00 m`.
String _signed(double v) {
  if (v.abs() < 0.005) return rpMoney(0);
  return v < 0 ? '−${rpMoney(-v)}' : '+${rpMoney(v)}';
}

Color? _tone(double? v) => v == null || v.abs() < 0.005
    ? null
    : (v < 0 ? AppColors.textError : AppColors.textWarning);

class ShiftCashBody extends StatelessWidget {
  const ShiftCashBody(this.d, {super.key});

  final ReportJson d;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final t = d.o('totals');
    final shifts = d.l('shifts');
    final days = d.l('days');
    final unexplained = t.o('unexplained').n('total');

    return RpBody(
      children: [
        RpKpiGrid(
          children: [
            RpKpi(
              label: l10n.rpSystemTotal,
              value: rpMoney(t.o('system').n('total')),
              hint: l10n.rpShiftsCount(t.i('shifts')),
            ),
            RpKpi(
              label: l10n.rpCountedCash,
              value: rpMoney(t.o('counted').n('cash')),
            ),
            RpKpi(
              label: l10n.rpTillShortSurplus,
              value: _signed(unexplained),
              tone: unexplained < -0.004 ? DsTone.error : DsTone.neutral,
            ),
            RpKpi(
              label: l10n.rpRealMoney,
              value: rpMoney(t.n('realMoney')),
              tone: DsTone.brand,
            ),
          ],
        ),
        Text(
          l10n.rpShiftCashRule,
          style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
        ),
        if (shifts.isEmpty)
          RpPanel(title: l10n.rpShiftCash, child: RpEmpty(l10n.rpNoShifts))
        else
          for (final s in shifts)
            RpPanel(
              title: shiftCashLabel(l10n, s),
              subtitle: s.s('closedAt') == null
                  ? null
                  : l10n.rpShiftClosedBy(s.o('closedBy').s('name') ?? '—'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CashLines(s),
                  for (final e in s.l('explanations'))
                    if (e.s('reversalOf') == null)
                      _Explanation(e, kind: _kind(l10n, e.s('kind'))),
                ],
              ),
            ),
        if (days.length > 1 || shifts.length > 1)
          RpPanel(
            title: l10n.rpDayByDay,
            child: RpTable(
              columns: [
                RpCol(l10n.rpDate),
                RpCol(l10n.rpShiftsColumn, numeric: true, flex: 1),
                RpCol(l10n.rpSystemTotal, numeric: true),
                RpCol(l10n.rpTillShortSurplus, numeric: true),
                RpCol(l10n.rpRealMoney, numeric: true),
              ],
              rows: [
                for (final day in days)
                  [
                    rpDayMonth(rpYmd(day.s('day')) ?? DateTime(2000)),
                    '${day.i('shifts')}',
                    rpMoney(day.o('system').n('total')),
                    _signed(day.o('unexplained').n('total')),
                    RpStrong(rpMoney(day.n('realMoney'))),
                  ],
              ],
              totals: [
                l10n.rpTotal,
                '${t.i('shifts')}',
                rpMoney(t.o('system').n('total')),
                _signed(unexplained),
                rpMoney(t.n('realMoney')),
              ],
            ),
          ),
      ],
    );
  }
}

/// The money of one shift as plain lines, top to bottom — the same order as
/// the cabinet's `cashLines`.
class CashLines extends StatelessWidget {
  const CashLines(this.s, {super.key});

  final ReportJson s;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final sys = s.o('system');
    final till = s.o('till');
    final exp = s.o('expected');
    final cnt = s.o('counted');
    final diff = s.o('difference');
    double? opt(ReportJson o, String k) => o.has(k) ? o.n(k) : null;
    final diffCash = opt(diff, 'cash');
    final diffCard = opt(diff, 'card');
    final unexplained = s.o('unexplained').n('total');

    final rows = <Widget>[
      _Line(l10n.rpSystemTotal, rpMoney(sys.n('total')), strong: true),
      _Line(l10n.paymentCash, rpMoney(sys.n('cash')), indent: true),
      _Line(l10n.paymentCard, rpMoney(sys.n('card')), indent: true),
      if (sys.n('other') != 0)
        _Line(l10n.rpOtherMethods, rpMoney(sys.n('other')), indent: true),
      _Line(l10n.rpTillMoney, '', strong: true),
      _Line(l10n.drawerCashIn, _signed(till.n('cashIn')), indent: true),
      _Line(l10n.drawerExpenses, _signed(-till.n('expenses')), indent: true),
      _Line(l10n.drawerAdvances, _signed(-till.n('advances')), indent: true),
      _Line(l10n.drawerCashOut, _signed(-till.n('cashOut')), indent: true),
      _Line(l10n.rpExpected, '', strong: true),
      _Line(l10n.rpDrawerCash, rpMoney(exp.n('cash')), indent: true),
      _Line(l10n.rpCardTerminal, rpMoney(exp.n('card')), indent: true),
      _Line(l10n.rpCounted, '', strong: true),
      _Line(
        l10n.rpDrawerCash,
        cnt.has('cash') ? rpMoney(cnt.n('cash')) : l10n.rpNotCounted,
        indent: true,
      ),
      _Line(
        l10n.rpCardTerminal,
        cnt.has('card') ? rpMoney(cnt.n('card')) : l10n.rpNotCounted,
        indent: true,
      ),
      _Line(
        l10n.cashDifference,
        _signed(diff.n('total')),
        strong: true,
        color: _tone(diff.n('total')),
      ),
      _Line(
        l10n.paymentCash,
        diffCash == null ? '—' : _signed(diffCash),
        indent: true,
        color: _tone(diffCash),
      ),
      _Line(
        l10n.paymentCard,
        diffCard == null ? '—' : _signed(diffCard),
        indent: true,
        color: _tone(diffCard),
      ),
      _Line(
        l10n.rpExplained,
        _signed(s.o('explained').n('total')),
        indent: true,
      ),
      _Line(
        l10n.rpTillShortSurplus,
        _signed(unexplained),
        indent: true,
        color: _tone(unexplained),
        key: const ValueKey('shift-unexplained'),
      ),
      _Line(l10n.rpRealMoney, rpMoney(s.n('realMoney')), strong: true),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(
    this.label,
    this.value, {
    super.key,
    this.strong = false,
    this.indent = false,
    this.color,
  });

  final String label;
  final String value;
  final bool strong;
  final bool indent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final base = strong ? AppStyle.labelSm : AppStyle.paraSm;
    final style = base.copyWith(
      color:
          color ?? (indent ? AppColors.textSecondary : AppColors.textPrimary),
    );
    return Padding(
      padding: EdgeInsets.only(
        left: indent ? AppSpace.s4 : 0,
        top: strong ? AppSpace.s2 : 2,
        bottom: 2,
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}

/// One explanation the admin wrote in the cabinet; a taken-back one is struck.
class _Explanation extends StatelessWidget {
  const _Explanation(this.e, {required this.kind});

  final ReportJson e;
  final String kind;

  @override
  Widget build(BuildContext context) {
    final reversed = e.raw['reversed'] == true;
    final style = AppStyle.paraSm.copyWith(
      color: AppColors.textSecondary,
      decoration: reversed ? TextDecoration.lineThrough : null,
    );
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              '$kind · ${e.s('comment') ?? ''}'
              '${e.s('createdByName') == null ? '' : ' (${e.s('createdByName')})'}',
              style: style,
            ),
          ),
          Text(_signed(e.n('amount')), style: style),
        ],
      ),
    );
  }
}
