import 'report_shift.dart';

/// Which days a report covers: «Сегодня», «Вчера», «7 дней», «30 дней», «Всё
/// время», a range the manager picked — or the shifts they picked, which are
/// not days at all.
enum ReportPreset { today, yesterday, week, month, all, custom, shift }

/// Which shifts, when the report goes by shifts (Rasul, 21 Dec 2026: a
/// restaurant counts in shifts, and one of them may open at one in the
/// morning and close at one the next).
enum ShiftPreset {
  /// The shift that is running now; the figures are «so far».
  current,

  /// The last one that closed — the one just reconciled against the drawer.
  previous,

  /// Every shift of the cafe's day, however many that turned out to be.
  today,

  /// Whatever the manager ticked in the list.
  pick,
}

/// How [ReportHours] cut the days: the same hours on every day, or one
/// stretch from the first day's time to the last day's.
enum ReportTimeMode { daily, span }

/// Hours on top of the dates (Rasul, 8 Dec 2026: «фильтр по дате и
/// времени»), in the cafe's clock. Sent to the box as `timeFrom` / `timeTo`
/// (HH:MM) and `timeMode` — the cabinet's own params (lib/period.ts there).
///
/// Minutes of the day, 0…1439. A [toMin] of 0 is the midnight that *ends*
/// the day: 18:00–00:00 is the evening to the end of the day.
class ReportHours {
  const ReportHours(
    this.fromMin,
    this.toMin, [
    this.mode = ReportTimeMode.daily,
  ]);

  final int fromMin;
  final int toMin;
  final ReportTimeMode mode;

  /// Midnight to midnight is every hour there is — no window.
  bool get isWholeDay => fromMin == 0 && toMin == 0;

  String get from => hhmm(fromMin);
  String get to => hhmm(toMin);

  /// The end as people say it: 24:00 rather than 00:00.
  String get toLabel => toMin == 0 ? '24:00' : to;

  /// `18:00–23:00`
  String get label => '$from–$toLabel';

  /// The end falls on the day after: daily hours past midnight (22:00–03:00,
  /// or up to 00:00), or a stretch that ends at the last day's midnight.
  bool get endsNextDay =>
      mode == ReportTimeMode.daily ? toMin <= fromMin : toMin == 0;

  ReportHours copyWith({int? fromMin, int? toMin, ReportTimeMode? mode}) =>
      ReportHours(
        fromMin ?? this.fromMin,
        toMin ?? this.toMin,
        mode ?? this.mode,
      );

  static String hhmm(int min) =>
      '${(min ~/ 60).toString().padLeft(2, '0')}:${(min % 60).toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is ReportHours &&
      other.fromMin == fromMin &&
      other.toMin == toMin &&
      other.mode == mode;

  @override
  int get hashCode => Object.hash(fromMin, toMin, mode);
}

/// The window of the «Отчёты» tab, in calendar days of the cafe.
///
/// The box reads `from` / `to` as branch dates (YYYY-MM-DD, both included),
/// exactly like the cloud cabinet does, so the same period asked of either
/// side gives the same figures. The till stands in the cafe and its clock is
/// the cafe's, so "today" here is today there.
class ReportPeriod {
  const ReportPeriod._(
    this.preset,
    this.from,
    this.to, [
    this.hours,
    this.shifts,
    this.shiftPreset,
  ]);

  /// «По сменам»: the report covers these shifts instead of dates.
  ///
  /// The box takes them as `shiftIds` and counts an order in the shift it
  /// belongs to, a payment in the shift it was taken in and a refund in the
  /// shift whose drawer it left — so a shift that opens at 01:00 and closes
  /// at 01:00 the next night is one report, and two shifts in one day are
  /// two. [from] and [to] are still filled in, with the days the shifts
  /// touch: the stock reports go by dates whatever the mode, and a screen
  /// with nothing to put in those fields would have nothing to show.
  factory ReportPeriod.shifts(
    ShiftPreset preset,
    List<ReportShift> shifts, {
    DateTime? now,
  }) {
    final sorted = [...shifts]
      ..sort((a, b) => a.openedAt.compareTo(b.openedAt));
    final at = now ?? DateTime.now();
    final first = sorted.isEmpty ? at : sorted.first.openedAt;
    final last = sorted.isEmpty
        ? at
        : sorted
              .map((s) => s.closedAt ?? at)
              .reduce((a, b) => a.isAfter(b) ? a : b);
    return ReportPeriod._(
      ReportPreset.shift,
      _day(first),
      _day(last),
      null,
      List.unmodifiable(sorted),
      preset,
    );
  }

