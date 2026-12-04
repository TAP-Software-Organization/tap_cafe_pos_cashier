import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/models/paginated_orders.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/services/auth_service.dart';
import 'package:tap_console/services/orders_api_service.dart';

/// The call behind the counter's "handed over" button.
class _FakeAuth extends AuthService {
  _FakeAuth(this.dio) : super.forTesting();

  final Dio dio;

  @override
  String? get accessToken => 'token';

  @override
  Dio get authenticatedDio => dio;
}

/// Records what was asked of it and answers how the test says to.
Dio _server({required List<String> seen, int statusCode = 201, Object? body}) {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        seen.add('${options.method} ${options.path}');
        final response = Response<dynamic>(
          requestOptions: options,
          statusCode: statusCode,
          data: body ?? <String, dynamic>{},
        );
        if (statusCode >= 400) {
          handler.reject(
            DioException(
              requestOptions: options,
              response: response,
              type: DioExceptionType.badResponse,
            ),
          );
          return;
        }
        handler.resolve(response);
      },
    ),
  );
  return dio;
}

/// Answers a refresh, and remembers the handovers it was told about.
class _StubOrdersApi implements OrdersApiService {
  final List<String> handedOver = [];
  final List<String> accepted = [];
  int fetches = 0;

  @override
  Future<void> acceptOrder({required String orderId}) async {
    accepted.add(orderId);
  }

  @override
  Future<void> markOrderServed({required String orderId}) async {
    handedOver.add(orderId);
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
  }) async {
    fetches += 1;
    return PaginatedOrders(
      items: [
        PosOrder.fromJson({
          'id': 'o1',
          'orderNumber': 1,
          'orderType': 'TAKEAWAY',
          'orderStatus': 'CLOSED',
          'servedAt': '2026-10-09T12:00:00.000Z',
          'total': '24.00',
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
  test('the handover goes to the order it was pressed on', () async {
    final seen = <String>[];
    final api = OrdersApiService(authService: _FakeAuth(_server(seen: seen)));

    await api.markOrderServed(orderId: 'o-42');

    expect(seen, ['POST /orders/o-42/served']);
  });

  test('a server that refuses says why, in its own words', () async {
    final api = OrdersApiService(
      authService: _FakeAuth(
        _server(
          seen: <String>[],
          statusCode: 400,
          body: {'message': 'This order is not out for serving'},
        ),
      ),
    );

    await expectLater(
      api.markOrderServed(orderId: 'o-42'),
      throwsA(
        predicate(
          (e) => e.toString().contains('This order is not out for serving'),
        ),
      ),
    );
  });

  /// The card reads the handover off the order, so the list has to be read
  /// back afterwards — otherwise the button stays as it was until something
  /// else happens to refresh it.
  test('the orders on screen are read back after a handover', () async {
    final api = _StubOrdersApi();
    final provider = OrderProvider(ordersApiService: api);

    await provider.markOrderServed('o1');

    expect(api.handedOver, ['o1']);
    expect(api.fetches, 1);
    expect(provider.orders.single.handedOver, isTrue);
  });

  /// The console could not answer an incoming order at all: the provider threw
  /// UnimplementedError and its only caller was a card nothing rendered. An
  /// order left unanswered is food the kitchen never sees.
  test('answering an order tells the server, then re-reads the list', () async {
    final api = _StubOrdersApi();
    final provider = OrderProvider(ordersApiService: api);

    await provider.acceptOrder('o1');

    expect(api.accepted, ['o1']);
    expect(api.fetches, 1);
  });
}
