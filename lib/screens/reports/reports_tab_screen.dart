import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_period.dart';
import '../../models/report_shift.dart';
import '../../printing/paper.dart';
import '../../printing/paper_preview.dart';
import '../../printing/report_paper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/setup_provider.dart';
import '../../services/reports_api_service.dart';
import '../../services/stock_api_service.dart';
import '../../services/table_time_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/period_picker.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import 'cancellations_report.dart';
import 'complex_report.dart';
import 'debts_report.dart';
import 'delivery_report.dart';
import 'dishes_report.dart';
import 'journal_report.dart';
import 'report_glass.dart';
import 'report_kit.dart';
import 'sales_report.dart';
import 'shift_cash_report.dart';
import 'shift_picker_drawer.dart';
import 'staff_report.dart';
import 'stock_report.dart';
import 'table_time_report.dart';

/// The sections of the «Отчёты» tab, in the cabinet's order.
enum ReportSection {
  /// «Общий отчёт»: один лист из того, что уже считают остальные.
  complex,
  sales,
  cash,
  dishes,
  tableTime,
  staff,
  cancellations,
  journal,
  debts,
  delivery,
  stock,
}

/// Что стоит в ряду периода. На макете ряд один: смены и дни вместе, а
/// редкое — под «Выбрать…».
enum _PeriodChoice {
  shiftCurrent,
  shiftPrevious,

  /// Смены дня — те, что открылись в этот день, сколько бы ни шли.
  today,
  yesterday,
  week,
  month,
  custom,
  all,

  /// Календарный день, от полуночи до полуночи.
  calendarToday,
  calendarYesterday,
  pickShifts,
}

/// «Отчёты»: every report of the cloud cabinet, read from the box — so the
/// cafe has them with the internet down (Rasul, 8 Dec 2026: «добавь все
/// отчеты которые в онлайн админке в локальную кассу»). The box (1.1.13 on)
/// answers the same JSON the cabinet reads; an older box answers 404, and the
/// report says to update it.
///
/// [showSales] opens the reports guarded by `reports.view`, [showStock] the
/// stock ones (`stock.view` / `stock.manage` / `menu.manage`) — the box
/// checks the same rights.
class ReportsTabScreen extends StatefulWidget {
  const ReportsTabScreen({
    super.key,
    this.api,
    this.showSales = true,
    this.showStock = true,
    this.showTableTime = false,
    this.now,
    this.initialPeriod,
    this.stockApi,
    this.tableTimeApi,
  });

  final ReportsApiService? api;
  final bool showSales;
  final bool showStock;

  /// Продаёт ли кафе время столов. Нет — отчёта по ним в списке нет: он
  /// показывал бы пустую таблицу любому кафе без бильярда.
  final bool showTableTime;

  /// Today, for tests; the till's clock otherwise.
  final DateTime? now;

  /// The period to open on, for tests; today otherwise.
  final ReportPeriod? initialPeriod;

  /// The stock routes, for tests — deliveries and stocktakes are documents,
  /// not reports, and come from there.
  final StockApiService? stockApi;

  /// The table-time routes, for tests; the till's own service otherwise.
  final TableTimeApiService? tableTimeApi;

  @override
  State<ReportsTabScreen> createState() => _ReportsTabScreenState();
}

class _ReportsTabScreenState extends State<ReportsTabScreen> {
  late final ReportsApiService _api = widget.api ?? ReportsApiService();
  late ReportPeriod _periodNow =
      widget.initialPeriod ??
      ReportPeriod.preset(ReportPreset.today, now: widget.now);
  ReportSection? _section;

  ReportPeriod get _period => _periodNow;

  /// Период сменился — смена, открытая в «Кассе и сменах», уже не та, что
  /// на экране: плитка «Отчёты за смену» ждёт, пока отчёт назовёт новую.
  set _period(ReportPeriod p) {
    _periodNow = p;
    _cashShift.value = null;
  }

  /// «Вчера» в кафе со сменами — смены вчерашнего дня. Период помнится,
  /// чтобы в ряду горела «Вчера», а не «Выбрать…».
  ReportPeriod? _yesterdayShifts;

  /// The shifts to pick from, newest first; empty until the box answers.
  List<ReportShift> _shifts = const [];

  /// The box has no «по сменам» route (older than 1.1.21). The mode is then
  /// not offered at all, rather than offered and broken.
  bool _shiftsUnsupported = false;

