import 'package:flutter/foundation.dart';

enum AppMode {
  cashier,
  client,
}

/// Result of handling logo tap when 10 taps are reached.
enum LogoTapResult {
  /// No switch yet (tap count < 10).
  none,
  /// Switched to client mode (no password needed).
  switchedToClient,
  /// User requested admin/cashier mode — show password dialog.
  requestAdminAccess,
}

class AppModeProvider extends ChangeNotifier {
  AppMode _mode = AppMode.cashier;
  int _logoTapCount = 0;
  DateTime? _lastTapTime;

  /// Password required to switch from client to cashier. Change as needed.
  static const String adminPassword = 'bistro1993';

  AppMode get mode => _mode;
  bool get isClientMode => _mode == AppMode.client;
  bool get isCashierMode => _mode == AppMode.cashier;

  /// Returns [LogoTapResult]. When [requestAdminAccess], show password dialog
  /// and on success call [setMode](AppMode.cashier).
  LogoTapResult handleLogoTap() {
    final now = DateTime.now();

    if (_lastTapTime != null &&
        now.difference(_lastTapTime!) > const Duration(seconds: 2)) {
      _logoTapCount = 0;
    }

    _lastTapTime = now;
    _logoTapCount++;

    if (_logoTapCount < 10) return LogoTapResult.none;

    _logoTapCount = 0;
    _lastTapTime = null;

    if (_mode == AppMode.cashier) {
      _mode = AppMode.client;
      notifyListeners();
      return LogoTapResult.switchedToClient;
    } else {
      return LogoTapResult.requestAdminAccess;
    }
  }

  bool checkAdminPassword(String input) =>
      input.trim() == adminPassword;

  void setMode(AppMode mode) {
    if (_mode != mode) {
      _mode = mode;
      notifyListeners();
    }
  }
}
