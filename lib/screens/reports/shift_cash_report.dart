import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../models/report_shift.dart';
import '../../services/reports_api_service.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import 'report_glass.dart';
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
    this.selected,
  });

  final ReportsApiService api;
  final ReportPeriod period;
  final Object reloadKey;

  /// «Отчёты за смену» — the manager has just counted this shift's money and
  /// wants to see what was sold in it (Rasul, 21 Dec 2026). Null where there
  /// is nowhere to go: a screen that does not carry the reports with it.
  final void Function(ReportShift shift)? onOpenShift;

  /// Куда экран пишет смену, открытую в правой панели: по ней вкладка
  /// «Отчёты» ставит плитку «Отчёты за смену» в колонку действий.
  final ValueNotifier<ReportShift?>? selected;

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
          : ShiftCashBody(d, onOpenShift: onOpenShift, selected: selected),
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

/// Signed money for the screen: `+12 m` / `−12.50 m` / `0 m`.
String _signed(double v, {String Function(num) money = rpMoney}) {
  if (v.abs() < 0.005) return money(0);
  return v < 0 ? '−${money(-v)}' : '+${money(v)}';
}

/// То же для листа: `+12.00 m` / `−12.00 m` / `0.00 m` — на бумаге сумма
/// всегда с двумя знаками.
String _paperSigned(double v) => _signed(v, money: rpPaperMoney);

/// То же для отчётов, которые показывают деньги кассы рядом («Общий
/// отчёт»): знак ставится одним способом.
String rpSigned(double v, {String Function(num) money = rpMoney}) =>
    _signed(v, money: money);

Color? _tone(double? v) => v == null || v.abs() < 0.005
    ? null
    : (v < 0 ? AppColors.textError : AppColors.textWarning);

/// «10.12 09:02 – 23:40»: когда смена шла. У открытой вместо конца «…».
String _span(ReportJson s) {
  final opened = s.at('openedAt');
  final closed = s.at('closedAt');
  final String end;
  if (closed == null) {
    end = '…';
  } else if (opened != null &&
      closed.year == opened.year &&
      closed.month == opened.month &&
      closed.day == opened.day) {
    end =
        '${closed.hour.toString().padLeft(2, '0')}:${closed.minute.toString().padLeft(2, '0')}';
  } else {
    end = rpWhen(closed);
  }
  return '${rpWhen(opened)} – $end';
}

/// Раскладка макета `GlassRepCash`: два главных числа, под ними слева
/// список смен (или дней), справа — выбранная смена с вкладками «Деньги /
/// Продажи».
///
/// Цифры и строки — те же, что были одним длинным списком; тот список и
/// сейчас лежит в дереве невидимым, из него собирается печатный лист.
class ShiftCashBody extends StatefulWidget {
  const ShiftCashBody(this.d, {super.key, this.onOpenShift, this.selected});

  final ReportJson d;
  final void Function(ReportShift shift)? onOpenShift;
  final ValueNotifier<ReportShift?>? selected;

  @override
  State<ShiftCashBody> createState() => _ShiftCashBodyState();
}

class _ShiftCashBodyState extends State<ShiftCashBody> {
  bool _byDays = false;
  bool _sales = false;
  String? _shiftId;
  String? _day;
  final _list = ScrollController();

  List<ReportJson> get _shifts => widget.d.l('shifts');
  List<ReportJson> get _days => widget.d.l('days');

  ReportJson? get _shift {
    final shifts = _shifts;
    if (shifts.isEmpty) return null;
    return shifts.where((s) => s.s('id') == _shiftId).firstOrNull ??
        shifts.first;
  }

  ReportJson? get _dayRow {
    final days = _days;
    if (days.isEmpty) return null;
    return days.where((d) => d.s('day') == _day).firstOrNull ?? days.first;
  }

  @override
  void initState() {
    super.initState();
    _announce();
  }

  @override
  void didUpdateWidget(ShiftCashBody old) {
    super.didUpdateWidget(old);
    _announce();
  }

