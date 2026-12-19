import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/staff_member.dart';
import '../../services/iam_api_service.dart';
import '../../services/tables_api_service.dart';
import '../../utils/api_error_message.dart';
import 'staff_control_event.dart';
import 'staff_control_state.dart';

class StaffControlBloc extends Bloc<StaffControlEvent, StaffControlState> {
  StaffControlBloc({
    IamApiService? apiService,
    TablesApiService? tablesApiService,
  }) : _apiService = apiService ?? IamApiService(),
       _tablesApiService = tablesApiService ?? TablesApiService(),
       super(const StaffControlState()) {
    on<StaffControlFetchAll>(_onFetchAll);
    on<StaffControlShowInviteForm>(_onShowInviteForm);
    on<StaffControlHideInviteForm>(_onHideInviteForm);
    on<StaffControlInviteStaff>(_onInviteStaff);
    on<StaffControlToggleActive>(_onToggleActive);
    on<StaffControlOpenOverrides>(_onOpenOverrides);
    on<StaffControlCloseOverrides>(_onCloseOverrides);
    on<StaffControlSetOverride>(_onSetOverride);
    on<StaffControlClearOverride>(_onClearOverride);
    on<StaffControlOpenAssignTables>(_onOpenAssignTables);
    on<StaffControlCloseAssignTables>(_onCloseAssignTables);
    on<StaffControlSyncTables>(_onSyncTables);
    on<StaffControlOpenEdit>(_onOpenEdit);
    on<StaffControlCloseEdit>(_onCloseEdit);
    on<StaffControlSaveStaff>(_onSaveStaff);
    on<StaffControlDeleteStaff>(_onDeleteStaff);
  }

  final IamApiService _apiService;
  final TablesApiService _tablesApiService;

  /// Люди, а не назначения. Бокс отдаёт строку на каждое назначение роли, так
  /// что человек с двумя ролями в филиале приходит дважды — список обязан
  /// показать его один раз и со всеми ролями.
  Future<List<StaffMember>> _fetchStaff() async {
    return groupStaffAssignments(await _apiService.fetchStaff());
  }

  /// Подставляет ответ PATCH /staff/:id на место прежней строки человека.
  ///
  /// Ответ — это одно назначение, то, которое тронул бокс; остальные роли в
  /// нём не видны. Человеку с несколькими ролями касса роль менять не даёт
  /// (карточка показывает их списком и выбора не предлагает), поэтому
  /// собранный список ролей остаётся прежним и человек не теряет вторую роль
  /// до следующей загрузки списка.
  List<StaffMember> _replaceMember(StaffMember updated) {
    return state.staff.map((member) {
      if (member.id != updated.id) return member;
      return member.roles.length > 1
          ? updated.copyWith(roles: member.roles)
          : updated;
    }).toList();
  }

