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
    required this.serviceCharge,
    required this.deliveryFee,
    required this.total,
  });

  final double subtotal;
  final double discountTotal;

  /// What the money came off for, by name. Empty when nothing applied.
  final List<QuotedPromotion> promotions;

  final double serviceCharge;
  final double deliveryFee;
  final double total;

  bool get hasDiscount => discountTotal > 0;

  @override
  List<Object?> get props => [
    subtotal,
    discountTotal,
    promotions,
    serviceCharge,
    deliveryFee,
    total,
  ];

  factory CartQuote.fromJson(Map<String, dynamic> json) => CartQuote(
    subtotal: parseApiDecimal(json['subtotal']),
    discountTotal: parseApiDecimal(json['discountTotal']),
    promotions: (json['promotions'] as List<dynamic>? ?? const [])
        .map((e) => QuotedPromotion.fromJson(Map<String, dynamic>.from(e as Map)))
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

  factory QuotedPromotion.fromJson(Map<String, dynamic> json) => QuotedPromotion(
    name: (json['nameSnapshot'] as String?)?.trim() ?? '',
    amount: parseApiDecimal(json['discountAmount']),
  );
}