  @override
  void initState() {
    super.initState();
    _api.hoursSupported.addListener(_onHoursSupport);
    // Rasul, 21 Dec 2026: a restaurant counts in shifts, so the reports open
    // on the shift that is running — or on the last one that closed, which
    // is the one whose money was just counted. A cafe that keeps no shifts
    // never sees the mode and stays on days, as before.
    _loadShifts(openOnThem: widget.initialPeriod == null);
  }

  Future<void> _loadShifts({bool openOnThem = false}) async {
    List<ReportShift> shifts;
    try {
      shifts = await _api.fetchShifts();
    } catch (_) {
      // An older box, or none to be reached: stay on dates and say nothing.
      // The mode would only offer a button that cannot work.
      if (mounted) setState(() => _shiftsUnsupported = true);
      return;
    }
    if (!mounted) return;
    setState(() {
      _shifts = shifts;
      _shiftsUnsupported = false;
      if (openOnThem && shifts.isNotEmpty) {
        final open = shifts.where((s) => s.isOpen).toList();
        _period = open.isEmpty
            ? ReportPeriod.shifts(ShiftPreset.previous, [
                _newestOf(shifts)!,
              ], now: widget.now)
            : ReportPeriod.shifts(ShiftPreset.current, [
                _newestOf(open)!,
              ], now: widget.now);
      }
    });
  }

  @override
  void dispose() {
    _api.hoursSupported.removeListener(_onHoursSupport);
    _cashShift.dispose();
    _debtsSearch.dispose();
    _busy.dispose();
    super.dispose();
  }

  /// A box older than 1.1.16 ignores hours: drop them and show whole days,
  /// and the «Часы» button says to update the box.
  void _onHoursSupport() {
    if (!mounted) return;
    setState(() {
      if (_api.hoursSupported.value == false && _period.hours != null) {
        _period = _period.withHours(null);
      }
    });
  }

  /// Смена, открытая в «Кассе и сменах»: плитка «Отчёты за смену» справа
  /// ведёт к её продажам.
  final _cashShift = _ShiftSlot();

  /// Отчёт на экране ещё ждёт бокс. На это время «Печать» и «Часы»
  /// выключены: цифры на экране прежние, а период в подписи уже новый.
  final _busy = ReportBusy();

  /// «Найти» у долгов: поле поиска в ряду фильтра.
  final _debtsSearch = ValueNotifier<bool>(false);

  /// Bumped by «Обновить»: part of every report's reload key.
  int _refresh = 0;

  /// Откуда печать забирает отчёт. Ставится при каждой перерисовке тела:
  /// переключили раздел — и печатается уже новый.
  BuildContext? _bodyContext;

  List<ReportSection> get _sections => [
    if (widget.showSales) ...[
      ReportSection.complex,
      ReportSection.sales,
      ReportSection.cash,
      ReportSection.dishes,
      if (widget.showTableTime) ReportSection.tableTime,
      ReportSection.staff,
      ReportSection.cancellations,
      ReportSection.journal,
      ReportSection.debts,
      ReportSection.delivery,
    ],
    if (widget.showStock) ReportSection.stock,
  ];

