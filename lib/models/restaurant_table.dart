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
  TableFloorStatus get floorStatus {
    if (isBusy) return TableFloorStatus.occupied;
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
    );
  }

  RestaurantTable copyWith({
    String? name,
    int? maxPeople,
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
