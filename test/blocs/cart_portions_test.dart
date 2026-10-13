import 'dart:async';

import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/cart_item.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:flutter_test/flutter_test.dart';

/// Portions in the basket (card #107).
///
/// A size is part of what makes a line a line: a large pizza and a small one
/// are two lines, not one with a quantity of two. They cost different money
/// and the kitchen makes two different things.
const _pizzaUuid = '11111111-1111-4111-8111-111111111111';

const _small = DishVariant(id: 'v-s', nameEn: 'Small', nameRu: 'Маленькая');
const _large = DishVariant(
  id: 'v-l',
  nameEn: 'Large',
  nameRu: 'Большая',
  priceDelta: 40,
);

Product _pizza() {
  final registry = MenuIdRegistry.instance;
  registry.registerDishes([
    MenuDish(
      id: _pizzaUuid,
      branchId: 'b1',
      categoryIds: const [],
      name: 'Пицца',
      nameRu: 'Пицца',
      price: 80,
    ),
  ]);
  return Product(
    id: registry.productIds.idFor(_pizzaUuid),
    name: 'Пицца',
    nameRu: 'Пицца',
    price: 80,
    variants: const [_small, _large],
  );
}

class _FakeOrdersApi implements OrdersApiService {
  final List<Map<String, dynamic>> bodies = [];

  @override
  Future<Map<String, dynamic>> quote(Map<String, dynamic> body) async {
    bodies.add(body);
    return {
      'subtotal': '0.00',
      'discountTotal': '0.00',
      'promotions': <dynamic>[],
      'serviceCharge': '0.00',
      'deliveryFee': '0.00',
      'total': '0.00',
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeOrdersApi api;
  setUp(() => api = _FakeOrdersApi());

  CartBloc makeBloc() =>
      CartBloc(ordersApiService: api, quoteDebounce: Duration.zero);

  Future<void> quoted() async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (api.bodies.isEmpty && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
  }

  test('two sizes of one dish are two lines', () async {
    final bloc = makeBloc();
    addTearDown(bloc.close);
    final pizza = _pizza();

    bloc.add(CartAddProduct(product: pizza, variantId: 'v-s'));
    bloc.add(CartAddProduct(product: pizza, variantId: 'v-l'));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.items.length, 2);
    expect(
      bloc.state.items.map((i) => i.variantId).toList(),
      ['v-s', 'v-l'],
    );
  });

  test('the same size twice is one line of two', () async {
    final bloc = makeBloc();
    addTearDown(bloc.close);
    final pizza = _pizza();

    bloc.add(CartAddProduct(product: pizza, variantId: 'v-l'));
    bloc.add(CartAddProduct(product: pizza, variantId: 'v-l'));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.items.length, 1);
    expect(bloc.state.items.single.quantity, 2);
  });

  test('the line costs the dish plus its size', () async {
    final bloc = makeBloc();
    addTearDown(bloc.close);

    bloc.add(CartAddProduct(product: _pizza(), variantId: 'v-l'));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.items.single.unitPrice, 120);
    expect(bloc.state.items.single.variantNameForLang('ru'), 'Большая');
  });

  test('the size that adds nothing leaves the price alone', () async {
    final bloc = makeBloc();
    addTearDown(bloc.close);

    bloc.add(CartAddProduct(product: _pizza(), variantId: 'v-s'));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.items.single.unitPrice, 80);
  });

  test('the server is told which size was sold', () async {
    final bloc = makeBloc();
    addTearDown(bloc.close);

    bloc.add(CartAddProduct(product: _pizza(), variantId: 'v-l'));
    await quoted();

    final line = (api.bodies.first['items'] as List).single as Map;
    expect(line['variantId'], 'v-l');
  });

  test('a dish with no size names none to the server', () async {
    final bloc = makeBloc();
    addTearDown(bloc.close);
    final plain = _pizza().copyWith(variants: const []);

    bloc.add(CartAddProduct(product: plain));
    await quoted();

    final line = (api.bodies.first['items'] as List).single as Map;
    expect(line.containsKey('variantId'), isFalse);
  });

  test('removing one size leaves the other standing', () async {
    final bloc = makeBloc();
    addTearDown(bloc.close);
    final pizza = _pizza();

    bloc.add(CartAddProduct(product: pizza, variantId: 'v-s'));
    bloc.add(CartAddProduct(product: pizza, variantId: 'v-l'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    bloc.add(CartRemoveProduct(pizza.id, variantId: 'v-s'));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.items.single.variantId, 'v-l');
  });

  test('the minus on one size does not touch the other', () async {
    final bloc = makeBloc();
    addTearDown(bloc.close);
    final pizza = _pizza();

    bloc.add(CartAddProduct(product: pizza, variantId: 'v-s', quantity: 2));
    bloc.add(CartAddProduct(product: pizza, variantId: 'v-l', quantity: 2));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    bloc.add(CartDecrementProduct(pizza.id, variantId: 'v-l'));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final byVariant = {
      for (final i in bloc.state.items) i.variantId: i.quantity,
    };
    expect(byVariant, {'v-s': 2, 'v-l': 1});
  });
}