  /// A preset counted back from [now] (the till's own day).
  factory ReportPeriod.preset(
    ReportPreset preset, {
    DateTime? now,
    ReportHours? hours,
  }) {
    final today = _day(now ?? DateTime.now());
    final h = _keep(hours);
    switch (preset) {
      case ReportPreset.today:
        return ReportPeriod._(preset, today, today, h);
      case ReportPreset.yesterday:
        final y = _addDays(today, -1);
        return ReportPeriod._(preset, y, y, h);
      case ReportPreset.week:
        return ReportPeriod._(preset, _addDays(today, -6), today, h);
      case ReportPreset.month:
        return ReportPeriod._(preset, _addDays(today, -29), today, h);
      // Everything there has ever been. Without the day the cafe closed its
      // first bill this is as far back as a report reaches at all — the screen
      // asks the box for that day and calls [allTime] once it knows it.
      case ReportPreset.all:
        return ReportPeriod._(preset, _addDays(today, 1 - maxDays), today, h);
      case ReportPreset.custom:
        return ReportPeriod._(ReportPreset.week, _addDays(today, -6), today, h);
      // Shifts are not counted back from today — they are read off the box
      // and handed to [ReportPeriod.shifts]. Asked for one by preset, the
      // screen gets this week until it knows which shifts there are.
      case ReportPreset.shift:
        return ReportPeriod._(ReportPreset.week, _addDays(today, -6), today, h);
    }
  }

  /// «Всё время»: from the day the branch closed its first bill to today.
  ///
  /// Clamped to [maxDays], because that is the longest window the box builds
  /// (`MAX_DAYS` in sales-reports.service.ts — a report of more days is
  /// refused). A cafe with a longer history gets the last [maxDays] days, and
  /// the dates beside the buttons say so rather than the screen pretending.
  factory ReportPeriod.allTime(
    DateTime firstDay, {
    DateTime? now,
    ReportHours? hours,
  }) {
    final today = _day(now ?? DateTime.now());
    final earliest = _addDays(today, 1 - maxDays);
    final first = _day(firstDay);
    final from = first.isBefore(earliest) ? earliest : first;
    return ReportPeriod._(
      ReportPreset.all,
      from.isAfter(today) ? today : from,
      today,
      _keep(hours),
    );
  }

  /// The most days one report covers, box and till agreeing on the number.
  static const int maxDays = 366;

  /// A range picked on the calendar. The ends are swapped if given backwards.
  factory ReportPeriod.custom(
    DateTime from,
    DateTime to, {
    ReportHours? hours,
  }) {
    final a = _day(from);
    final b = _day(to);
    return a.isAfter(b)
        ? ReportPeriod._(ReportPreset.custom, b, a, _keep(hours))
        : ReportPeriod._(ReportPreset.custom, a, b, _keep(hours));
  }

  /// The same days with other hours (null — whole days).
  ReportPeriod withHours(ReportHours? hours) =>
      ReportPeriod._(preset, from, to, _keep(hours));

  final ReportPreset preset;

  /// The hours of the day the report keeps; null — whole days.
  final ReportHours? hours;

  /// The shifts «по сменам» covers; null — the report goes by dates. Never
  /// empty: a mode with no shift to show is the day mode.
  final List<ReportShift>? shifts;

  /// Which button of the shift row is lit; null outside «по сменам».
  final ShiftPreset? shiftPreset;

  /// Whether the report goes by shifts rather than by dates.
  bool get byShifts => shifts != null && shifts!.isNotEmpty;

  /// A shift of this report is still running, so its figures are «so far».
  bool get hasOpenShift => shifts?.any((s) => s.isOpen) ?? false;

  /// A stretch that would end before it starts: one day, end before start.
  bool get hoursBackwards {
    final h = hours;
    return h != null &&
        h.mode == ReportTimeMode.span &&
        from == to &&
        h.toMin != 0 &&
        h.toMin <= h.fromMin;
  }

  /// First day, at midnight local time.
  final DateTime from;

  /// Last day (included), at midnight local time.
  final DateTime to;

  int get days => to.difference(from).inDays + 1;

  /// The period as instants, for the stock routes, which keep documents by
  /// the moment they happened rather than by the branch's date: the first
  /// moment of [from] and the last of [to], in the till's own zone.
  DateTime get rangeStart => DateTime(from.year, from.month, from.day);
  DateTime get rangeEnd => DateTime(
    to.year,
    to.month,
    to.day + 1,
  ).subtract(const Duration(milliseconds: 1));

