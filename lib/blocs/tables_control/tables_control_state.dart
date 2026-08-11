import 'package:equatable/equatable.dart';

import '../../models/restaurant_hall.dart';
import '../../models/restaurant_table.dart';
import '../../models/staff_member.dart';

/// Sentinel id for a hall draft that has not been saved yet.
const String kNewHallId = '__new_hall__';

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