  /// Отчёт на бумагу — тот самый, что сейчас на экране.
  ///
  /// Печатаем видимое, а не запрашиваем заново: кассир смотрит на цифры и
  /// хочет их же на листе. Отчёт, который ещё грузится, печатать нечем —
  /// говорим об этом, а не выдаём пустой лист (Расул, 21 дек 2026).
  Future<void> _print(String title, bool usesPeriod) async {
    final l10n = l10nOfRead(context);
    final body = _bodyContext;
    final blocks = body == null || !body.mounted
        ? const <PaperBlock>[]
        : harvestPaper(body);
    if (blocks.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.reportPrintNothing)));
      return;
    }

    // Открыта часть отчёта со своим листом (блюда одной категории) —
    // заголовок и период листа её.
    RpPaperHead? head;
    void look(Element e) {
      if (head != null) return;
      if (e.widget case final RpPaperHead h) {
        head = h;
        return;
      }
      e.visitChildren(look);
    }

    body!.visitChildElements(look);
    if (head != null) title = head!.title;
    final period =
        head?.period ??
        (usesPeriod ? _periodLabel(l10n) : l10n.rpDebtsPeriodNote);
    final tap = debugPaperTap;
    if (tap != null) {
      tap(title, period, blocks);
      return;
    }
    final String cafe = context.read<SetupProvider>().branchName ?? '';
    final who = context.read<AuthProvider>().user?.username;
    final lang = context.read<LanguageProvider>().lang;
    final paper = await Paper.load();
    if (!mounted) return;

    await showPaperPreview(
      context,
      title: title,
      fileName: 'otchet.pdf',
      document: () => reportPdf(
        paper: paper,
        title: title,
        cafe: cafe,
        blocks: blocks,
        period: period,
        printedBy: who,
        locale: lang,
      ),
    );
  }

  String _label(AppLocalizations l10n, ReportSection s) => switch (s) {
    ReportSection.complex => l10n.repGlassComplex,
    ReportSection.tableTime => l10n.ttTab,
    ReportSection.sales => l10n.rpSales,
    ReportSection.cash => l10n.rpShiftCash,
    ReportSection.dishes => l10n.rpDishes,
    ReportSection.staff => l10n.staff,
    ReportSection.cancellations => l10n.rpCancellationsTab,
    ReportSection.journal => l10n.rpJournal,
    ReportSection.debts => l10n.debtsTab,
    ReportSection.delivery => l10n.rpDelivery,
    ReportSection.stock => l10n.stockTab,
  };

  Future<void> _pickRange() async {
    final picked = await pickDayRange(
      context,
      now: widget.now,
      initial: DateTimeRange(start: _period.from, end: _period.to),
    );
    if (picked == null || !mounted) return;
    setState(
      () => _period = ReportPeriod.custom(
        picked.start,
        picked.end,
        hours: _period.hours,
      ),
    );
  }

  /// Самая новая смена — та, что открылась позже всех. По времени, а не по
  /// месту в списке: в список попадает и старая смена, открытая из «Кассы и
  /// смен», и «Сегодня» не должно стать её днём.
  static ReportShift? _newestOf(Iterable<ReportShift> shifts) {
    ReportShift? best;
    for (final s in shifts) {
      if (best == null || s.openedAt.isAfter(best.openedAt)) best = s;
    }
    return best;
  }

  /// A shift preset is a question about the list the box sent: which of
  /// these is running, which closed last, which belong to today.
  void _pickShiftPreset(ShiftPreset preset) {
    if (preset == ShiftPreset.pick) {
      _pickShifts();
      return;
    }
    final chosen = switch (preset) {
      ShiftPreset.current => [?_newestOf(_shifts.where((s) => s.isOpen))],
      ShiftPreset.previous => [?_newestOf(_shifts.where((s) => !s.isOpen))],
      // The cafe's day, not the calendar's: every shift that opened on the
      // day the newest one opened on. A night shift that opened yesterday
      // evening belongs to the day it opened, which is how the box's own
      // shift list groups them.
      ShiftPreset.today => _shiftsOfLastDay(),
      ShiftPreset.pick => const <ReportShift>[],
    };
    if (chosen.isEmpty) {
      // Nothing of that kind — a cafe with no open shift asked for the
      // current one. Fall back to whatever is newest rather than empty.
      if (_shifts.isEmpty) return;
      setState(
        () => _period = ReportPeriod.shifts(ShiftPreset.previous, [
          _newestOf(_shifts)!,
        ], now: widget.now),
      );
      return;
    }
    setState(
      () => _period = ReportPeriod.shifts(preset, chosen, now: widget.now),
    );
  }

  /// «Вчера» по сменам: смены, открытые в день перед тем, на который
  /// пришлась самая новая. Таких нет — календарное «вчера».
  void _pickShiftsOfYesterday() {
    if (_shifts.isEmpty) {
      _pickPreset(ReportPreset.yesterday);
      return;
    }
    final last = _newestOf(_shifts)!.openedAt;
    final day = DateTime(last.year, last.month, last.day - 1);
    final chosen = [
      for (final s in _shifts)
        if (s.openedAt.year == day.year &&
            s.openedAt.month == day.month &&
            s.openedAt.day == day.day)
          s,
    ];
    if (chosen.isEmpty) {
      _pickPreset(ReportPreset.yesterday);
      return;
    }
    setState(() {
      final p = ReportPeriod.shifts(ShiftPreset.pick, chosen, now: widget.now);
      _period = p;
      _yesterdayShifts = p;
    });
  }

  List<ReportShift> _shiftsOfLastDay() {
    if (_shifts.isEmpty) return const [];
    final day = _newestOf(_shifts)!.openedAt;
    return [
      for (final s in _shifts)
        if (s.openedAt.year == day.year &&
            s.openedAt.month == day.month &&
            s.openedAt.day == day.day)
          s,
    ];
  }

  /// From the money of one shift to everything that was sold in it: the
  /// period becomes that shift and the screen goes to «Продажи», which is
  /// the report a manager reaches for once the drawer is counted.
  void _openShift(ReportShift shift) {
    setState(() {
      _period = ReportPeriod.shifts(ShiftPreset.pick, [shift], now: widget.now);
      if (_sections.contains(ReportSection.sales)) {
        _section = ReportSection.sales;
      }
      // The list the picker offers should hold a shift opened from here,
      // or «Выбрать…» would show every shift but the one on the screen.
      // It goes where its opening time puts it, not on top: the list stays
      // newest first, as the box sends it.
      if (!_shifts.any((s) => s.id == shift.id)) {
        final at = _shifts.indexWhere(
          (s) => s.openedAt.isBefore(shift.openedAt),
        );
        _shifts = [..._shifts]..insert(at < 0 ? _shifts.length : at, shift);
      }
    });
  }

  Future<void> _pickShifts() async {
    final picked = await pickShifts(
      context,
      shifts: _shifts,
      selected: _period.shifts ?? const [],
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    setState(
      () => _period = ReportPeriod.shifts(
        ShiftPreset.pick,
        picked,
        now: widget.now,
      ),
    );
  }

  /// «Всё время»: the window opens at the day the cafe closed its first bill,
  /// which only the box knows. Until it answers the screen already shows the
  /// longest window a report reaches, so the figures on screen are never a
  /// different period than the button says; the answer then moves the start
  /// back to the real first day.
  Future<void> _pickAllTime() async {
    setState(
      () => _period = ReportPeriod.preset(
        ReportPreset.all,
        now: widget.now,
        hours: _period.hours,
      ),
    );
    final DateTime first;
    try {
      first = await _api.firstDay();
    } catch (_) {
      // No answer — keep the longest window rather than an error: it holds
      // every bill of all but the oldest cafes.
      return;
    }
    if (!mounted || _period.preset != ReportPreset.all) return;
    setState(
      () => _period = ReportPeriod.allTime(
        first,
        now: widget.now,
        hours: _period.hours,
      ),
    );
  }

  Future<void> _pickHours() async {
    final choice = await showDialog<_HoursChoice>(
      context: context,
      builder: (_) => _HoursDialog(period: _period),
    );
    if (choice == null || !mounted) return;
    setState(() => _period = _period.withHours(choice.hours));
  }

  /// The period line: the dates, and daily hours as «18:00–23:00 каждый день».
  String _periodLabel(AppLocalizations l10n) {
    // A shift names itself by its hours, and says who was on it. A shift
    // still running says so: its figures are «so far», and a manager
    // comparing them with yesterday's full shift has to know that.
    if (_period.byShifts) {
      final shifts = _period.shifts!;
      final parts = <String>[_period.label];
      if (shifts.length == 1 && shifts.first.who != null) {
        parts.add(shifts.first.who!);
      } else if (shifts.length > 1) {
        parts.add(l10n.rpShiftsCount(shifts.length));
      }
      if (_period.hasOpenShift) parts.add(l10n.rpShiftSoFar);
      return parts.join(' · ');
    }
    final h = _period.hours;
    if (h == null || h.mode == ReportTimeMode.span) return _period.label;
    return '${_period.label} · ${h.label} ${l10n.rpHoursEveryDay}';
  }

  /// Подпись под рядом периода. Говорит прямо, что выбрано под «Сегодня»
  /// и «Вчера»: смены этого дня или календарный день. На лист идёт
  /// [_periodLabel], как раньше.
  String _screenPeriodLabel(AppLocalizations l10n, bool usesShifts) {
    final base = _periodLabel(l10n);
    if (!usesShifts) return base;
    if (_period.byShifts) {
      final ofDay =
          _period.shiftPreset == ShiftPreset.today ||
          identical(_period, _yesterdayShifts);
      final shifts = _period.shifts!;
      if (!ofDay || shifts.isEmpty) return base;
      return '${l10n.repGlassShiftsOfDate(rpDayMonth(shifts.first.openedAt))}'
          ' · $base';
    }
    switch (_period.preset) {
      case ReportPreset.today || ReportPreset.yesterday:
        // «24.12, календарный день»: день коротко, как в «смены за 24.12»;
        // часы, если заданы, — следом, как в обычной подписи.
        final full = _period.label;
        final rest = base.startsWith(full) ? base.substring(full.length) : '';
        return '${l10n.repGlassCalendarDay(rpDayMonth(_period.from))}$rest';
      default:
        return base;
    }
  }

  /// Раздел, на котором вкладка открывается. «Общий отчёт» стоит в списке
  /// первым, но открываются отчёты, как и раньше, на «Продажах»: общий лист
  /// собирается из шести отчётов, и просить их у бокса при каждом заходе
  /// во вкладку незачем.
  ReportSection _defaultSection(List<ReportSection> sections) =>
      sections.contains(ReportSection.sales)
      ? ReportSection.sales
      : sections.first;

  void _selectSection(ReportSection s) => setState(() {
    _section = s;
    // Смена из «Кассы и смен» к другому разделу не относится.
    _cashShift.value = null;
    // The stock reports go by dates whatever the mode
    // (Rasul, 21 Dec 2026: shifts are not needed there) —
    // a sheet of what is in the store is a reading taken at
    // a moment, not a stretch of trade. Leaving the row lit
    // on a shift would promise a cut it does not make, so
    // the period becomes the days those shifts ran.
    if (s == ReportSection.stock && _period.byShifts) {
      _period = ReportPeriod.custom(_period.from, _period.to);
    }
  });

  void _pickPreset(ReportPreset p) {
    if (p == ReportPreset.custom) {
      _pickRange();
    } else if (p == ReportPreset.all) {
      _pickAllTime();
    } else {
      setState(
        () => _period = ReportPeriod.preset(
          p,
          now: widget.now,
          hours: _period.hours,
        ),
      );
    }
  }

  _PeriodChoice get _choice {
    if (_period.byShifts) {
      return switch (_period.shiftPreset ?? ShiftPreset.current) {
        ShiftPreset.current => _PeriodChoice.shiftCurrent,
        ShiftPreset.previous => _PeriodChoice.shiftPrevious,
        ShiftPreset.today => _PeriodChoice.today,
        ShiftPreset.pick =>
          identical(_period, _yesterdayShifts)
              ? _PeriodChoice.yesterday
              : _PeriodChoice.pickShifts,
      };
    }
    return switch (_period.preset) {
      ReportPreset.today => _PeriodChoice.calendarToday,
      ReportPreset.yesterday => _PeriodChoice.calendarYesterday,
      ReportPreset.week => _PeriodChoice.week,
      ReportPreset.month => _PeriodChoice.month,
      ReportPreset.all => _PeriodChoice.all,
      ReportPreset.custom => _PeriodChoice.custom,
      ReportPreset.shift => _PeriodChoice.shiftCurrent,
    };
  }

  void _pickChoice(_PeriodChoice c) => switch (c) {
    _PeriodChoice.shiftCurrent => _pickShiftPreset(ShiftPreset.current),
    _PeriodChoice.shiftPrevious => _pickShiftPreset(ShiftPreset.previous),
    _PeriodChoice.pickShifts => _pickShiftPreset(ShiftPreset.pick),
    // В кафе со сменами «Сегодня» и «Вчера» — смены этого дня, как было в
    // режиме «По сменам»: ночная смена не режется по полуночи.
    _PeriodChoice.today => _pickShiftPreset(ShiftPreset.today),
    _PeriodChoice.yesterday => _pickShiftsOfYesterday(),
    _PeriodChoice.calendarToday => _pickPreset(ReportPreset.today),
    _PeriodChoice.calendarYesterday => _pickPreset(ReportPreset.yesterday),
    _PeriodChoice.week => _pickPreset(ReportPreset.week),
    _PeriodChoice.month => _pickPreset(ReportPreset.month),
    _PeriodChoice.all => _pickPreset(ReportPreset.all),
    _PeriodChoice.custom => _pickPreset(ReportPreset.custom),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final sections = _sections;
    if (sections.isEmpty) {
      return Center(child: Text(l10n.rpNoRights));
    }
    final section = sections.contains(_section)
        ? _section!
        : _defaultSection(sections);
    final reloadKey = Object.hash(_period, _refresh);
    // A debt is a balance, not a sale of the period.
    final usesPeriod = section != ReportSection.debts;
    // Stock goes by dates (Rasul, 21 Dec 2026), and the mode is offered only
    // once the box has shifts to offer.
    final usesShifts =
        section != ReportSection.stock &&
        !_shiftsUnsupported &&
        _shifts.isNotEmpty;

    final body = switch (section) {
      ReportSection.complex => ComplexReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.sales => SalesReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.cash => ShiftCashReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
        onOpenShift: _openShift,
        selected: _cashShift,
      ),
      ReportSection.dishes => DishesReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.staff => StaffReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.cancellations => CancellationsReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.journal => JournalReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.tableTime => TableTimeReportView(
        period: _period,
        reloadKey: reloadKey,
        api: widget.tableTimeApi,
      ),
      ReportSection.debts => DebtsReport(
        api: _api,
        reloadKey: _refresh,
        searching: _debtsSearch,
      ),
      ReportSection.delivery => DeliveryReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.stock => StockReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
        stockApi: widget.stockApi,
      ),
    };

    final g = GlassLayout.of(context);
    // Ширина списка разделов: на макете 216, на экране 1024 — 168.
    final listWidth = g.narrow ? 168.0 : 216.0;
    // Hours cut days into evenings; a shift is already a stretch of its own,
    // and cutting one by the clock would ask a question nobody has.
    final offersHours = usesPeriod && !_period.byShifts;

    // Ряд периода — один, как на макете. Кафе со сменами: «Текущая смена,
    // Прошлая, Сегодня, Вчера, 7 дней, 30 дней, Выбрать…»; под «Выбрать…»
    // — свой период, всё время, смены за день и выбор смен по списку. Что не
    // вошло по ширине, уходит туда же. Кафе без смен, старый бокс и склад
    // остаются на шести кнопках про дни.
    final Widget presets = usesShifts
        ? RgPills<_PeriodChoice>(
            key: const ValueKey('report-period'),
            moreKey: const ValueKey('report-period-more'),
            value: _choice,
            onChanged: _pickChoice,
            moreLabel: l10n.rpShiftPick,
            padding: g.narrow ? 12 : 16,
            pills: [
              RgPill(_PeriodChoice.shiftCurrent, l10n.repGlassShiftCurrent),
              RgPill(_PeriodChoice.shiftPrevious, l10n.rpShiftPrevious),
              RgPill(_PeriodChoice.today, l10n.periodToday),
              RgPill(_PeriodChoice.yesterday, l10n.rpYesterday),
              RgPill(_PeriodChoice.week, l10n.rp7Days),
              RgPill(_PeriodChoice.month, l10n.rp30Days),
            ],
            extra: [
              RgPill(_PeriodChoice.custom, l10n.rpCustomPeriod),
              RgPill(_PeriodChoice.all, l10n.periodAll),
              RgPill(_PeriodChoice.calendarToday, l10n.repGlassCalendarToday),
              RgPill(
                _PeriodChoice.calendarYesterday,
                l10n.repGlassCalendarYesterday,
              ),
              RgPill(_PeriodChoice.pickShifts, l10n.repGlassPickShifts),
            ],
          )
        : RgPills<ReportPreset>(
            key: const ValueKey('report-period'),
            value: _period.preset,
            onChanged: _pickPreset,
            padding: g.narrow ? 12 : 16,
            pills: [
              RgPill(ReportPreset.today, l10n.periodToday),
              RgPill(ReportPreset.yesterday, l10n.rpYesterday),
              RgPill(ReportPreset.week, l10n.rp7Days),
              RgPill(ReportPreset.month, l10n.rp30Days),
              RgPill(ReportPreset.all, l10n.periodAll),
              RgPill(ReportPreset.custom, l10n.rpCustomPeriod),
            ],
          );

    return Padding(
      padding: EdgeInsets.fromLTRB(g.screenPad, 0, g.screenPad, g.screenPad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: listWidth,
            child: _SectionList(
              sections: sections,
              selected: section,
              label: (s) => s == ReportSection.cash
                  ? l10n.repGlassCashSection
                  : _label(l10n, s),
              onSelected: _selectSection,
            ),
          ),
          const SizedBox(width: AppSpace.g4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (usesPeriod) ...[
                  presets,
                  // На макете подпись периода стоит в верхней полосе кассы.
                  // Полоса — общая для всех вкладок, поэтому здесь подпись
                  // остаётся строкой под рядом.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.g3,
                      AppSpace.g2,
                      AppSpace.g3,
                      0,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            // На экране тире вместо «→»: стрелки в шрифте
                            // кассы нет. На лист идёт подпись как была.
                            rpScreenText(_screenPeriodLabel(l10n, usesShifts)),
                            key: const ValueKey('report-period-note'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: rgStyle(
                              13,
                              rgW6,
                              color: AppColors.ink2,
                              lh: 17,
                            ),
                          ),
                        ),
                        // Бокс старше 1.1.16 часов не знает: кнопка «Часы»
                        // стоит выключенной, а почему — сказано здесь.
                        if (offersHours)
                          ValueListenableBuilder<bool?>(
                            valueListenable: _api.hoursSupported,
                            builder: (context, supported, _) =>
                                supported != false
                                ? const SizedBox.shrink()
                                : Flexible(
                                    child: Text(
                                      l10n.rpHoursNeedBox,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.right,
                                      style: rgStyle(
                                        13,
                                        rgW6,
                                        color: AppColors.waitInk,
                                        lh: 17,
                                      ),
                                    ),
                                  ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.g3),
                ],
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => RgViewport(
                      height: box.maxHeight,
                      child: ReportBusyScope(
                        busy: _busy,
                        child: SingleChildScrollView(
                          // Ключ — чтобы печать нашла именно отчёт, а не всю
                          // вкладку с кнопками и выбором периода.
                          child: KeyedSubtree(
                            key: ValueKey(section),
                            child: Builder(
                              builder: (context) {
                                _bodyContext = context;
                                return body;
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.g5),
          SizedBox(
            width: g.actionTileWideWidth,
            child: GlassActionColumn(
              children: [
                // Печать рядом с обновлением: оба про то, что сейчас на
                // экране, и оба нужны, когда отчёт уже посмотрели. Красная
                // она только у общего отчёта — его и открывают, чтобы
                // распечатать; на остальных экранах главного действия нет.
                // Пока отчёт ждёт бокс, печатать нечего: на экране прежние
                // цифры (или ещё никаких), а период в подписи уже новый.
                ValueListenableBuilder<bool>(
                  valueListenable: _busy,
                  builder: (context, busy, _) => GlassActionTile.wide(
                    key: const ValueKey('report-print'),
                    label: l10n.reportPrint,
                    icon: Icons.print_outlined,
                    tone: section == ReportSection.complex
                        ? GlassTileTone.primary
                        : GlassTileTone.glass,
                    onPressed: busy
                        ? null
                        : () => _print(_label(l10n, section), usesPeriod),
                  ),
                ),
                GlassActionTile.wide(
                  key: const ValueKey('report-refresh'),
                  label: l10n.reportRefresh,
                  icon: Icons.swap_vert,
                  onPressed: () => setState(() => _refresh++),
                ),
                if (offersHours)
                  ListenableBuilder(
                    listenable: Listenable.merge([_api.hoursSupported, _busy]),
                    builder: (context, _) {
                      final supported = _api.hoursSupported.value;
                      return GlassActionTile.wide(
                        key: const ValueKey('report-hours'),
                        label: l10n.rpHours,
                        icon: Icons.schedule,
                        count: supported == false ? null : _period.hours?.label,
                        tone: _period.hours != null && supported != false
                            ? GlassTileTone.selected
                            : GlassTileTone.glass,
                        // Часы меняют период: пока прежний отчёт не пришёл,
                        // новый не заказываем.
                        onPressed: supported == false || _busy.value
                            ? null
                            : _pickHours,
                      );
                    },
                  ),
                if (section == ReportSection.debts)
                  ValueListenableBuilder<bool>(
                    valueListenable: _debtsSearch,
                    builder: (context, on, _) => GlassActionTile.wide(
                      key: const ValueKey('report-find'),
                      label: l10n.repGlassFind,
                      icon: Icons.search,
                      tone: on ? GlassTileTone.selected : GlassTileTone.glass,
                      onPressed: () => _debtsSearch.value = !on,
                    ),
                  ),
                // «Отчёты за смену»: продажи той смены, что открыта в
                // «Кассе и сменах».
                if (section == ReportSection.cash)
                  ValueListenableBuilder<ReportShift?>(
                    valueListenable: _cashShift,
                    builder: (context, shift, _) => shift == null
                        ? const SizedBox.shrink()
                        : GlassActionTile.wide(
                            key: const ValueKey('report-open-shift'),
                            label: l10n.rpOpenReports,
                            icon: Icons.bar_chart,
                            onPressed: () => _openShift(shift),
                          ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Список отчётов слева: одна стеклянная карточка, выбранный — чёрный.
class _SectionList extends StatelessWidget {
  const _SectionList({
    required this.sections,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<ReportSection> sections;
  final ReportSection selected;
  final String Function(ReportSection) label;
  final ValueChanged<ReportSection> onSelected;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      padding: const EdgeInsets.all(AppSpace.g4),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final s in sections)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Semantics(
                  button: true,
                  selected: s == selected,
                  child: GlassSurface(
                    key: ValueKey('report-section-${s.name}'),
                    level: s == selected
                        ? GlassLevel.selected
                        : GlassLevel.soft,
                    color: s == selected ? null : Colors.transparent,
                    radius: AppRadius.inner,
                    edge: false,
                    onTap: () => onSelected(s),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppLayout.control,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: AppSpace.g1,
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            label(s),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: rgStyle(
                              15,
                              s == selected ? rgW8 : rgW7,
                              color: s == selected
                                  ? AppColors.onSelected
                                  : AppColors.ink,
                              lh: 19,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// What the hours dialog decided; [hours] null — whole days.
class _HoursChoice {
  const _HoursChoice(this.hours);
  final ReportHours? hours;
}

/// «Часы»: every day or start to end, and the two times.
class _HoursDialog extends StatefulWidget {
  const _HoursDialog({required this.period});

  final ReportPeriod period;

  @override
  State<_HoursDialog> createState() => _HoursDialogState();
}

class _HoursDialogState extends State<_HoursDialog> {
  late ReportHours _hours =
      widget.period.hours ?? const ReportHours(18 * 60, 23 * 60);

  Future<void> _time(bool start) async {
    final min = start ? _hours.fromMin : _hours.toMin;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: min ~/ 60, minute: min % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    final m = picked.hour * 60 + picked.minute;
    setState(
      () => _hours = start
          ? _hours.copyWith(fromMin: m)
          : _hours.copyWith(toMin: m),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final backwards = widget.period.withHours(_hours).hoursBackwards;
    return AlertDialog(
      title: Text(l10n.rpHours),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DsSegment<ReportTimeMode>(
              value: _hours.mode,
              onChanged: (m) =>
                  setState(() => _hours = _hours.copyWith(mode: m)),
              items: [
                DsSegmentItem(
                  value: ReportTimeMode.daily,
                  label: l10n.rpHoursModeDaily,
                ),
                DsSegmentItem(
                  value: ReportTimeMode.span,
                  label: l10n.rpHoursModeSpan,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            Row(
              children: [
                Expanded(
                  child: DsButton(
                    key: const ValueKey('report-hours-from'),
                    label: '${l10n.rpHoursFrom} ${_hours.from}',
                    icon: Icons.schedule,
                    onPressed: () => _time(true),
                  ),
                ),
                const SizedBox(width: AppSpace.s3),
                Expanded(
                  child: DsButton(
                    key: const ValueKey('report-hours-to'),
                    label: '${l10n.rpHoursTo} ${_hours.toLabel}',
                    icon: Icons.schedule,
                    onPressed: () => _time(false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s3),
            Text(
              l10n.rpHoursHint,
              style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
            ),
            if (backwards) ...[
              const SizedBox(height: AppSpace.s2),
              Text(
                l10n.rpHoursBackwards,
                style: AppStyle.paraSm.copyWith(color: AppColors.textError),
              ),
            ],
          ],
        ),
      ),
      actions: [
        DsButton(
          label: l10n.rpHoursAllDay,
          variant: DsButtonVariant.ghost,
          onPressed: () => Navigator.of(context).pop(const _HoursChoice(null)),
        ),
        DsButton.primary(
          key: const ValueKey('report-hours-apply'),
          label: l10n.rpHoursApply,
          onPressed: backwards
              ? null
              : () => Navigator.of(context).pop(_HoursChoice(_hours)),
        ),
      ],
    );
  }
}

/// Смена, открытая в «Кассе и сменах». Отчёт называет её после кадра, и
/// вкладки к тому времени может уже не быть — тогда запись молча
/// пропускается.
class _ShiftSlot extends ValueNotifier<ReportShift?> {
  _ShiftSlot() : super(null);

  bool _gone = false;

  @override
  set value(ReportShift? v) {
    if (_gone) return;
    super.value = v;
  }

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }
}
