import 'package:equatable/equatable.dart';

abstract class TablesControlEvent extends Equatable {
  const TablesControlEvent();

  @override
  List<Object?> get props => [];
}

class TablesControlFetchAll extends TablesControlEvent {
  const TablesControlFetchAll();
}

class TablesControlAddHall extends TablesControlEvent {
  const TablesControlAddHall();
}

class TablesControlCancelEditHall extends TablesControlEvent {
  final String? hallId;

  const TablesControlCancelEditHall(this.hallId);

  @override
  List<Object?> get props => [hallId];
}

class TablesControlStartEditingHall extends TablesControlEvent {
  final String hallId;

  const TablesControlStartEditingHall(this.hallId);

  @override
  List<Object?> get props => [hallId];
}

class TablesControlSaveHall extends TablesControlEvent {
  final String? hallId;
  final String name;

  const TablesControlSaveHall({required this.hallId, required this.name});

  @override
  List<Object?> get props => [hallId, name];
}

class TablesControlDeleteHall extends TablesControlEvent {
  final String hallId;

  const TablesControlDeleteHall(this.hallId);

  @override
  List<Object?> get props => [hallId];
}

class TablesControlToggleHallAvailability extends TablesControlEvent {
  final String hallId;
  final bool isActive;

  const TablesControlToggleHallAvailability({
    required this.hallId,
    required this.isActive,
  });

  @override
  List<Object?> get props => [hallId, isActive];
}

/// Залы расставили перетаскиванием: все id в новом порядке.
class TablesControlReorderHalls extends TablesControlEvent {
  const TablesControlReorderHalls(this.ids);

  final List<String> ids;

  @override
  List<Object?> get props => [ids];
}

/// То же для столов одного зала.
class TablesControlReorderTables extends TablesControlEvent {
  const TablesControlReorderTables({required this.hallId, required this.ids});

  final String hallId;
  final List<String> ids;

  @override
  List<Object?> get props => [hallId, ids];
}

class TablesControlCreateTable extends TablesControlEvent {
  final String hallId;
  final String name;
  final int maxPeople;

  /// Стол продаётся только часами: бильярд, приставка, караоке.
  final bool timeOnly;

  const TablesControlCreateTable({
    required this.hallId,
    required this.name,
    required this.maxPeople,
    this.timeOnly = false,
  });

  @override
  List<Object?> get props => [hallId, name, maxPeople, timeOnly];
}

class TablesControlUpdateTable extends TablesControlEvent {
  final String tableId;
  final String name;
  final int maxPeople;
  final bool timeOnly;

  const TablesControlUpdateTable({
    required this.tableId,
    required this.name,
    required this.maxPeople,
    this.timeOnly = false,
  });

  @override
  List<Object?> get props => [tableId, name, maxPeople, timeOnly];
}

class TablesControlDeleteTable extends TablesControlEvent {
  final String tableId;

  const TablesControlDeleteTable(this.tableId);

  @override
  List<Object?> get props => [tableId];
}

class TablesControlAssignWaiter extends TablesControlEvent {
  const TablesControlAssignWaiter({
    required this.tableId,
    required this.waiterId,
  });

  final String tableId;
  final String waiterId;

  @override
  List<Object?> get props => [tableId, waiterId];
}

class TablesControlUnassignWaiter extends TablesControlEvent {
  const TablesControlUnassignWaiter({
    required this.tableId,
    required this.waiterId,
  });

  final String tableId;
  final String waiterId;

  @override
  List<Object?> get props => [tableId, waiterId];
}

class TablesControlSyncWaiters extends TablesControlEvent {
  const TablesControlSyncWaiters({
    required this.tableId,
    required this.waiterIds,
  });

  final String tableId;
  final List<String> waiterIds;

  @override
  List<Object?> get props => [tableId, waiterIds];
}

/// Push tables together for one party — a banquet across four tables is one
/// bill, not four.
class TablesControlJoinTables extends TablesControlEvent {
  const TablesControlJoinTables({
    required this.headTableId,
    required this.tableIds,
  });

  final String headTableId;
  final List<String> tableIds;

  @override
  List<Object?> get props => [headTableId, tableIds];
}

/// Take the party apart. Naming no tables takes all of them apart.
class TablesControlSplitTables extends TablesControlEvent {
  const TablesControlSplitTables({required this.headTableId, this.tableIds});

  final String headTableId;
  final List<String>? tableIds;

  @override
  List<Object?> get props => [headTableId, tableIds];
}
