import 'package:equatable/equatable.dart';

import '../../models/iam_permission.dart';
import '../../models/iam_role.dart';
import '../../models/permission_override.dart';
import '../../models/restaurant_hall.dart';
import '../../models/restaurant_table.dart';
import '../../models/staff_member.dart';

class StaffControlState extends Equatable {
  const StaffControlState({
    this.staff = const [],
    this.roles = const [],
    this.permissions = const [],
    this.overrides = const [],
    this.halls = const [],
    this.tables = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.isOverridesLoading = false,
    this.isAssignTablesLoading = false,
    this.isShowingInviteForm = false,
    this.overridesStaffId,
    this.assignTablesWaiterId,
    this.editStaffId,
    this.error,
  });

  final List<StaffMember> staff;
  final List<IamRole> roles;
  final List<IamPermission> permissions;
  final List<PermissionOverride> overrides;
  final List<RestaurantHall> halls;
  final List<RestaurantTable> tables;
  final bool isLoading;
  final bool isSaving;
  final bool isOverridesLoading;
  final bool isAssignTablesLoading;
  final bool isShowingInviteForm;
  final String? overridesStaffId;
  final String? assignTablesWaiterId;
  final String? editStaffId;
  final String? error;

  StaffMember? get overridesStaff {
    if (overridesStaffId == null) return null;
    for (final member in staff) {
      if (member.id == overridesStaffId) return member;
    }
    return null;
  }

  StaffMember? get editStaff {
    if (editStaffId == null) return null;
    for (final member in staff) {
      if (member.id == editStaffId) return member;
    }
    return null;
  }

  StaffMember? get assignTablesWaiter {
    if (assignTablesWaiterId == null) return null;
    for (final member in staff) {
      if (member.id == assignTablesWaiterId) return member;
    }
    return null;
  }

  IamRole? roleForStaff(StaffMember member) {
    for (final role in roles) {
      if (role.id == member.roleId) return role;
    }
    return null;
  }

  List<RestaurantTable> tablesForHall(String hallId) {
    return tables.where((table) => table.hallId == hallId).toList();
  }

  List<String> assignedTableIdsForWaiter(String waiterId) {
    return tables
        .where((table) => table.assignedWaiterIds.contains(waiterId))
        .map((table) => table.id)
        .toList();
  }

  StaffControlState copyWith({
    List<StaffMember>? staff,
    List<IamRole>? roles,
    List<IamPermission>? permissions,
    List<PermissionOverride>? overrides,
    List<RestaurantHall>? halls,
    List<RestaurantTable>? tables,
    bool? isLoading,
    bool? isSaving,
    bool? isOverridesLoading,
    bool? isAssignTablesLoading,
    bool? isShowingInviteForm,
    String? overridesStaffId,
    String? assignTablesWaiterId,
    String? editStaffId,
    String? error,
    bool clearError = false,
    bool clearOverridesStaffId = false,
    bool clearAssignTablesWaiterId = false,
    bool clearEditStaffId = false,
  }) {
    return StaffControlState(
      staff: staff ?? this.staff,
      roles: roles ?? this.roles,
      permissions: permissions ?? this.permissions,
      overrides: overrides ?? this.overrides,
      halls: halls ?? this.halls,
      tables: tables ?? this.tables,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      isOverridesLoading: isOverridesLoading ?? this.isOverridesLoading,
      isAssignTablesLoading:
          isAssignTablesLoading ?? this.isAssignTablesLoading,
      isShowingInviteForm: isShowingInviteForm ?? this.isShowingInviteForm,
      overridesStaffId: clearOverridesStaffId
          ? null
          : (overridesStaffId ?? this.overridesStaffId),
      assignTablesWaiterId: clearAssignTablesWaiterId
          ? null
          : (assignTablesWaiterId ?? this.assignTablesWaiterId),
      editStaffId: clearEditStaffId ? null : (editStaffId ?? this.editStaffId),
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    staff,
    roles,
    permissions,
    overrides,
    halls,
    tables,
    isLoading,
    isSaving,
    isOverridesLoading,
    isAssignTablesLoading,
    isShowingInviteForm,
    overridesStaffId,
    assignTablesWaiterId,
    editStaffId,
    error,
  ];
}
