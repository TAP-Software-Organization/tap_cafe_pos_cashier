import 'pos_order.dart' show parseApiDecimal;

/// What the floor says about a table, as the server stores it.
///
/// The server sets [occupied] itself when an order opens on the table and
/// clears it when the last live order closes; [reserved] is the one a person
/// sets by hand, and the only place a held table is recorded at all.
enum TableFloorStatus {
  free,
  occupied,
  reserved;

  /// Anything unexpected — an older or newer server, a value this build has
  /// never heard of — reads as [free]. A table wrongly shown busy stops a
  /// cashier from seating a guest; one wrongly shown free costs a glance at
  /// the floor.
  static TableFloorStatus parse(Object? raw) => switch (raw) {
    'OCCUPIED' => TableFloorStatus.occupied,
    'RESERVED' => TableFloorStatus.reserved,
    _ => TableFloorStatus.free,
  };
}

/// The booking a table is spoken for by right now, as the backend works it
/// out: open two hours before the hour booked and closed when the booking's
/// own time runs out.
///
/// It is not stored on the table, and that is the point — an evening booking
/// must not paint the table red all afternoon, so the backend answers the
/// question per request instead of leaving a flag somebody has to clear.
class TableBooking {
  const TableBooking({
    required this.id,
    required this.reservedFor,
    required this.durationMinutes,
    required this.guestName,
    required this.guestsCount,
    required this.seated,
  });

  final String id;
  final DateTime reservedFor;
  final int durationMinutes;
  final String guestName;
  final int guestsCount;

  /// The party has been sat down. The table is theirs either way; this tells
  /// "they are here" from "we are holding it for them".
  final bool seated;

  static TableBooking? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final reservedFor = DateTime.tryParse(json['reservedFor'] as String? ?? '');
    final id = json['id'] as String?;
    // A booking with no id or no hour is nothing a card can draw; a backend
    // that has not shipped this yet simply sends null and lands here too.
    if (id == null || reservedFor == null) return null;
    return TableBooking(
      id: id,
      reservedFor: reservedFor.toLocal(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      guestName: (json['guestName'] as String?) ?? '',
      guestsCount: (json['guestsCount'] as num?)?.toInt() ?? 0,
      seated: json['seated'] == true,
    );
  }
}

/// Игра, которая идёт на столе прямо сейчас — столько, сколько нужно
/// карточке на плане зала.
///
/// Считает бокс: минуты, секунды и сумму за время. Касса между ответами
/// дотикивает секунды от того момента, когда ответ пришёл, — так часы идут
/// ровно и не зависят от того, совпадают ли часы планшета с часами бокса.
///
/// Null на старом боксе, который счётчик со столом ещё не отдаёт: карточка
/// тогда ровно такая, какой была.
class TableTimer {
  const TableTimer({
    required this.id,
    required this.running,
    required this.seconds,
    required this.minutes,
    required this.amount,
    this.prepaidEndsAt,
    this.prepaidOver = false,
    this.orderId,
    this.orderNumber,
    this.orderTableId,
    this.orderTableName,
  });

  final String id;

  /// На чей счёт идёт игра и за каким столом этот счёт. Гости могут сидеть и
  /// есть за другим столом. Null у бокса старше 1.1.43.
  final String? orderId;
  final int? orderNumber;
  final String? orderTableId;
  final String? orderTableName;

  /// Игра идёт. Пауза — это тоже счётчик на столе, но он не тикает.
  final bool running;

  /// Сколько натикало к моменту ответа бокса.
  final int seconds;
  final int minutes;

  /// Сколько стоит это время. Это не весь счёт стола: еда в нём отдельно, а
  /// строка за время ложится в счёт только на «Стоп».
  final double amount;

  /// Когда кончается оплаченное вперёд время, если его покупали.
  final DateTime? prepaidEndsAt;

  /// Оплаченное время уже кончилось. Свет бокс не гасит — это дело кассира.
  final bool prepaidOver;

  /// Часы на карточке: натикавшее плюс секунды, прошедшие после ответа.
  /// Пауза стоит на месте.
  int secondsAt(DateTime since, DateTime now) {
    if (!running) return seconds;
    final extra = now.difference(since).inSeconds.clamp(0, 24 * 3600);
    return seconds + extra;
  }

