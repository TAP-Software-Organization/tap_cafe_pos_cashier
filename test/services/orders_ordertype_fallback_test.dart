import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/services/auth_service.dart';
import 'package:tap_console/services/orders_api_service.dart';

/// A backend without the orderType filter refuses the whole request — its
/// validation rejects parameters it does not know — so the delivery and
/// takeaway lists returned 400 against an older server and the cards did
/// nothing at all.
class _FakeAuth extends AuthService {
  _FakeAuth(this.dio) : super.forTesting();

  final Dio dio;

  @override
  String? get accessToken => 'token';

  @override
  Dio get authenticatedDio => dio;
}

/// Answers like a server that has never heard of orderType.
Dio _oldServer(
  List<Map<String, dynamic>> orders, {
  required List<String> seen,
}) {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        seen.add(options.uri.query);
        if (options.queryParameters.containsKey('orderType')) {
          handler.reject(
            DioException(
              requestOptions: options,
              response: Response(
                requestOptions: options,
                statusCode: 400,
                data: {
                  'message': ['property orderType should not exist'],
                  'error': 'Bad Request',
                  'statusCode': 400,
                },
              ),
              type: DioExceptionType.badResponse,
            ),
          );
          return;
        }
        handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: {
              'items': orders,
              'total': orders.length,
              'page': 1,
              'limit': 25,
              'totalPages': 1,
            },
          ),
        );
      },
    ),
  );
  return dio;
}

Map<String, dynamic> _order(String id, String type) => {
  'id': id,
  'orderNumber': 1,
  'orderType': type,
  'orderStatus': 'OPEN',
  'total': '10.00',
  'items': <Map<String, dynamic>>[],
};

void main() {
  test(
    'falls back to filtering here when the server refuses the parameter',
    () async {
      final seen = <String>[];
      final service = OrdersApiService(
        authService: _FakeAuth(
          _oldServer([
            _order('a', 'DELIVERY'),
            _order('b', 'DINE_IN'),
            _order('c', 'DELIVERY'),
          ], seen: seen),
        ),
      );

      final page = await service.fetchOrders(orderType: 'DELIVERY');

      expect(page.items.map((o) => o.id), ['a', 'c']);
      expect(page.total, 2);
      expect(seen.where((q) => q.contains('orderType')), hasLength(1));
      expect(seen.where((q) => !q.contains('orderType')), hasLength(1));
    },
  );

  test('does not promise pages the second request cannot deliver', () async {
    final service = OrdersApiService(
      authService: _FakeAuth(
        _oldServer([_order('a', 'TAKEAWAY')], seen: <String>[]),
      ),
    );

    final page = await service.fetchOrders(orderType: 'TAKEAWAY');

    expect(page.totalPages, 1);
  });

  test('an empty result is empty, not an error', () async {
    final service = OrdersApiService(
      authService: _FakeAuth(
        _oldServer([_order('a', 'DINE_IN')], seen: <String>[]),
      ),
    );

    final page = await service.fetchOrders(orderType: 'DELIVERY');

    expect(page.items, isEmpty);
    expect(page.total, 0);
  });

  test('a 400 about something else still fails', () async {
    // The fallback is for one specific refusal; hiding every 400 behind a
    // second request would turn real errors into silently wrong lists.
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.reject(
          DioException(
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 400,
              data: {'message': 'limit must not be greater than 100'},
            ),
            type: DioExceptionType.badResponse,
          ),
        ),
      ),
    );

    final service = OrdersApiService(authService: _FakeAuth(dio));

    expect(
      () => service.fetchOrders(orderType: 'DELIVERY'),
      throwsA(isA<Exception>()),
    );
  });
}
