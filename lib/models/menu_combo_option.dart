/// One selectable dish within a [MenuComboSlot], from the public menu
/// catalog (`GET /public/menu/catalog`).
class MenuComboOption {
  const MenuComboOption({
    required this.id,
    required this.comboSlotId,
    required this.dishId,
    this.priceDelta = 0,
    this.isDefault = false,
    this.sortOrder = 0,
  });

  final String id;
  final String comboSlotId;
  final String dishId;
  final double priceDelta;
  final bool isDefault;
  final int sortOrder;

  factory MenuComboOption.fromJson(Map<String, dynamic> json) {
    return MenuComboOption(
      id: json['id'] as String,
      comboSlotId: json['comboSlotId'] as String,
      dishId: json['dishId'] as String,
      priceDelta: _parseDouble(json['priceDelta']),
      isDefault: (json['isDefault'] as bool?) ?? false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
