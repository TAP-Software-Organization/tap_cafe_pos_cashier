import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/restaurant_hall.dart';
import '../../models/restaurant_table.dart';
import '../../models/staff_member.dart';
import '../../services/iam_api_service.dart';
import '../../services/tables_api_service.dart';
import 'tables_control_event.dart';
import 'tables_control_state.dart';

class TablesControlBloc extends Bloc<TablesControlEvent, TablesControlState> {
  TablesControlBloc({
    TablesApiService? apiService,
    IamApiService? iamApiService,
  }) : _apiService = apiService ?? TablesApiService(),
       _iamApiService = iamApiService ?? IamApiService(),
       super(const TablesControlState()) {
    on<TablesControlFetchAll>(_onFetchAll);
    on<TablesControlAddHall>(_onAddHall);
    on<TablesControlCancelEditHall>(_onCancelEditHall);
    on<TablesControlStartEditingHall>(_onStartEditingHall);
    on<TablesControlSaveHall>(_onSaveHall);
    on<TablesControlDeleteHall>(_onDeleteHall);
    on<TablesControlToggleHallAvailability>(_onToggleHallAvailability);
    on<TablesControlReorderHalls>(_onReorderHalls);
    on<TablesControlReorderTables>(_onReorderTables);
    on<TablesControlCreateTable>(_onCreateTable);
    on<TablesControlUpdateTable>(_onUpdateTable);
    on<TablesControlDeleteTable>(_onDeleteTable);
    on<TablesControlAssignWaiter>(_onAssignWaiter);
    on<TablesControlUnassignWaiter>(_onUnassignWaiter);
    on<TablesControlSyncWaiters>(_onSyncWaiters);
    on<TablesControlJoinTables>(_onJoinTables);
    on<TablesControlSplitTables>(_onSplitTables);
  }

  final TablesApiService _apiService;
  final IamApiService _iamApiService;

  Future<({List<RestaurantHall> halls, List<RestaurantTable> tables})>
  _loadData() async {
    final results = await Future.wait([
      _apiService.fetchHalls(),
      _apiService.fetchTables(),
    ]);
    return (
      halls: results[0] as List<RestaurantHall>,
      tables: results[1] as List<RestaurantTable>,
    );
  }

