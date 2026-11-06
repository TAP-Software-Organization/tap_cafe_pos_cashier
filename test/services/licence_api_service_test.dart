import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/services/auth_service.dart';
import 'package:tap_console/services/licence_api_service.dart';
import 'package:tap_console/services/orders_api_service.dart';

class _FakeAuth extends AuthService {
  _FakeAuth(this.dio, {this.token = 'token'}) : super.forTesting();

  final Dio dio;
  final String? token;

  @override
  String? get accessToken => token;

  @override
  Dio get authenticatedDio => dio;
}

/// Answers every request the same way, as a box would.
Dio _box({int statusCode = 200, Object? body, void Function()? onRequest}) {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        onRequest?.call();
        final response = Response<dynamic>(
          requestOptions: options,
          statusCode: statusCode,
          data: body,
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

void main() {
  group('asking a box about its licence', () {
    test('reads what the box says', () async {
      final api = LicenceApiService(
        authService: _FakeAuth(
          _box(
            body: {
              'state': 'GRACE',
              'daysLeft': 4,
              'validUntil': '2027-02-01T00:00:00.000Z',
            },
          ),
        ),
      );

      final status = await api.fetchStatus();

      expect(status?.state, 'GRACE');
      expect(status?.daysLeft, 4);
      expect(status?.validUntil, DateTime.utc(2027, 2, 1));
    });

    test(
      'a box with no licence yet has empty fields, and that is fine',
      () async {
        final api = LicenceApiService(
          authService: _FakeAuth(
            _box(body: {'state': 'NONE', 'daysLeft': null, 'validUntil': null}),
          ),
        );

        final status = await api.fetchStatus();

        expect(status?.state, 'NONE');
        expect(status?.daysLeft, isNull);
      },
    );

    test('an older box with no such route is no error', () async {
      final api = LicenceApiService(
        authService: _FakeAuth(
          _box(statusCode: 404, body: {'statusCode': 404}),
        ),
      );

      expect(await api.fetchStatus(), isNull);
    });

    test('a box answering 500 is no error either', () async {
      final api = LicenceApiService(
        authService: _FakeAuth(_box(statusCode: 500)),
      );

      expect(await api.fetchStatus(), isNull);
    });

    test('nobody signed in means nothing to ask', () async {
      var asked = false;
      final api = LicenceApiService(
        authService: _FakeAuth(
          _box(onRequest: () => asked = true),
          token: null,
        ),
      );

      expect(await api.fetchStatus(), isNull);
      expect(asked, isFalse);
    });
  });

  group('handing a licence to the box', () {
    test('sends what it was given', () async {
      Object? sent;
      final dio = _box(body: {'state': 'OK'});
      dio.interceptors.insert(
        0,
        InterceptorsWrapper(
          onRequest: (options, handler) {
            sent = options.data;
            handler.next(options);
          },
        ),
      );

      await LicenceApiService(
        authService: _FakeAuth(dio),
      ).importLicence(payload: 'p', signature: 's');

      expect(sent, {'payload': 'p', 'signature': 's'});
    });

    test('passes on the box\'s reason for refusing', () async {
      final api = LicenceApiService(
        authService: _FakeAuth(
          _box(statusCode: 409, body: {'code': 'LICENCE_SHORTER'}),
        ),
      );

      await expectLater(
        api.importLicence(payload: 'p', signature: 's'),
        throwsA(
          isA<LicenceImportRefused>().having(
            (e) => e.code,
            'code',
            'LICENCE_SHORTER',
          ),
        ),
      );
    });

    test('an older box refuses with no code at all', () async {
      final api = LicenceApiService(
        authService: _FakeAuth(_box(statusCode: 404, body: 'Not Found')),
      );

      await expectLater(
        api.importLicence(payload: 'p', signature: 's'),
        throwsA(
          isA<LicenceImportRefused>().having((e) => e.code, 'code', null),
        ),
      );
    });
  });

  group('a new order the box refuses', () {
    test('comes back as the licence refusal, not the box\'s English', () async {
      final api = OrdersApiService(
        authService: _FakeAuth(
          _box(
            statusCode: 403,
            body: {
              'statusCode': 403,
              'code': 'LICENCE_EXPIRED',
              'message': 'New orders are closed',
            },
          ),
        ),
      );

      await expectLater(
        api.createOrder({'items': []}),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'text',
            'Exception: $licenceExpiredCode',
          ),
        ),
      );
    });

    test('any other refusal keeps the box\'s own words', () async {
      final api = OrdersApiService(
        authService: _FakeAuth(
          _box(statusCode: 400, body: {'message': 'No open shift'}),
        ),
      );

      await expectLater(
        api.createOrder({'items': []}),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'text',
            'Exception: No open shift',
          ),
        ),
      );
    });
  });
}