  /// `2026-12-08` — what the box's sales…delivery reports take.
  String get fromYmd => ymd(from);
  String get toYmd => ymd(to);

  /// The dates, and the hours when there are any. A box before 1.1.16
  /// ignores the hours (see ReportsApiService.fetchPeriodReport).
  Map<String, String> get query {
    // «По сменам» asks by the shifts themselves. Dates would be a guess at
    // what the box already knows exactly: a bill belongs to the shift it was
    // rung up in, not to the day its clock happened to show.
    if (byShifts) {
      return {'shiftIds': shifts!.map((s) => s.id).join(',')};
    }
    final h = hours;
    return {
      'from': fromYmd,
      'to': toYmd,
      if (h != null) ...{
        'timeFrom': h.from,
        'timeTo': h.to,
        'timeMode': h.mode.name,
      },
    };
  }

  /// The stock reports take instants: the first moment of [from] and the last
  /// of [to], in the till's zone. With hours it is one stretch, as in the
  /// cabinet — a turnover sheet cut into evenings would not add up — from the
  /// first day's start time to the last day's end (the next morning when the
  /// hours run past midnight).
  Map<String, String> get instantQuery {
    final h = hours;
    final start = h == null
        ? from
        : DateTime(from.year, from.month, from.day, 0, h.fromMin);
    final endDay = h == null || h.endsNextDay ? _addDays(to, 1) : to;
    final end = h == null
        ? endDay
        : DateTime(endDay.year, endDay.month, endDay.day, 0, h.toMin);
    return {
      'from': start.toUtc().toIso8601String(),
      'to': end
          .subtract(const Duration(milliseconds: 1))
          .toUtc()
          .toIso8601String(),
    };
  }

  /// `01.12 — 07.12.2026`, or one date for one day. A stretch carries its
  /// times: `01.12 18:00 — 07.12.2026 24:00`; daily hours are added by the
  /// screen, which knows the words for «every day».
  String get label {
    String d(DateTime t) =>
        '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}';
    // A shift is named by its own hours, not by a date: «20.12 21:00 →
    // 21.12 01:30» is one night, and the dates alone would say two days.
    // Several shifts are named by how many and the days they span, which is
    // all that fits — the list itself is in the panel they were picked in.
    final list = shifts;
    if (list != null && list.isNotEmpty) {
      String t(DateTime x) =>
          '${x.hour.toString().padLeft(2, '0')}:${x.minute.toString().padLeft(2, '0')}';
      if (list.length == 1) {
        final s = list.first;
        final close = s.closedAt;
        final sameDay = close != null && _day(close) == _day(s.openedAt);
        return close == null
            ? '${d(s.openedAt)} ${t(s.openedAt)} → …'
            : '${d(s.openedAt)} ${t(s.openedAt)} → '
                  '${sameDay ? '' : '${d(close)} '}${t(close)}';
      }
      final first = list.first.openedAt;
      final lastClose = list.last.closedAt;
      final end = lastClose == null ? null : d(lastClose);
      return end == null || end == d(first)
          ? '${d(first)} · ${list.length}'
          : '${d(first)} — $end · ${list.length}';
    }
    final end = '${d(to)}.${to.year}';
    final h = hours;
    if (h != null && h.mode == ReportTimeMode.span) {
      return '${d(from)} ${h.from} — $end ${h.toLabel}';
    }
    return from == to ? end : '${d(from)} — $end';
  }

  @override
  bool operator ==(Object other) =>
      other is ReportPeriod &&
      other.preset == preset &&
      other.from == from &&
      other.to == to &&
      other.hours == hours &&
      other.shiftPreset == shiftPreset &&
      _sameShifts(other.shifts, shifts);

  @override
  int get hashCode => Object.hash(
    preset,
    from,
    to,
    hours,
    shiftPreset,
    shifts == null ? null : Object.hashAll(shifts!.map((s) => s.id)),
  );

  static bool _sameShifts(List<ReportShift>? a, List<ReportShift>? b) {
    if (a == null || b == null) return a == b;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  static ReportHours? _keep(ReportHours? h) =>
      h == null || h.isWholeDay ? null : h;

  static String ymd(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  /// Calendar days, not 24-hour hops: a step across a clock change still
  /// lands on midnight.
  static DateTime _addDays(DateTime t, int n) =>
      DateTime(t.year, t.month, t.day + n);
}
