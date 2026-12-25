import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../models/report_shift.dart';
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
    this.onOpenShift,
  });

  final ReportsApiService api;
  final ReportPeriod period;
  final Object reloadKey;

  /// «Отчёты за смену» — the manager has just counted this shift's money and
  /// wants to see what was sold in it (Rasul, 21 Dec 2026). Null where there
  /// is nowhere to go: a screen that does not carry the reports with it.
  final void Function(ReportShift shift)? onOpenShift;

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
      builder: (context, d) => d.has(_tooOld)
          ? const _NeedsNewerBox()
          : ShiftCashBody(d, onOpenShift: onOpenShift),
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

/// То же для отчётов, которые показывают деньги кассы рядом («Общий
/// отчёт»): знак ставится одним способом.
String rpSigned(double v) => _signed(v);

Color? _tone(double? v) => v == null || v.abs() < 0.005
    ? null
    : (v < 0 ? AppColors.textError : AppColors.textWarning);

class ShiftCashBody extends StatelessWidget {
  const ShiftCashBody(this.d, {super.key, this.onOpenShift});

  final ReportJson d;
  final void Function(ReportShift shift)? onOpenShift;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final t = d.o('totals');
    final shifts = d.l('shifts');
    final days = d.l('days');
    final unexplained = t.o('unexplained').n('total');