  /// Кто последним назвал вкладке смену: отчёт ушёл с экрана (ошибка,
  /// другой период) — и названная им смена уходит вместе с ним, если её
  /// уже не назвал заново следующий.
  static final _owners = Expando<Object>();

  @override
  void dispose() {
    final out = widget.selected;
    if (out != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!identical(_owners[out], this)) return;
        _owners[out] = null;
        out.value = null;
      });
    }
    _list.dispose();
    super.dispose();
  }

  /// Говорит вкладке, какая смена открыта. После кадра: плитка справа
  /// перерисовывается, а во время сборки этого делать нельзя.
  void _announce() {
    final out = widget.selected;
    if (out == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _owners[out] = this;
      final s = _byDays ? null : _shift;
      final next = s == null ? null : ReportShift.fromJson(s.raw);
      if (out.value?.id != next?.id) out.value = next;
    });
  }

  void _set(VoidCallback change) {
    setState(change);
    _announce();
  }

  void _page(int dir) {
    if (!_list.hasClients) return;
    final p = _list.position;
    _list.animateTo(
      (p.pixels + dir * (p.viewportDimension - 56)).clamp(
        0.0,
        p.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final d = widget.d;
    final t = d.o('totals');
    final shifts = _shifts;
    final days = _days;
    final unexplained = t.o('unexplained').n('total');
    final narrow = GlassLayout.of(context).narrow;

    return RgFill(
      minFill: 420,
      children: [
        // Прежний экран целиком — листу: четыре цифры, каждая смена
        // строками, таблица по дням.
        RpPaperOnly(
          child: Column(
            children: [
              RpKpiGrid(
                children: [
                  RpKpi(
                    label: l10n.rpSystemTotal,
                    value: rpPaperMoney(t.o('system').n('total')),
                    hint: l10n.rpShiftsCount(t.i('shifts')),
                  ),
                  RpKpi(
                    label: l10n.rpCountedCash,
                    value: rpPaperMoney(t.o('counted').n('cash')),
                  ),
                  RpKpi(
                    label: l10n.rpTillShortSurplus,
                    value: _paperSigned(unexplained),
                    tone: unexplained < -0.004 ? DsTone.error : DsTone.neutral,
                  ),
                  RpKpi(
                    label: l10n.rpRealMoney,
                    value: rpPaperMoney(t.n('realMoney')),
                    tone: DsTone.brand,
                  ),
                ],
              ),
              if (shifts.isEmpty)
                RpPanel(
                  title: l10n.rpShiftCash,
                  child: RpEmpty(l10n.rpNoShifts),
                )
              else
                for (final s in shifts)
                  RpPanel(
                    title: shiftCashLabel(l10n, s),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [SalesLines(s), CashLines(s)],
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
                          rpPaperMoney(day.o('system').n('total')),
                          _paperSigned(day.o('unexplained').n('total')),
                          RpStrong(rpPaperMoney(day.n('realMoney'))),
                        ],
                    ],
                    totals: [
                      l10n.rpTotal,
                      '${t.i('shifts')}',
                      rpPaperMoney(t.o('system').n('total')),
                      _paperSigned(unexplained),
                      rpPaperMoney(t.n('realMoney')),
                    ],
                  ),
                ),
            ],
          ),
        ),
        RgHeroes(
          children: [
            RgHero(
              label: l10n.rpRealMoney,
              value: rpMoney(t.n('realMoney')),
              color: AppColors.ok,
              note: rgNote(
                '${l10n.rpSystemTotal} **${rpMoney(t.o('system').n('total'))}**'
                ' · ${l10n.rpShiftsCount(t.i('shifts'))}',
              ),
            ),
            RgHero(
              label: l10n.rpTillShortSurplus,
              value: _signed(unexplained),
              color: unexplained < -0.004 ? AppColors.tintInk : AppColors.ink,
              note: rgNote(
                '${l10n.rpCountedCash} '
                '**${rpMoney(t.o('counted').n('cash'))}**',
              ),
            ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: narrow ? 224 : 290, child: _listCard(context)),
            const SizedBox(width: AppSpace.g4),
            Expanded(child: _detailCard(context)),
          ],
        ),
      ],
    );
  }

  // ------------------------------------------------------------- список

  Widget _listCard(BuildContext context) {
    final l10n = l10nOf(context);
    final rows = _byDays ? _days : _shifts;
    final current = _byDays ? _dayRow : _shift;
    return RgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final byDays in const [false, true]) ...[
                if (byDays) const SizedBox(width: 4),
                Expanded(
                  child: GlassPill(
                    key: ValueKey(byDays ? 'cash-by-days' : 'cash-by-shifts'),
                    label: byDays ? l10n.rpByDays : l10n.rpByShifts,
                    selected: _byDays == byDays,
                    tone: GlassPillTone.flat,
                    height: 40,
                    horizontalPadding: 8,
                    expand: true,
                    blur: false,
                    onPressed: () => _set(() => _byDays = byDays),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.g3),
          Expanded(
            child: rows.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(AppSpace.g4),
                    child: RgText(
                      l10n.rpNoShifts,
                      size: 14,
                      weight: rgW6,
                      color: AppColors.ink3,
                      maxLines: 3,
                    ),
                  )
                : ListView.builder(
                    controller: _list,
                    padding: EdgeInsets.zero,
                    itemExtent: 56,
                    itemCount: rows.length,
                    itemBuilder: (context, i) {
                      final r = rows[i];
                      final on = identical(r.raw, current?.raw);
                      return _byDays
                          ? _dayTile(context, r, on, i == rows.length - 1)
                          : _shiftTile(context, r, on, i == rows.length - 1);
                    },
                  ),
          ),
          RgMore(
            controller: _list,
            total: rows.length,
            rowHeight: 56,
            onUp: () => _page(-1),
            onDown: () => _page(1),
          ),
        ],
      ),
    );
  }

  Widget _tile({
    required Key key,
    required String top,
    required String sub,
    required Widget mark,
    required bool on,
    required bool last,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      selected: on,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: on ? AppColors.soft : null,
            borderRadius: on ? BorderRadius.circular(AppRadius.inner) : null,
            border: on
                ? Border.all(color: AppColors.ink, width: 2)
                : last
                ? null
                : const Border(bottom: BorderSide(color: AppColors.hair)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Часы смены целиком: на узком экране — в две строки, а
                    // не обрезаны до «24.12 09:02 – …».
                    RgText(
                      top,
                      size: 14,
                      weight: on ? rgW8 : rgW7,
                      lh: 17,
                      maxLines: 2,
                    ),
                    RgText(
                      sub,
                      size: 13,
                      weight: rgW6,
                      color: AppColors.ink3,
                      lh: 16,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              mark,
            ],
          ),
        ),
      ),
    );
  }

  /// Справа в строке — чем кончилась сверка: «идёт», «сошлось» или разница.
  Widget _mark(BuildContext context, double? diff, {bool running = false}) {
    final l10n = l10nOf(context);
    if (running) {
      return GlassChip(
        label: l10n.repGlassShiftRunning,
        kind: GlassChipKind.ok,
      );
    }
    if (diff == null) {
      return RgText(
        l10n.rpNotCounted,
        size: 13,
        weight: rgW6,
        color: AppColors.ink3,
      );
    }
    if (diff.abs() < 0.005) {
      return RgText(
        l10n.rpShiftEven,
        size: 13,
        weight: rgW7,
        color: AppColors.ok,
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 96),
      child: RgNum(
        _signed(diff),
        size: 14,
        weight: rgW8,
        color: diff < 0 ? AppColors.tintInk : AppColors.waitInk,
      ),
    );
  }

  Widget _shiftTile(BuildContext context, ReportJson s, bool on, bool last) {
    final running = s.at('closedAt') == null;
    final counted = s.o('counted').has('cash') || s.o('counted').has('card');
    return _tile(
      key: ValueKey('cash-shift-${s.s('id')}'),
      top: _span(s),
      sub: s.o('openedBy').s('name') ?? s.o('closedBy').s('name') ?? '—',
      // Та же разница, что в шапке и у дней: необъяснённая («недостача /
      // излишек»), а не разница до объяснений.
      mark: _mark(
        context,
        counted ? s.o('unexplained').n('total') : null,
        running: running,
      ),
      on: on,
      last: last,
      onTap: () => _set(() => _shiftId = s.s('id')),
    );
  }

  Widget _dayTile(BuildContext context, ReportJson day, bool on, bool last) {
    final l10n = l10nOf(context);
    return _tile(
      key: ValueKey('cash-day-${day.s('day')}'),
      top: rpDayMonth(rpYmd(day.s('day')) ?? DateTime(2000)),
      sub: l10n.rpShiftsCount(day.i('shifts')),
      // День без пересчёта «сошлось» не получает: ноль там — не сверка, а
      // её отсутствие.
      mark: _mark(
        context,
        day.o('counted').has('cash') || day.o('counted').has('card')
            ? day.o('unexplained').n('total')
            : null,
      ),
      on: on,
      last: last,
      onTap: () => _set(() => _day = day.s('day')),
    );
  }

  // ------------------------------------------------------------ подробно

  Widget _detailCard(BuildContext context) {
    final l10n = l10nOf(context);
    final Widget child;
    if (_byDays) {
      final day = _dayRow;
      child = day == null
          ? _nothing(l10n.rpNoShifts)
          : _DayDetail(day: day, totals: widget.d.o('totals'));
    } else {
      final s = _shift;
      child = s == null
          ? _nothing(l10n.rpNoShifts)
          : _ShiftDetail(
              s,
              sales: _sales && s.has('sales'),
              onTab: (v) => setState(() => _sales = v),
              onOpen: widget.selected == null && widget.onOpenShift != null
                  ? () => widget.onOpenShift!(ReportShift.fromJson(s.raw))
                  : null,
            );
    }
    return RgCard(
      padding: const EdgeInsets.all(18),
      child: SingleChildScrollView(child: child),
    );
  }

  Widget _nothing(String text) =>
      RgText(text, size: 14, weight: rgW6, color: AppColors.ink3, maxLines: 3);
}

