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
    this.orderTableId,
    this.orderTableName,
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

  /// Стол, за которым этот счёт. Игра может идти на счёт гостей, которые
  /// сидят в зале. Null у бокса старше 1.1.43.
  final String? orderTableId;
  final String? orderTableName;
  final double? billTotal;

  bool get playing => session != null && !session!.closed;

  /// Игра идёт на счёт другого стола.
  bool get billElsewhere => orderTableId != null && orderTableId != tableId;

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
    orderTableId: json['orderTableId'] as String?,
    orderTableName: json['orderTableName'] as String?,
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

/// Игры одного счёта: сколько натикало, кто сколько должен и кто уже ушёл.
///
/// Берётся по счёту, а не по столу: гости едят за третьим столом, а шары
/// катают на первом, и их игра видна там, где за неё платят.
class OrderGames {
  const OrderGames({
    required this.orderId,
    this.running = false,
    this.games = const [],
    this.settled = const [],
    this.timeTotal = 0,
    this.settledTotal = 0,
    this.timeDue = 0,
    this.guests,
  });

  final String orderId;
  final bool running;
  final List<OrderGame> games;
  final List<SettledGuest> settled;

  /// Сколько человек село играть — спрошено на старте игры. Пусто у игр,
  /// начатых без этого вопроса, и тогда делить предлагаем сами.
  final int? guests;

  /// На сколько делить время сейчас: севшие минус те, кто уже рассчитался.
  /// Кассиру незачем помнить, сколько человек уже ушло от стола.
  int? get stillPlaying {
    final seated = guests;
    if (seated == null) return null;
    final left = seated - settled.length;
    return left >= 2 ? left : null;
  }

  /// Всё время счёта, уже рассчитанное ушедшими и то, что осталось.
  final double timeTotal;
  final double settledTotal;
  final double timeDue;

  /// Имена, на которые уже записывали партии, без повторов.
  List<String> get playerNames => {
    for (final game in games)
      for (final round in game.rounds) ...round.payers,
  }.toList();

  /// Кто сколько должен по всем играм счёта. «Общее» — последним.
  List<GamePayer> get payers {
    final byName = <String?, GamePayer>{};
    for (final game in games) {
      for (final p in game.payers) {
        final was = byName[p.name];
        byName[p.name] = was == null ? p : was.plus(p);
      }
    }
    final common = byName.remove(null);
    return [...byName.values, ?common];
  }

  factory OrderGames.fromJson(Map<String, dynamic> json) => OrderGames(
    orderId: '${json['orderId'] ?? ''}',
    running: json['running'] == true,
    games: _list(json['games'], OrderGame.fromJson),
    settled: _list(json['settled'], SettledGuest.fromJson),
    timeTotal: parseApiDecimal(json['timeTotal']),
    settledTotal: parseApiDecimal(json['settledTotal']),
    timeDue: parseApiDecimal(json['timeDue']),
    guests: json['guests'] is num ? (json['guests'] as num).toInt() : null,
  );
}

List<T> _list<T>(Object? raw, T Function(Map<String, dynamic>) parse) => [
  for (final row in (raw as List?) ?? const [])
    if (row is Map) parse(Map<String, dynamic>.from(row)),
];

/// Одна игра счёта на одном столе.
class OrderGame {
  const OrderGame({
    required this.id,
    required this.tableId,
    required this.tableName,
    required this.status,
    required this.startedAt,
    this.endedAt,
    this.minutes = 0,
    this.seconds = 0,
    this.amount = 0,
    this.minutesBilled = 0,
    this.rounds = const [],
    this.payers = const [],
  });

  final String id;
  final String tableId;
  final String tableName;

  /// RUNNING | PAUSED | CLOSED.
  final String status;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int minutes;

  /// Натикавшее к моменту ответа бокса.
  final int seconds;

  /// У идущей игры — сколько выйдет, если остановить сейчас.
  final double amount;
  final int minutesBilled;
  final List<GameRound> rounds;
  final List<GamePayer> payers;

  bool get running => status == 'RUNNING';
  bool get closed => status == 'CLOSED';