    return RpBody(
      children: [
        // Прежние четыре цифры — листу; на экране они же стоят двумя
        // крупными итогами с пояснением под каждым.
        RpPaperOnly(
          child: RpKpiGrid(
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
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: RpHero(
                label: l10n.rpRealMoney,
                value: rpMoney(t.n('realMoney')),
                color: AppColors.ok,
                hint:
                    '${l10n.rpSystemTotal} ${rpMoney(t.o('system').n('total'))}'
                    ' · ${l10n.rpShiftsCount(t.i('shifts'))}',
              ),
            ),
            const SizedBox(width: AppSpace.g4),
            Expanded(
              child: RpHero(
                label: l10n.rpTillShortSurplus,
                value: _signed(unexplained),
                color: unexplained < -0.004 ? AppColors.tintInk : AppColors.ink,
                hint:
                    '${l10n.rpCountedCash} '
                    '${rpMoney(t.o('counted').n('cash'))}',
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.g5),
          child: Text(
            l10n.rpShiftCashRule,
            style: AppStyle.caption.copyWith(color: AppColors.ink2),
          ),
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
              trailing: onOpenShift == null
                  ? null
                  : GlassPill(
                      height: AppLayout.touchMin,
                      tone: GlassPillTone.strong,
                      blur: false,
                      icon: Icons.bar_chart,
                      label: l10n.rpOpenReports,
                      onPressed: () =>
                          onOpenShift!(ReportShift.fromJson(s.raw)),
                    ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SalesLines(s),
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

/// Что продали за смену — те же строки и в том же порядке, что на ленте,
/// которая выходит при закрытии (Расул, 21 дек 2026: «чтобы на экране была
/// вся информация, которая есть на чеке»).
///
/// Строки, которых в этом кафе не бывает, не печатаются и здесь: «Время
/// столов 0.00» в обычном кафе — повод гадать, что это такое и почему ноль.
/// Отмены, наоборот, показываются всегда: «Отменено заказов 0» говорит, что
/// смена прошла чисто, а пустое место этого не говорит.
///
/// Старый бокс продаж не отдаёт — тогда блока просто нет, и экран остаётся
/// таким, каким был.
class SalesLines extends StatelessWidget {
  const SalesLines(this.s, {super.key});

  final ReportJson s;

  @override
  Widget build(BuildContext context) {
    if (!s.has('sales')) return const SizedBox.shrink();
    final l10n = l10nOf(context);
    final v = s.o('sales');
    final bills = v.i('bills');
    final revenue = v.n('revenue');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RpLine(l10n.rpShiftSales, '', strong: true),
        RpLine(l10n.rpShiftBills, '$bills', indent: true),
        RpLine(
          l10n.rpShiftAverage,
          rpMoney(bills > 0 ? revenue / bills : 0),
          indent: true,
        ),
        RpLine(l10n.rpShiftDishes, rpMoney(v.n('dishes')), indent: true),
        if (v.n('tableTime') != 0)
          RpLine(
            l10n.rpShiftTableTime,
            rpMoney(v.n('tableTime')),
            indent: true,
          ),
        if (v.n('serviceCharges') != 0)
          RpLine(
            l10n.rpShiftService,
            rpMoney(v.n('serviceCharges')),
            indent: true,
          ),
        if (v.n('delivery') != 0)
          RpLine(l10n.rpDelivery, rpMoney(v.n('delivery')), indent: true),
        if (v.n('booking') != 0)
          RpLine(l10n.rpShiftBooking, rpMoney(v.n('booking')), indent: true),
        if (v.n('tax') != 0)
          RpLine(l10n.rpShiftTax, rpMoney(v.n('tax')), indent: true),
        if (v.n('discounts') != 0)
          RpLine(
            l10n.rpShiftDiscounts,
            _signed(-v.n('discounts')),
            indent: true,
          ),
        RpLine(l10n.rpShiftRevenue, rpMoney(revenue), strong: true),
        if (v.n('onCredit') != 0)
          RpLine(l10n.rpShiftOnCredit, rpMoney(v.n('onCredit')), indent: true),
        RpLine(l10n.rpShiftCancels, '', strong: true),
        RpLine(
          l10n.rpShiftCancelled,
          v.i('cancelledCount') == 0
              ? '0'
              : '${v.i('cancelledCount')} · ${rpMoney(v.n('cancelledTotal'))}'
                    ' · ${l10n.rpShiftPortions(v.i('cancelledItemsCount'))}',
          indent: true,
          color: v.i('cancelledCount') == 0 ? null : AppColors.textWarning,
        ),
        RpLine(
          l10n.rpShiftVoidedItems,
          v.i('voidedItemsCount') == 0
              ? '0'
              : '${l10n.rpShiftPortions(v.i('voidedItemsCount'))}'
                    ' · ${rpMoney(v.n('voidedItemsTotal'))}',
          indent: true,
          color: v.i('voidedItemsCount') == 0 ? null : AppColors.textWarning,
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
      RpLine(l10n.rpSystemTotal, rpMoney(sys.n('total')), strong: true),
      RpLine(l10n.paymentCash, rpMoney(sys.n('cash')), indent: true),
      RpLine(l10n.paymentCard, rpMoney(sys.n('card')), indent: true),
      if (sys.n('other') != 0)
        RpLine(l10n.rpOtherMethods, rpMoney(sys.n('other')), indent: true),
      RpLine(l10n.rpTillMoney, '', strong: true),
      // С чем ящик открыли (Расул, 25 дек 2026). Число — как его прислал
      // бокс; на лист строка не идёт, он остаётся прежним.
      if (s.has('openingCash'))
        RpScreenLine(
          l10n.repGlassOpeningCash,
          _signed(s.n('openingCash')),
          indent: true,
          key: const ValueKey('shift-opening-cash'),
        ),
      RpLine(l10n.drawerCashIn, _signed(till.n('cashIn')), indent: true),
      RpLine(l10n.drawerExpenses, _signed(-till.n('expenses')), indent: true),
      RpLine(l10n.drawerAdvances, _signed(-till.n('advances')), indent: true),
      RpLine(l10n.drawerCashOut, _signed(-till.n('cashOut')), indent: true),
      RpLine(l10n.rpExpected, '', strong: true),
      RpLine(l10n.rpDrawerCash, rpMoney(exp.n('cash')), indent: true),
      RpLine(l10n.rpCardTerminal, rpMoney(exp.n('card')), indent: true),
      RpLine(l10n.rpCounted, '', strong: true),
      RpLine(
        l10n.rpDrawerCash,
        cnt.has('cash') ? rpMoney(cnt.n('cash')) : l10n.rpNotCounted,
        indent: true,
      ),
      RpLine(
        l10n.rpCardTerminal,
        cnt.has('card') ? rpMoney(cnt.n('card')) : l10n.rpNotCounted,
        indent: true,
      ),
      RpLine(
        l10n.cashDifference,
        _signed(diff.n('total')),
        strong: true,
        color: _tone(diff.n('total')),
      ),
      RpLine(
        l10n.paymentCash,
        diffCash == null ? '—' : _signed(diffCash),
        indent: true,
        color: _tone(diffCash),
      ),
      RpLine(
        l10n.paymentCard,
        diffCard == null ? '—' : _signed(diffCard),
        indent: true,
        color: _tone(diffCard),
      ),
      RpLine(
        l10n.rpExplained,
        _signed(s.o('explained').n('total')),
        indent: true,
      ),
      RpLine(
        l10n.rpTillShortSurplus,
        _signed(unexplained),
        indent: true,
        color: _tone(unexplained),
        key: const ValueKey('shift-unexplained'),
      ),
      RpLine(l10n.rpRealMoney, rpMoney(s.n('realMoney')), strong: true),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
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
    final style = AppStyle.caption.copyWith(
      color: AppColors.ink2,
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
