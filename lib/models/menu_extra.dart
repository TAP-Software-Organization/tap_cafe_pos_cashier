/// Dish add-on/extra, nested inside a dish in the public menu catalog
/// (`GET /public/menu/catalog`), e.g. "extra cheese" with a price delta.
class MenuExtra {
  const MenuExtra({
    required this.id,
    required this.branchId,
    required this.name,
    required this.priceDelta,
    this.isActive = true,
  });

  final String id;
  final String branchId;
  final String name;
  final double priceDelta;
  final bool isActive;

  factory MenuExtra.fromJson(Map<String, dynamic> json) {
    return MenuExtra(
      id: json['id'] as String,
      branchId: json['branchId'] as String,
      name: (json['name'] as String?) ?? '',
      priceDelta: _parseDouble(json['priceDelta']),
      isActive: (json['isActive'] as bool?) ?? true,
    );
  }

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