  Future<void> _onFetchAll(
    StaffControlFetchAll event,
    Emitter<StaffControlState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      final staff = await _fetchStaff();
      final roles = await _apiService.fetchRoles();
      final permissions = await _apiService.fetchPermissions();

      emit(
        state.copyWith(
          staff: staff,
          roles: roles,
          permissions: permissions,
          isLoading: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: apiErrorMessage(e)));
    }
  }

  void _onShowInviteForm(
    StaffControlShowInviteForm event,
    Emitter<StaffControlState> emit,
  ) {
    emit(state.copyWith(isShowingInviteForm: true, clearError: true));
  }

  void _onHideInviteForm(
    StaffControlHideInviteForm event,
    Emitter<StaffControlState> emit,
  ) {
    emit(state.copyWith(isShowingInviteForm: false));
  }

  Future<void> _onInviteStaff(
    StaffControlInviteStaff event,
    Emitter<StaffControlState> emit,
  ) async {
    if (state.isSaving) return;

    final username = event.username.trim();
    if (username.isEmpty) {
      emit(state.copyWith(error: 'Username is required'));
      return;
    }

    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await _apiService.inviteStaff(
        phone: event.phone,
        username: username,
        roleId: event.roleId,
        initialPin: event.initialPin,
      );

      final staff = await _fetchStaff();
      emit(
        state.copyWith(
          staff: staff,
          isSaving: false,
          isShowingInviteForm: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(e)));
    }
  }

  Future<void> _onToggleActive(
    StaffControlToggleActive event,
    Emitter<StaffControlState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      final updated = await _apiService.updateStaff(
        userId: event.userId,
        isActive: event.isActive,
      );

      final staff = _replaceMember(updated);

      emit(state.copyWith(staff: staff, isSaving: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(e)));
    }
  }

  void _onOpenEdit(
    StaffControlOpenEdit event,
    Emitter<StaffControlState> emit,
  ) {
    emit(
      state.copyWith(
        editStaffId: event.userId,
        clearError: true,
        clearOverridesStaffId: true,
        clearAssignTablesWaiterId: true,
      ),
    );
  }

  void _onCloseEdit(
    StaffControlCloseEdit event,
    Emitter<StaffControlState> emit,
  ) {
    emit(state.copyWith(clearEditStaffId: true, clearError: true));
  }

  Future<void> _onSaveStaff(
    StaffControlSaveStaff event,
    Emitter<StaffControlState> emit,
  ) async {
    if (state.isSaving) return;
    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      final updated = await _apiService.updateStaff(
        userId: event.userId,
        username: event.username,
        phone: event.phone,
        roleId: event.roleId,
        newPin: event.newPin,
        newPassword: event.newPassword,
      );

      final staff = _replaceMember(updated);

      emit(
        state.copyWith(
          staff: staff,
          isSaving: false,
          clearEditStaffId: true,
          clearError: true,
        ),
      );
    } catch (e) {
      // The card stays open on a refusal — a taken phone number is something
      // to correct, not something to retype from the beginning.
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(e)));
    }
  }

  Future<void> _onDeleteStaff(
    StaffControlDeleteStaff event,
    Emitter<StaffControlState> emit,
  ) async {
    if (state.isSaving) return;
    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await _apiService.deleteStaff(event.userId);
      final staff = state.staff
          .where((member) => member.id != event.userId)
          .toList();
      emit(
        state.copyWith(
          staff: staff,
          isSaving: false,
          clearEditStaffId: true,
          clearError: true,
        ),
      );
    } catch (e) {
      // Usually "they already have orders behind them", which the box says in
      // so many words. The card stays open so the switch is one tap away.
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(e)));
    }
  }

  Future<void> _onOpenOverrides(
    StaffControlOpenOverrides event,
    Emitter<StaffControlState> emit,
  ) async {
    emit(
      state.copyWith(
        overridesStaffId: event.userId,
        overrides: const [],
        isOverridesLoading: true,
        clearError: true,
        clearAssignTablesWaiterId: true,
      ),
    );

    try {
      final overrides = await _apiService.fetchPermissionOverrides(
        event.userId,
      );
      emit(
        state.copyWith(
          overrides: overrides,
          isOverridesLoading: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isOverridesLoading: false,
          clearOverridesStaffId: true,
          error: apiErrorMessage(e),
        ),
      );
    }
  }

  void _onCloseOverrides(
    StaffControlCloseOverrides event,
    Emitter<StaffControlState> emit,
  ) {
    emit(
      state.copyWith(
        clearOverridesStaffId: true,
        overrides: const [],
        isOverridesLoading: false,
      ),
    );
  }

  Future<void> _onSetOverride(
    StaffControlSetOverride event,
    Emitter<StaffControlState> emit,
  ) async {
    final userId = state.overridesStaffId;
    if (userId == null) return;

    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      final override = await _apiService.upsertPermissionOverride(
        userId: userId,
        permissionId: event.permissionId,
        isGranted: event.isGranted,
      );

      final overrides = [...state.overrides];
      final index = overrides.indexWhere(
        (item) => item.permissionId == event.permissionId,
      );
      if (index >= 0) {
        overrides[index] = override;
      } else {
        overrides.add(override);
      }

      emit(
        state.copyWith(overrides: overrides, isSaving: false, clearError: true),
      );
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(e)));
    }
  }

  Future<void> _onClearOverride(
    StaffControlClearOverride event,
    Emitter<StaffControlState> emit,
  ) async {
    final userId = state.overridesStaffId;
    if (userId == null) return;

    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await _apiService.clearPermissionOverride(
        userId: userId,
        permissionId: event.permissionId,
      );

      final overrides = state.overrides
          .where((item) => item.permissionId != event.permissionId)
          .toList();

      emit(
        state.copyWith(overrides: overrides, isSaving: false, clearError: true),
      );
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(e)));
    }
  }

  Future<void> _onOpenAssignTables(
    StaffControlOpenAssignTables event,
    Emitter<StaffControlState> emit,
  ) async {
    emit(
      state.copyWith(
        assignTablesWaiterId: event.waiterId,
        isAssignTablesLoading: true,
        clearError: true,
        clearOverridesStaffId: true,
      ),
    );

    try {
      final halls = await _tablesApiService.fetchHalls();
      final tables = await _tablesApiService.fetchTables();
      emit(
        state.copyWith(
          halls: halls,
          tables: tables,
          isAssignTablesLoading: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isAssignTablesLoading: false,
          clearAssignTablesWaiterId: true,
          error: apiErrorMessage(e),
        ),
      );
    }
  }

  void _onCloseAssignTables(
    StaffControlCloseAssignTables event,
    Emitter<StaffControlState> emit,
  ) {
    emit(state.copyWith(clearAssignTablesWaiterId: true));
  }

  Future<void> _onSyncTables(
    StaffControlSyncTables event,
    Emitter<StaffControlState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await _tablesApiService.assignTablesToWaiter(
        waiterId: event.waiterId,
        tableIds: event.tableIds,
      );

      final tables = await _tablesApiService.fetchTables();
      emit(
        state.copyWith(
          tables: tables,
          isSaving: false,
          clearAssignTablesWaiterId: true,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(e)));
    }
  }
}
