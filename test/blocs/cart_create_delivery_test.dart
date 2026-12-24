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
  final List<Map<String, dynamic>> quoted = [];

  @override
  Future<Map<String, dynamic>> quote(Map<String, dynamic> body) async {
    quoted.add(body);
    return {
      'subtotal': '28.00',
      'discountTotal': '0.00',
      'promotions': <dynamic>[],
      'serviceCharge': '0.00',
      'deliveryFee': '15.00',
      'total': '43.00',
    };
  }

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

  test('без цифры от кассы заказ уходит без цены поездки', () async {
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

  test('цена, поставленная кассиром, уходит с заказом и с квотой', () async {
    // Цену назначает филиал — пока кассир не сказал другого про эту
    // поездку: адрес за городом, второй подъём на этаж, свой человек.
    final cart = makeBloc();
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    cart.add(const CartUpdateOrderType(OrderType.delivery));
    cart.add(const CartUpdateDeliveryAddress('Горогly 143'));
    cart.add(const CartUpdateCustomerPhone('+99363310313'));
    cart.add(const CartUpdateDeliveryPrice(35));
    await settle();

    expect(api.quoted.last['deliveryFee'], 35);

    cart.add(const CartCreateOrder(source: 'Admin'));
    await settle();

    expect(api.created.single['deliveryFee'], 35);
    await cart.close();
  });

  test('ноль — это «везём бесплатно», а не «цену не ставили»', () async {
    final cart = makeBloc();
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    cart.add(const CartUpdateOrderType(OrderType.delivery));
    cart.add(const CartUpdateDeliveryAddress('Горогly 143'));
    cart.add(const CartUpdateDeliveryPrice(0));
    await settle();

    cart.add(const CartCreateOrder(source: 'Admin'));
    await settle();

    expect(api.created.single['deliveryFee'], 0);
    await cart.close();
  });

  test('заказ «с собой» цену поездки забывает', () async {
    // Иначе набранная для доставки цифра поджидала бы её возвращения молча.
    final cart = makeBloc();
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    cart.add(const CartUpdateOrderType(OrderType.delivery));
    cart.add(const CartUpdateDeliveryPrice(35));
    await settle();

    cart.add(const CartUpdateOrderType(OrderType.takeaway));
    await settle();

    expect(cart.state.deliveryPrice, isNull);
    expect(api.quoted.last.containsKey('deliveryFee'), isFalse);
    await cart.close();
  });

  test('а поставленная цена и есть то, что на кнопке', () async {
    final cart = makeBloc();
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    cart.add(const CartUpdateOrderType(OrderType.delivery));
    cart.add(const CartUpdateDeliveryPrice(35));
    await settle();

    // 28 за блюдо и 35 за поездку: цифра кассира важнее ответа бокса, пока
    // она стоит в поле.
    expect(cart.state.totalAmount, 63);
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

  const region = DeliveryRegion(id: 7, name: 'Нур, школа 6', fee: 25.5);

  test('район уходит с заказом и с квотой, а своя цена — нет', () async {
    final cart = makeBloc();
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    cart.add(const CartUpdateOrderType(OrderType.delivery));
    cart.add(const CartUpdateDeliveryAddress('Горогly 143'));
    cart.add(const CartUpdateDeliveryPrice(5));
    cart.add(const CartUpdateDeliveryRegion(region));
    await settle();

    expect(api.quoted.last['deliveryRegionId'], 7);
    expect(api.quoted.last.containsKey('deliveryFee'), isFalse);

    // Служба без номера гостя заказ не берёт — и касса его не шлёт.
    cart.add(const CartUpdateCustomerPhone('6331'));
    cart.add(const CartCreateOrder(source: 'Admin'));
    await settle();
    expect(cart.state.isValid, isFalse);
    expect(cart.state.orderError, contains('phone'));
    expect(api.created, isEmpty);

    cart.add(const CartUpdateCustomerPhone('+99363310313'));
    cart.add(const CartCreateOrder(source: 'Admin'));
    await settle();
    expect(api.created.single['deliveryRegionId'], 7);
    expect(api.created.single.containsKey('deliveryFee'), isFalse);
    // Следующий заказ района не наследует.
    expect(cart.state.deliveryRegion, isNull);
    await cart.close();
  });

  test('заказ «с собой» район забывает', () async {
    final cart = makeBloc();
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    cart.add(const CartUpdateOrderType(OrderType.delivery));
    cart.add(const CartUpdateDeliveryRegion(region));
    cart.add(const CartUpdateOrderType(OrderType.takeaway));
    await settle();

    expect(cart.state.deliveryRegion, isNull);
    expect(api.quoted.last.containsKey('deliveryRegionId'), isFalse);
    await cart.close();
  });
}
