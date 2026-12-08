import 'package:tap_console/models/paginated_orders.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers on a delay of the test's choosing, so a second request can overtake
/// the first — which is exactly how the bug showed up on the till.
class _SlowOrdersApi implements OrdersApiService {
  final List<String?> askedFor = [];
  final List<String?> askedForType = [];
  final List<String?> askedForStatus = [];
  final List<bool> askedForToday = [];
  final Map<String?, Duration> delays = {};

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
  }) async {
    askedFor.add(tableId);
    askedForType.add(orderType);
    askedForStatus.add(status);
    askedForToday.add(settledToday);
    await Future<void>.delayed(delays[tableId] ?? Duration.zero);
    return PaginatedOrders(
      items: [
        PosOrder.fromJson({
          'id': 'order-for-${tableId ?? 'all'}',
          'orderNumber': 1,
          'orderType': 'DINE_IN',
          'orderStatus': 'OPEN',
          'total': '10.00',
          'items': <Map<String, dynamic>>[],
        }),
      ],
      total: 1,
      page: page,
      limit: limit,
      totalPages: 1,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('opening a table asks the server once, for that table', () async {
    // It used to call setStatusFilter(null) and setTableFilter(id) back to
    // back, firing two requests.
    final api = _SlowOrdersApi();
    final provider = OrderProvider(ordersApiService: api);

    await provider.showTable('table-2');

    expect(api.askedFor, ['table-2']);
    expect(provider.orders.single.id, 'order-for-table-2');
  });

  test(
    'a table opens on live orders only, a date range asks history',
    () async {
      // 8 дек 2026: доделанные счета на столе кассиры путали с живыми.
      final api = _SlowOrdersApi();
      final provider = OrderProvider(ordersApiService: api);

      await provider.showTable('table-2', status: kOrdersLive);
      await provider.setDateRange(
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 8),
        changeStatus: true,
      );
      await provider.setDateRange(
        null,
        null,
        changeStatus: true,
        status: kOrdersLive,
      );

      expect(api.askedForStatus, [kOrdersLive, null, kOrdersLive]);
    },
  );

  test(
    'a slow answer for the table just left cannot overwrite the new one',
    () async {
      // The first of the two requests still carried the *previous* table's id,
      // and whichever answer landed last won — so the screen could say
      // "Table 2" over Table 1's bills.
      final api = _SlowOrdersApi()
        ..delays['table-1'] = const Duration(milliseconds: 80);
      final provider = OrderProvider(ordersApiService: api);

      final leaving = provider.showTable('table-1');
      final arriving = provider.showTable('table-2');
      await Future.wait([leaving, arriving]);

      expect(provider.orders.single.id, 'order-for-table-2');
    },
  );

  test('going back to the floor clears the table', () async {
    final api = _SlowOrdersApi();
    final provider = OrderProvider(ordersApiService: api);

    await provider.showTable('table-2');
    await provider.showTable(null);

    expect(api.askedFor, ['table-2', null]);
  });

  test(
    'opening a table drops the search and status left over from the last one',
    () async {
      final api = _SlowOrdersApi();
      final provider = OrderProvider(ordersApiService: api);

      await provider.setSearch('cappuccino');
      await provider.showTable('table-2');

      expect(provider.searchQuery, isNull);
      expect(provider.statusFilter, isNull);
    },
  );

  group('showing orders that sit on no table', () {
    test('asks the server for the type, and for no table', () async {
      final api = _SlowOrdersApi();
      final provider = OrderProvider(ordersApiService: api);

      await provider.showOrderType('DELIVERY');

      expect(api.askedForType.last, 'DELIVERY');
      expect(api.askedFor.last, isNull);
    });

    test(
      'drops the table filter, and the type filter drops on going back',
      () async {
        // The two are mutually exclusive: an order with a table is never one
        // without, and leaving both on would ask for orders that cannot exist.
        final api = _SlowOrdersApi();
        final provider = OrderProvider(ordersApiService: api);

        await provider.showTable('table-1');
        await provider.showOrderType('DELIVERY');
        expect(api.askedFor.last, isNull);

        await provider.showTable('table-2');
        expect(api.askedForType.last, isNull);
        expect(api.askedFor.last, 'table-2');
      },
    );

    test(
      'the delivery pile can open on the live ones in one request',
      () async {
        // It used to open on everything ever delivered or cancelled.
        final api = _SlowOrdersApi();
        final provider = OrderProvider(ordersApiService: api);

        await provider.setSearch('kebab');
        await provider.showOrderType('DELIVERY', status: kOrdersLive);

        expect(api.askedForStatus, hasLength(2));
        expect(api.askedForStatus.last, kOrdersLive);
        expect(api.askedForType.last, 'DELIVERY');
        expect(provider.statusFilter, kOrdersLive);
        expect(provider.searchQuery, isNull);
      },
    );

    test('смена фильтра убирает заказы прошлого вопроса сразу', () async {
      // Экран рисует ожидание, только пока список пуст: иначе он моргал бы
      // спиннером на каждом обновлении по сокету. Поэтому строки прошлого
      // фильтра оставались на экране до ответа — откроешь стол после
      // доставок, и мгновение видно ту доставку, а следом «заказов нет».
      final api = _SlowOrdersApi();
      api.delays['table-9'] = const Duration(milliseconds: 80);
      final provider = OrderProvider(ordersApiService: api);

      await provider.showOrderType('DELIVERY');
      expect(provider.orders, isNotEmpty);

      final opening = provider.showTable('table-9');
      // Пока ответ в пути, показывать нечего — и это правильный ответ.
      expect(provider.orders, isEmpty);
      expect(provider.isLoading, isTrue);

      await opening;
      expect(provider.orders.single.id, 'order-for-table-9');
    });

    test('обновление тем же фильтром список не гасит', () async {
      // Иначе каждое событие по сокету стирало бы экран на время запроса.
      final api = _SlowOrdersApi();
      api.delays['table-9'] = const Duration(milliseconds: 80);
      final provider = OrderProvider(ordersApiService: api);
      await provider.showTable('table-9');

      final again = provider.refreshOrders();
      expect(provider.orders, isNotEmpty);

      await again;
    });
  });

  /// Экран стола и списки по типу — про сегодня; «Все заказы» — про всю
  /// историю. Разница ровно в одном флаге, и он едет на коробку, которая
  /// считает начало дня по часам филиала.
  group('сегодняшние на экранах, вся история — в «Все заказы»', () {
    test(
      'стол и список по типу просят только сегодняшние доделанные',
      () async {
        final api = _SlowOrdersApi();
        final provider = OrderProvider(ordersApiService: api);

        await provider.showTable('table-2');
        await provider.showOrderType('DELIVERY');

        expect(api.askedForToday, [true, true]);
      },
    );

    test('«Все заказы» просит всё', () async {
      final api = _SlowOrdersApi();
      final provider = OrderProvider(ordersApiService: api);

      await provider.showTable(null, settledToday: false);

      expect(api.askedForToday.last, isFalse);
    });

    test(
      'страница и поиск внутри «Все заказы» остаются про всю историю',
      () async {
        // Иначе кассир, открывший старый счёт и набравший его номер, увидел
        // бы пустой список.
        final api = _SlowOrdersApi();
        final provider = OrderProvider(ordersApiService: api);

        await provider.showTable(null, settledToday: false);
        await provider.setSearch('41');
        await provider.setDateRange(
          DateTime(2026, 10, 1),
          DateTime(2026, 10, 31),
        );

        expect(api.askedForToday, everyElement(isFalse));
      },
    );
  });
}
