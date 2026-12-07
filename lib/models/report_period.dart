/// Which days a report covers: «Сегодня», «Вчера», «7 дней», «30 дней» or a
/// range the manager picked.
enum ReportPreset { today, yesterday, week, month, custom }

/// The window of the «Отчёты» tab, in calendar days of the cafe.
///
/// The box reads `from` / `to` as branch dates (YYYY-MM-DD, both included),
/// exactly like the cloud cabinet does, so the same period asked of either
/// side gives the same figures. The till stands in the cafe and its clock is
/// the cafe's, so "today" here is today there.
class ReportPeriod {
  const ReportPeriod._(this.preset, this.from, this.to);

  /// A preset counted back from [now] (the till's own day).
  factory ReportPeriod.preset(ReportPreset preset, {DateTime? now}) {
    final today = _day(now ?? DateTime.now());
    switch (preset) {
      case ReportPreset.today:
        return ReportPeriod._(preset, today, today);
      case ReportPreset.yesterday:
        final y = _addDays(today, -1);
        return ReportPeriod._(preset, y, y);
      case ReportPreset.week:
        return ReportPeriod._(preset, _addDays(today, -6), today);
      case ReportPreset.month:
        return ReportPeriod._(preset, _addDays(today, -29), today);
      case ReportPreset.custom:
        return ReportPeriod._(ReportPreset.week, _addDays(today, -6), today);
    }
  }

  /// A range picked on the calendar. The ends are swapped if given backwards.
  factory ReportPeriod.custom(DateTime from, DateTime to) {
    final a = _day(from);
    final b = _day(to);
    return a.isAfter(b)
        ? ReportPeriod._(ReportPreset.custom, b, a)
        : ReportPeriod._(ReportPreset.custom, a, b);
  }

  final ReportPreset preset;

  /// First day, at midnight local time.
  final DateTime from;

  /// Last day (included), at midnight local time.
  final DateTime to;

  int get days => to.difference(from).inDays + 1;

  /// `2026-12-08` — what the box's sales…delivery reports take.
  String get fromYmd => ymd(from);
  String get toYmd => ymd(to);

  Map<String, String> get query => {'from': fromYmd, 'to': toYmd};

  /// The stock reports take instants: the first moment of [from] and the last
  /// of [to], in the till's zone.
  Map<String, String> get instantQuery => {
    'from': from.toUtc().toIso8601String(),
    'to': _addDays(
      to,
      1,
    ).subtract(const Duration(milliseconds: 1)).toUtc().toIso8601String(),
  };

  /// `01.12 — 07.12.2026`, or one date for one day.
  String get label {
    String d(DateTime t) =>
        '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}';
    final end = '${d(to)}.${to.year}';
    return from == to ? end : '${d(from)} — $end';
  }

  @override
  bool operator ==(Object other) =>
      other is ReportPeriod &&
      other.preset == preset &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(preset, from, to);

  static String ymd(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  /// Calendar days, not 24-hour hops: a step across a clock change still
  /// lands on midnight.
  static DateTime _addDays(DateTime t, int n) =>
      DateTime(t.year, t.month, t.day + n);
}