/// Строка «название — значение» правой панели: 14/600 серым и 14/700;
/// итоговая — 14/800 и 15/800.
class _Line extends StatelessWidget {
  const _Line(
    this.label,
    this.value, {
    super.key,
    this.strong = false,
    this.color,
  });

  final String label;
  final String value;
  final bool strong;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: Padding(
        padding: EdgeInsets.only(left: strong ? 0 : 14),
        child: Row(
          children: [
            Expanded(
              child: RgText(
                label,
                size: 14,
                weight: strong ? rgW8 : rgW6,
                color: strong ? AppColors.ink : AppColors.ink2,
              ),
            ),
            if (value.isNotEmpty) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: RgNum(
                  value,
                  size: strong ? 15 : 14,
                  weight: strong ? rgW8 : rgW7,
                  color: color ?? AppColors.ink,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Выбранная смена: шапка, вкладки «Деньги / Продажи» и сами цифры.
class _ShiftDetail extends StatelessWidget {
  const _ShiftDetail(
    this.s, {
    required this.sales,
    required this.onTab,
    this.onOpen,
  });

  final ReportJson s;
  final bool sales;
  final ValueChanged<bool> onTab;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final closed = s.s('closedAt') != null;
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 480;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RgText(
                        rpScreenText(shiftCashLabel(l10n, s)),
                        size: 16,
                        weight: rgW8,
                        lh: 20,
                        maxLines: compact ? 2 : 1,
                      ),
                      if (closed)
                        RgText(
                          l10n.rpShiftClosedBy(
                            s.o('closedBy').s('name') ?? '—',
                          ),
                          size: 13,
                          weight: rgW6,
                          color: AppColors.ink3,
                          lh: 16,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.g4),
                GlassPill(
                  key: const ValueKey('cash-tab-money'),
                  label: l10n.repGlassMoney,
                  selected: !sales,
                  tone: GlassPillTone.flat,
                  height: 40,
                  horizontalPadding: compact ? 10 : 16,
                  blur: false,
                  onPressed: () => onTab(false),
                ),
                // Старый бокс продаж смены не отдаёт — и вкладки нет.
                if (s.has('sales')) ...[
                  const SizedBox(width: 4),
                  GlassPill(
                    key: const ValueKey('cash-tab-sales'),
                    label: l10n.rpSales,
                    selected: sales,
                    tone: GlassPillTone.flat,
                    height: 40,
                    horizontalPadding: compact ? 10 : 16,
                    blur: false,
                    onPressed: () => onTab(true),
                  ),
                ],
              ],
            ),
            if (onOpen != null) ...[
              const SizedBox(height: AppSpace.g3),
              Align(
                alignment: Alignment.centerLeft,
                child: GlassPill(
                  height: AppLayout.touchMin,
                  tone: GlassPillTone.strong,
                  blur: false,
                  icon: Icons.bar_chart,
                  label: l10n.rpOpenReports,
                  onPressed: onOpen,
                ),
              ),
            ],
            const SizedBox(height: AppSpace.g5),
            if (sales) _sold(context, compact) else _money(context, compact),
          ],
        );
      },
    );
  }

  /// Две колонки строк на широкой панели, одна под другой — на узкой.
  Widget _two(bool compact, List<Widget> left, List<Widget> right) {
    final a = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: left,
    );
    final b = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: right,
    );
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          a,
          const SizedBox(height: AppSpace.g3),
          b,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 100, child: a),
        const SizedBox(width: 28),
        Expanded(flex: 125, child: b),
      ],
    );
  }

  Widget _money(BuildContext context, bool compact) {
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
    final w = compact ? 88.0 : 116.0;
    final wd = compact ? 78.0 : 96.0;

    Widget recon(
      String label,
      String expected,
      String counted,
      double? d, {
      required bool last,
    }) => Container(
      height: 42,
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.hair)),
      ),
      child: Row(
        children: [
          Expanded(
            child: RgText(
              label,
              size: compact ? 13 : 14,
              maxLines: compact ? 2 : 1,
              lh: compact ? 16 : 18,
            ),
          ),
          SizedBox(
            width: w,
            child: RgNum(expected, color: AppColors.ink2),
          ),
          // Просвет между «ожидалось» и «пересчитано»: на узком экране
          // числа иначе стоят вплотную.
          const SizedBox(width: 8),
          SizedBox(
            width: w - 8,
            child: RgNum(counted, weight: rgW8),
          ),
          SizedBox(
            width: wd,
            child: RgNum(
              d == null ? '—' : _signed(d),
              weight: rgW8,
              color: _tone(d) ?? AppColors.ink,
            ),
          ),
        ],
      ),
    );

    Widget th(String label, double width) => SizedBox(
      width: width,
      child: RgText(
        label,
        size: 13,
        color: AppColors.ink3,
        lh: 15,
        align: TextAlign.right,
      ),
    );

    final results = <Widget>[
      RgStat(
        label: l10n.cashDifference,
        value: _signed(diff.n('total')),
        color: _tone(diff.n('total')) ?? AppColors.ink,
      ),
      RgStat(
        label: l10n.rpExplained,
        value: _signed(s.o('explained').n('total')),
      ),
      // Правило сверки — подсказкой у самой разницы: в режиме смен текста
      // под итогом нет.
      Tooltip(
        key: const ValueKey('shift-rule-hint'),
        message: l10n.rpShiftCashRule,
        triggerMode: TooltipTriggerMode.tap,
        showDuration: const Duration(seconds: 8),
        child: RgStat(
          key: const ValueKey('shift-unexplained'),
          label: l10n.rpTillShortSurplus,
          value: _signed(unexplained),
          color: _tone(unexplained) ?? AppColors.ink,
        ),
      ),
      RgStat(
        label: l10n.rpRealMoney,
        value: rpMoney(s.n('realMoney')),
        color: AppColors.ok,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _two(
          compact,
          [
            _Line(l10n.rpSystemTotal, rpMoney(sys.n('total')), strong: true),
            _Line(l10n.paymentCash, rpMoney(sys.n('cash'))),
            _Line(l10n.paymentCard, rpMoney(sys.n('card'))),
            if (sys.n('other') != 0)
              _Line(l10n.rpOtherMethods, rpMoney(sys.n('other'))),
          ],
          [
            _Line(l10n.rpTillMoney, '', strong: true),
            // С чем ящик открыли (Расул, 25 дек 2026). Число — как его
            // прислал бокс.
            if (s.has('openingCash'))
              _Line(
                l10n.repGlassOpeningCash,
                _signed(s.n('openingCash')),
                key: const ValueKey('shift-opening-cash'),
              ),
            _Line(l10n.drawerCashIn, _signed(till.n('cashIn'))),
            _Line(l10n.drawerExpenses, _signed(-till.n('expenses'))),
            _Line(l10n.drawerAdvances, _signed(-till.n('advances'))),
            _Line(l10n.drawerCashOut, _signed(-till.n('cashOut'))),
          ],
        ),
        const SizedBox(height: AppSpace.g5),
        SizedBox(
          height: 22,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              th(l10n.rpExpected, w),
              th(l10n.rpCounted, w),
              th(l10n.cashDifference, wd),
            ],
          ),
        ),
        recon(
          l10n.rpDrawerCash,
          rpMoney(exp.n('cash')),
          cnt.has('cash') ? rpMoney(cnt.n('cash')) : l10n.rpNotCounted,
          diffCash,
          last: false,
        ),
        recon(
          l10n.rpCardTerminal,
          rpMoney(exp.n('card')),
          cnt.has('card') ? rpMoney(cnt.n('card')) : l10n.rpNotCounted,
          diffCard,
          last: true,
        ),
        const SizedBox(height: AppSpace.g5),
        Container(
          padding: const EdgeInsets.only(top: 14),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.hair)),
          ),
          child: compact
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < results.length; i += 2) ...[
                      if (i > 0) const SizedBox(height: AppSpace.g4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: results[i]),
                          const SizedBox(width: AppSpace.g5),
                          Expanded(child: results[i + 1]),
                        ],
                      ),
                    ],
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 70, child: results[0]),
                    const SizedBox(width: AppSpace.g5),
                    Expanded(flex: 80, child: results[1]),
                    const SizedBox(width: AppSpace.g5),
                    Expanded(flex: 190, child: results[2]),
                    const SizedBox(width: AppSpace.g5),
                    Expanded(flex: 120, child: results[3]),
                  ],
                ),
        ),
        for (final e in s.l('explanations'))
          if (e.s('reversalOf') == null)
            _Explanation(e, kind: _kind(l10n, e.s('kind'))),
      ],
    );
  }

  Widget _sold(BuildContext context, bool compact) {
    final lines = SalesLines.linesOf(l10nOf(context), s);
    // «Отмены» — вторая колонка, всё до них — первая.
    final cut = lines.lastIndexWhere((l) => l.strong && l.value.isEmpty);
    Widget row(RpLine l) =>
        _Line(l.label, l.value, strong: l.strong, color: l.color);
    return _two(
      compact,
      [for (final l in lines.take(cut)) row(l)],
      [for (final l in lines.skip(cut)) row(l)],
    );
  }
}

