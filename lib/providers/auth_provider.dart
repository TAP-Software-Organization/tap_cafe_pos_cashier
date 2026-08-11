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
      if (error.response?.statusCode == 401 &&
          _authService.refreshToken != null) {
        try {
          await _authService.refreshTokens();
          _user = await _authService.fetchCurrentUser();
        } catch (_) {
          await _authService.clearSession();
          _user = null;
        }
      } else {
        await _authService.clearSession();
        _user = null;
      }
    } catch (_) {
      await _authService.clearSession();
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
