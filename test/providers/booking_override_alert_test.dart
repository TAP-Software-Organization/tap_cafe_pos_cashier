import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/models/paginated_orders.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/services/orders_api_service.dart';

/// A waiter may seat guests at a table a booking is holding — they are in the
/// room and can see whether these guests will be gone in time. What they
/// cannot do is keep it to themselves: the desk owns the booking and hears the
/// moment it happens.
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
  }) async => const PaginatedOrders(
    items: <PosOrder>[],
    total: 0,
    page: 1,
    limit: 25,
    totalPages: 1,
  );
}

void main() {
  // The handler plays an alert sound, which needs the binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  late OrderProvider provider;

  setUp(() async {
    provider = OrderProvider(ordersApiService: _StubOrders());
    await provider.fetchOrders();
  });

  Map<String, dynamic> event({String? by, int? orderNumber}) => {
    'type': 'TABLE_BOOKING_OVERRIDDEN',
    'hold': {
      'tableName': 'VIP 1',
      'customerName': 'Марал',
      'reservedFor': '2026-09-10T15:00:00.000Z',
      if (by != null) 'by': by,
      if (orderNumber != null) 'orderNumber': orderNumber,
    },
  };

  test('carries the table, the guest and the hour to the desk', () async {
    await provider.handleEventForTest(
      event(by: 'Waiter One', orderNumber: 214),
    );

    final override = provider.bookingOverride;
    expect(override, isNotNull);
    expect(override!.tableName, 'VIP 1');
    expect(override.customerName, 'Марал');
    expect(override.by, 'Waiter One');
    expect(override.orderNumber, 214);
    // Local time, because the banner prints a clock a room reads.
    expect(override.reservedFor.isUtc, isFalse);
  });

  test('is shown once and then gone', () async {
    await provider.handleEventForTest(event());
    expect(provider.bookingOverride, isNotNull);

    provider.consumeBookingOverride();

    expect(provider.bookingOverride, isNull);
  });

  test('an event with no hour behind it announces nothing', () async {
    await provider.handleEventForTest({
      'type': 'TABLE_BOOKING_OVERRIDDEN',
      'hold': {'tableName': 'VIP 1'},
    });

    // Half an announcement on a wall panel is worse than none: nobody can act
    // on "a table was taken" without knowing which booking.
    expect(provider.bookingOverride, isNull);
  });

  test('leaves other events alone', () async {
    await provider.handleEventForTest({'type': 'TABLE_CALL_CREATED'});

    expect(provider.bookingOverride, isNull);
  });
}
