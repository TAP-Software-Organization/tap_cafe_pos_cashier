/// Одно назначение роли. Бокс в `GET /staff` отдаёт строку на каждое
/// назначение (UserRole), а уникальность `@@unique([userId, roleId, tenantId,
/// branchId])` разрешает человеку держать в одном филиале несколько ролей —
/// например BRANCH_ADMIN и STOREKEEPER сразу.
class StaffRoleRef {
  const StaffRoleRef({required this.id, required this.name});

  final String id;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is StaffRoleRef && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

class StaffMember {
  const StaffMember({
    required this.id,
    required this.phone,
    required this.username,
    required this.isActive,
    required this.mustChangePin,
    required this.roleId,
    required this.roleName,
    List<StaffRoleRef> roles = const [],
    this.assignedAt,
    this.hasPassword,
  }) : _roles = roles;

  final String id;
  final String phone;
  final String username;
  final bool isActive;
  final bool mustChangePin;

  /// Первое назначение человека. Остальные — в [roles]; одиночные поля здесь
  /// ради тех мест, где роль всегда одна (приглашение, список официантов).
  final String roleId;
  final String roleName;
  final DateTime? assignedAt;

  final List<StaffRoleRef> _roles;

  /// Все роли человека в филиале. Список собирает [groupStaffAssignments] из
  /// строк назначений; у объекта, построенного в обход `fromJson` (например в
  /// тестах), он пуст — тогда роль берётся из одиночных полей.
  List<StaffRoleRef> get roles =>
      _roles.isNotEmpty ? _roles : [StaffRoleRef(id: roleId, name: roleName)];

  /// Работает ли человек под этой ролью — по любому из своих назначений.
  bool hasRoleId(String wantedRoleId) =>
      roles.any((role) => role.id == wantedRoleId);

  /// Есть ли у человека роль с таким именем, без оглядки на регистр.
  bool hasRoleNamed(String name) {
    final wanted = name.toUpperCase();
    return roles.any((role) => role.name.toUpperCase() == wanted);
  }

  /// Whether a password is set (admin sign-in). Null from a box older than
  /// 1.1.16, which does not say.
  final bool? hasPassword;

  String get displayName =>
      username.trim().isNotEmpty ? username.trim() : phone;

  factory StaffMember.fromJson(Map<String, dynamic> json) {
    final roleId = json['roleId'] as String? ?? '';
    final roleName = json['roleName'] as String? ?? '';
    return StaffMember(
      id: json['id'] as String,
      phone: json['phone'] as String,
      username: json['username'] as String? ?? '',
      isActive: json['isActive'] as bool? ?? true,
      mustChangePin: json['mustChangePin'] as bool? ?? false,
      roleId: roleId,
      roleName: roleName,
      // Строка — это одно назначение, поэтому роль ровно одна; несколько
      // строк одного человека сводит воедино [groupStaffAssignments].
      roles: roleId.isEmpty && roleName.isEmpty
          ? const []
          : [StaffRoleRef(id: roleId, name: roleName)],
      assignedAt: json['assignedAt'] != null
          ? DateTime.tryParse(json['assignedAt'] as String)
          : null,
      hasPassword: json['hasPassword'] as bool?,
    );
  }

  StaffMember copyWith({
    String? id,
    String? phone,
    String? username,
    bool? isActive,
    bool? mustChangePin,
    String? roleId,
    String? roleName,
    List<StaffRoleRef>? roles,
    DateTime? assignedAt,
    bool? hasPassword,
  }) {
    return StaffMember(
      id: id ?? this.id,
      phone: phone ?? this.phone,
      username: username ?? this.username,
      isActive: isActive ?? this.isActive,
      mustChangePin: mustChangePin ?? this.mustChangePin,
      roleId: roleId ?? this.roleId,
      roleName: roleName ?? this.roleName,
      roles: roles ?? _roles,
      assignedAt: assignedAt ?? this.assignedAt,
      hasPassword: hasPassword ?? this.hasPassword,
    );
  }
}

/// Сводит строки назначений в людей: одна строка списка — один человек.
///
/// Бокс отдаёт строку на каждое назначение, поэтому человек с двумя ролями в
/// филиале приходил дважды. На экране он стоял двумя строками с одинаковым
/// `ValueKey(member.id)` в одном `ListView` и попадал сразу в два фильтра по
/// роли — пять человек выглядели шестью. Первое назначение считается основным
/// (из него телефон, PIN и прочее), а роли собираются со всех строк в порядке
/// их прихода.
List<StaffMember> groupStaffAssignments(List<StaffMember> rows) {
  final byPerson = <String, StaffMember>{};
  final order = <String>[];

  for (final row in rows) {
    final seen = byPerson[row.id];
    if (seen == null) {
      byPerson[row.id] = row;
      order.add(row.id);
      continue;
    }

    final roles = [...seen.roles];
    for (final role in row.roles) {
      if (!roles.contains(role)) roles.add(role);
    }
    byPerson[row.id] = seen.copyWith(roles: roles);
  }

  return [for (final id in order) byPerson[id]!];
}
