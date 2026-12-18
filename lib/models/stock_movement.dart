import 'producible.dart' show pickName;

/// One line of the stock ledger, as the till reads it back.
///
/// Nothing here is ever edited or deleted on the box: an undo is a second,
/// opposite row. So this is a history in the plain sense — what the shelf did,
/// in the order it did it.
class StockMovement {
  const StockMovement({
    required this.id,
    required this.occurredAt,
    required this.qtyDelta,
    required this.valueDelta,
    required this.reason,
    required this.productId,
    required this.productNameEn,
    required this.unit,
    this.wasteReason,
    this.note,
    this.productNameRu,
    this.productNameTm,
    this.placeNameEn,
    this.placeNameRu,
    this.placeNameTm,
    this.who,
  });

  final String id;

  /// When it happened, which is not when the row was written: a delivery
  /// entered in the evening belongs to the morning it arrived.
  final DateTime occurredAt;

  /// Signed, in the product's base unit. Negative took stock away.
  final double qtyDelta;

  /// What that quantity was worth.
  final double valueDelta;

  /// One of the nine the ledger stores: PURCHASE, SALE, SALE_RETURN,
  /// PRODUCTION_IN, PRODUCTION_OUT, WASTE, TRANSFER_IN, TRANSFER_OUT,
  /// COUNT_ADJ.
  final String reason;

  /// Why it was thrown away. Only on a write-off.
  final String? wasteReason;

  /// The sentence a person added, when the reason alone does not say it.
  final String? note;

  final String productId;
  final String productNameEn;
  final String? productNameRu;
  final String? productNameTm;
  final String unit;

  final String? placeNameEn;
  final String? placeNameRu;
  final String? placeNameTm;

  /// Who was signed in. Null when nobody was — a sale deducts itself — or
  /// when that person has since been removed.
  final String? who;

  String productName(String lang) =>
      pickName(lang, productNameEn, productNameRu, productNameTm);

  String? placeName(String lang) => placeNameEn == null
      ? null
      : pickName(lang, placeNameEn!, placeNameRu, placeNameTm);

  static double _num(dynamic v) => v == null ? 0 : double.tryParse('$v') ?? 0;

  factory StockMovement.fromJson(Map<String, dynamic> json) {
    final product = (json['product'] as Map<String, dynamic>?) ?? const {};
    final place = json['storagePlace'] as Map<String, dynamic>?;
    final user = json['createdByUser'] as Map<String, dynamic>?;
    return StockMovement(
      id: json['id'] as String,
      occurredAt: DateTime.parse(json['occurredAt'] as String).toLocal(),
      qtyDelta: _num(json['qtyDelta']),
      valueDelta: _num(json['valueDelta']),
      reason: json['reason'] as String? ?? 'SALE',
      wasteReason: json['wasteReason'] as String?,
      note: json['note'] as String?,
      productId: product['id'] as String? ?? '',
      productNameEn: product['nameEn'] as String? ?? '',
      productNameRu: product['nameRu'] as String?,
      productNameTm: product['nameTm'] as String?,
      unit: product['baseUnit'] as String? ?? 'G',
      placeNameEn: place?['nameEn'] as String?,
      placeNameRu: place?['nameRu'] as String?,
      placeNameTm: place?['nameTm'] as String?,
      // A till login has a username; a person set up by phone alone has not.
      who: (user?['username'] as String?) ?? (user?['phone'] as String?),
    );
  }
}

/// What the period did, over all of it rather than over the page.
///
/// Only ever filled for a single ingredient: grams of rice and millilitres of
/// oil add up to a number in no unit at all.
class StockPeriodTotals {
  const StockPeriodTotals({
    required this.inward,
    required this.outward,
    required this.waste,
    required this.wasteValue,
  });

  /// Everything that arrived, positive.
  final double inward;

  /// Everything that left, as a positive number: «ушло 4 кг» reads better
  /// than «ушло −4 кг».
  final double outward;

  /// The part of that which was thrown away, and what it cost.
  final double waste;
  final double wasteValue;

  static double _num(dynamic v) => v == null ? 0 : double.tryParse('$v') ?? 0;

  factory StockPeriodTotals.fromJson(Map<String, dynamic> json) =>
      StockPeriodTotals(
        inward: _num(json['in']),
        outward: _num(json['out']),
        waste: _num(json['waste']),
        wasteValue: _num(json['wasteValue']),
      );
}

/// One screen of the ledger, and how many rows there are behind it.
class StockHistory {
  const StockHistory({
    required this.total,
    required this.rows,
    this.totals,
    this.wasteValue,
  });

  final int total;
  final List<StockMovement> rows;
  final StockPeriodTotals? totals;

  /// Во что обошлись списания периода. Есть только там, где спрашивали
  /// списания: по смешанному списку единиц сумма в граммах бессмысленна, а
  /// в манатах — нет.
  final double? wasteValue;

  factory StockHistory.fromJson(Map<String, dynamic> json) => StockHistory(
    wasteValue: (json['wasteValue'] as num?)?.toDouble(),
    total: (json['total'] as num?)?.toInt() ?? 0,
    rows: ((json['rows'] as List<dynamic>?) ?? const [])
        .map((e) => StockMovement.fromJson(e as Map<String, dynamic>))
        .toList(),
    totals: json['totals'] == null
        ? null
        : StockPeriodTotals.fromJson(json['totals'] as Map<String, dynamic>),
  );
}
