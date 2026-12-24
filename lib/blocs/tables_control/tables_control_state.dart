import 'package:equatable/equatable.dart';

import '../../models/restaurant_hall.dart';
import '../../models/restaurant_table.dart';
import '../../models/staff_member.dart';

/// Sentinel id for a hall draft that has not been saved yet.
const String kNewHallId = '__new_hall__';

/// Стоит в [TablesControlState.error], когда бокс ещё не умеет хранить
/// порядок залов и столов: экран показывает свои слова на языке кассира.
const String kFloorOrderUnsupported = '__floor_order_unsupported__';

/// [ids], где строку с места [from] поставили на место [to] — места такие,
/// какими их отдаёт `ReorderableListView`: [to] посчитано, пока строку ещё не
/// вынули.
List<String> movedIds(List<String> ids, int from, int to) {
  if (from < to) to -= 1;
  if (from < 0 || from >= ids.length || to < 0 || to >= ids.length) return ids;
  final next = [...ids];
  next.insert(to, next.removeAt(from));
  return next;
}

/// [rows] в порядке [ids]. Кого в [ids] нет, остаётся на своём месте.
List<T> inOrderOf<T>(List<T> rows, List<String> ids, String Function(T) idOf) {
  final byId = {for (final row in rows) idOf(row): row};
  final wanted = ids.where(byId.containsKey).toList();
  final named = wanted.toSet();
  var next = 0;
  return [
    for (final row in rows)
      named.contains(idOf(row)) ? byId[wanted[next++]] as T : row,
  ];
}

class TablesControlState extends Equatable {
  const TablesControlState({
    this.halls = const [],
    this.tables = const [],
    this.waiters = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.isDeleting = false,
    this.error,
    this.editingHallId,
    this.draftHallId,
  });

  final List<RestaurantHall> halls;
  final List<RestaurantTable> tables;
  final List<StaffMember> waiters;
  final bool isLoading;
  final bool isSaving;
  final bool isDeleting;
  final String? error;
  final String? editingHallId;
  final String? draftHallId;

  List<RestaurantTable> tablesForHall(String hallId) {
    return tables.where((table) => table.hallId == hallId).toList();
  }

  StaffMember? waiterById(String id) {
    for (final waiter in waiters) {
      if (waiter.id == id) return waiter;
    }
    return null;
  }

  TablesControlState copyWith({
    List<RestaurantHall>? halls,
    List<RestaurantTable>? tables,
    List<StaffMember>? waiters,
    bool? isLoading,
    bool? isSaving,
    bool? isDeleting,
    String? error,
    String? editingHallId,
    String? draftHallId,
    bool clearEditingHallId = false,
    bool clearDraftHallId = false,
    bool clearError = false,
  }) {
    return TablesControlState(
      halls: halls ?? this.halls,
      tables: tables ?? this.tables,
      waiters: waiters ?? this.waiters,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      isDeleting: isDeleting ?? this.isDeleting,
      error: clearError ? null : (error ?? this.error),
      editingHallId: clearEditingHallId
          ? null
          : (editingHallId ?? this.editingHallId),
      draftHallId: clearDraftHallId ? null : (draftHallId ?? this.draftHallId),
    );
  }

  @override
  List<Object?> get props => [
    halls,
    tables,
    waiters,
    isLoading,
    isSaving,
    isDeleting,
    error,
    editingHallId,
    draftHallId,
  ];
}
