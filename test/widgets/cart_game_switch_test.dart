import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/menu_cart_sidebar.dart';

import '../support/table_time_fakes.dart';

/// «Бильярд» вместе с заказом: время идёт ровно на отправленный заказ и
/// никогда не начинается само.
const _stol1 = RestaurantTable(
  id: 't1',
  hallId: 'h1',
  name: 'Стол 1',
  sellsTime: true,
  pricePerHour: 50,
);
const _plain = RestaurantTable(id: 't2', hallId: 'h1', name: 'Стол 2');
const _playing = RestaurantTable(
  id: 't3',
  hallId: 'h1',
  name: 'Стол 3',
  sellsTime: true,
  pricePerHour: 50,
  timer: TableTimer(id: 's1', running: true, seconds: 1, minutes: 1, amount: 1),
);

const _uuid = '11111111-1111-4111-8111-111111111111';

Product _tea() {
  final registry = MenuIdRegistry.instance;
  registry.registerDishes([
    const MenuDish(
      id: _uuid,
      branchId: 'b1',
      categoryIds: [],
      name: 'Чай',
      nameRu: 'Чай',
      price: 28,
    ),
  ]);
  return Product(
    id: registry.productIds.idFor(_uuid),
    name: 'Чай',
    nameRu: 'Чай',
    price: 28,
  );
}

final _switch = find.byKey(const ValueKey('cart-game-switch'));
final _send = find.text('28.00 m').last;

Future<CartBloc> _cart(
  WidgetTester tester, {
  required RestaurantTable table,
  required FakeOrdersApi orders,
  required FakeTableTime time,
}) async {
  tester.view.physicalSize = const Size(1280, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cart = CartBloc(ordersApiService: orders, quoteDebounce: Duration.zero);
  addTearDown(cart.close);
  cart.add(CartAddProduct(product: _tea(), quantity: 1));
  cart.add(CartUpdateIsExpanded(true));
  cart.add(CartUpdateTableNumber(table.name, tableId: table.id));
  await tester.pumpWidget(
    tableTimeApp(
      Align(
        alignment: Alignment.centerRight,
        child: MenuCartSidebar(onTrackOrderPressed: () {}, tableTime: time),
      ),
      cart: cart,
      tables: const [_stol1, _plain, _playing],
    ),
  );
  await tester.pumpAndSettle();
  return cart;
}

void main() {
  testWidgets('включили — время идёт на этот же заказ, и один раз', (
    tester,
  ) async {
    final orders = FakeOrdersApi(delay: const Duration(milliseconds: 300));
    final time = FakeTableTime();
    await _cart(tester, table: _stol1, orders: orders, time: time);

    expect(find.text('Бильярд · 50.00 в час'), findsOneWidget);
    expect(tester.widget<DsSwitch>(find.byType(DsSwitch)).value, isFalse);
    await tester.tap(_switch);
    await tester.pumpAndSettle();
    expect(tester.widget<DsSwitch>(find.byType(DsSwitch)).value, isTrue);

    // Два нажатия подряд без перерисовки, и третье — пока бокс думает.
    await tester.tap(_send);
    await tester.tap(_send);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(_send);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(orders.created, hasLength(1));
    expect(time.calls, ['start t1 order=o9 newBill=false']);
    expect(find.text('Бильярд: время пошло'), findsOneWidget);
  });

  testWidgets('не включали — время не идёт', (tester) async {
    final orders = FakeOrdersApi();
    final time = FakeTableTime();
    await _cart(tester, table: _stol1, orders: orders, time: time);
    await tester.tap(_send);
    await tester.pumpAndSettle();
    expect(orders.created, hasLength(1));
    expect(time.calls, isEmpty);
    expect(find.byKey(const ValueKey('order-sent-game')), findsNothing);
  });

  testWidgets('старт не удался — заказ отправлен, причина видна', (
    tester,
  ) async {
    final orders = FakeOrdersApi();
    final time = FakeTableTime(startRefusal: 'Стол «Стол 1» уже играет');
    await _cart(tester, table: _stol1, orders: orders, time: time);
    await tester.tap(_switch);
    await tester.pumpAndSettle();
    await tester.tap(_send);
    await tester.pumpAndSettle();
    expect(orders.created, hasLength(1));
    expect(
      find.textContaining('Заказ отправлен, но время не пошло'),
      findsOneWidget,
    );
    expect(find.textContaining('Стол «Стол 1» уже играет'), findsOneWidget);
  });

  testWidgets('дописали в счёт №11 — время на него же', (tester) async {
    final time = FakeTableTime();
    final cart = await _cart(
      tester,
      table: _stol1,
      orders: FakeOrdersApi(),
      time: time,
    );
    cart.add(const CartPickBill(orderId: 'o11', orderNumber: 11));
    await tester.pumpAndSettle();
    await tester.tap(_switch);
    await tester.pumpAndSettle();
    await tester.tap(_send);
    await tester.pumpAndSettle();
    expect(time.calls, ['start t1 order=o11 newBill=false']);
  });

  for (final table in const [_plain, _playing]) {
    testWidgets('${table.name}: переключателя нет', (tester) async {
      await _cart(
        tester,
        table: table,
        orders: FakeOrdersApi(),
        time: FakeTableTime(),
      );
      expect(_switch, findsNothing);
    });
  }

  testWidgets('сменили стол и вернулись — снова выключен', (tester) async {
    final cart = await _cart(
      tester,
      table: _stol1,
      orders: FakeOrdersApi(),
      time: FakeTableTime(),
    );
    await tester.tap(_switch);
    await tester.pumpAndSettle();
    cart.add(const CartUpdateTableNumber('Стол 2', tableId: 't2'));
    await tester.pumpAndSettle();
    cart.add(const CartUpdateTableNumber('Стол 1', tableId: 't1'));
    await tester.pumpAndSettle();
    expect(tester.widget<DsSwitch>(find.byType(DsSwitch)).value, isFalse);
  });
}
