import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../config/api_config.dart';

/// Socket.IO client for branch staff realtime.
///
/// Backend joins `waiter:{userId}` and emits `waiter-event`.
/// Auth: `handshake.auth.token` = access JWT.
///
/// Flutter/Dart: use **websocket-only** transport (polling is unreliable in
/// the Dart VM). On Android emulator use host loopback via [ApiConfig].
class SocketService {
  SocketService._();

  static final SocketService instance = SocketService._();

  io.Socket? _socket;
  bool _isConnected = false;
  bool _isConnecting = false;
  String? _token;

  final _connectionController = StreamController<bool>.broadcast();
  final _eventController = StreamController<Map<String, dynamic>>.broadcast();

  bool get isConnected => _isConnected;
  Stream<bool> get connectionStatusStream => _connectionController.stream;
  Stream<Map<String, dynamic>> get eventStream => _eventController.stream;

  void connect({required String accessToken}) {
    final token = accessToken.trim();
    if (token.isEmpty) return;

    if (_token == token && _isConnected) {
      debugPrint('[Socket] skip connect (already connected)');
      return;
    }

    if (_token == token && _isConnecting) {
      debugPrint('[Socket] skip connect (handshake in flight)');
      return;
    }

    disconnect();
    _token = token;
    _isConnecting = true;

    final url = ApiConfig.baseUrl;
    final socket = io.io(
      url,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setPath('/socket.io')
          .enableForceNew()
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(50)
          .setReconnectionDelay(1500)
          .setTimeout(20000)
          // Auth goes in the Engine.IO CONNECT packet — do not put JWT in the
          // query string (long URLs break WebSocket handshake on some Android
          // stacks).
          .setAuth({'token': token})
          .build(),
    );

    socket.onConnect((_) {
      _isConnected = true;
      _isConnecting = false;
      if (!_connectionController.isClosed) {
        _connectionController.add(true);
      }
      debugPrint('[Socket] connected id=${socket.id}');
    });

    socket.onDisconnect((reason) {
      _isConnected = false;
      _isConnecting = false;
      if (!_connectionController.isClosed) {
        _connectionController.add(false);
      }
      debugPrint('[Socket] disconnected: $reason');
    });

    socket.onConnectError((error) {
      _isConnected = false;
      _isConnecting = false;
      if (!_connectionController.isClosed) {
        _connectionController.add(false);
      }
      debugPrint('[Socket] connect error: $error');
    });

    socket.onError((error) {
      debugPrint('[Socket] error: $error');
    });

    void handlePayload(dynamic raw) {
      debugPrint('[Socket] event payload runtimeType=${raw.runtimeType}');
      final payload = _normalizePayload(raw);
      if (payload == null) {
        debugPrint('[Socket] ignored unparsable payload: $raw');
        return;
      }
      debugPrint('[Socket] waiter-event type=${payload['type']}');
      if (!_eventController.isClosed) {
        _eventController.add(payload);
      }
    }

    socket.on('waiter-event', handlePayload);
    socket.on('staff-event', handlePayload);
    // The menu moved under us — the kitchen ran out of something, or
    // somebody put a dish back. Its own event rather than a type on the
    // order traffic: the till should not have to sift kitchen news to hear
    // that what it is selling has changed.
    socket.on('menu-changed', (_) {
      if (!_eventController.isClosed) {
        _eventController.add(const {'type': 'MENU_CHANGED'});
      }
    });

    _socket = socket;
    debugPrint('[Socket] connecting (websocket) to $url ...');
    socket.connect();
  }

  void reconnectWithToken(String accessToken) {
    final token = accessToken.trim();
    if (token.isEmpty) return;
    if (_token == token && _isConnected) return;
    disconnect();
    connect(accessToken: token);
  }

  void disconnect() {
    final socket = _socket;
    _socket = null;
    _token = null;
    _isConnecting = false;
    if (socket != null) {
      try {
        socket.clearListeners();
        socket.disconnect();
        socket.dispose();
      } catch (error) {
        debugPrint('[Socket] disconnect error: $error');
      }
    }
    if (_isConnected) {
      _isConnected = false;
      if (!_connectionController.isClosed) {
        _connectionController.add(false);
      }
    }
  }

  void dispose() {
    disconnect();
    _connectionController.close();
    _eventController.close();
  }

  static Map<String, dynamic>? _normalizePayload(dynamic raw) {
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key.toString(), value));
    }
    if (raw is List && raw.isNotEmpty) {
      return _normalizePayload(raw.first);
    }
    return null;
  }
}
