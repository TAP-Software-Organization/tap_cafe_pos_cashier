class Shift {
  const Shift({
    required this.id,
    required this.branchId,
    required this.openedBy,
    required this.openedAt,
    required this.openingCash,
    required this.status,
    this.closedBy,
    this.closedAt,
    this.closingCash,
    this.notes,
    this.expectedCash,
    this.drawer,
    this.cashDifference,
    this.expectedCard,
    this.cardDifference,
  });

  final String id;
  final String branchId;
  final String openedBy;
  final DateTime openedAt;
  final double openingCash;
  final String status;
  final String? closedBy;
  final DateTime? closedAt;
  final double? closingCash;
  final String? notes;

  /// What should be in the drawer, from a box that counts it (box 1.1.19+);
  /// null from an older box, and the till then shows only what it did.
  final double? expectedCash;
  final ShiftDrawer? drawer;

  /// Counted minus expected, in the answer to closing the shift.
  final double? cashDifference;

  /// What the card terminal should show for this shift (box 1.1.20+); null
  /// from an older box, and the till then does not ask for the terminal total.
  final double? expectedCard;

  /// Terminal total minus expected, when the cashier entered the total.
  final double? cardDifference;

  bool get isOpen => status.toUpperCase() == 'OPEN';

  factory Shift.fromJson(Map<String, dynamic> json) {
    return Shift(
      id: json['id'] as String,
      branchId: json['branchId'] as String,
      openedBy: json['openedBy'] as String,
      openedAt: DateTime.parse(json['openedAt'] as String),
      openingCash: _toDouble(json['openingCash']),
      status: json['status'] as String? ?? 'OPEN',
      closedBy: json['closedBy'] as String?,
      closedAt: json['closedAt'] != null
          ? DateTime.tryParse(json['closedAt'] as String)
          : null,
      closingCash: json['closingCash'] != null
          ? _toDouble(json['closingCash'])
          : null,
      notes: json['notes'] as String?,
      expectedCash: json['expectedCash'] != null
          ? _toDouble(json['expectedCash'])
          : null,
      drawer: json['drawer'] is Map
          ? ShiftDrawer.fromJson(
              Map<String, dynamic>.from(json['drawer'] as Map),
            )
          : null,
      cashDifference: json['cashDifference'] != null
          ? _toDouble(json['cashDifference'])
          : null,
      expectedCard: json['expectedCard'] != null
          ? _toDouble(json['expectedCard'])
          : null,
      cardDifference: json['cardDifference'] != null
          ? _toDouble(json['cardDifference'])
          : null,
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}

/// Where the expected cash comes from: what the drawer opened with, plus and
/// minus everything that moved cash in this shift.
class ShiftDrawer {
  const ShiftDrawer({
    required this.openingCash,
    required this.cashPayments,
    required this.cashRefunds,
    required this.debtRepaidCash,
    required this.cashIn,
    required this.expenses,
    required this.salaryAdvances,
    required this.cashOut,
    required this.expectedCash,
    this.cardPayments = 0,
    this.cardRefunds = 0,
    this.debtRepaidCard = 0,
    this.expectedCard,
    this.deliveryFeesCash = 0,
    this.deliveryFeesCard = 0,
  });

  final double openingCash;
  final double cashPayments;
  final double cashRefunds;
  final double debtRepaidCash;
  final double cashIn;
  final double expenses;
  final double salaryAdvances;
  final double cashOut;
  final double expectedCash;

  /// Card side (box 1.1.20+): 0 / null from an older box.
  final double cardPayments;
  final double cardRefunds;
  final double debtRepaidCard;
  final double? expectedCard;

  /// Плата за доставку, которую курьеры оставили себе (бокс 1.1.38+): уже
  /// вычтена из [cashPayments] / [cardPayments]. 0 у старого бокса и у
  /// филиала, который забирает доставку себе.
  final double deliveryFeesCash;
  final double deliveryFeesCard;

  factory ShiftDrawer.fromJson(Map<String, dynamic> json) {
    double d(String key) => Shift._toDouble(json[key]);
    return ShiftDrawer(
      openingCash: d('openingCash'),
      cashPayments: d('cashPayments'),
      cashRefunds: d('cashRefunds'),
      debtRepaidCash: d('debtRepaidCash'),
      cashIn: d('cashIn'),
      expenses: d('expenses'),
      salaryAdvances: d('salaryAdvances'),
      cashOut: d('cashOut'),
      expectedCash: d('expectedCash'),
      cardPayments: d('cardPayments'),
      cardRefunds: d('cardRefunds'),
      debtRepaidCard: d('debtRepaidCard'),
      expectedCard: json['expectedCard'] != null ? d('expectedCard') : null,
      deliveryFeesCash: d('deliveryFeesCash'),
      deliveryFeesCard: d('deliveryFeesCard'),
    );
  }
}
