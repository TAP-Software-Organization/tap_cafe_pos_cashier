/// What the kitchen can make, and what one batch of it takes off the shelf.
///
/// A "producible" is a product with a recipe of its own — broth, marinade,
/// dough. The cook records having made it; the ingredients leave stock then,
/// not when a dish is sold (card #130).
///
/// All three names are kept and the language is chosen when the row is drawn.
/// Resolving it at fetch time looked simpler and was wrong: the list is loaded
/// once, so switching the language left yesterday's language on the screen
/// until something else happened to reload it.
class Producible {
  const Producible({
    required this.id,
    required this.nameEn,
    required this.unit,
    required this.onHand,
    required this.recipe,
    this.nameRu,
    this.nameTm,
    this.plannedYield,
  });

  final String id;
  final String nameEn;
  final String? nameRu;
  final String? nameTm;

  /// G, ML or PCS — what it is held and counted in.
  final String unit;

  /// The sum of its movements. Negative means somebody sold it without
  /// recording the batch, which is worth seeing rather than hiding.
  final double onHand;

  /// What the recipe says one batch yields. Null when nobody filled it in,
  /// and then the cook types the number.
  final double? plannedYield;

  final List<RecipeLine> recipe;

  String name(String lang) => pickName(lang, nameEn, nameRu, nameTm);

  static double _num(dynamic v) => v == null ? 0 : double.tryParse('$v') ?? 0;

  factory Producible.fromJson(Map<String, dynamic> json) => Producible(
    id: json['id'] as String,
    nameEn: json['nameEn'] as String,
    nameRu: json['nameRu'] as String?,
    nameTm: json['nameTm'] as String?,
    unit: json['baseUnit'] as String? ?? 'G',
    onHand: _num(json['onHand']),
    plannedYield: json['plannedYield'] == null
        ? null
        : _num(json['plannedYield']),
    recipe: ((json['recipe'] as List<dynamic>?) ?? const [])
        .map((e) => RecipeLine.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// One ingredient a batch consumes.
class RecipeLine {
  const RecipeLine({
    required this.productId,
    required this.nameEn,
    required this.unit,
    required this.grossQty,
    this.nameRu,
    this.nameTm,
  });

  final String productId;
  final String nameEn;
  final String? nameRu;
  final String? nameTm;
  final String unit;

  /// Per batch, in the ingredient's own base unit.
  final double grossQty;

  String name(String lang) => pickName(lang, nameEn, nameRu, nameTm);

  factory RecipeLine.fromJson(Map<String, dynamic> json) => RecipeLine(
    productId: json['productId'] as String,
    nameEn: (json['name'] as String?) ?? '',
    nameRu: json['nameRu'] as String?,
    nameTm: json['nameTm'] as String?,
    unit: json['unit'] as String? ?? 'G',
    grossQty: Producible._num(json['grossQty']),
  );
}

/// The cafe's own word for a thing, falling back to the one every client has.
String pickName(String lang, String en, String? ru, String? tm) {
  final chosen = switch (lang) {
    'ru' => ru,
    'tm' => tm,
    _ => null,
  };
  return (chosen?.isNotEmpty ?? false) ? chosen! : en;
}
