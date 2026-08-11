class PermissionOverride {
  const PermissionOverride({
    required this.id,
    required this.userId,
    required this.branchId,
    required this.permissionId,
    required this.permissionName,
    required this.isGranted,
    this.grantedBy,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String branchId;
  final String permissionId;
  final String permissionName;
  final bool isGranted;
  final String? grantedBy;
  final DateTime? createdAt;

  factory PermissionOverride.fromJson(Map<String, dynamic> json) {
    return PermissionOverride(
      id: json['id'] as String,
      userId: json['userId'] as String,
      branchId: json['branchId'] as String,
      permissionId: json['permissionId'] as String,
      permissionName: json['permissionName'] as String,
      isGranted: json['isGranted'] as bool,
      grantedBy: json['grantedBy'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }
}
