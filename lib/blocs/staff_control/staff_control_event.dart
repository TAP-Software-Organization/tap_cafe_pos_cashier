import 'package:equatable/equatable.dart';

abstract class StaffControlEvent extends Equatable {
  const StaffControlEvent();

  @override
  List<Object?> get props => [];
}

class StaffControlFetchAll extends StaffControlEvent {
  const StaffControlFetchAll();
}

class StaffControlShowInviteForm extends StaffControlEvent {
  const StaffControlShowInviteForm();
}

class StaffControlHideInviteForm extends StaffControlEvent {
  const StaffControlHideInviteForm();
}

class StaffControlInviteStaff extends StaffControlEvent {
  const StaffControlInviteStaff({
    required this.phone,
    required this.username,
    required this.roleId,
    required this.initialPin,
  });

  final String phone;
  final String username;
  final String roleId;
  final String initialPin;

  @override
  List<Object?> get props => [phone, username, roleId, initialPin];
}

class StaffControlToggleActive extends StaffControlEvent {
  const StaffControlToggleActive({
    required this.userId,
    required this.isActive,
  });

  final String userId;
  final bool isActive;

  @override
  List<Object?> get props => [userId, isActive];
}

class StaffControlOpenOverrides extends StaffControlEvent {
  const StaffControlOpenOverrides(this.userId);

  final String userId;

  @override
  List<Object?> get props => [userId];
}

class StaffControlCloseOverrides extends StaffControlEvent {
  const StaffControlCloseOverrides();
}

class StaffControlSetOverride extends StaffControlEvent {
  const StaffControlSetOverride({
    required this.permissionId,
    required this.isGranted,
  });

  final String permissionId;
  final bool isGranted;

  @override
  List<Object?> get props => [permissionId, isGranted];
}

class StaffControlClearOverride extends StaffControlEvent {
  const StaffControlClearOverride(this.permissionId);

  final String permissionId;

  @override
  List<Object?> get props => [permissionId];
}

class StaffControlOpenAssignTables extends StaffControlEvent {
  const StaffControlOpenAssignTables(this.waiterId);

  final String waiterId;

  @override
  List<Object?> get props => [waiterId];
}

class StaffControlCloseAssignTables extends StaffControlEvent {
  const StaffControlCloseAssignTables();
}

class StaffControlSyncTables extends StaffControlEvent {
  const StaffControlSyncTables({
    required this.waiterId,
    required this.tableIds,
  });

  final String waiterId;
  final List<String> tableIds;

  @override
  List<Object?> get props => [waiterId, tableIds];
}

/// The staff card: everything about one person that a manager can change.
///
/// It opens over the list rather than in a menu, because the first thing it
/// has to show is who is being edited.
class StaffControlOpenEdit extends StaffControlEvent {
  const StaffControlOpenEdit(this.userId);

  final String userId;

  @override
  List<Object?> get props => [userId];
}

class StaffControlCloseEdit extends StaffControlEvent {
  const StaffControlCloseEdit();
}

/// Saves the card. Each field is null when it was not touched, so a card
/// opened and closed again changes nothing.
class StaffControlSaveStaff extends StaffControlEvent {
  const StaffControlSaveStaff({
    required this.userId,
    this.username,
    this.phone,
    this.roleId,
    this.newPin,
    this.newPassword,
  });

  final String userId;
  final String? username;
  final String? phone;
  final String? roleId;
  final String? newPin;
  final String? newPassword;

  @override
  List<Object?> get props => [
    userId,
    username,
    phone,
    roleId,
    newPin,
    newPassword,
  ];
}

class StaffControlDeleteStaff extends StaffControlEvent {
  const StaffControlDeleteStaff(this.userId);

  final String userId;

  @override
  List<Object?> get props => [userId];
}