  Future<List<StaffMember>> _loadWaiters() async {
    try {
      final staff = await _iamApiService.fetchStaff();
      return staff
          .where(
            (member) =>
                member.isActive && member.roleName.toUpperCase() == 'WAITER',
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  bool _fetching = false;
  bool _fetchAgain = false;

  /// Зал перечитывается на каждое событие заказа, а они идут пачкой. Пока
  /// один запрос в пути, следующие ждут его и сливаются в один: последнее
  /// слово всё равно за свежим ответом (19 дек 2026).
  Future<void> _onFetchAll(
    TablesControlFetchAll event,
    Emitter<TablesControlState> emit,
  ) async {
    if (_fetching) {
      _fetchAgain = true;
      return;
    }
    _fetching = true;
    try {
      do {
        _fetchAgain = false;
        await _fetchAll(emit);
      } while (_fetchAgain);
    } finally {
      _fetching = false;
    }
  }

  Future<void> _fetchAll(Emitter<TablesControlState> emit) async {
    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      final data = await _loadData();
      final waiters = await _loadWaiters();
      emit(
        state.copyWith(
          halls: data.halls,
          tables: data.tables,
          waiters: waiters,
          isLoading: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  void _onAddHall(
    TablesControlAddHall event,
    Emitter<TablesControlState> emit,
  ) {
    if (state.draftHallId == kNewHallId) return;
    emit(state.copyWith(draftHallId: kNewHallId, editingHallId: kNewHallId));
  }

  void _onCancelEditHall(
    TablesControlCancelEditHall event,
    Emitter<TablesControlState> emit,
  ) {
    if (event.hallId == kNewHallId) {
      emit(state.copyWith(clearDraftHallId: true, clearEditingHallId: true));
    } else {
      emit(state.copyWith(clearEditingHallId: true));
    }
  }

  void _onStartEditingHall(
    TablesControlStartEditingHall event,
    Emitter<TablesControlState> emit,
  ) {
    emit(state.copyWith(editingHallId: event.hallId));
  }

  Future<void> _onSaveHall(
    TablesControlSaveHall event,
    Emitter<TablesControlState> emit,
  ) async {
    final name = event.name.trim();
    if (name.isEmpty) {
      emit(state.copyWith(error: 'Hall name is required'));
      return;
    }

    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      if (event.hallId == null || event.hallId == kNewHallId) {
        await _apiService.createHall(name: name);
      } else {
        await _apiService.updateHall(id: event.hallId!, name: name);
      }

      final data = await _loadData();
      emit(
        state.copyWith(
          halls: data.halls,
          tables: data.tables,
          isSaving: false,
          clearEditingHallId: true,
          clearDraftHallId: true,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: e.toString()));
    }
  }

  Future<void> _onDeleteHall(
    TablesControlDeleteHall event,
    Emitter<TablesControlState> emit,
  ) async {
    if (event.hallId == kNewHallId) {
      emit(state.copyWith(clearDraftHallId: true, clearEditingHallId: true));
      return;
    }

    emit(state.copyWith(isDeleting: true, clearError: true));

    try {
      await _apiService.deleteHall(event.hallId);
      final data = await _loadData();
      emit(
        state.copyWith(
          halls: data.halls,
          tables: data.tables,
          isDeleting: false,
          clearEditingHallId: true,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isDeleting: false, error: e.toString()));
    }
  }

  Future<void> _onToggleHallAvailability(
    TablesControlToggleHallAvailability event,
    Emitter<TablesControlState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await _apiService.updateHall(id: event.hallId, isActive: event.isActive);

      final halls = state.halls.map((hall) {
        if (hall.id != event.hallId) return hall;
        return hall.copyWith(isActive: event.isActive);
      }).toList();

      emit(state.copyWith(halls: halls, isSaving: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: e.toString()));
    }
  }

  Future<void> _onReorderHalls(
    TablesControlReorderHalls event,
    Emitter<TablesControlState> emit,
  ) => _reorder(
    emit,
    state.copyWith(
      halls: inOrderOf(state.halls, event.ids, (hall) => hall.id),
      clearError: true,
    ),
    () => _apiService.reorderHalls(event.ids),
  );

  Future<void> _onReorderTables(
    TablesControlReorderTables event,
    Emitter<TablesControlState> emit,
  ) => _reorder(
    emit,
    state.copyWith(
      tables: inOrderOf(state.tables, event.ids, (table) => table.id),
      clearError: true,
    ),
    () => _apiService.reorderTables(event.hallId, event.ids),
  );

  int _reorders = 0;
  Future<void> _lastReorder = Future.value();

  /// Строка встаёт на место сразу, под пальцем, а бокс узнаёт следом.
  ///
  /// Перетаскивают обычно по нескольку раз подряд: запросы идут по очереди,
  /// чтобы последним записался последний порядок, и зал перечитывается один
  /// раз — после последнего. Иначе ответ на первое перетаскивание вернул бы
  /// на место уже переставленное вторым. Отказ — тоже перечитать: на экране
  /// должно стоять то, что на боксе.
  Future<void> _reorder(
    Emitter<TablesControlState> emit,
    TablesControlState moved,
    Future<void> Function() save,
  ) async {
    emit(moved);
    final mine = ++_reorders;
    String? refusal;
    final turn = _lastReorder
        .then((_) => save())
        .then<void>(
          (_) {},
          onError: (Object e) {
            refusal = e is TablesOrderUnsupportedException
                ? kFloorOrderUnsupported
                : e.toString();
          },
        );
    _lastReorder = turn;
    await turn;
    if (mine != _reorders) return;

    try {
      final data = await _loadData();
      if (mine != _reorders) return;
      emit(
        state.copyWith(
          halls: data.halls,
          tables: data.tables,
          error: refusal,
          clearError: refusal == null,
        ),
      );
    } catch (e) {
      emit(state.copyWith(error: refusal ?? e.toString()));
    }
  }

  Future<void> _onCreateTable(
    TablesControlCreateTable event,
    Emitter<TablesControlState> emit,
  ) async {
    final name = event.name.trim();
    if (name.isEmpty) {
      emit(state.copyWith(error: 'Table name is required'));
      return;
    }

    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await _apiService.createTable(
        hallId: event.hallId,
        name: name,
        maxPeople: event.maxPeople,
        timeOnly: event.timeOnly,
      );

      final data = await _loadData();
      emit(
        state.copyWith(
          halls: data.halls,
          tables: data.tables,
          isSaving: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: e.toString()));
    }
  }

  Future<void> _onUpdateTable(
    TablesControlUpdateTable event,
    Emitter<TablesControlState> emit,
  ) async {
    final name = event.name.trim();
    if (name.isEmpty) {
      emit(state.copyWith(error: 'Table name is required'));
      return;
    }

    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await _apiService.updateTable(
        id: event.tableId,
        name: name,
        maxPeople: event.maxPeople,
        timeOnly: event.timeOnly,
      );

      final data = await _loadData();
      emit(
        state.copyWith(
          halls: data.halls,
          tables: data.tables,
          isSaving: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: e.toString()));
    }
  }

  Future<void> _onDeleteTable(
    TablesControlDeleteTable event,
    Emitter<TablesControlState> emit,
  ) async {
    emit(state.copyWith(isDeleting: true, clearError: true));

    try {
      await _apiService.deleteTable(event.tableId);
      final data = await _loadData();
      emit(
        state.copyWith(
          halls: data.halls,
          tables: data.tables,
          isDeleting: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isDeleting: false, error: e.toString()));
    }
  }

  Future<void> _onAssignWaiter(
    TablesControlAssignWaiter event,
    Emitter<TablesControlState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      final updated = await _apiService.assignWaiters(
        tableId: event.tableId,
        waiterIds: [event.waiterId],
      );

      final tables = state.tables
          .map((table) => table.id == updated.id ? updated : table)
          .toList();

      emit(state.copyWith(tables: tables, isSaving: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: e.toString()));
    }
  }

  Future<void> _onUnassignWaiter(
    TablesControlUnassignWaiter event,
    Emitter<TablesControlState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await _apiService.unassignWaiter(
        tableId: event.tableId,
        waiterId: event.waiterId,
      );

      final tables = state.tables.map((table) {
        if (table.id != event.tableId) return table;
        return table.copyWith(
          assignedWaiterIds: table.assignedWaiterIds
              .where((id) => id != event.waiterId)
              .toList(),
        );
      }).toList();

      emit(state.copyWith(tables: tables, isSaving: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: e.toString()));
    }
  }

