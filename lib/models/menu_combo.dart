import 'menu_combo_slot.dart';

/// A combo meal (e.g. "\u0411\u0438\u0437\u043d\u0435\u0441-\u043b\u0430\u043d\u0447"),
/// built from slots the customer picks a dish for, from the public menu
/// catalog (`GET /public/menu/catalog`).
///
/// Not surfaced in the menu UI yet \u2014 parsed/kept for future use.
class MenuCombo {
  const MenuCombo({
    required this.id,
    required this.branchId,
    required this.name,
    required this.basePrice,
    this.imageId,
    this.description,
    this.isActive = true,
    this.deletedAt,
    this.slots = const [],
  });

  final String id;
  final String branchId;
  final String? imageId;
  final String name;
  final String? description;
  final double basePrice;
  final bool isActive;
  final DateTime? deletedAt;
  final List<MenuComboSlot> slots;

  factory MenuCombo.fromJson(Map<String, dynamic> json) {
    final slotsJson = json['slots'] as List<dynamic>? ?? const [];
    return MenuCombo(
      id: json['id'] as String,
      branchId: json['branchId'] as String,
      imageId: json['imageId'] as String?,
      name: (json['name'] as String?) ?? '',
      description: json['description'] as String?,
      basePrice: _parseDouble(json['basePrice']),
      isActive: (json['isActive'] as bool?) ?? true,
      deletedAt: json['deletedAt'] != null
          ? DateTime.tryParse(json['deletedAt'] as String)
          : null,
      slots: slotsJson
          .map((e) => MenuComboSlot.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
