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
    this.subtotal = 0,
    this.discountTotal = 0,
    this.serviceCharge = 0,
    this.serviceChargePercent,
    this.deliveryAddress,
    this.deliveryFee = 0,
    required this.items,
    this.tableId,
    this.tableName,
    this.billRequestedAt,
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

  /// Name of the table this order sits on, sent alongside `tableId` by the
  /// API. Null for takeaway orders, which have no table.
  final String? tableName;

  /// When the guest asked for the bill. Closing an order is two moves —
  /// the bill prints, then they pay — and this is how far along it is.
  final DateTime? billRequestedAt;

  /// True once the bill has been printed for this order.
  bool get billRequested => billRequestedAt != null;
  final String? note;
  final String? customerName;
  final String? customerPhone;
  final double total;

  /// What the items came to before anything was added or taken off.
  final double subtotal;
  final double discountTotal;

  /// Charged on top of the order, after any discount — `taxTotal` on the wire.
  final double serviceCharge;
  final double? serviceChargePercent;

  /// Where a delivery order is going, and what the courier is charged for.
  final String? deliveryAddress;
  final double deliveryFee;

  bool get hasMoneyBreakdown =>
      discountTotal > 0 || serviceCharge > 0 || deliveryFee > 0;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<PosOrderItem> items;

  /// Lines a guest added after this order was accepted. They are on the bill
  /// but not with the kitchen until someone accepts them.
  List<PosOrderItem> get itemsAwaitingAcceptance =>
      items.where((item) => item.awaitsAcceptance).toList();

  /// A PENDING order is waiting as a whole, which the accept-order action
  /// already covers — this is only about follow-up lines.
  /// Lines a waiter asked to take off and nobody has settled yet.
  List<PosOrderItem> get itemsAwaitingCancelDecision =>
      items.where((item) => item.awaitsCancelDecision).toList();

  bool get hasItemsAwaitingCancelDecision =>
      itemsAwaitingCancelDecision.isNotEmpty;

  bool get hasItemsAwaitingAcceptance =>
      orderStatus.toUpperCase() != 'PENDING' &&
      itemsAwaitingAcceptance.isNotEmpty;

  factory PosOrder.fromJson(Map<String, dynamic> json) {
    final itemsJson = json['items'] as List<dynamic>? ?? const [];
    return PosOrder(
      id: json['id'] as String,
      orderNumber: (json['orderNumber'] as num).toInt(),
      orderType: json['orderType'] as String,
      orderStatus: json['orderStatus'] as String,
      tableId: json['tableId'] as String?,
      tableName: (json['table'] as Map<String, dynamic>?)?['name'] as String?,
      billRequestedAt: json['billRequestedAt'] != null
          ? DateTime.tryParse(json['billRequestedAt'] as String)
          : null,
      note: json['note'] as String?,
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      total: parseApiDecimal(json['total']),
      subtotal: parseApiDecimal(json['subtotal']),
      discountTotal: parseApiDecimal(json['discountTotal']),
      serviceCharge: parseApiDecimal(json['taxTotal']),
      serviceChargePercent: (json['taxPercent'] as num?)?.toDouble(),
      deliveryAddress: json['deliveryAddress'] as String?,
      deliveryFee: parseApiDecimal(json['deliveryFee']),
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
    this.dishId,
    this.comboId,
    required this.nameSnapshot,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    this.imageIdSnapshot,
    this.lockedAt,
    this.status = 'PENDING',
    this.billed = true,
    this.cancelReason,
    this.cancelNote,
    this.extras = const [],
    this.comboSlots = const [],
  });

  final String id;
  final String itemType;

  /// Which catalog entry this line came from. Needed to look up what extras
  /// the dish offers when a cashier changes the line.
  final String? dishId;
  final String? comboId;
  final String nameSnapshot;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
  final String? imageIdSnapshot;

  /// When a waiter accepted this line. Null means a guest added it to an
  /// order that was already accepted, and it is not with the kitchen yet.
  final DateTime? lockedAt;

  /// The line's single status, derived by the server so all three apps agree.
  final String status;

  /// Whether this line is still on the bill. A refusal the cashier decided to
  /// charge for is cancelled but billed.
  final bool billed;

  final String? cancelReason;
  final String? cancelNote;

  bool get isCancelled => status == 'CANCELLED';
  bool get awaitsCancelDecision => status == 'CANCEL_REQUESTED';

  final List<PosOrderItemExtra> extras;
  final List<PosOrderComboSlot> comboSlots;

  bool get isCombo => itemType.toUpperCase() == 'COMBO';

  bool get awaitsAcceptance => lockedAt == null;

  factory PosOrderItem.fromJson(Map<String, dynamic> json) {
    final extrasJson = json['extras'] as List<dynamic>? ?? const [];
    final slotsJson = json['comboSlots'] as List<dynamic>? ?? const [];
    return PosOrderItem(
      id: json['id'] as String,
      itemType: json['itemType'] as String,
      dishId: json['dishId'] as String?,
      comboId: json['comboId'] as String?,
      nameSnapshot: json['nameSnapshot'] as String,
      quantity: (json['quantity'] as num).toInt(),
      unitPrice: parseApiDecimal(json['unitPrice']),
      totalPrice: parseApiDecimal(json['totalPrice']),
      imageIdSnapshot: json['imageIdSnapshot'] as String?,
      status: json['status'] as String? ?? 'PENDING',
      billed: json['billed'] as bool? ?? true,
      cancelReason: json['cancelReason'] as String?,
      cancelNote: json['cancelNote'] as String?,
      lockedAt: json['lockedAt'] is String
          ? DateTime.tryParse(json['lockedAt'] as String)
          : null,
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
    this.comboSlotId,
  });

  final String id;

  /// The catalog slot this came from. The order's own id identifies the
  /// snapshot; changing the selection has to name the slot in the combo.
  final String? comboSlotId;

  final String nameSnapshot;
  final List<PosOrderComboOption> options;

  factory PosOrderComboSlot.fromJson(Map<String, dynamic> json) {
    final optionsJson = json['options'] as List<dynamic>? ?? const [];
    return PosOrderComboSlot(
      id: json['id'] as String,
      comboSlotId: json['comboSlotId'] as String?,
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
    this.dishId,
  });

  final String id;

  /// Which dish was picked for this slot.
  final String? dishId;

  final String nameSnapshot;
  final double priceDelta;
  final int pick;
  final List<PosOrderItemExtra> extras;

  factory PosOrderComboOption.fromJson(Map<String, dynamic> json) {
    final extrasJson = json['extras'] as List<dynamic>? ?? const [];
    return PosOrderComboOption(
      id: json['id'] as String,
      dishId: json['dishId'] as String?,
      nameSnapshot: json['nameSnapshot'] as String,
      priceDelta: parseApiDecimal(json['priceDelta']),
      pick: (json['pick'] as num?)?.toInt() ?? 1,
      extras: extrasJson
          .map((e) => PosOrderItemExtra.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
