import 'localized_strings.dart';
import 'menu_combo_option.dart';

/// A choice slot within a [MenuCombo] (e.g. "Main dish", "Drink"), from the
/// public menu catalog (`GET /public/menu/catalog`).
class MenuComboSlot {
  const MenuComboSlot({
    required this.id,
    required this.comboId,
    required this.name,
    this.nameTm,
    this.nameRu,
    this.nameEn,
    this.sortOrder = 0,
    this.quantity = 1,
    this.minSelection = 1,
    this.maxSelection = 1,
    this.isRequired = true,
    this.options = const [],
  });

  final String id;
  final String comboId;
  final String name;
  final String? nameTm;
  final String? nameRu;
  final String? nameEn;
  final int sortOrder;
  final int quantity;
  final int minSelection;
  final int maxSelection;
  final bool isRequired;
  final List<MenuComboOption> options;

  /// Slot label in the given lang, falling back to whatever the catalog has.
  String nameForLang(String lang) {
    switch (lang) {
      case 'tm':
        return (nameTm?.trim().isNotEmpty == true) ? nameTm! : name;
      case 'ru':
        return (nameRu?.trim().isNotEmpty == true) ? nameRu! : name;
      case 'en':
        return (nameEn?.trim().isNotEmpty == true) ? nameEn! : name;
      default:
        return name;
    }
  }

  factory MenuComboSlot.fromJson(Map<String, dynamic> json) {
    final localized = LocalizedStrings.fromJson(json);
    final optionsJson = json['options'] as List<dynamic>? ?? const [];
    return MenuComboSlot(
      id: json['id'] as String,
      comboId: json['comboId'] as String? ?? '',
      name: localized.name,
      nameTm: localized.nameTm,
      nameRu: localized.nameRu,
      nameEn: localized.nameEn,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      minSelection: (json['minSelection'] as num?)?.toInt() ?? 1,
      maxSelection: (json['maxSelection'] as num?)?.toInt() ?? 1,
      isRequired: (json['isRequired'] as bool?) ?? true,
      options: optionsJson
          .map((e) => MenuComboOption.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
