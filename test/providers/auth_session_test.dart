import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/services/auth_service.dart';

/// A saved session is thrown away only when the server says it is no good.
///
/// It used to go on any failure at all, connection errors included — so a
/// console pointed at an address that had moved lost its login as well as its
/// connection, and the cashier typed a PIN again for a problem that had
/// nothing to do with the PIN.
class _FakeAuth extends AuthService {
  _FakeAuth({this.token = 'saved-token', this.refresh = 'saved-refresh'})
    : super.forTesting();

  String? token;
  String? refresh;
  Object? failWith;
  int cleared = 0;
  int fetches = 0;

  @override
  String? get accessToken => token;

  @override
  String? get refreshToken => refresh;

  @override
  Future<void> restoreSession() async {}

  @override
  Future<AuthUser> fetchCurrentUser() async {
    fetches++;
    if (failWith != null) throw failWith!;
    return const AuthUser(
      id: 'u1',
      phone: '+99312000001',
      username: 'Cashier',
      roleId: 'r1',
      roleName: 'CASHIER',
      branchId: 'b1',
      mustChangePin: false,
      permissions: [],
    );
  }

  /// What the server answers a login attempt with.
  Object? loginFailure;

  @override
  Future<AuthUser> passwordLogin({
    required String phone,
    required String password,
  }) async => throw loginFailure!;

  @override
  Future<AuthUser> pinLogin({
    required String phone,
    required String pin,
  }) async => throw loginFailure!;

  @override
  Future<void> clearSession() async {
    cleared++;
    token = null;
    refresh = null;
  }
}

DioException _network() => DioException(
  requestOptions: RequestOptions(path: '/auth/me'),
  type: DioExceptionType.connectionError,
  message: 'Connection refused',
);

DioException _status(int code) => DioException(
  requestOptions: RequestOptions(path: '/auth/me'),
  response: Response(
    requestOptions: RequestOptions(path: '/auth/me'),
    statusCode: code,
  ),
);

void main() {
  group('restoring a session', () {
    test('keeps the login when the server cannot be reached', () async {
      // The address moved, or the machine is off. Neither says the saved
      // credentials are bad.
      final auth = _FakeAuth()..failWith = _network();

      await AuthProvider(authService: auth).initialize();

      expect(auth.cleared, 0);
      expect(auth.token, 'saved-token');
    });

    test('drops it when the server answers that it is no good', () async {
      final auth = _FakeAuth(refresh: null)..failWith = _status(401);

      await AuthProvider(authService: auth).initialize();

      expect(auth.cleared, 1);
      expect(auth.token, isNull);
    });

    test('drops it on any other answer from the server', () async {
      final auth = _FakeAuth()..failWith = _status(403);

      await AuthProvider(authService: auth).initialize();

      expect(auth.cleared, 1);
    });

    test('signs in when the session is good', () async {
      final auth = _FakeAuth();
      final provider = AuthProvider(authService: auth);

      await provider.initialize();

      expect(provider.isAuthenticated, isTrue);
      expect(auth.cleared, 0);
    });

    test(
      'a second initialize does nothing, a reinitialize tries again',
      () async {
        // Which is what a corrected server address needs: the session survived
        // the outage, so the retry can succeed without a PIN.
        final auth = _FakeAuth()..failWith = _network();
        final provider = AuthProvider(authService: auth);

        await provider.initialize();
        expect(provider.isAuthenticated, isFalse);
        expect(auth.fetches, 1);

        await provider.initialize();
        expect(auth.fetches, 1);

        auth.failWith = null;
        await provider.reinitialize();

        expect(auth.fetches, 2);
        expect(provider.isAuthenticated, isTrue);
      },
    );
  });

  group('why a login was refused', () {
    DioException refusal(String message) => DioException(
      requestOptions: RequestOptions(path: '/auth/login'),
      response: Response(
        requestOptions: RequestOptions(path: '/auth/login'),
        statusCode: 401,
        data: {'statusCode': 401, 'message': message},
      ),
      type: DioExceptionType.badResponse,
    );

    Future<AuthProvider> attempt(Object failure, LoginMethod method) async {
      final auth = _FakeAuth()..loginFailure = failure;
      final provider = AuthProvider(authService: auth);
      await provider.login(
        phone: '+99312000001',
        credential: method == LoginMethod.pin ? '1234' : 'secret',
        method: method,
      );
      return provider;
    }

    test('a wrong secret is told in our own words', () async {
      final provider = await attempt(
        refusal('Invalid phone or PIN'),
        LoginMethod.pin,
      );

      expect(provider.errorMessage, 'Invalid phone number or PIN.');
    });

    test('a reason that is not the password comes through as it is', () async {
      // A till bound to a branch can hold an account with no role at that
      // branch. Telling whoever typed the right password that it was wrong
      // sends them to retype it forever.
      final provider = await attempt(
        refusal('User has no active role at a branch'),
        LoginMethod.password,
      );

      expect(provider.errorMessage, 'User has no active role at a branch');
    });

    test('a 401 with nothing to say still says something', () async {
      final provider = await attempt(
        DioException(
          requestOptions: RequestOptions(path: '/auth/login'),
          response: Response(
            requestOptions: RequestOptions(path: '/auth/login'),
            statusCode: 401,
          ),
          type: DioExceptionType.badResponse,
        ),
        LoginMethod.password,
      );

      expect(provider.errorMessage, 'Invalid phone number or password.');
    });

    test('a server that cannot be reached is not a wrong password', () async {
      final provider = await attempt(_network(), LoginMethod.pin);

      expect(provider.errorMessage, isNot(contains('Invalid')));
    });
  });
}
