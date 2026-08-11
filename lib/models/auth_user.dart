import 'staff_role.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.phone,
    required this.username,
    required this.roleId,
    required this.roleName,
    required this.branchId,
    required this.mustChangePin,
    required this.permissions,
  });

  final String id;
  final String phone;
  final String username;
  final String roleId;
  final String roleName;
  final String branchId;
  final bool mustChangePin;
  final List<String> permissions;

  StaffRole get role => StaffRole.fromRoleName(roleName);

  bool hasPermission(String permission) => permissions.contains(permission);

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as String,
      phone: json['phone'] as String,
      username: json['username'] as String? ?? '',
      roleId: json['roleId'] as String,
      roleName: json['roleName'] as String,
      branchId: json['branchId'] as String,
      mustChangePin: json['mustChangePin'] as bool? ?? false,
      permissions: (json['permissions'] as List<dynamic>? ?? const [])
          .map((permission) => permission as String)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'phone': phone,
    'username': username,
    'roleId': roleId,
    'roleName': roleName,
    'branchId': branchId,
    'mustChangePin': mustChangePin,
    'permissions': permissions,
  };
}

class PinLoginResponse {
  const PinLoginResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.mustChangePin,
  });

  final String accessToken;
  final String refreshToken;
  final bool mustChangePin;

  factory PinLoginResponse.fromJson(Map<String, dynamic> json) {
    return PinLoginResponse(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      mustChangePin: json['mustChangePin'] as bool? ?? false,
    );
  }
}