/// День периода: три его числа и те же три за весь период.
class _DayDetail extends StatelessWidget {
  const _DayDetail({required this.day, required this.totals});

  final ReportJson day;
  final ReportJson totals;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    Widget stats(ReportJson o) {
      final u = o.o('unexplained').n('total');
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: RgStat(
              label: l10n.rpSystemTotal,
              value: rpMoney(o.o('system').n('total')),
            ),
          ),
          const SizedBox(width: AppSpace.g5),
          Expanded(
            child: RgStat(
              label: l10n.rpTillShortSurplus,
              value: _signed(u),
              color: _tone(u) ?? AppColors.ink,
            ),
          ),
          const SizedBox(width: AppSpace.g5),
          Expanded(
            child: RgStat(
              label: l10n.rpRealMoney,
              value: rpMoney(o.n('realMoney')),
              color: AppColors.ok,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        RgHead(
          title: rpDayMonth(rpYmd(day.s('day')) ?? DateTime(2000)),
          sub: l10n.rpShiftsCount(day.i('shifts')),
        ),
        const SizedBox(height: AppSpace.g5),
        stats(day),
        const SizedBox(height: AppSpace.g6),
        Container(
          padding: const EdgeInsets.only(top: 14),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.hair)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              RgHead(
                title: l10n.rpTotal,
                sub: l10n.rpShiftsCount(totals.i('shifts')),
              ),
              const SizedBox(height: AppSpace.g5),
              stats(totals),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.g6),
        // Правило сверки — к тому, как читать «недостачу / излишек».
        RgText(
          l10n.rpShiftCashRule,
          size: 13,
          weight: rgW6,
          color: AppColors.ink3,
          lh: 17,
          maxLines: 6,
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

  /// Строки продаж смены — данными: из них и лист, и вкладка «Продажи».
  ///
  /// [paper] — суммы для листа: всегда с двумя знаками, как на чеке. Экран
  /// показывает те же строки в своём виде («12 m»).
  static List<RpLine> linesOf(
    AppLocalizations l10n,
    ReportJson s, {
    bool paper = false,
  }) {
    final String Function(num) money = paper ? rpPaperMoney : rpMoney;
    if (!s.has('sales')) return const [];
    final v = s.o('sales');
    final bills = v.i('bills');
    final revenue = v.n('revenue');
    return [
      RpLine(l10n.rpShiftSales, '', strong: true),
      RpLine(l10n.rpShiftBills, '$bills', indent: true),
      RpLine(
        l10n.rpShiftAverage,
        money(bills > 0 ? revenue / bills : 0),
        indent: true,
      ),
      RpLine(l10n.rpShiftDishes, money(v.n('dishes')), indent: true),
      if (v.n('tableTime') != 0)
        RpLine(l10n.rpShiftTableTime, money(v.n('tableTime')), indent: true),
      if (v.n('serviceCharges') != 0)
        RpLine(l10n.rpShiftService, money(v.n('serviceCharges')), indent: true),
      if (v.n('delivery') != 0)
        RpLine(l10n.rpDelivery, money(v.n('delivery')), indent: true),
      if (v.n('booking') != 0)
        RpLine(l10n.rpShiftBooking, money(v.n('booking')), indent: true),
      if (v.n('tax') != 0)
        RpLine(l10n.rpShiftTax, money(v.n('tax')), indent: true),
      if (v.n('discounts') != 0)
        RpLine(
          l10n.rpShiftDiscounts,
          _signed(-v.n('discounts'), money: money),
          indent: true,
        ),
      RpLine(l10n.rpShiftRevenue, money(revenue), strong: true),
      if (v.n('onCredit') != 0)
        RpLine(l10n.rpShiftOnCredit, money(v.n('onCredit')), indent: true),
      RpLine(l10n.rpShiftCancels, '', strong: true),
      RpLine(
        l10n.rpShiftCancelled,
        v.i('cancelledCount') == 0
            ? '0'
            : '${v.i('cancelledCount')} · ${money(v.n('cancelledTotal'))}'
                  ' · ${l10n.rpShiftPortions(v.i('cancelledItemsCount'))}',
        indent: true,
        color: v.i('cancelledCount') == 0 ? null : AppColors.textWarning,
      ),
      RpLine(
        l10n.rpShiftVoidedItems,
        v.i('voidedItemsCount') == 0
            ? '0'
            : '${l10n.rpShiftPortions(v.i('voidedItemsCount'))}'
                  ' · ${money(v.n('voidedItemsTotal'))}',
        indent: true,
        color: v.i('voidedItemsCount') == 0 ? null : AppColors.textWarning,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Виджетом эти строки лежат только в наборе для листа.
    final lines = linesOf(l10nOf(context), s, paper: true);
    if (lines.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: lines,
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
      RpLine(l10n.rpSystemTotal, rpPaperMoney(sys.n('total')), strong: true),
      RpLine(l10n.paymentCash, rpPaperMoney(sys.n('cash')), indent: true),
      RpLine(l10n.paymentCard, rpPaperMoney(sys.n('card')), indent: true),
      if (sys.n('other') != 0)
        RpLine(l10n.rpOtherMethods, rpPaperMoney(sys.n('other')), indent: true),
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
      RpLine(l10n.drawerCashIn, _paperSigned(till.n('cashIn')), indent: true),
      RpLine(
        l10n.drawerExpenses,
        _paperSigned(-till.n('expenses')),
        indent: true,
      ),
      RpLine(
        l10n.drawerAdvances,
        _paperSigned(-till.n('advances')),
        indent: true,
      ),
      RpLine(
        l10n.drawerCashOut,
        _paperSigned(-till.n('cashOut')),
        indent: true,
      ),
      RpLine(l10n.rpExpected, '', strong: true),
      RpLine(l10n.rpDrawerCash, rpPaperMoney(exp.n('cash')), indent: true),
      RpLine(l10n.rpCardTerminal, rpPaperMoney(exp.n('card')), indent: true),
      RpLine(l10n.rpCounted, '', strong: true),
      RpLine(
        l10n.rpDrawerCash,
        cnt.has('cash') ? rpPaperMoney(cnt.n('cash')) : l10n.rpNotCounted,
        indent: true,
      ),
      RpLine(
        l10n.rpCardTerminal,
        cnt.has('card') ? rpPaperMoney(cnt.n('card')) : l10n.rpNotCounted,
        indent: true,
      ),
      RpLine(
        l10n.cashDifference,
        _paperSigned(diff.n('total')),
        strong: true,
        color: _tone(diff.n('total')),
      ),
      RpLine(
        l10n.paymentCash,
        diffCash == null ? '—' : _paperSigned(diffCash),
        indent: true,
        color: _tone(diffCash),
      ),
      RpLine(
        l10n.paymentCard,
        diffCard == null ? '—' : _paperSigned(diffCard),
        indent: true,
        color: _tone(diffCard),
      ),
      RpLine(
        l10n.rpExplained,
        _paperSigned(s.o('explained').n('total')),
        indent: true,
      ),
      RpLine(
        l10n.rpTillShortSurplus,
        _paperSigned(unexplained),
        indent: true,
        color: _tone(unexplained),
        key: const ValueKey('shift-unexplained'),
      ),
      RpLine(l10n.rpRealMoney, rpPaperMoney(s.n('realMoney')), strong: true),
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
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.g4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: RgText(
              '$kind · ${e.s('comment') ?? ''}'
              '${e.s('createdByName') == null ? '' : ' (${e.s('createdByName')})'}',
              size: 13,
              weight: rgW6,
              color: AppColors.ink2,
              maxLines: 2,
              strike: reversed,
            ),
          ),
          const SizedBox(width: AppSpace.g5),
          RgText(
            _signed(e.n('amount')),
            size: 13,
            color: AppColors.ink2,
            strike: reversed,
          ),
        ],
      ),
    );
  }
}
