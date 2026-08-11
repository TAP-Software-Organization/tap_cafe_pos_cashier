class IamRole {
  const IamRole({
    required this.id,
    required this.name,
    required this.scope,
    required this.permissions,
  });

  final String id;
  final String name;
  final String scope;
  final List<String> permissions;

  bool hasPermission(String permissionName) =>
      permissions.contains(permissionName);

  factory IamRole.fromJson(Map<String, dynamic> json) {
    return IamRole(
      id: json['id'] as String,
      name: json['name'] as String,
      scope: json['scope'] as String? ?? 'BRANCH',
      permissions: (json['permissions'] as List<dynamic>? ?? const [])
          .map((permission) => permission as String)
          .toList(),
    );
  }
}
