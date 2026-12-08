class StaffMember {
  const StaffMember({
    required this.id,
    required this.phone,
    required this.username,
    required this.isActive,
    required this.mustChangePin,
    required this.roleId,
    required this.roleName,
    this.assignedAt,
    this.hasPassword,
  });

  final String id;
  final String phone;
  final String username;
  final bool isActive;
  final bool mustChangePin;
  final String roleId;
  final String roleName;
  final DateTime? assignedAt;

  /// Whether a password is set (admin sign-in). Null from a box older than
  /// 1.1.16, which does not say.
  final bool? hasPassword;

  String get displayName =>
      username.trim().isNotEmpty ? username.trim() : phone;

  factory StaffMember.fromJson(Map<String, dynamic> json) {
    return StaffMember(
      id: json['id'] as String,
      phone: json['phone'] as String,
      username: json['username'] as String? ?? '',
      isActive: json['isActive'] as bool? ?? true,
      mustChangePin: json['mustChangePin'] as bool? ?? false,
      roleId: json['roleId'] as String? ?? '',
      roleName: json['roleName'] as String? ?? '',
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
      assignedAt: assignedAt ?? this.assignedAt,
      hasPassword: hasPassword ?? this.hasPassword,
    );
  }
}
