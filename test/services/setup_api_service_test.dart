import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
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

SetupApiService _api(_Box box, {String? token}) => SetupApiService(
  dio: Dio(BaseOptions(baseUrl: 'http://box.test'))..httpClientAdapter = box,
  sessionToken: () async => token,
);

const _choices = {'needsBranch': true, 'branches': <Object>[]};

void main() {
  test('a signed-in user binds with their token', () async {
    // A bound box asks for it. This was deliberately never sent, which left a
    // working till with no way to be bound again from any app.
    final box = _Box(201, _choices);

    await _api(box, token: 'session').provision(username: 'o', password: 'p');

    expect(box.seen!.headers['Authorization'], 'Bearer session');
  });

  test('nobody signed in sends no token, as on a box out of the carton', () async {
    final box = _Box(201, _choices);

    await _api(box).provision(username: 'o', password: 'p');

    expect(box.seen!.headers.containsKey('Authorization'), isFalse);
  });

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
}