  static TableTimer? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final id = json['id'] as String?;
    if (id == null) return null;
    final minutes = (json['minutes'] as num?)?.toInt() ?? 0;
    return TableTimer(
      id: id,
      running: json['status'] == 'RUNNING',
      // Бокс до парной правки секунд не присылал: круглая минута — лучше,
      // чем нули на карточке.
      seconds: (json['seconds'] as num?)?.toInt() ?? minutes * 60,
      minutes: minutes,
      amount: parseApiDecimal(json['amount']),
      prepaidEndsAt: DateTime.tryParse(
        json['prepaidEndsAt'] as String? ?? '',
      )?.toLocal(),
      prepaidOver: json['prepaidOver'] == true,
      orderId: json['orderId'] as String?,
      orderNumber: (json['orderNumber'] as num?)?.toInt(),
      orderTableId: json['orderTableId'] as String?,
      orderTableName: json['orderTableName'] as String?,
    );
  }
}

class RestaurantTable {
  const RestaurantTable({
    required this.id,
    required this.hallId,
    required this.name,
    this.parentTableId,
    this.maxPeople = 4,
    this.assignedWaiterIds = const [],
    this.pendingOrdersCount = 0,
    this.openOrdersCount = 0,
    this.dueTotal = 0,
    this.joinedTables = const [],
    this.status = TableFloorStatus.free,
    this.booking,
    this.timer,
    this.sellsTime = false,
    this.timeOnly = false,
    this.pricePerHour,
    this.tariffName,
    int? seats,
  }) : _seats = seats;

  final String id;
  final String hallId;
  final String name;
  final String? parentTableId;
  final int maxPeople;
  final List<String> assignedWaiterIds;

  /// Orders still waiting to be accepted.
  final int pendingOrdersCount;

  /// Every order on this table that is neither closed nor cancelled — what
  /// makes a table "busy" on the floor grid.
  final int openOrdersCount;

  /// What those orders come to. Zero on a free table.
  final double dueTotal;

  /// The tables pushed together with this one for a party. Empty for all but
  /// the head of a banquet.
  final List<JoinedTable> joinedTables;

  /// The status the server holds for this table. Read [floorStatus] instead
  /// when showing it to anyone — this one can disagree with the bills.
  final TableFloorStatus status;

  /// The booking sitting on this table right now, or null when none is.
  /// Null too on a backend old enough not to send it, which reads as "no
  /// booking" and leaves the card exactly as it was before.
  final TableBooking? booking;

  /// Игра на столе, если стол продаётся часами и игра идёт. Null у всякого
  /// кафе, которое время не продаёт.
  final TableTimer? timer;

  /// Накрыт ли стол правилом цены — то есть продаётся ли он часами.
  ///
  /// Счётчик показывает игру, которая уже идёт; это — что её здесь можно
  /// начать. Без него на свободном бильярдном столе нечего предложить, и за
  /// стартом пришлось бы идти в отдельную вкладку.
  final bool sellsTime;

  /// Стол продаётся часами и только часами: бильярд, приставка, караоке.
  ///
  /// Еду в его счёт бокс не пускает — она идёт на соседний столик, своим
  /// счётом и своим чеком (Расул, 16 дек 2026). Отдельный признак, а не
  /// «есть тариф»: тариф заводят на зал целиком, и караоке-комната, где
  /// время продают и едят прямо там, остаётся обычным столом.
  final bool timeOnly;

  /// Цена часа на сейчас: вечернее правило дороже дневного, и в семь часов
  /// карточка показывает вечернюю цену. Null у стола без тарифа.
  final double? pricePerHour;

  /// Имя правила, по которому взята цена: «Зал · вечер».
  final String? tariffName;

  final int? _seats;

  /// How many people the party seats: this table's own places plus every
  /// table joined to it. Falls back to [maxPeople] when talking to a server
  /// that does not know about joining.
  int get seats => _seats ?? maxPeople;

  /// The head of a party of tables.
  bool get hasJoinedTables => joinedTables.isNotEmpty;

  /// Pushed into someone else's party — served, billed and shown through the
  /// head table, so the floor plan leaves it out.
  bool get isJoinedToAnother => parentTableId != null;

  bool get isBusy => openOrdersCount > 0;

