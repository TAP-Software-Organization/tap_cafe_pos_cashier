/// Фудкост блюда: во что оно обходится и какую долю цены съедает.
///
/// Расул, 17 дек 2026: «на кассе, на экране управления, когда видишь список
/// блюд, там было видно фудкост этого блюда». Считает его бокс
/// (`/stock/dish-costs`) — та же цифра и та же граница, что в кабинете, иначе
/// одно блюдо было бы дорогим на одной странице и нормальным на другой.
class DishFoodCost {
  const DishFoodCost({
    required this.id,
    this.cost,
    this.percent,
    this.hasTechCard = false,
  });

  final String id;

  /// Во что обходится порция. Null — техкарты нет.
  final double? cost;

  /// Доля от цены блюда, проценты. Null — считать не из чего.
  final double? percent;

  final bool hasTechCard;

  /// Выше этой доли блюдо съедает треть своей цены. То же число, что в
  /// кабинете и в таблице «Склад → Фудкост».
  static const double watchPercent = 35;

  /// Цифра, на которую стоит посмотреть: подороже обычного.
  bool get isHot => (percent ?? 0) > watchPercent;

  static double? _num(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  factory DishFoodCost.fromJson(Map<String, dynamic> json) => DishFoodCost(
    id: (json['id'] ?? '').toString(),
    cost: _num(json['cost']),
    percent: _num(json['foodCostPercent']),
    hasTechCard: json['hasTechCard'] == true,
  );
}