  /// Joining moves more than the head table: the tables that were pushed into
  /// it change their own state too, so the floor is re-read rather than
  /// patched in place from the one row the server hands back.
  Future<void> _onJoinTables(
    TablesControlJoinTables event,
    Emitter<TablesControlState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await _apiService.joinTables(
        headTableId: event.headTableId,
        tableIds: event.tableIds,
      );
      final tables = await _apiService.fetchTables();
      emit(state.copyWith(tables: tables, isSaving: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: e.toString()));
    }
  }

  Future<void> _onSplitTables(
    TablesControlSplitTables event,
    Emitter<TablesControlState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await _apiService.splitTables(
        headTableId: event.headTableId,
        tableIds: event.tableIds,
      );
      final tables = await _apiService.fetchTables();
      emit(state.copyWith(tables: tables, isSaving: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: e.toString()));
    }
  }

  Future<void> _onSyncWaiters(
    TablesControlSyncWaiters event,
    Emitter<TablesControlState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      final updated = await _apiService.assignWaiters(
        tableId: event.tableId,
        waiterIds: event.waiterIds,
      );

      final tables = state.tables
          .map((item) => item.id == updated.id ? updated : item)
          .toList();

      emit(state.copyWith(tables: tables, isSaving: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: e.toString()));
    }
  }
}
