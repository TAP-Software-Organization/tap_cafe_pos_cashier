import 'pos_order.dart' show parseApiDecimal;

/// Время стола: бильярд и всё, что продаётся часами.
///
/// Касса не считает деньги сама — считает бокс. Здесь только то, что он
/// отдал, плюс местный ход секундной стрелки между его ответами.

/// Правило цены часа: на филиал, зал или один стол.
class TableTariff {
  const TableTariff({
    required this.id,
    required this.name,
    this.hallId,
    this.tableId,
    this.daysMask = 127,
    this.fromMinute = 0,
    this.toMinute = 1440,
    this.pricePerHour = 0,
    this.minMinutes = 0,
    this.roundingMinutes = 1,
    this.isActive = true,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final String? hallId;
  final String? tableId;

  /// Биты ISO: 1 пн, 2 вт, 4 ср, 8 чт, 16 пт, 32 сб, 64 вс.
  final int daysMask;
  final int fromMinute;
  final int toMinute;
  final double pricePerHour;
  final int minMinutes;
  final int roundingMinutes;
  final bool isActive;
  final int sortOrder;

  bool get allDay => fromMinute == 0 && (toMinute == 1440 || toMinute == 0);
  bool get everyDay => daysMask == 127;

  factory TableTariff.fromJson(Map<String, dynamic> json) => TableTariff(
    id: json['id'] as String,
    name: (json['name'] as String?) ?? '',
    hallId: json['hallId'] as String?,
    tableId: json['tableId'] as String?,
    daysMask: (json['daysMask'] as num?)?.toInt() ?? 127,
    fromMinute: (json['fromMinute'] as num?)?.toInt() ?? 0,
    toMinute: (json['toMinute'] as num?)?.toInt() ?? 1440,
    pricePerHour: parseApiDecimal(json['pricePerHour']),
    minMinutes: (json['minMinutes'] as num?)?.toInt() ?? 0,
    roundingMinutes: (json['roundingMinutes'] as num?)?.toInt() ?? 1,
    isActive: json['isActive'] as bool? ?? true,
    sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
  );
}

/// Сеанс: то, что идёт на столе прямо сейчас (или только что закрылось).
class TableSessionView {
  const TableSessionView({
    required this.id,
    required this.status,
    required this.startedAt,
    required this.resumedAt,
    this.pausedAt,
    this.pausedMinutes = 0,
    this.guestsCount,
    this.minutes = 0,
    this.seconds,
    this.amount = 0,
    this.prepaidMinutes,
    this.prepaidEndsAt,
    this.prepaidWarning = false,
    this.prepaidOver = false,
    this.note,
    this.movedFromSessionId,
  });

  final String id;

  /// RUNNING | PAUSED | CLOSED — как их называет бокс.
  final String status;
  final DateTime startedAt;

  /// С какой минуты идёт текущий отрезок: от неё касса тикает сама.
  final DateTime resumedAt;
  final DateTime? pausedAt;
  final int pausedMinutes;
  final int? guestsCount;

  /// Минуты, которые бокс насчитал к моменту ответа.
  final int minutes;

  /// Те же минуты целыми секундами. Null у бокса, который их не присылает:
  /// часы тогда начинают счёт с круглой минуты, как и начинали.
  final int? seconds;
  final double amount;

  /// Натикавшее к моменту ответа, в секундах.
  int get elapsedSeconds => seconds ?? minutes * 60;
  final int? prepaidMinutes;
  final DateTime? prepaidEndsAt;
  final bool prepaidWarning;
  final bool prepaidOver;
  final String? note;
  final String? movedFromSessionId;

  bool get running => status == 'RUNNING';
  bool get paused => status == 'PAUSED';
  bool get closed => status == 'CLOSED';

  factory TableSessionView.fromJson(
    Map<String, dynamic> json,
  ) => TableSessionView(
    id: json['id'] as String,
    status: (json['status'] as String?) ?? 'RUNNING',
    startedAt:
        DateTime.tryParse('${json['startedAt']}')?.toLocal() ?? DateTime.now(),
    resumedAt:
        DateTime.tryParse('${json['resumedAt']}')?.toLocal() ?? DateTime.now(),
    pausedAt: DateTime.tryParse('${json['pausedAt']}')?.toLocal(),
    pausedMinutes: (json['pausedMinutes'] as num?)?.toInt() ?? 0,
    guestsCount: (json['guestsCount'] as num?)?.toInt(),
    minutes: (json['minutes'] as num?)?.toInt() ?? 0,
    seconds: (json['seconds'] as num?)?.toInt(),
    amount: parseApiDecimal(json['amount']),
    prepaidMinutes: (json['prepaidMinutes'] as num?)?.toInt(),
    prepaidEndsAt: DateTime.tryParse('${json['prepaidEndsAt']}')?.toLocal(),
    prepaidWarning: json['prepaidWarning'] as bool? ?? false,
    prepaidOver: json['prepaidOver'] as bool? ?? false,
    note: json['note'] as String?,
    movedFromSessionId: json['movedFromSessionId'] as String?,
  );
}

/// Стол на доске времени: играет или свободен, и по какой цене.
class TableTimeTile {
  const TableTimeTile({
    required this.tableId,
    required this.tableName,
    required this.hallId,
    required this.hallName,
    required this.sellsTime,
    this.pricePerHour,
    this.tariffName,
    this.session,
    this.orderId,
    this.orderNumber,
    this.billTotal,
  });

  final String tableId;
  final String tableName;
  final String? hallId;
  final String hallName;

  /// Накрыт ли стол хоть одним правилом цены. Нет — таймера у него нет.
  final bool sellsTime;
  final double? pricePerHour;
  final String? tariffName;
  final TableSessionView? session;
  final String? orderId;
  final int? orderNumber;
  final double? billTotal;

  bool get playing => session != null && !session!.closed;

  factory TableTimeTile.fromJson(Map<String, dynamic> json) => TableTimeTile(
    tableId: json['tableId'] as String,
    tableName: (json['tableName'] as String?) ?? '',
    hallId: json['hallId'] as String?,
    hallName: (json['hallName'] as String?) ?? '',
    sellsTime: json['sellsTime'] as bool? ?? false,
    pricePerHour: json['pricePerHour'] == null
        ? null
        : parseApiDecimal(json['pricePerHour']),
    tariffName: json['tariffName'] as String?,
    session: json['session'] == null
        ? null
        : TableSessionView.fromJson(json['session'] as Map<String, dynamic>),
    orderId: json['orderId'] as String?,
    orderNumber: (json['orderNumber'] as num?)?.toInt(),
    billTotal: json['billTotal'] == null
        ? null
        : parseApiDecimal(json['billTotal']),
  );
}

/// Строка отчёта по столам: часы, загрузка и выручка — время отдельно от еды.
class TableTimeReportRow {
  const TableTimeReportRow({
    required this.tableId,
    required this.tableName,
    required this.hallName,
    this.sessions = 0,
    this.minutes = 0,
    this.occupancy = 0,
    this.timeRevenue = 0,
    this.foodRevenue = 0,
    this.revenue = 0,
    this.perHour = 0,
  });

  final String tableId;
  final String tableName;
  final String hallName;
  final int sessions;
  final int minutes;

  /// Доля времени периода, когда стол был занят, в процентах.
  final int occupancy;
  final double timeRevenue;
  final double foodRevenue;
  final double revenue;
  final double perHour;

  factory TableTimeReportRow.fromJson(Map<String, dynamic> json) =>
      TableTimeReportRow(
        tableId: json['tableId'] as String,
        tableName: (json['tableName'] as String?) ?? '',
        hallName: (json['hallName'] as String?) ?? '',
        sessions: (json['sessions'] as num?)?.toInt() ?? 0,
        minutes: (json['minutes'] as num?)?.toInt() ?? 0,
        occupancy: (json['occupancy'] as num?)?.toInt() ?? 0,
        timeRevenue: parseApiDecimal(json['timeRevenue']),
        foodRevenue: parseApiDecimal(json['foodRevenue']),
        revenue: parseApiDecimal(json['revenue']),
        perHour: parseApiDecimal(json['perHour']),
      );
}

class TableTimeReport {
  const TableTimeReport({
    required this.rows,
    this.minutes = 0,
    this.timeRevenue = 0,
    this.foodRevenue = 0,
    this.revenue = 0,
  });

  final List<TableTimeReportRow> rows;
  final int minutes;
  final double timeRevenue;
  final double foodRevenue;
  final double revenue;

  factory TableTimeReport.fromJson(Map<String, dynamic> json) {
    final total = (json['total'] as Map<String, dynamic>?) ?? const {};
    return TableTimeReport(
      rows: ((json['rows'] as List?) ?? const [])
          .map((r) => TableTimeReportRow.fromJson(r as Map<String, dynamic>))
          .toList(),
      minutes: (total['minutes'] as num?)?.toInt() ?? 0,
      timeRevenue: parseApiDecimal(total['timeRevenue']),
      foodRevenue: parseApiDecimal(total['foodRevenue']),
      revenue: parseApiDecimal(total['revenue']),
    );
  }
}

/// Закрытый сеанс: что было на этом столе до нынешних гостей.
///
/// Вечер бильярдной — это очередь компаний на одном столе: пришли, поиграли,
/// ушли, следом села другая. Когда гость спорит о сумме, кассиру нужен не
/// итог за день, а конкретный сеанс: во сколько сели, сколько тикало, по
/// какому тарифу и в какой счёт это ушло.
class TablePastSession {
  const TablePastSession({
    required this.id,
    required this.startedAt,
    this.endedAt,
    this.minutesBilled = 0,
    this.minutesPlayed = 0,
    this.pausedMinutes = 0,
    this.amount = 0,
    this.orderId,
    this.spans = const [],
  });

  final String id;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int minutesBilled;

  /// Сколько стол реально играл — без пауз и до минималки с округлением.
  /// Гость, отыгравший пять минут и платящий за полчаса, спрашивает первым
  /// именно об этом.
  final int minutesPlayed;
  final int pausedMinutes;
  final double amount;
  final String? orderId;

  /// Отрезки по тарифам: игра, начатая днём и кончившаяся вечером, стоит
  /// двумя строками, и спор идёт именно о них.
  final List<TableTimeSpan> spans;

  factory TablePastSession.fromJson(Map<String, dynamic> json) =>
      TablePastSession(
        id: json['id'] as String,
        startedAt: DateTime.parse(json['startedAt'] as String).toLocal(),
        endedAt: json['endedAt'] == null
            ? null
            : DateTime.parse(json['endedAt'] as String).toLocal(),
        minutesBilled: (json['minutesBilled'] as num?)?.toInt() ?? 0,
        minutesPlayed: (json['minutesPlayed'] as num?)?.toInt() ?? 0,
        pausedMinutes: (json['pausedMinutes'] as num?)?.toInt() ?? 0,
        amount: parseApiDecimal(json['amount']),
        orderId: json['orderId'] as String?,
        spans: ((json['spans'] as List?) ?? const [])
            .map((s) => TableTimeSpan.fromJson(s as Map<String, dynamic>))
            .toList(),
      );
}

/// Отрезок сеанса под одним правилом цены.
class TableTimeSpan {
  const TableTimeSpan({
    required this.name,
    required this.minutes,
    this.pricePerHour = 0,
    this.amount = 0,
  });

  final String name;
  final int minutes;
  final double pricePerHour;
  final double amount;

  factory TableTimeSpan.fromJson(Map<String, dynamic> json) => TableTimeSpan(
    name: (json['name'] as String?) ?? '',
    minutes: (json['minutes'] as num?)?.toInt() ?? 0,
    pricePerHour: parseApiDecimal(json['pricePerHour']),
    amount: parseApiDecimal(json['amount']),
  );
}
