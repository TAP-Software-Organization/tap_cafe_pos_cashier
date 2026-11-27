import 'dart:async';

import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:flutter_test/flutter_test.dart';

/// The basket asks the server what it costs, because the promotion rules live
/// there. What matters here is not the arithmetic — that is the server's —
/// but the four ways asking can go wrong: asking too often, showing an answer
/// to a basket that has moved on, an unreachable server, and an empty basket.
const _latteUuid = '11111111-1111-4111-8111-111111111111';
const _cakeUuid = '22222222-2222-4222-8222-222222222222';

Product _product(String uuid, String name, double price) {
  final registry = MenuIdRegistry.instance;
  registry.registerDishes([
    MenuDish(
      id: uuid,
      branchId: 'b1',
      categoryIds: const [],
      name: name,
      nameRu: name,
      price: price,
    ),
  ]);
  return Product(
    id: registry.productIds.idFor(uuid),
    name: name,
    nameRu: name,
    price: price,
  );
}

class _FakeOrdersApi implements OrdersApiService {
  bool fails = false;
  int calls = 0;
  final List<Map<String, dynamic>> bodies = [];

  /// Holds the FIRST answer back, so a later basket's answer can land before
  /// it and the stale one arrive last — which is the only ordering in which
  /// dropping it can be told apart from keeping it.
  Completer<void>? firstCallGate;

  /// Distinct per call, so a test can say which answer is on screen.
  Map<String, dynamic> answerFor(int call) => {
    'subtotal': '${call}0.00',
    'discountTotal': '5.60',
    'promotions': [
      {'nameSnapshot': '20% на кофе', 'discountAmount': '5.60'},
    ],
    'serviceCharge': '0.00',
    'deliveryFee': '0.00',
    'total': '2$call.40',
  };

  @override
  Future<Map<String, dynamic>> quote(Map<String, dynamic> body) async {
    calls++;
    final mine = calls;
    bodies.add(body);
    if (mine == 1 && firstCallGate != null) await firstCallGate!.future;
    if (fails) throw Exception('Connection refused');
    return answerFor(mine);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeOrdersApi api;

  CartBloc makeBloc({Duration debounce = Duration.zero}) =>
      CartBloc(ordersApiService: api, quoteDebounce: debounce);

  setUp(() => api = _FakeOrdersApi());

  /// Waits until the basket has asked the server this many times.
  ///
  /// Not a fixed pause. The one here was 30 ms, which is plenty on a quiet
  /// laptop and not always enough on a loaded CI runner: the suite failed
  /// there on "expected 1, got 0" while passing everywhere else. A test that
  /// waits for the thing it is about cannot lose that race, and still fails —
  /// with the same message — if the request never comes.
  Future<void> asked(int times) async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (api.calls < times && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    expect(api.calls, times);
  }

  /// Long enough for a request that should not happen to have happened. An
  /// absence is the one thing that can only be checked by waiting.
  Future<void> quiet() =>
      Future<void>.delayed(const Duration(milliseconds: 200));

  test('prices the basket and keeps what the server said', () async {
    final cart = makeBloc();
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    await asked(1);

    expect(cart.state.quote?.total, 21.40);
    expect(cart.state.quote?.discountTotal, 5.60);
    expect(cart.state.quote?.promotions.single.name, '20% на кофе');
    await cart.close();
  });

  test('sends what the order would be sent', () async {
    final cart = makeBloc();
    cart.add(
      CartAddProduct(product: _product(_latteUuid, 'Латте', 28), quantity: 2),
    );
    await asked(1);

    expect(api.bodies.single['orderType'], 'DINE_IN');
    expect(api.bodies.single['items'], [
      {'itemType': 'DISH', 'dishId': _latteUuid, 'quantity': 2},
    ]);
    await cart.close();
  });

  test('asks once for a flurry of taps', () async {
    // A cashier adding a round taps six times in two seconds. Each tap used
    // to be worth a request whose answer was stale before it landed.
    final cart = makeBloc(debounce: const Duration(milliseconds: 40));
    final latte = _product(_latteUuid, 'Латте', 28);
    for (var i = 0; i < 6; i++) {
      cart.add(CartIncrementProduct(latte.id));
      cart.add(CartAddProduct(product: latte));
    }
    await asked(1);
    await quiet();

    expect(api.calls, 1);
    await cart.close();
  });

  test('ignores an answer the basket has moved on from', () async {
    // The first quote is held open while a second dish goes in. Letting the
    // first answer land would price dishes the cashier is no longer looking
    // at — and it would look authoritative.
    final cart = makeBloc();
    final gate = Completer<void>();
    api.firstCallGate = gate;

    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    await asked(1);
    cart.add(CartAddProduct(product: _product(_cakeUuid, 'Торт', 15)));
    await asked(2);

    // The second basket's answer is already on screen.
    expect(cart.state.quote?.total, 22.40);

    // Now the first one finally arrives, for a basket of one dish.
    gate.complete();
    await quiet();

    expect(
      cart.state.quote?.total,
      22.40,
      reason: 'the late answer priced a basket the cashier has moved on from',
    );
    await cart.close();
  });

  test('says nothing when the server cannot be reached', () async {
    // The basket's own sum stands in, and the order is priced on arrival
    // anyway. There is nothing a cashier mid-order could do about it.
    final cart = makeBloc();
    api.fails = true;

    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    await asked(1);
    await quiet();

    expect(cart.state.quote, isNull);
    expect(cart.state.totalAmount, 28);
    await cart.close();
  });

  test('drops the figure when the basket is emptied', () async {
    final cart = makeBloc();
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    await asked(1);
    expect(cart.state.quote, isNotNull);

    cart.add(const CartClear());
    await quiet();

    expect(cart.state.quote, isNull);
    expect(api.calls, 1, reason: 'an empty basket has nothing to price');
    await cart.close();
  });

  test('does not re-ask for things that move no money', () async {
    final cart = makeBloc();
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    await asked(1);

    cart.add(const CartUpdateNote('без сахара'));
    cart.add(const CartUpdateTableNumber('Стол 4', tableId: 't4'));
    cart.add(const CartUpdateIsExpanded(true));
    await quiet();

    expect(api.calls, 1);
    await cart.close();
  });

  test('re-asks when the serving method changes', () async {
    // Delivery adds a fee, and an order-scope promotion with a minimum can
    // turn on or off with it.
    final cart = makeBloc();
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    await asked(1);

    cart.add(const CartUpdateOrderType(OrderType.delivery));
    await asked(2);

    expect(api.bodies.last['orderType'], 'DELIVERY');
    await cart.close();
  });

  test(
    'the trip is the branch\'s price, so the till does not name it',
    () async {
      // The box took `deliveryFee` out of both order DTOs: the figure is read
      // from the branch there. A request still carrying it is refused whole —
      // 400, «property deliveryFee should not exist» — and no delivery could
      // be taken from the till at all.
      final cart = makeBloc();
      cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
      await asked(1);
      cart.add(const CartUpdateOrderType(OrderType.delivery));
      await asked(2);

      expect(api.bodies.last['orderType'], 'DELIVERY');
      expect(api.bodies.last.containsKey('deliveryFee'), isFalse);
      await cart.close();
    },
  );
}
