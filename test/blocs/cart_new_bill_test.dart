import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/utils/menu_id_registry.dart';

import '../support/table_time_fakes.dart';

const _uuid = '11111111-1111-4111-8111-111111111111';

Product _latte() {
  final registry = MenuIdRegistry.instance;
  registry.registerDishes([
    const MenuDish(
      id: _uuid,
      branchId: 'b1',
      categoryIds: [],
      name: 'Латте',
      price: 28,
    ),
  ]);
  return Product(
    id: registry.productIds.idFor(_uuid),
    name: 'Латте',
    price: 28,
  );
}

void main() {
  late FakeOrdersApi api;

  setUp(() => api = FakeOrdersApi());

  Future<void> wait() => Future<void>.delayed(const Duration(milliseconds: 40));

  Future<CartBloc> send(List<CartEvent> picks) async {
    final cart = CartBloc(ordersApiService: api, quoteDebounce: Duration.zero);
    addTearDown(cart.close);
    cart.add(CartAddProduct(product: _latte()));
    cart.add(const CartUpdateTableNumber('Стол 3', tableId: 't3'));
    picks.forEach(cart.add);
    await wait();
    cart.add(const CartCreateOrder(source: 'Admin'));
    await wait();
    return cart;
  }

  test('без выбора заказ уходит как всегда — старый бокс его поймёт', () async {
    await send(const []);
    expect(api.created.single['tableId'], 't3');
    expect(api.created.single.containsKey('newBill'), isFalse);
  });

  test('«Новый счёт» просит у бокса отдельный', () async {
    await send(const [CartPickBill(newBill: true)]);
    expect(api.created.single['newBill'], isTrue);
  });

  test('названный счёт получает блюда сам, мимо основного', () async {
    final cart = await send(const [
      CartPickBill(orderId: 'o13', orderNumber: 13),
    ]);
    expect(api.created, isEmpty);
    expect(api.calls, ['batch o13 1']);
    expect(cart.state.items, isEmpty);
  });

  test('сменили стол — выбор счёта забыт', () async {
    await send(const [
      CartPickBill(newBill: true),
      CartUpdateTableNumber('Стол 4', tableId: 't4'),
    ]);
    expect(api.created.single['tableId'], 't4');
    expect(api.created.single.containsKey('newBill'), isFalse);
  });
}
