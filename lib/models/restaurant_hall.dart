class RestaurantHall {
  const RestaurantHall({
    required this.id,
    required this.branchId,
    required this.name,
    this.isActive = true,
  });

  final String id;
  final String branchId;
  final String name;
  final bool isActive;

  factory RestaurantHall.fromJson(Map<String, dynamic> json) {
    return RestaurantHall(
      id: json['id'] as String,
      branchId: json['branchId'] as String,
      name: json['name'] as String,
      isActive: (json['isActive'] as bool?) ?? true,
    );
  }

  RestaurantHall copyWith({
    String? name,
    bool? isActive,
  }) {
    return RestaurantHall(
      id: id,
      branchId: branchId,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
    );
  }
}
