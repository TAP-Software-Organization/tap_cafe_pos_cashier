import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/menu_dish.dart';

/// Whether a dish says what it takes off the shelf.
///
/// A dish may not be created without a tech card, so for a cafe that started
/// after that rule this is always true. It is false for a menu that predates
/// the rule, and for a dish an older box wrote straight through replication —
/// the one door the rule leaves open on purpose, rather than dropping a
/// cafe's menu. Either way the dish sells and deducts nothing, and the list
/// has to say which ones those are.
Map<String, dynamic> _dish(Map<String, dynamic> overrides) => {
  'id': 'dish-1',
  'branchId': 'branch-1',
  'nameEn': 'Plov',
  'price': 50,
  ...overrides,
};

void main() {
  test('a dish with a card says so', () {
    expect(MenuDish.fromJson(_dish({'hasTechCard': true})).hasTechCard, isTrue);
  });

  test('a dish without one says so too', () {
    expect(
      MenuDish.fromJson(_dish({'hasTechCard': false})).hasTechCard,
      isFalse,
    );
  });

  test('a box that does not send it is not a box full of bare dishes', () {
    // An older box says nothing here. Reading silence as «no card» would
    // paint every dish in the cafe red the moment the till is updated ahead
    // of the box, which is worse than saying nothing at all.
    expect(MenuDish.fromJson(_dish({})).hasTechCard, isTrue);
  });
}
