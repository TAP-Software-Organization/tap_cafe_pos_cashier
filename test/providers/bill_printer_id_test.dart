import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/paginated_orders.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/services/orders_api_service.dart';

/// Счёт уходит на бокс с принтером этой кассы, если он выбран.
class _BillApi implements OrdersApiService {
  final List<String?> printerIds = [];

  @override
  Future<void> requestBill({
    required String orderId,
    List<({String itemId, int quantity})>? lines,
    String? printerId,
  }) async {
    printerIds.add(printerId);
  }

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

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('выбранный принтер кассы уходит со счётом', () async {
    final api = _BillApi();
    final provider = OrderProvider(
      ordersApiService: api,
      billPrinterId: () async => 'p2',
    );
    await provider.requestBill('o1');
    expect(api.printerIds, ['p2']);
  });

  test('без выбора — без printerId, как раньше', () async {
    final api = _BillApi();
    final provider = OrderProvider(
      ordersApiService: api,
      billPrinterId: () async => null,
    );
    await provider.requestBill(
      'o1',
      lines: const [(itemId: 'i1', quantity: 1)],
    );
    expect(api.printerIds, [null]);
  });
}
