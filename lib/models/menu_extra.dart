import 'localized_strings.dart';

/// Dish add-on/extra, nested inside a dish in the public menu catalog
/// (`GET /public/menu/catalog`), e.g. "extra cheese" with a price delta.
class MenuExtra {
  const MenuExtra({
    required this.id,
    required this.branchId,
    required this.name,
    required this.priceDelta,
    this.nameTm,
    this.nameRu,
    this.nameEn,
    this.isActive = true,
    this.isAvailable = true,
  });

  final String id;
  final String branchId;
  final String name;
  final String? nameTm;
  final String? nameRu;
  final String? nameEn;
  final double priceDelta;
  final bool isActive;

  /// Whether the kitchen still has what it is made of (card #115). An older
  /// server that keeps no stock sends nothing, and nothing means yes.
  final bool isAvailable;

  factory MenuExtra.fromJson(Map<String, dynamic> json) {
    final localized = LocalizedStrings.fromJson(json);
    return MenuExtra(
      id: json['id'] as String,
      branchId: json['branchId'] as String,
      name: localized.name,
      nameTm: localized.nameTm,
      nameRu: localized.nameRu,
      nameEn: localized.nameEn,
      priceDelta: _parseDouble(json['priceDelta']),
      isActive: (json['isActive'] as bool?) ?? true,
      isAvailable: (json['isAvailable'] as bool?) ?? true,
    );
  }

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