  /// What to tell a human about this table.
  ///
  /// The live bills decide whether it is taken, not [status]: every other
  /// surface in this console draws "busy" from [openOrdersCount], and the
  /// stored status can lag behind a bill that has just been closed or opened.
  /// A reservation has no second source, so it is believed — but only while
  /// nobody is sitting there, because a cashier about to add a round needs to
  /// know about the money first and the booking second.
  ///
  /// A booking whose party has been sat down is no longer a hold: the table
  /// is taken, bill or no bill yet, and reads as [TableFloorStatus.occupied].
  /// The floor card and the cart's table picker both draw from this, so the
  /// rule lives here and nowhere else.
  TableFloorStatus get floorStatus {
    if (isBusy) return TableFloorStatus.occupied;
    if (booking?.seated ?? false) return TableFloorStatus.occupied;
    // Идущая игра занимает стол не меньше счёта. Её здесь не было, и
    // бильярдный стол, на котором катают партию, но пока ничего не заказали,
    // рисовался зелёным «Свободен» — с бегущим таймером на той же карточке.
    // Официант мог посадить туда вторую компанию.
    //
    // Пауза — тоже занят: счётчик стоит, а кий лежит на сукне. Стол
    // освобождает «Стоп», и тогда бокс перестаёт присылать таймер.
    if (timer != null) return TableFloorStatus.occupied;
    // A live booking, or the hand-set flag for a table somebody is holding
    // without a booking behind it — the cashier who flips the switch means
    // the same thing by it.
    if (booking != null) return TableFloorStatus.reserved;
    if (status == TableFloorStatus.reserved) return TableFloorStatus.reserved;
    return TableFloorStatus.free;
  }

  factory RestaurantTable.fromJson(Map<String, dynamic> json) {
    final waiterIdsJson =
        json['assignedWaiterIds'] as List<dynamic>? ?? const [];
    return RestaurantTable(
      id: json['id'] as String,
      hallId: json['hallId'] as String,
      name: json['name'] as String,
      parentTableId: json['parentTableId'] as String?,
      maxPeople: (json['maxPeople'] as num?)?.toInt() ?? 4,
      assignedWaiterIds: waiterIdsJson.map((e) => e as String).toList(),
      pendingOrdersCount: (json['pendingOrdersCount'] as num?)?.toInt() ?? 0,
      openOrdersCount: (json['openOrdersCount'] as num?)?.toInt() ?? 0,
      dueTotal: parseApiDecimal(json['dueTotal']),
      joinedTables: (json['joinedTables'] as List<dynamic>? ?? const [])
          .map((e) => JoinedTable.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      seats: (json['seats'] as num?)?.toInt(),
      status: TableFloorStatus.parse(json['status']),
      booking: TableBooking.fromJson(json['booking']),
      timer: TableTimer.fromJson(json['timer']),
      // Бокс до этой правки цену со столами не присылал: старый отвечает
      // без этих полей, и стол читается как не продающийся часами — ровно
      // то, чем он был для плана зала раньше.
      sellsTime: json['sellsTime'] == true,
      // Старый бокс поля не присылает: стол читается обычным — тем, чем он
      // и был до этой правки.
      timeOnly: json['timeOnly'] == true,
      pricePerHour: json['pricePerHour'] == null
          ? null
          : parseApiDecimal(json['pricePerHour']),
      tariffName: json['tariffName'] as String?,
    );
  }

  RestaurantTable copyWith({
    String? name,
    int? maxPeople,
    bool? timeOnly,
    List<String>? assignedWaiterIds,
  }) {
    return RestaurantTable(
      id: id,
      hallId: hallId,
      name: name ?? this.name,
      parentTableId: parentTableId,
      maxPeople: maxPeople ?? this.maxPeople,
      assignedWaiterIds: assignedWaiterIds ?? this.assignedWaiterIds,
      pendingOrdersCount: pendingOrdersCount,
      openOrdersCount: openOrdersCount,
      dueTotal: dueTotal,
      joinedTables: joinedTables,
      status: status,
      booking: booking,
      timer: timer,
      sellsTime: sellsTime,
      timeOnly: timeOnly ?? this.timeOnly,
      pricePerHour: pricePerHour,
      tariffName: tariffName,
      seats: _seats,
    );
  }
}

/// A table sitting with another one for a party. Just enough to name it on the
/// head's card and add up the seats.
class JoinedTable {
  const JoinedTable({
    required this.id,
    required this.name,
    required this.maxPeople,
  });

  final String id;
  final String name;
  final int maxPeople;

  factory JoinedTable.fromJson(Map<String, dynamic> json) => JoinedTable(
    id: json['id'] as String,
    name: (json['name'] as String?) ?? '',
    maxPeople: (json['maxPeople'] as num?)?.toInt() ?? 0,
  );
}
