/// What the kitchen can make, and what one batch of it takes off the shelf.
///
/// A "producible" is a product with a recipe of its own — broth, marinade,
/// dough. The cook records having made it; the ingredients leave stock then,
/// not when a dish is sold (card #130).
class Producible {
  const Producible({
    required this.id,
    required this.name,
    required this.unit,
    required this.onHand,
    required this.recipe,
    this.plannedYield,
  });

  final String id;
  final String name;

  /// G, ML or PCS — what it is held and counted in.
  final String unit;

  /// The sum of its movements. Negative means somebody sold it without
  /// recording the batch, which is worth seeing rather than hiding.
  final double onHand;

  /// What the recipe says one batch yields. Null when nobody filled it in,
  /// and then the cook types the number.
  final double? plannedYield;

  final List<RecipeLine> recipe;

  static double _num(dynamic v) => v == null ? 0 : double.tryParse('$v') ?? 0;

  factory Producible.fromJson(Map<String, dynamic> json, String lang) {
    final name = switch (lang) {
      'ru' => json['nameRu'] as String?,
      'tm' => json['nameTm'] as String?,
      _ => null,
    };
    return Producible(
      id: json['id'] as String,
      name: (name?.isNotEmpty ?? false) ? name! : json['nameEn'] as String,
      unit: json['baseUnit'] as String? ?? 'G',
      onHand: _num(json['onHand']),
      plannedYield: json['plannedYield'] == null ? null : _num(json['plannedYield']),
      recipe: ((json['recipe'] as List<dynamic>?) ?? const [])
          .map((e) => RecipeLine.fromJson(e as Map<String, dynamic>, lang))
          .toList(),
    );
  }
}

/// One ingredient a batch consumes.
class RecipeLine {
  const RecipeLine({
    required this.productId,
    required this.name,
    required this.unit,
    required this.grossQty,
  });

  final String productId;
  final String name;
  final String unit;

  /// Per batch, in the ingredient's own base unit.
  final double grossQty;

  factory RecipeLine.fromJson(Map<String, dynamic> json, String lang) {
    final name = switch (lang) {
      'ru' => json['nameRu'] as String?,
      'tm' => json['nameTm'] as String?,
      _ => null,
    };
    return RecipeLine(
      productId: json['productId'] as String,
      name: (name?.isNotEmpty ?? false) ? name! : (json['name'] as String? ?? ''),
      unit: json['unit'] as String? ?? 'G',
      grossQty: Producible._num(json['grossQty']),
    );
  }
}
