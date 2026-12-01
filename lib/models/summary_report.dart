import 'pos_order.dart' show parseApiDecimal;

/// What the console shows an owner when they open it: what came in, when the
/// room was full, what sold, and how long the kitchen took — all for the same
/// window, answered in one request so the numbers cannot disagree.
class SummaryReport {
  const SummaryReport({
    required this.period,
    required this.from,
    required this.to,
    required this.money,
    required this.byHour,
    required this.byWeekday,
    required this.topDishes,
    required this.kitchen,
  });

  final String period;

  /// The window the figures cover, so the screen can say which days it is
  /// talking about — "today" and "this month" both include today, and without
  /// the dates the two read as the same answer.
  final DateTime from;
  final DateTime to;

  final ReportMoney money;

  /// Only the hours something happened in. An empty stretch is absent rather
  /// than a row of zeroes; the chart draws the day and fills the gaps itself.
  final List<HourlyLoad> byHour;

  /// The same window read by day of the week instead of by hour. Over a month
  /// it answers what the hourly chart cannot: which days are worth staffing
  /// for. Days nothing happened on are absent, like empty hours.
  final List<WeekdayLoad> byWeekday;

  final List<DishSales> topDishes;
  final KitchenPerformance kitchen;

  factory SummaryReport.fromJson(Map<String, dynamic> json) => SummaryReport(
    period: (json['period'] as String?) ?? 'today',
    from:
        DateTime.tryParse(json['from'] as String? ?? '')?.toLocal() ??
        DateTime.now(),
    to:
        DateTime.tryParse(json['to'] as String? ?? '')?.toLocal() ??
        DateTime.now(),
    money: ReportMoney.fromJson(
      Map<String, dynamic>.from(json['money'] as Map? ?? const {}),
    ),
    byHour: (json['byHour'] as List<dynamic>? ?? const [])
        .map((e) => HourlyLoad.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    byWeekday: (json['byWeekday'] as List<dynamic>? ?? const [])
        .map((e) => WeekdayLoad.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    topDishes: (json['topDishes'] as List<dynamic>? ?? const [])
        .map((e) => DishSales.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    kitchen: KitchenPerformance.fromJson(
      Map<String, dynamic>.from(json['kitchen'] as Map? ?? const {}),
    ),
  );
}

class ReportMoney {
  const ReportMoney({
    this.turnover = 0,
    this.orders = 0,
    this.averageCheck,
    this.serviceCharge = 0,
    this.discounts = 0,
    this.writeOff = 0,
    this.cancelledOrders = 0,
  });

  final double turnover;
  final int orders;

  /// Null when nothing was sold — no orders is no average, which is not the
  /// same as an average of nothing.
  final double? averageCheck;

  final double serviceCharge;
  final double discounts;
  final double writeOff;
  final int cancelledOrders;

  factory ReportMoney.fromJson(Map<String, dynamic> json) => ReportMoney(
    turnover: parseApiDecimal(json['turnover']),
    orders: (json['orders'] as num?)?.toInt() ?? 0,
    averageCheck: json['averageCheck'] == null
        ? null
        : parseApiDecimal(json['averageCheck']),
    serviceCharge: parseApiDecimal(json['serviceCharge']),
    discounts: parseApiDecimal(json['discounts']),
    writeOff: parseApiDecimal(json['writeOff']),
    cancelledOrders: (json['cancelledOrders'] as num?)?.toInt() ?? 0,
  );
}

class HourlyLoad {
  const HourlyLoad({
    required this.hour,
    required this.orders,
    required this.turnover,
  });

  final int hour;
  final int orders;
  final double turnover;

  factory HourlyLoad.fromJson(Map<String, dynamic> json) => HourlyLoad(
    hour: (json['hour'] as num?)?.toInt() ?? 0,
    orders: (json['orders'] as num?)?.toInt() ?? 0,
    turnover: parseApiDecimal(json['turnover']),
  );
}

/// One day of the week's share of the window. Monday is 1 and Sunday is 7.
class WeekdayLoad {
  const WeekdayLoad({
    required this.weekday,
    required this.orders,
    required this.turnover,
  });

  final int weekday;
  final int orders;
  final double turnover;

  factory WeekdayLoad.fromJson(Map<String, dynamic> json) => WeekdayLoad(
    weekday: (json['weekday'] as num?)?.toInt() ?? 1,
    orders: (json['orders'] as num?)?.toInt() ?? 0,
    turnover: parseApiDecimal(json['turnover']),
  );
}

class DishSales {
  const DishSales({
    required this.nameSnapshot,
    required this.quantity,
    required this.turnover,
    this.nameRuSnapshot,
    this.nameTmSnapshot,
  });

  final String nameSnapshot;
  final String? nameRuSnapshot;
  final String? nameTmSnapshot;
  final int quantity;
  final double turnover;

  /// The name as it was sold under, in the language the console is set to.
  String nameForLang(String lang) {
    final localized = lang == 'ru'
        ? nameRuSnapshot
        : (lang == 'tm' ? nameTmSnapshot : null);
    if (localized != null && localized.trim().isNotEmpty) return localized;
    return nameSnapshot;
  }

  factory DishSales.fromJson(Map<String, dynamic> json) => DishSales(
    nameSnapshot: (json['nameSnapshot'] as String?) ?? '',
    nameRuSnapshot: json['nameRuSnapshot'] as String?,
    nameTmSnapshot: json['nameTmSnapshot'] as String?,
    quantity: (json['quantity'] as num?)?.toInt() ?? 0,
    turnover: parseApiDecimal(json['turnover']),
  );
}

class KitchenPerformance {
  const KitchenPerformance({
    this.cooked = 0,
    this.cookMinutes,
    this.forgotten = 0,
    this.refusalsByReason = const [],
  });

  /// Dishes marked ready on a kitchen screen. Not dishes sold: a kitchen that
  /// works off the printout sells plenty and shows nothing here.
  final int cooked;

  /// The median time from the order reaching the kitchen to the dish going
  /// up, over the dishes that were not left open for hours.
  ///
  /// Null when no dish can answer — either nothing was ever marked ready on a
  /// screen, or every ticket in the window was a forgotten one.
  final int? cookMinutes;

  /// Dishes marked ready so long after they were sent that it cannot be
  /// cooking time — a ticket left open on the screen. Kept out of
  /// [cookMinutes] and counted here instead.
  final int forgotten;

  final List<RefusalCount> refusalsByReason;

  int get refusals => refusalsByReason.fold(0, (sum, r) => sum + r.count);

  factory KitchenPerformance.fromJson(
    Map<String, dynamic> json,
  ) => KitchenPerformance(
    cooked: (json['cooked'] as num?)?.toInt() ?? 0,
    // `averageMinutes` is what a box older than this release sends. Its
    // figure is a plain average that one forgotten ticket can drag into
    // the hundreds of minutes, but it is the only one such a box has.
    cookMinutes:
        (json['cookMinutes'] as num?)?.toInt() ??
        (json['averageMinutes'] as num?)?.toInt(),
    forgotten: (json['forgotten'] as num?)?.toInt() ?? 0,
    refusalsByReason: (json['refusalsByReason'] as List<dynamic>? ?? const [])
        .map((e) => RefusalCount.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
}

class RefusalCount {
  const RefusalCount({required this.reason, required this.count});

  final String reason;
  final int count;

  factory RefusalCount.fromJson(Map<String, dynamic> json) => RefusalCount(
    reason: (json['reason'] as String?) ?? 'OTHER',
    count: (json['count'] as num?)?.toInt() ?? 0,
  );
}
