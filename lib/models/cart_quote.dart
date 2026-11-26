import 'package:equatable/equatable.dart';

import 'pos_order.dart' show parseApiDecimal;

/// What the server says a basket comes to, before it has been sent.
///
/// The till cannot price a promotion itself — the rules for stacking, caps,
/// minimum orders and buy-x-get-y live in one engine on the server, and a
/// second implementation here would drift from it on the day it mattered.
/// So the basket is quoted (`POST /orders/quote`) and this is the answer.
///
/// It is a quote, not a promise: the order is priced again when it arrives,
/// and that is what is charged. The two differ only if a promotion runs out
/// of uses in between.
class CartQuote extends Equatable {
  const CartQuote({
    required this.subtotal,
    required this.discountTotal,
    required this.promotions,
    required this.nearly,
    required this.serviceCharge,
    required this.deliveryFee,
    required this.total,
  });

  final double subtotal;
  final double discountTotal;

  /// What the money came off for, by name. Empty when nothing applied.
  final List<QuotedPromotion> promotions;

  /// What this basket is close to and what it would take — money for a
  /// minimum, units for a buy-x-get-y. A cashier reading it out is how a
  /// cafe actually sells the offer it wrote.
  final List<NearlyPromotion> nearly;

  final double serviceCharge;
  final double deliveryFee;
  final double total;

  bool get hasDiscount => discountTotal > 0;

  /// Shown only with two or more: with one line the total already says it.
  double? get saving => promotions.length >= 2 ? discountTotal : null;

  @override
  List<Object?> get props => [
    subtotal,
    discountTotal,
    promotions,
    nearly,
    serviceCharge,
    deliveryFee,
    total,
  ];

  factory CartQuote.fromJson(Map<String, dynamic> json) => CartQuote(
    subtotal: parseApiDecimal(json['subtotal']),
    discountTotal: parseApiDecimal(json['discountTotal']),
    promotions: (json['promotions'] as List<dynamic>? ?? const [])
        .map(
          (e) => QuotedPromotion.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList(),
    nearly: (json['nearly'] as List<dynamic>? ?? const [])
        .map(
          (e) => NearlyPromotion.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList(),
    serviceCharge: parseApiDecimal(json['serviceCharge']),
    deliveryFee: parseApiDecimal(json['deliveryFee']),
    total: parseApiDecimal(json['total']),
  );
}

class QuotedPromotion extends Equatable {
  const QuotedPromotion({required this.name, required this.amount});

  final String name;
  final double amount;

  @override
  List<Object?> get props => [name, amount];

  factory QuotedPromotion.fromJson(Map<String, dynamic> json) =>
      QuotedPromotion(
        name: (json['nameSnapshot'] as String?)?.trim() ?? '',
        amount: parseApiDecimal(json['discountAmount']),
      );
}

/// An offer the basket has not earned yet, and the one thing in the way.
/// Either money or units — never both, because only one of them is what the
/// guest is short of.
class NearlyPromotion extends Equatable {
  const NearlyPromotion({
    required this.name,
    this.shortfallAmount,
    this.minOrderAmount,
    this.shortfallUnits,
    this.rewardUnits,
  });

  final String name;
  final double? shortfallAmount;
  final double? minOrderAmount;
  final int? shortfallUnits;
  final int? rewardUnits;

  bool get isMoney => shortfallAmount != null && shortfallAmount! > 0;
  bool get isUnits => shortfallUnits != null && shortfallUnits! > 0;

  factory NearlyPromotion.fromJson(Map<String, dynamic> json) =>
      NearlyPromotion(
        name: (json['nameSnapshot'] as String?)?.trim() ?? '',
        shortfallAmount: json['shortfallAmount'] == null
            ? null
            : parseApiDecimal(json['shortfallAmount']),
        minOrderAmount: json['minOrderAmount'] == null
            ? null
            : parseApiDecimal(json['minOrderAmount']),
        shortfallUnits: (json['shortfallUnits'] as num?)?.toInt(),
        rewardUnits: (json['rewardUnits'] as num?)?.toInt(),
      );

  @override
  List<Object?> get props => [
    name,
    shortfallAmount,
    minOrderAmount,
    shortfallUnits,
    rewardUnits,
  ];
}
