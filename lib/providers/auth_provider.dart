import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/auth_user.dart';
import '../services/auth_service.dart';

enum LoginMethod { pin, password }

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  bool _isInitialized = false;
  bool _isLoading = false;
  AuthUser? _user;
  String? _errorMessage;

  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;
  AuthUser? get user => _user;
  String? get errorMessage => _errorMessage;

  /// Runs [initialize] again from scratch.
  ///
  /// For when the thing that failed was the connection rather than the
  /// session — a corrected server address, or a server that has come back.
  Future<void> reinitialize() async {
    _isInitialized = false;
    await initialize();
  }

  Future<void> initialize() async {
    if (_isInitialized) return;

    _isLoading = true;
    notifyListeners();

    try {
      await _authService.restoreSession();
      if (_authService.accessToken != null) {
        _user = await _authService.fetchCurrentUser();
      }
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401 && _authService.refreshToken != null) {
        try {
          await _authService.refreshTokens();
          _user = await _authService.fetchCurrentUser();
        } catch (_) {
          await _authService.clearSession();
          _user = null;
        }
      } else if (status != null) {
        // The server answered and would not have us — the saved session is
        // genuinely no good.
        await _authService.clearSession();
        _user = null;
      } else {
        // No answer at all: the address is wrong, or the server is down.
        // That says nothing about the credentials, and throwing them away is
        // why the console asked for a PIN every time the network moved.
        _user = null;
        _errorMessage = error.message;
      }
    } catch (_) {
      // Something we could not read. Ambiguous, so keep the session: a retry
      // costs a request, a wrong guess costs the cashier their login.
      _user = null;
    } finally {
      _isLoading = false;
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String phone,
    required String credential,
    required LoginMethod method,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = switch (method) {
        LoginMethod.pin => await _authService.pinLogin(
          phone: phone,
          pin: credential,
        ),
        LoginMethod.password => await _authService.passwordLogin(
          phone: phone,
          password: credential,
        ),
      };
      return true;
    } on DioException catch (error) {
      _errorMessage = _messageFromDio(error, method);
      return false;
    } catch (_) {
      _errorMessage = 'Login failed. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _authService.clearSession();
    _user = null;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  String _messageFromDio(DioException error, LoginMethod method) {
    final statusCode = error.response?.statusCode;
    if (statusCode == 401) {
      return method == LoginMethod.pin
          ? 'Invalid phone number or PIN.'
          : 'Invalid phone number or password.';
    }

    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final message = data['message'];
      if (message is String && message.isNotEmpty) {
        return message;
      }
    }

    return 'Login failed. Please try again.';
  }
}
