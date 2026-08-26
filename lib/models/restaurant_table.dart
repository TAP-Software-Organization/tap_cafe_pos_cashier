import 'pos_order.dart' show parseApiDecimal;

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
  });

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

  bool get isBusy => openOrdersCount > 0;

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
    );
  }
}
