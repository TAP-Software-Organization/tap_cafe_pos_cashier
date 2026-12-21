/// Which days a report covers: «Сегодня», «Вчера», «7 дней», «30 дней», «Всё
/// время» or a range the manager picked.
enum ReportPreset { today, yesterday, week, month, all, custom }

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
  const ReportPeriod._(this.preset, this.from, this.to, [this.hours]);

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

  /// `2026-12-08` — what the box's sales…delivery reports take.
  String get fromYmd => ymd(from);
  String get toYmd => ymd(to);

  /// The dates, and the hours when there are any. A box before 1.1.16
  /// ignores the hours (see ReportsApiService.fetchPeriodReport).
  Map<String, String> get query {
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
      other.hours == hours;

  @override
  int get hashCode => Object.hash(preset, from, to, hours);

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
