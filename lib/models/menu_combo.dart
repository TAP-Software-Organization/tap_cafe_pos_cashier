import 'localized_strings.dart';
import 'menu_combo_slot.dart';

/// A combo meal from the public menu catalog (`GET /public/menu/catalog`).
class MenuCombo {
  const MenuCombo({
    required this.id,
    required this.branchId,
    required this.name,
    required this.basePrice,
    this.imageId,
    this.imageUrl,
    this.nameTm,
    this.nameRu,
    this.nameEn,
    this.description,
    this.descriptionTm,
    this.descriptionRu,
    this.descriptionEn,
    this.isActive = true,
    this.deletedAt,
    this.slots = const [],
    this.categoryIds = const [],
  });

  final String id;
  final String branchId;
  final String? imageId;
  final String? imageUrl;
  final String name;
  final String? nameTm;
  final String? nameRu;
  final String? nameEn;
  final String? description;
  final String? descriptionTm;
  final String? descriptionRu;
  final String? descriptionEn;
  final double basePrice;
  final bool isActive;
  final DateTime? deletedAt;
  final List<MenuComboSlot> slots;
  final List<String> categoryIds;

  factory MenuCombo.fromJson(Map<String, dynamic> json) {
    final localized = LocalizedStrings.fromJson(json);
    final slotsJson = json['slots'] as List<dynamic>? ?? const [];
    final categoryIdsJson = json['categoryIds'] as List<dynamic>? ?? const [];
    return MenuCombo(
      id: json['id'] as String,
      branchId: json['branchId'] as String,
      imageId: json['imageId'] as String?,
      imageUrl: json['imageUrl'] as String?,
      name: localized.name,
      nameTm: localized.nameTm,
      nameRu: localized.nameRu,
      nameEn: localized.nameEn,
      description: localized.description,
      descriptionTm: localized.descriptionTm,
      descriptionRu: localized.descriptionRu,
      descriptionEn: localized.descriptionEn,
      basePrice: _parseDouble(json['basePrice']),
      isActive: (json['isActive'] as bool?) ?? true,
      deletedAt: json['deletedAt'] != null
          ? DateTime.tryParse(json['deletedAt'] as String)
          : null,
      slots: slotsJson
          .map((e) => MenuComboSlot.fromJson(e as Map<String, dynamic>))
          .toList(),
      categoryIds: categoryIdsJson.cast<String>(),
    );
  }

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
