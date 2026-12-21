import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/services/auth_service.dart';
import 'package:tap_console/services/stock_api_service.dart';

/// Фильтры истории склада (Расул, 18 дек 2026): «добавим фильтры чтобы можно
/// было смотреть приходы/инвертеризации по времени, по постовщикам».
///
/// Отбор делает коробка, а не касса: иначе «за ноябрь» означало бы «за
/// ноябрь из последних пятидесяти строк». Поэтому проверяется, что ушло в
/// запросе — и что бокс постарше, который этих параметров не знает, экран не
/// ломает.
class _FakeAuth extends AuthService {
  _FakeAuth(this.dio) : super.forTesting();

  final Dio dio;

  @override
  String? get accessToken => 'token';

  @override
  Dio get authenticatedDio => dio;
}

/// Коробка, которая запоминает вопросы и отвечает, как ей велели.
Dio _box({
  required List<Map<String, dynamic>> seen,
  Object? body,
  int Function(int call)? statusOf,
}) {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        seen.add({
          'path': options.path,
          ...options.queryParameters.map((k, v) => MapEntry(k, v)),
        });
        final status = statusOf?.call(seen.length) ?? 200;
        final response = Response<dynamic>(
          requestOptions: options,
          statusCode: status,
          data: status >= 400
              ? {
                  'message': ['property supplierId should not exist'],
                }
              : (body ?? <dynamic>[]),
        );
        if (status >= 400) {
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

void main() {
  test(
    'приходы: поставщик, склад, период и страница уходят в коробку',
    () async {
      final seen = <Map<String, dynamic>>[];
      final api = StockApiService(authService: _FakeAuth(_box(seen: seen)));

      await api.invoices(
        supplierId: 's-bread',
        storagePlaceId: 'pl-kitchen',
        from: DateTime.utc(2026, 11, 1, 7),
        take: 50,
        skip: 50,
      );

      final q = seen.single;
      expect(q['path'], '/stock/invoices');
      expect(q['supplierId'], 's-bread');
      expect(q['storagePlaceId'], 'pl-kitchen');
      // Время всегда в UTC: коробка и касса живут в разных часах.
      expect(q['from'], '2026-11-01T07:00:00.000Z');
      expect(q['take'], 50);
      expect(q['skip'], 50);
    },
  );

  test('инвентаризации: склад и период уходят в коробку', () async {
    final seen = <Map<String, dynamic>>[];
    final api = StockApiService(authService: _FakeAuth(_box(seen: seen)));

    await api.counts(
      storagePlaceId: 'pl-bar',
      from: DateTime.utc(2026, 10, 1, 7),
      take: 50,
    );

    final q = seen.single;
    expect(q['path'], '/stock/counts');
    expect(q['storagePlaceId'], 'pl-bar');
    expect(q['from'], '2026-10-01T07:00:00.000Z');
  });

  test('списания: причина уходит отдельно от самой причины движения', () async {
    final seen = <Map<String, dynamic>>[];
    final api = StockApiService(
      authService: _FakeAuth(_box(seen: seen, body: {'total': 0, 'rows': []})),
    );

    await api.movements(wasteReason: 'SPOILED', take: 50);

    expect(seen.single['wasteReason'], 'SPOILED');
  });

  test(
    'бокс постарше фильтров не знает — список приходит целиком, а не ошибкой',
    () async {
      final seen = <Map<String, dynamic>>[];
      // Первый вопрос, с фильтрами, бокс отвергает; второй — без них.
      final api = StockApiService(
        authService: _FakeAuth(
          _box(seen: seen, statusOf: (call) => call == 1 ? 400 : 200),
        ),
      );

      final rows = await api.invoices(supplierId: 's-bread', take: 50);

      expect(rows, isEmpty);
      expect(seen, hasLength(2));
      expect(seen.last.containsKey('supplierId'), isFalse);
      expect(seen.last.containsKey('take'), isFalse);
      // По этому флагу экран говорит «обновите бокс».
      expect(api.filtersUnsupported, isTrue);
    },
  );

  test('ошибку, которая не про фильтры, касса не прячет', () async {
    final seen = <Map<String, dynamic>>[];
    final api = StockApiService(
      authService: _FakeAuth(_box(seen: seen, statusOf: (_) => 500)),
    );

    await expectLater(
      api.invoices(from: DateTime.utc(2026, 12, 1)),
      throwsA(isA<Exception>()),
    );
    expect(seen, hasLength(1));
    expect(api.filtersUnsupported, isFalse);
  });
}
