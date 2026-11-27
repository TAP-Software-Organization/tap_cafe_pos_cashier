import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';

/// Цену поездки назначает филиал, а не касса.
///
/// Бокс убрал `deliveryFee` из DTO заказа и квоты: раньше цифра приходила из
/// запроса, кассир вводил её в каждый заказ, и одна и та же поездка стоила
/// столько, сколько вспомнил принявший звонок. Теперь это цена филиала.
///
/// Касса поле слать не перестала — и бокс отказывал всему запросу целиком:
/// 400, «property deliveryFee should not exist». Доставку с кассы нельзя было
/// создать вообще ни одну, и квота доставки молча не приходила тоже.
const _latteUuid = '11111111-1111-4111-8111-111111111111';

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
  final List<Map<String, dynamic>> created = [];

  @override
  Future<Map<String, dynamic>> quote(Map<String, dynamic> body) async => {
    'subtotal': '28.00',
    'discountTotal': '0.00',
    'promotions': <dynamic>[],
    'serviceCharge': '0.00',
    'deliveryFee': '15.00',
    'total': '43.00',
  };

  @override
  Future<Map<String, dynamic>> createOrder(Map<String, dynamic> body) async {
    created.add(body);
    return {'id': 'o1', 'orderNumber': 7};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeOrdersApi api;

  CartBloc makeBloc() =>
      CartBloc(ordersApiService: api, quoteDebounce: Duration.zero);

  setUp(() => api = _FakeOrdersApi());

  Future<void> settle() async {
    for (var i = 0; i < 50; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
  }

  test('заказ на доставку уходит без цены поездки', () async {
    final cart = makeBloc();
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    cart.add(const CartUpdateOrderType(OrderType.delivery));
    cart.add(const CartUpdateDeliveryAddress('Горогly 143'));
    cart.add(const CartUpdateCustomerPhone('+99363310313'));
    await settle();

    cart.add(const CartCreateOrder(source: 'Admin'));
    await settle();

    expect(api.created, hasLength(1));
    expect(api.created.single.containsKey('deliveryFee'), isFalse);
    expect(api.created.single['orderType'], 'DELIVERY');
    expect(api.created.single['deliveryAddress'], 'Горогly 143');
    await cart.close();
  });

  test(
    'в счёте на экране поездка стоит столько, сколько сказал бокс',
    () async {
      // Пока ответа нет, корзина показывает только блюда: придуманная самой
      // кассой десятка показывала одно, а заказ считался по другому.
      final cart = makeBloc();
      cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
      cart.add(const CartUpdateOrderType(OrderType.delivery));
      await settle();

      expect(cart.state.quote?.deliveryFee, 15);
      expect(cart.state.totalAmount, 43);
      await cart.close();
    },
  );
}
