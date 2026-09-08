import 'package:baytown_admin/models/menu_dish.dart';
import 'package:baytown_admin/models/pos_order.dart';
import 'package:baytown_admin/utils/menu_id_registry.dart';
import 'package:flutter_test/flutter_test.dart';

/// Order lines carry the dish name as it was when the order was taken. The
/// console showed that snapshot verbatim, so every order read in one language
/// — English — whatever the console was set to.
void main() {
  const dishId = '20000000-0000-4000-8000-000000000001';

  Map<String, dynamic> line({String? ru, String? tm}) => {
    'id': 'i1',
    'itemType': 'DISH',
    'dishId': dishId,
    'nameSnapshot': 'Lemonade',
    'nameRuSnapshot': ru,
    'nameTmSnapshot': tm,
    'quantity': 1,
    'unitPrice': '10',
    'totalPrice': '10',
  };

  PosOrderItem item({String? ru, String? tm}) =>
      PosOrderItem.fromJson(line(ru: ru, tm: tm));

  setUp(() => MenuIdRegistry.instance.dishesById.clear());

  void registerDish() {
    MenuIdRegistry.instance.registerDishes([
      const MenuDish(
        id: dishId,
        branchId: 'b1',
        categoryIds: [],
        name: 'Lemonade',
        nameEn: 'Lemonade',
        nameRu: 'Лимонад (меню)',
        nameTm: 'Limonad (menýu)',
        price: 10,
      ),
    ]);
  }

  test('reads the snapshot in the language the console is set to', () {
    final it = item(ru: 'Лимонад', tm: 'Limonad');

    expect(it.nameForLang('ru'), 'Лимонад');
    expect(it.nameForLang('tm'), 'Limonad');
    expect(it.nameForLang('en'), 'Lemonade');
  });

  test('falls back to the catalog when the order snapshotted English only', () {
    // What an order arriving over sync looks like: the server that took it
    // never had the other two columns.
    registerDish();
    final it = item();

    expect(it.nameForLang('ru'), 'Лимонад (меню)');
    expect(it.nameForLang('tm'), 'Limonad (menýu)');
  });

  test('prefers the snapshot over the catalog when it has one', () {
    // The dish was renamed after the order — the bill keeps what was ordered.
    registerDish();
    final it = item(ru: 'Лимонад');

    expect(it.nameForLang('ru'), 'Лимонад');
  });

  test('falls back to the English snapshot for a dish off the menu', () {
    expect(item().nameForLang('ru'), 'Lemonade');
  });

  test('ignores a blank snapshot', () {
    expect(item(ru: '   ').nameForLang('ru'), 'Lemonade');
  });

  test('localizes combo slots and the dishes chosen in them', () {
    final combo = PosOrderItem.fromJson({
      'id': 'i2',
      'itemType': 'COMBO',
      'comboId': 'c1',
      'nameSnapshot': 'Lunch set',
      'nameRuSnapshot': 'Бизнес-ланч',
      'quantity': 1,
      'unitPrice': '30',
      'totalPrice': '30',
      'comboSlots': [
        {
          'id': 's1',
          'comboSlotId': 'cs1',
          'nameSnapshot': 'Drink',
          'nameRuSnapshot': 'Напиток',
          'options': [
            {
              'id': 'o1',
              'dishId': dishId,
              'nameSnapshot': 'Lemonade',
              'nameRuSnapshot': 'Лимонад',
              'priceDelta': '0',
              'pick': 1,
            },
          ],
        },
      ],
    });

    expect(combo.nameForLang('ru'), 'Бизнес-ланч');
    expect(combo.comboSlots.single.nameForLang('ru'), 'Напиток');
    expect(combo.comboSlots.single.options.single.nameForLang('ru'), 'Лимонад');
  });

  test('an extra reads in the current language too', () {
    final extra = PosOrderItemExtra.fromJson(const {
      'id': 'e1',
      'extraId': 'ex1',
      'nameSnapshot': 'Ice',
      'nameRuSnapshot': 'Лёд',
      'priceDelta': '1',
    });

    expect(extra.nameForLang('ru'), 'Лёд');
    expect(extra.nameForLang('en'), 'Ice');
  });
}
