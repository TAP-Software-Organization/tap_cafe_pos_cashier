// Promotion catalog entry managed by the admin (`/promotions`). The order
// engine on the backend auto-applies eligible promotions; this app only
// creates, edits, and lists them.

// Prisma serializes Decimal columns as JSON strings (e.g. "15.00"), so these
// must accept both numbers and strings.
double? _toDoubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

int? _toIntOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

class PromotionTarget {
  const PromotionTarget({
    required this.role,
    this.dishId,
    this.categoryId,
    this.comboId,
    this.quantity = 1,
    this.discountPercent,
  });

  /// APPLIES (regular item promos) | BUY | GET (buy_x_get_y)
  final String role;
  final String? dishId;
  final String? categoryId;
  final String? comboId;
  final int quantity;
  final double? discountPercent;

  factory PromotionTarget.fromJson(Map<String, dynamic> json) => PromotionTarget(
        role: json['role'] as String,
        dishId: json['dishId'] as String?,
        categoryId: json['categoryId'] as String?,
        comboId: json['comboId'] as String?,
        quantity: _toIntOrNull(json['quantity']) ?? 1,
        discountPercent: _toDoubleOrNull(json['discountPercent']),
      );

  Map<String, dynamic> toJson() => {
        'role': role,
        if (dishId != null) 'dishId': dishId,
        if (categoryId != null) 'categoryId': categoryId,
        if (comboId != null) 'comboId': comboId,
        'quantity': quantity,
        if (discountPercent != null) 'discountPercent': discountPercent,
      };
}

class Promotion {
  const Promotion({
    required this.id,
    required this.nameEn,
    this.nameRu,
    this.nameTm,
    required this.type,
    required this.scope,
    this.percent,
    this.amount,
    this.maxDiscountAmount,
    this.maxRewardSets,
    this.startsAt,
    this.endsAt,
    this.daysOfWeek = const [],
    this.timeFromMinutes,
    this.timeToMinutes,
    this.minOrderAmount,
    this.maxUses,
    this.priority = 0,
    this.isExclusive = false,
    this.isActive = true,
    this.targets = const [],
  });

  final String id;
  final String nameEn;
  final String? nameRu;
  final String? nameTm;

  /// PERCENT_OFF | FIXED_OFF | FIXED_PRICE | BUY_X_GET_Y
  final String type;

  /// ORDER | ITEMS
  final String scope;
  final double? percent;
  final double? amount;
  final double? maxDiscountAmount;
  final int? maxRewardSets;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final List<int> daysOfWeek;
  final int? timeFromMinutes;
  final int? timeToMinutes;
  final double? minOrderAmount;
  final int? maxUses;
  final int priority;
  final bool isExclusive;
  final bool isActive;
  final List<PromotionTarget> targets;

  factory Promotion.fromJson(Map<String, dynamic> json) => Promotion(
        id: json['id'] as String,
        nameEn: json['nameEn'] as String,
        nameRu: json['nameRu'] as String?,
        nameTm: json['nameTm'] as String?,
        type: json['type'] as String,
        scope: json['scope'] as String,
        percent: _toDoubleOrNull(json['percent']),
        amount: _toDoubleOrNull(json['amount']),
        maxDiscountAmount: _toDoubleOrNull(json['maxDiscountAmount']),
        maxRewardSets: _toIntOrNull(json['maxRewardSets']),
        startsAt: json['startsAt'] != null ? DateTime.tryParse(json['startsAt'] as String) : null,
        endsAt: json['endsAt'] != null ? DateTime.tryParse(json['endsAt'] as String) : null,
        daysOfWeek: (json['daysOfWeek'] as List<dynamic>? ?? const [])
            .map((e) => (e as num).toInt())
            .toList(),
        timeFromMinutes: _toIntOrNull(json['timeFromMinutes']),
        timeToMinutes: _toIntOrNull(json['timeToMinutes']),
        minOrderAmount: _toDoubleOrNull(json['minOrderAmount']),
        maxUses: _toIntOrNull(json['maxUses']),
        priority: _toIntOrNull(json['priority']) ?? 0,
        isExclusive: (json['isExclusive'] as bool?) ?? false,
        isActive: (json['isActive'] as bool?) ?? true,
        targets: (json['targets'] as List<dynamic>? ?? const [])
            .map((e) => PromotionTarget.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  String get displayName => nameEn;
}
