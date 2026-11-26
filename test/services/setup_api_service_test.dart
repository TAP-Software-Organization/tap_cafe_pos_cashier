import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/setup_status.dart';
import 'package:tap_console/services/auth_service.dart';
import 'package:tap_console/services/setup_api_service.dart';

/// Answers every request the same way and remembers what it was sent.
class _Box implements HttpClientAdapter {
  _Box(this.status, this.body);

  final int status;
  final Map<String, dynamic> body;
  RequestOptions? seen;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    seen = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

SetupApiService _api(_Box box, {String? token, bool lost = false}) =>
    SetupApiService(
      dio: Dio(BaseOptions(baseUrl: 'http://box.test'))
        ..httpClientAdapter = box,
      session: () async => (token: token, lost: lost),
    );

/// Stands in for the real service: a session that refreshes, or will not.
class _Auth extends AuthService {
  _Auth({this.refresh = 'r', this.failsRefresh = false}) : super.forTesting();

  final String? refresh;
  final bool failsRefresh;

  @override
  String? get refreshToken => refresh;
  @override
  String? get accessToken => 'fresh';
  @override
  Future<void> refreshTokens() async {
    if (failsRefresh) throw StateError('refresh refused');
  }
}

const _choices = {'needsBranch': true, 'branches': <Object>[]};

void main() {
  test('a signed-in user binds with their token', () async {
    // A bound box asks for it. This was deliberately never sent, which left a
    // working till with no way to be bound again from any app.
    final box = _Box(201, _choices);

    await _api(box, token: 'session').provision(username: 'o', password: 'p');

    expect(box.seen!.headers['Authorization'], 'Bearer session');
  });

  test(
    'nobody signed in sends no token, as on a box out of the carton',
    () async {
      final box = _Box(201, _choices);

      await _api(box).provision(username: 'o', password: 'p');

      expect(box.seen!.headers.containsKey('Authorization'), isFalse);
    },
  );

  test('a 403 means asking someone else, not retyping', () async {
    final box = _Box(403, {'message': 'Missing permission: settings.manage'});

    final failure = await _api(box, token: 'session')
        .provision(username: 'o', password: 'p')
        .then<SetupFailure?>((_) => null)
        .catchError((Object e) => e as SetupFailure);

    expect(failure!.needsManager, isTrue);
    expect(failure.wrongCredentials, isFalse);
  });

  test('a 401 is still a wrong password', () async {
    final box = _Box(401, {'message': 'Invalid credentials'});

    final failure = await _api(box)
        .provision(username: 'o', password: 'p')
        .then<SetupFailure?>((_) => null)
        .catchError((Object e) => e as SetupFailure);

    expect(failure!.wrongCredentials, isTrue);
    expect(failure.needsManager, isFalse);
  });

  test(
    'a 403 after a failed refresh says sign in, not ask the manager',
    () async {
      // This person may well hold the right; their session just ran out.
      final box = _Box(403, {'message': 'already bound'});

      final failure = await _api(box, lost: true)
          .provision(username: 'o', password: 'p')
          .then<SetupFailure?>((_) => null)
          .catchError((Object e) => e as SetupFailure);

      expect(failure!.needsLogin, isTrue);
      expect(failure.needsManager, isFalse);
    },
  );

  test('a failed refresh does not stop the bind', () async {
    // A box out of the carton, or a stopped one, needs no token, and a tablet
    // holding an old session must not be told to log in where nobody can.
    final box = _Box(201, _choices);

    final result = await _api(
      box,
      lost: true,
    ).provision(username: 'o', password: 'p');

    expect(result.needsBranch, isTrue);
  });

  test('a session that renews gives a fresh token', () async {
    final session = await SetupApiService.sessionFrom(_Auth());

    expect(session.token, 'fresh');
    expect(session.lost, isFalse);
  });

  test('a session that will not renew is lost', () async {
    final session = await SetupApiService.sessionFrom(
      _Auth(failsRefresh: true),
    );

    expect(session.token, isNull);
    expect(session.lost, isTrue);
  });

  test('nobody signed in is not a lost session', () async {
    final session = await SetupApiService.sessionFrom(_Auth(refresh: null));

    expect(session.token, isNull);
    expect(session.lost, isFalse);
  });

  group('what the box says about itself', () {
    test('reads why it stopped and what is unsent', () {
      final status = SetupStatus.fromJson({
        'provisioned': true,
        'suspended': '401: invalid sync token',
        'sync': {'pendingOutbox': 12},
      });

      expect(status.suspended, '401: invalid sync token');
      expect(status.pendingOutbox, 12);
    });

    test(
      'a box that says neither is not stopped, and not known to be empty',
      () {
        final status = SetupStatus.fromJson({
          'provisioned': true,
          'sync': null,
        });

        expect(status.suspended, isNull);
        expect(status.pendingOutbox, isNull);
      },
    );
  });
}
