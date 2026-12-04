import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/models/paginated_orders.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/services/orders_api_service.dart';

/// An order that turns up has to announce itself whoever made it — the guest
/// tablet, a waiter, this till, or a system outside the building. Only the
/// guest path sends NEW_ORDER_PENDING; everything created through the API
/// arrives as a plain ORDER_UPDATED, which is indistinguishable from a status
/// moving along. The id is what tells them apart.
class _StubOrders extends OrdersApiService {
  _StubOrders();

  List<PosOrder> page = const [];

  @override
  Future<PaginatedOrders> fetchOrders({
    int page = 1,
    int limit = 25,
    String? status,
    String? tableId,
    String? search,
    String? orderType,
    DateTime? dateFrom,
    DateTime? dateTo,
    bool settledToday = false,
  }) async => PaginatedOrders(
    items: this.page,
    total: this.page.length,
    page: page,
    limit: limit,
    totalPages: 1,
  );
}

PosOrder _order(String id, int number) => PosOrder.fromJson({
  'id': id,
  'orderNumber': number,
  'orderType': 'DINE_IN',
  'orderStatus': 'OPEN',
  'total': '10.00',
  'items': <Map<String, dynamic>>[],
});

Map<String, dynamic> _event(
  String type,
  String id,
  int number, {
  String? table,
}) => {
  'type': type,
  'order': {
    'id': id,
    'orderNumber': number,
    'orderType': 'DINE_IN',
    'orderStatus': 'OPEN',
    'total': '10.00',
    'items': <Map<String, dynamic>>[],
    if (table != null) 'table': {'name': table},
  },
};

void main() {
  // The handler plays an alert sound, which needs the binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  late _StubOrders api;
  late OrderProvider provider;

  setUp(() async {
    api = _StubOrders()..page = [_order('known', 1)];
    provider = OrderProvider(ordersApiService: api);
    await provider.fetchOrders();
  });

  test('announces an order it has not seen, whatever the event says', () async {
    await provider.handleEventForTest(
      _event('ORDER_UPDATED', 'fresh', 42, table: 'Table 3'),
    );

    expect(provider.newOrderNumber, '42');
    expect(provider.newOrderWhere, 'Table 3');
  });

  test('says nothing about an order it already has', () async {
    await provider.handleEventForTest(_event('ORDER_UPDATED', 'known', 1));

    expect(provider.newOrderNumber, isNull);
  });

  test('announces an order only once', () async {
    await provider.handleEventForTest(_event('ORDER_UPDATED', 'fresh', 42));
    provider.consumeNewOrder();

    await provider.handleEventForTest(_event('ORDER_UPDATED', 'fresh', 42));

    expect(provider.newOrderNumber, isNull);
  });

  test('stays quiet about an order this till just opened', () async {
    provider.markSeen('made-here');

    await provider.handleEventForTest(_event('ORDER_UPDATED', 'made-here', 7));

    expect(provider.newOrderNumber, isNull);
  });

  test('falls back to the order type when there is no table', () async {
    await provider.handleEventForTest(_event('NEW_ORDER_PENDING', 'fresh', 9));

    expect(provider.newOrderWhere, 'DINE_IN');
  });

  test('counts each arrival, so two orders are two announcements', () async {
    await provider.handleEventForTest(_event('ORDER_UPDATED', 'a', 1));
    final first = provider.newOrderSeq;
    provider.consumeNewOrder();

    await provider.handleEventForTest(_event('ORDER_UPDATED', 'b', 2));

    expect(provider.newOrderSeq, greaterThan(first));
    expect(provider.newOrderNumber, '2');
  });

  test('says nothing before the first list has come back', () async {
    // Otherwise opening the console mid-shift announces every standing order.
    final fresh = OrderProvider(ordersApiService: _StubOrders());

    await fresh.handleEventForTest(_event('ORDER_UPDATED', 'x', 1));

    expect(fresh.newOrderNumber, isNull);
  });

  /// A cashier reading Russian was told a dish called "Cappuccino" had been
  /// refused. The event carries every language the order captured.
  group('the dish an event is about', () {
    Map<String, dynamic> refusal({String? ru}) => {
      'type': 'ORDER_ITEM_CANCEL_REQUESTED',
      'order': {
        'id': 'o9',
        'orderNumber': 9,
        'orderType': 'DINE_IN',
        'orderStatus': 'OPEN',
        'total': '10.00',
        'items': <Map<String, dynamic>>[],
        'changedItemName': 'Cappuccino',
        'changedItemNameRu': ru,
        'changedItemNameTm': 'Kapuçino',
      },
    };

    test('is named in the language the console is set to', () async {
      LanguageProvider.instance.setLanguage('ru');
      final fresh = OrderProvider(ordersApiService: _StubOrders());

      await fresh.handleEventForTest(refusal(ru: 'Капучино'));

      expect(fresh.staffEventDish, 'Капучино');
    });

    test(
      'falls back to the English name when that language is missing',
      () async {
        LanguageProvider.instance.setLanguage('ru');
        final fresh = OrderProvider(ordersApiService: _StubOrders());

        await fresh.handleEventForTest(refusal());

        expect(fresh.staffEventDish, 'Cappuccino');
      },
    );
  });
}