  factory OrderGame.fromJson(Map<String, dynamic> json) {
    final minutes = (json['minutes'] as num?)?.toInt() ?? 0;
    return OrderGame(
      id: '${json['id']}',
      tableId: '${json['tableId'] ?? ''}',
      tableName: (json['tableName'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'RUNNING',
      startedAt:
          DateTime.tryParse('${json['startedAt']}')?.toLocal() ??
          DateTime.now(),
      endedAt: DateTime.tryParse('${json['endedAt']}')?.toLocal(),
      minutes: minutes,
      seconds: (json['seconds'] as num?)?.toInt() ?? minutes * 60,
      amount: parseApiDecimal(json['amount']),
      minutesBilled: (json['minutesBilled'] as num?)?.toInt() ?? minutes,
      rounds: _list(json['rounds'], GameRound.fromJson),
      payers: _list(json['payers'], GamePayer.fromJson),
    );
  }
}

/// Партия: отрезок игры и те, кто за него платит.
class GameRound {
  const GameRound({this.payers = const [], this.minutes = 0, this.amount = 0});

  /// Пусто — время, которое никому не записали.
  final List<String> payers;
  final int minutes;
  final double amount;

  factory GameRound.fromJson(Map<String, dynamic> json) {
    final payers = [
      for (final name in (json['payers'] as List?) ?? const []) '$name',
    ];
    final name = json['name'] as String?;
    return GameRound(
      payers: payers.isEmpty && name != null ? [name] : payers,
      minutes: (json['minutes'] as num?)?.toInt() ?? 0,
      amount: parseApiDecimal(json['amount']),
    );
  }
}

/// Сколько времени записано на игрока. Имя null — «Общее».
class GamePayer {
  const GamePayer({
    this.name,
    this.minutes = 0,
    this.amount = 0,
    this.settled = 0,
    this.due = 0,
  });

  final String? name;
  final int minutes;
  final double amount;
  final double settled;
  final double due;

  GamePayer plus(GamePayer other) => GamePayer(
    name: name,
    minutes: minutes + other.minutes,
    amount: amount + other.amount,
    settled: settled + other.settled,
    due: due + other.due,
  );

  factory GamePayer.fromJson(Map<String, dynamic> json) => GamePayer(
    name: json['name'] as String?,
    minutes: (json['minutes'] as num?)?.toInt() ?? 0,
    amount: parseApiDecimal(json['amount']),
    settled: parseApiDecimal(json['settled']),
    due: parseApiDecimal(json['due']),
  );
}

/// Гость, который рассчитался и ушёл, пока остальные играют.
class SettledGuest {
  const SettledGuest({
    required this.orderId,
    required this.name,
    this.orderNumber = 0,
    this.amount = 0,
    this.paid = false,
  });

  final String orderId;
  final int orderNumber;
  final String name;
  final double amount;
  final bool paid;

  factory SettledGuest.fromJson(Map<String, dynamic> json) => SettledGuest(
    orderId: '${json['orderId'] ?? ''}',
    orderNumber: (json['orderNumber'] as num?)?.toInt() ?? 0,
    name: (json['name'] as String?) ?? '',
    amount: parseApiDecimal(json['amount']),
    paid: json['paid'] == true,
  );
}

/// Сколько выйдет уходящему гостю — ещё до того, как счёт сделан.
class SettlePreview {
  const SettlePreview({
    this.timeTotal = 0,
    this.settledTotal = 0,
    this.remaining = 0,
    this.share = 0,
    this.each = 0,
  });

  final double timeTotal;
  final double settledTotal;
  final double remaining;

  /// Сколько платят уходящие вместе.
  final double share;

  /// Доля одного из них — столько будет в каждом чеке, если платят врозь.
  final double each;

  factory SettlePreview.fromJson(Map<String, dynamic> json) => SettlePreview(
    timeTotal: parseApiDecimal(json['timeTotal']),
    settledTotal: parseApiDecimal(json['settledTotal']),
    remaining: parseApiDecimal(json['remaining']),
    share: parseApiDecimal(json['share']),
    // Бокс постарше доли не называет: уходил один, она и была всем счётом.
    each: json['each'] == null
        ? parseApiDecimal(json['share'])
        : parseApiDecimal(json['each']),
  );
}
