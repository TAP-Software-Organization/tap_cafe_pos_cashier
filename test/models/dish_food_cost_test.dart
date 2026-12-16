import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/dish_food_cost.dart';

/// Фудкост рядом с блюдом в списке «Управления меню» (Расул, 17 дек 2026).
/// Цифру считает бокс; здесь — разбор ответа и граница «дороговато».
void main() {
  DishFoodCost parse(Map<String, dynamic> json) => DishFoodCost.fromJson(json);

  test('суммы приходят строками и становятся числами', () {
    final cost = parse({
      'id': 'dish-1',
      'cost': '5.00',
      'foodCostPercent': '50.0',
      'hasTechCard': true,
    });

    expect(cost.cost, 5);
    expect(cost.percent, 50);
    expect(cost.hasTechCard, isTrue);
  });

  /// Ноль читался бы как «блюдо из воздуха», поэтому бокс молчит, а касса
  /// не выдумывает за него.
  test('блюдо без техкарты оставляет цифры пустыми', () {
    final cost = parse({
      'id': 'dish-2',
      'cost': null,
      'foodCostPercent': null,
      'hasTechCard': false,
    });

    expect(cost.cost, isNull);
    expect(cost.percent, isNull);
    expect(cost.isHot, isFalse);
  });

  test('дороговато — выше тридцати пяти процентов, как в кабинете', () {
    expect(parse({'id': 'a', 'foodCostPercent': '35.0'}).isHot, isFalse);
    expect(parse({'id': 'b', 'foodCostPercent': '35.1'}).isHot, isTrue);
    expect(DishFoodCost.watchPercent, 35);
  });
}
