import 'package:tap_console/models/paginated_orders.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// A server that hands back nothing, so the reconciling fetch after an event
/// has something to answer with.
class _StubOrders extends OrdersApiService {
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
    items: const [],
    total: 0,
    page: page,
    limit: limit,
    totalPages: 1,
  );
}

/// The banner says an order arrived; tapping it has to lead somewhere. What
/// the provider carries is where: which list the order lives in, and which
/// card in that list is the one.
void main() {
  // The handler plays an alert sound, which needs the binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, dynamic> event(Map<String, dynamic> order) => {
    'type': 'NEW_ORDER_PENDING',
    'order': order,
  };

  Future<OrderProvider> announced(Map<String, dynamic> order) async {
    final provider = OrderProvider(ordersApiService: _StubOrders());
    // The first load is what makes later arrivals "new" — without it every
    // order on the first page would announce itself.
    provider.markLoadedForTest();
    await provider.handleEventForTest(event(order));
    return provider;
  }

  test('an order at a table leads to that table', () async {
    final provider = await announced({
      'id': 'o1',
      'orderNumber': 24,
      'orderType': 'DINE_IN',
      'orderStatus': 'PENDING',
      'tableId': 't1',
      'table': {'id': 't1', 'name': 'Table 5'},
      'total': '10',
      'items': <Map<String, dynamic>>[],
    });

    expect(provider.newOrderTarget.id, 'o1');
    expect(provider.newOrderTarget.tableId, 't1');
    expect(provider.newOrderTarget.orderType, 'DINE_IN');
  });

  test('an order that sits at no table leads to its own pile', () async {
    final provider = await announced({
      'id': 'o2',
      'orderNumber': 25,
      'orderType': 'DELIVERY',
      'orderStatus': 'PENDING',
      'tableId': null,
      'table': null,
      'total': '10',
      'items': <Map<String, dynamic>>[],
    });

    expect(provider.newOrderTarget.tableId, isNull);
    expect(provider.newOrderTarget.orderType, 'DELIVERY');
  });

  test('asking for an order raises a request the screen can see', () {
    final provider = OrderProvider(ordersApiService: _StubOrders());
    final before = provider.focusSeq;

    provider.focusOrder(orderId: 'o1', tableId: 't1', orderType: 'DINE_IN');

    expect(provider.focusOrderId, 'o1');
    expect(provider.focusTableId, 't1');
    expect(provider.focusSeq, before + 1);
  });

  test('the same order asked for twice is two requests', () {
    final provider = OrderProvider(ordersApiService: _StubOrders());

    provider.focusOrder(orderId: 'o1');
    final first = provider.focusSeq;
    provider.focusOrder(orderId: 'o1');

    // Otherwise a second tap on a banner for the same order would do nothing.
    expect(provider.focusSeq, first + 1);
  });
}
