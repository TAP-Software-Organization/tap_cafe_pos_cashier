class IamPermission {
  const IamPermission({
    required this.id,
    required this.name,
    required this.groupName,
  });

  final String id;
  final String name;
  final String groupName;

  factory IamPermission.fromJson(Map<String, dynamic> json) {
    return IamPermission(
      id: json['id'] as String,
      name: json['name'] as String,
      groupName: json['groupName'] as String? ?? 'Other',
    );
  }
}
