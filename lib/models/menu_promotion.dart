// A buy_x_get_y offer for the dedicated "Promotions" tab in the public menu
// catalog (`catalog.promotions[]`). Display-only — the order engine applies
// it. Carries resolved buy/get lines so the card can say what to buy and get.

String _localized(
  String lang,
  String? tm,
  String? ru,
  String? en,
  String fallback,
) {
  switch (lang) {
    case 'tm':
      return tm?.trim().isNotEmpty == true ? tm! : (en ?? fallback);
    case 'ru':
      return ru?.trim().isNotEmpty == true ? ru! : (en ?? fallback);
    default:
      return en ?? fallback;
  }
}

class BxgyLine {
  const BxgyLine({
    required this.quantity,
    this.discountPercent,
    this.nameTm,
    this.nameRu,
    this.nameEn,
  });

  final int quantity;

  /// GET lines only: 100 = free, 50 = half price. Null on BUY lines.
  final int? discountPercent;
  final String? nameTm;
  final String? nameRu;
  final String? nameEn;

  factory BxgyLine.fromJson(Map<String, dynamic> json) => BxgyLine(
    quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    discountPercent: (json['discountPercent'] as num?)?.toInt(),
    nameTm: json['nameTm'] as String?,
    nameRu: json['nameRu'] as String?,
    nameEn: json['nameEn'] as String?,
  );

  String nameForLang(String lang) =>
      _localized(lang, nameTm, nameRu, nameEn, '—');
}

class MenuPromotion {
  const MenuPromotion({
    required this.id,
    required this.name,
    this.nameTm,
    this.nameRu,
    this.nameEn,
    this.buy = const [],
    this.get = const [],
  });

  final String id;
  final String name;
  final String? nameTm;
  final String? nameRu;
  final String? nameEn;
  final List<BxgyLine> buy;
  final List<BxgyLine> get;

  factory MenuPromotion.fromJson(Map<String, dynamic> json) {
    final en = json['nameEn'] as String?;
    List<BxgyLine> lines(String key) =>
        (json[key] as List<dynamic>? ?? const [])
            .map((e) => BxgyLine.fromJson(e as Map<String, dynamic>))
            .toList();
    return MenuPromotion(
      id: json['id'] as String,
      name: en ?? '',
      nameTm: json['nameTm'] as String?,
      nameRu: json['nameRu'] as String?,
      nameEn: en,
      buy: lines('buy'),
      get: lines('get'),
    );
  }

  String getNameForLang(String lang) =>
      _localized(lang, nameTm, nameRu, nameEn, name);
}
