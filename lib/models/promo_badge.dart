import 'package:equatable/equatable.dart';
import '../utils/money.dart';

/// What the badge on a dish photo says.
///
/// The card used to be handed one number — a percent — whatever the
/// promotion was, so "10 off" was shown as a percentage of today's price and
/// "for 49" as −52%. Both are wrong the moment the dish is repriced, and
/// neither is what the cafe wrote. A buy-two-get-one had no badge at all.
///
/// The kinds, and what they say:
///
///   PERCENT_OFF   −10%
///   FIXED_OFF     −10 m
///   FIXED_PRICE   За 49 m
///   BUY_X_GET_Y   2 + 1
enum PromoKind { percentOff, fixedOff, fixedPrice, buyXGetY }

PromoKind? promoKindFromApi(Object? raw) => switch (raw) {
  'PERCENT_OFF' => PromoKind.percentOff,
  'FIXED_OFF' => PromoKind.fixedOff,
  'FIXED_PRICE' => PromoKind.fixedPrice,
  'BUY_X_GET_Y' => PromoKind.buyXGetY,
  _ => null,
};

class PromoBadge extends Equatable {
  const PromoBadge({
    required this.kind,
    this.percent,
    this.amountOff,
    this.fixedPrice,
    this.buyQuantity,
    this.getQuantity,
    this.nameTm,
    this.nameRu,
    this.nameEn,
  });

  final PromoKind kind;

  /// Whichever number belongs to [kind]; the rest are null.
  final num? percent;
  final num? amountOff;
  final num? fixedPrice;
  final int? buyQuantity;
  final int? getQuantity;

  final String? nameTm;
  final String? nameRu;
  final String? nameEn;

  /// The promotion's own name, for a section card or a cart line.
  String name(String lang) {
    final byLang = switch (lang) {
      'tm' => nameTm,
      'ru' => nameRu,
      _ => nameEn,
    };
    final fallback = nameEn ?? nameRu ?? nameTm ?? '';
    return (byLang?.trim().isNotEmpty ?? false) ? byLang!.trim() : fallback;
  }

  /// The short thing on the photo. Deliberately not the promotion's name:
  /// a cafe calls its offer "Утренний чай", and a guest looking at a card
  /// wants to know what it does to the price.
  String label(String lang, {String currency = Money.currency}) {
    switch (kind) {
      case PromoKind.percentOff:
        return '−${_number(percent)}%';
      case PromoKind.fixedOff:
        return '−${_number(amountOff)} $currency';
      case PromoKind.fixedPrice:
        final price = '${_number(fixedPrice)} $currency';
        return switch (lang) {
          'tm' => '$price üçin',
          'ru' => 'За $price',
          _ => 'For $price',
        };
      case PromoKind.buyXGetY:
        return '${buyQuantity ?? 1} + ${getQuantity ?? 1}';
    }
  }

  /// A line under the price for an offer that changes nothing on its own.
  /// Null for the kinds whose badge already says everything.
  String? note(String lang) {
    if (kind != PromoKind.buyXGetY) return null;
    final free = getQuantity ?? 1;
    return switch (lang) {
      'tm' => free == 1 ? 'Üçünjisi sowgat' : '$free sany sowgat',
      'ru' => free == 1 ? 'Третий в подарок' : '$free в подарок',
      _ => free == 1 ? 'Third one free' : '$free free',
    };
  }

  /// `34.20` keeps its cents, `10` does not grow any.
  static String _number(num? value) {
    if (value == null) return '0';
    final rounded = (value * 100).round() / 100;
    return rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(2);
  }

  /// From `dish.discount` — the price-changing kinds.
  static PromoBadge? fromDiscountJson(Object? raw) {
    if (raw is! Map) return null;
    final kind = promoKindFromApi(raw['kind']);
    if (kind == null) return null;
    return PromoBadge(
      kind: kind,
      percent: raw['percent'] as num?,
      amountOff: raw['amountOff'] as num?,
      fixedPrice: raw['fixedPrice'] as num?,
      nameTm: raw['promoNameTm'] as String?,
      nameRu: raw['promoNameRu'] as String?,
      nameEn: raw['promoNameEn'] as String?,
    );
  }

  /// From `dish.offer` — a buy-x-get-y the dish counts towards. It changes no
  /// price, which is why it arrives separately.
  static PromoBadge? fromOfferJson(Object? raw) {
    if (raw is! Map) return null;
    return PromoBadge(
      kind: PromoKind.buyXGetY,
      buyQuantity: (raw['buyQuantity'] as num?)?.toInt(),
      getQuantity: (raw['getQuantity'] as num?)?.toInt(),
      nameTm: raw['nameTm'] as String?,
      nameRu: raw['nameRu'] as String?,
      nameEn: raw['nameEn'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'kind': switch (kind) {
      PromoKind.percentOff => 'PERCENT_OFF',
      PromoKind.fixedOff => 'FIXED_OFF',
      PromoKind.fixedPrice => 'FIXED_PRICE',
      PromoKind.buyXGetY => 'BUY_X_GET_Y',
    },
    if (percent != null) 'percent': percent,
    if (amountOff != null) 'amountOff': amountOff,
    if (fixedPrice != null) 'fixedPrice': fixedPrice,
    if (buyQuantity != null) 'buyQuantity': buyQuantity,
    if (getQuantity != null) 'getQuantity': getQuantity,
    if (nameTm != null) 'nameTm': nameTm,
    if (nameRu != null) 'nameRu': nameRu,
    if (nameEn != null) 'nameEn': nameEn,
  };

  /// A section's promotion, or a badge read back from storage.
  ///
  /// The names arrive under two spellings: a dish's discount calls them
  /// `promoName*` because it is a property of the dish, a section's calls
  /// them `name*` because it is the promotion itself. Reading only one left
  /// section cards nameless.
  factory PromoBadge.fromJson(Map<String, dynamic> json) => PromoBadge(
    kind: promoKindFromApi(json['kind']) ?? PromoKind.percentOff,
    percent: json['percent'] as num?,
    amountOff: json['amountOff'] as num?,
    fixedPrice: json['fixedPrice'] as num?,
    buyQuantity: (json['buyQuantity'] as num?)?.toInt(),
    getQuantity: (json['getQuantity'] as num?)?.toInt(),
    nameTm: (json['nameTm'] ?? json['promoNameTm']) as String?,
    nameRu: (json['nameRu'] ?? json['promoNameRu']) as String?,
    nameEn: (json['nameEn'] ?? json['promoNameEn']) as String?,
  );

  @override
  List<Object?> get props => [
    kind,
    percent,
    amountOff,
    fixedPrice,
    buyQuantity,
    getQuantity,
    nameTm,
    nameRu,
    nameEn,
  ];
}
