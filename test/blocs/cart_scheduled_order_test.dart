import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/l10n/app_localizations_ru.dart';
import 'package:tap_console/screens/quick_order_screen.dart';
import 'package:flutter/material.dart' show TimeOfDay;

/// Заказ ко времени (6 дек 2026): касса шлёт scheduledFor, бокс держит заказ
/// до получаса перед этим временем.
///
/// (Общие заготовки взяты из cart_create_delivery_test.dart.)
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

  test('доставка ко времени уходит со scheduledFor в UTC', () async {
    final cart = makeBloc();
    final when = DateTime(2026, 12, 6, 18, 30);
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    cart.add(const CartUpdateOrderType(OrderType.delivery));
    cart.add(const CartUpdateDeliveryAddress('Горогly 143'));
    cart.add(const CartUpdateCustomerPhone('+99363310313'));
    cart.add(CartUpdateScheduledFor(when));
    await settle();

    cart.add(const CartCreateOrder(source: 'Admin'));
    await settle();

    expect(api.created.single['scheduledFor'], when.toUtc().toIso8601String());
    // Корзина очищена — следующий заказ снова «как можно скорее».
    expect(cart.state.scheduledFor, isNull);
    await cart.close();
  });

  test('«как можно скорее» — поля в запросе нет', () async {
    final cart = makeBloc();
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    cart.add(const CartUpdateOrderType(OrderType.takeaway));
    cart.add(CartUpdateScheduledFor(DateTime(2026, 12, 6, 18, 30)));
    cart.add(const CartUpdateScheduledFor(null));
    await settle();

    cart.add(const CartCreateOrder(source: 'Admin'));
    await settle();

    expect(api.created.single.containsKey('scheduledFor'), isFalse);
    await cart.close();
  });

  test('стол тоже может попросить «приготовить к»', () async {
    final cart = makeBloc();
    final when = DateTime(2026, 12, 6, 19, 0);
    cart.add(CartAddProduct(product: _product(_latteUuid, 'Латте', 28)));
    cart.add(const CartUpdateTableNumber('4', tableId: 'table-4'));
    cart.add(CartUpdateScheduledFor(when));
    await settle();

    cart.add(const CartCreateOrder(source: 'Admin'));
    await settle();

    expect(api.created.single['orderType'], 'DINE_IN');
    expect(api.created.single['scheduledFor'], when.toUtc().toIso8601String());
    await cart.close();
  });

  test('час, который сегодня прошёл, — это завтра', () {
    final now = DateTime(2026, 12, 6, 20, 0);
    expect(
      ScheduledForField.nextAt(const TimeOfDay(hour: 21, minute: 15), now),
      DateTime(2026, 12, 6, 21, 15),
    );
    expect(
      ScheduledForField.nextAt(const TimeOfDay(hour: 9, minute: 0), now),
      DateTime(2026, 12, 7, 9, 0),
    );
  });

  test('подпись: «к 18:30», для другого дня — с датой', () {
    final l10n = AppLocalizationsRu();
    final now = DateTime(2026, 12, 6, 12, 0);
    expect(scheduledLabel(l10n, DateTime(2026, 12, 6, 18, 30), now), 'к 18:30');
    expect(
      scheduledLabel(l10n, DateTime(2026, 12, 7, 9, 5), now),
      'к 09:05 07.12',
    );
  });

  test('заказ из бокса несёт время, старый бокс — нет', () {
    final withTime = PosOrder.fromJson({
      'id': 'o1',
      'orderNumber': 1,
      'orderType': 'DELIVERY',
      'orderStatus': 'OPEN',
      'scheduledFor': '2026-12-06T13:30:00.000Z',
      'items': <dynamic>[],
    });
    expect(withTime.scheduledFor, DateTime.utc(2026, 12, 6, 13, 30).toLocal());
    final old = PosOrder.fromJson({
      'id': 'o2',
      'orderNumber': 2,
      'orderType': 'DELIVERY',
      'orderStatus': 'OPEN',
      'items': <dynamic>[],
    });
    expect(old.scheduledFor, isNull);
  });
}
