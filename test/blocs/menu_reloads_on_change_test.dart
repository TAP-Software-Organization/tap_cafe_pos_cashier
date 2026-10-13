import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/menu/menu_bloc.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/services/menu_api_service.dart';
import 'package:tap_console/services/socket_service.dart';

/// A cashier reading a menu that still lists a dish the kitchen has run out
/// of will key in an order the till then refuses — which looks like the till
/// being broken rather than the kitchen being out of chicken.
class _FakeMenu implements MenuApiService {
  int calls = 0;

  @override
  Future<MenuCatalog> getCatalog() async {
    calls++;
    return const MenuCatalog(categories: []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSocket implements SocketService {
  final _controller = StreamController<Map<String, dynamic>>.broadcast();

  void send(Map<String, dynamic> payload) => _controller.add(payload);

  @override
  Stream<Map<String, dynamic>> get eventStream => _controller.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('re-reads the menu when the kitchen changes it', () async {
    final api = _FakeMenu();
    final socket = _FakeSocket();
    final bloc = MenuBloc(menuApiService: api, socketService: socket);
    addTearDown(bloc.close);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final before = api.calls;

    socket.send(const {'type': 'MENU_CHANGED'});
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(api.calls, greaterThan(before));
  });

  test('ignores the order traffic it shares the socket with', () async {
    final api = _FakeMenu();
    final socket = _FakeSocket();
    final bloc = MenuBloc(menuApiService: api, socketService: socket);
    addTearDown(bloc.close);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final before = api.calls;

    socket.send(const {'type': 'NEW_ORDER_PENDING'});
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(api.calls, before);
  });
}
