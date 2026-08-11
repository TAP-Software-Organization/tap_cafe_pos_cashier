double parseApiDecimal(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

class PosOrder {
  const PosOrder({
    required this.id,
    required this.orderNumber,
    required this.orderType,
    required this.orderStatus,
    required this.total,
    required this.items,
    this.tableId,
    this.note,
    this.customerName,
    this.customerPhone,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final int orderNumber;
  final String orderType;
  final String orderStatus;
  final String? tableId;
  final String? note;
  final String? customerName;
  final String? customerPhone;
  final double total;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<PosOrderItem> items;

  factory PosOrder.fromJson(Map<String, dynamic> json) {
    final itemsJson = json['items'] as List<dynamic>? ?? const [];
    return PosOrder(
      id: json['id'] as String,
      orderNumber: (json['orderNumber'] as num).toInt(),
      orderType: json['orderType'] as String,
      orderStatus: json['orderStatus'] as String,
      tableId: json['tableId'] as String?,
      note: json['note'] as String?,
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      total: parseApiDecimal(json['total']),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
      items: itemsJson
          .map((item) => PosOrderItem.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PosOrderItem {
  const PosOrderItem({
    required this.id,
    required this.itemType,
    required this.nameSnapshot,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    this.imageIdSnapshot,
    this.extras = const [],
    this.comboSlots = const [],
  });

  final String id;
  final String itemType;
  final String nameSnapshot;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
  final String? imageIdSnapshot;
  final List<PosOrderItemExtra> extras;
  final List<PosOrderComboSlot> comboSlots;

  bool get isCombo => itemType.toUpperCase() == 'COMBO';

  factory PosOrderItem.fromJson(Map<String, dynamic> json) {
    final extrasJson = json['extras'] as List<dynamic>? ?? const [];
    final slotsJson = json['comboSlots'] as List<dynamic>? ?? const [];
    return PosOrderItem(
      id: json['id'] as String,
      itemType: json['itemType'] as String,
      nameSnapshot: json['nameSnapshot'] as String,
      quantity: (json['quantity'] as num).toInt(),
      unitPrice: parseApiDecimal(json['unitPrice']),
      totalPrice: parseApiDecimal(json['totalPrice']),
      imageIdSnapshot: json['imageIdSnapshot'] as String?,
      extras: extrasJson
          .map((e) => PosOrderItemExtra.fromJson(e as Map<String, dynamic>))
          .toList(),
      comboSlots: slotsJson
          .map((e) => PosOrderComboSlot.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PosOrderItemExtra {
  const PosOrderItemExtra({
    required this.id,
    required this.nameSnapshot,
    required this.priceDelta,
  });

  final String id;
  final String nameSnapshot;
  final double priceDelta;

  factory PosOrderItemExtra.fromJson(Map<String, dynamic> json) {
    return PosOrderItemExtra(
      id: json['id'] as String,
      nameSnapshot: json['nameSnapshot'] as String,
      priceDelta: parseApiDecimal(json['priceDelta']),
    );
  }
}

class PosOrderComboSlot {
  const PosOrderComboSlot({
    required this.id,
    required this.nameSnapshot,
    required this.options,
  });

  final String id;
  final String nameSnapshot;
  final List<PosOrderComboOption> options;

  factory PosOrderComboSlot.fromJson(Map<String, dynamic> json) {
    final optionsJson = json['options'] as List<dynamic>? ?? const [];
    return PosOrderComboSlot(
      id: json['id'] as String,
      nameSnapshot: json['nameSnapshot'] as String,
      options: optionsJson
          .map((e) => PosOrderComboOption.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PosOrderComboOption {
  const PosOrderComboOption({
    required this.id,
    required this.nameSnapshot,
    required this.priceDelta,
    required this.pick,
    required this.extras,
  });

  final String id;
  final String nameSnapshot;
  final double priceDelta;
  final int pick;
  final List<PosOrderItemExtra> extras;

  factory PosOrderComboOption.fromJson(Map<String, dynamic> json) {
    final extrasJson = json['extras'] as List<dynamic>? ?? const [];
    return PosOrderComboOption(
      id: json['id'] as String,
      nameSnapshot: json['nameSnapshot'] as String,
      priceDelta: parseApiDecimal(json['priceDelta']),
      pick: (json['pick'] as num?)?.toInt() ?? 1,
      extras: extrasJson
          .map((e) => PosOrderItemExtra.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
