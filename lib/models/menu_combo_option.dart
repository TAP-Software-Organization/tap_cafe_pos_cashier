import 'menu_dish.dart';
import 'menu_extra.dart';

/// One selectable dish within a [MenuComboSlot], from the public menu
/// catalog (`GET /public/menu/catalog`).
///
/// Names come from the nested [dish] object (not from the option itself).
class MenuComboOption {
  const MenuComboOption({
    required this.id,
    required this.comboSlotId,
    required this.dishId,
    this.priceDelta = 0,
    this.isDefault = false,
    this.sortOrder = 0,
    this.dish,
  });

  final String id;
  final String comboSlotId;
  final String dishId;
  final double priceDelta;
  final bool isDefault;
  final int sortOrder;

  /// Embedded dish payload from the catalog (preferred source for labels + extras).
  final MenuDish? dish;

  factory MenuComboOption.fromJson(Map<String, dynamic> json) {
    return MenuComboOption(
      id: json['id'] as String? ?? '',
      comboSlotId: json['comboSlotId'] as String? ?? '',
      dishId: json['dishId'] as String,
      priceDelta: _parseDouble(json['priceDelta']),
      isDefault: (json['isDefault'] as bool?) ?? false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      dish: _parseDish(json['dish']),
    );
  }

  static MenuDish? _parseDish(dynamic raw) {
    if (raw is! Map) return null;
    try {
      return MenuDish.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    }
  }

  String displayName(String lang) {
    final d = dish;
    if (d == null) return dishId;
    switch (lang) {
      case 'tm':
        return (d.nameTm?.trim().isNotEmpty == true) ? d.nameTm! : d.name;
      case 'ru':
        return (d.nameRu?.trim().isNotEmpty == true) ? d.nameRu! : d.name;
      case 'en':
        return (d.nameEn?.trim().isNotEmpty == true) ? d.nameEn! : d.name;
      default:
        return d.name;
    }
  }

  /// Active extras nested on [dish] (combo catalog payload).
  List<MenuExtra> get activeExtras {
    final list = dish?.extras;
    if (list == null || list.isEmpty) return const [];
    return list.where((e) => e.isActive).toList();
  }

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
