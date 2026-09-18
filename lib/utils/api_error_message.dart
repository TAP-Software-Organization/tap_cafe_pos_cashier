import 'package:dio/dio.dart';

/// Returns a user-facing message from API/service exceptions.
String apiErrorMessage(Object error) {
  // The server's own words come first. Dio's toString() is a paragraph about
  // status codes with a link to MDN — true, useless, and what the receipt-logo
  // card showed whoever picked the wrong kind of file instead of "that file is
  // not a PNG the printer can use".
  if (error is DioException) {
    final fromServer = _serverMessage(error);
    if (fromServer != null) return fromServer;
    // No body to quote: say what happened in one line rather than a paragraph.
    final status = error.response?.statusCode;
    if (status != null) return 'Server returned $status';
    return error.message ?? 'Could not reach the server';
  }

  var raw = error.toString();
  if (raw.startsWith('Exception: ')) {
    raw = raw.substring('Exception: '.length);
  }

  final separator = raw.lastIndexOf(': ');
  if (separator == -1) return raw;

  final tail = raw.substring(separator + 2).trim();
  return tail.isNotEmpty ? tail : raw;
}

/// What the backend put in the body, if it put anything there.
String? _serverMessage(DioException error) {
  final data = error.response?.data;
  if (data is! Map) return null;
  final message = data['message'];
  if (message is String && message.isNotEmpty) return message;
  // Nest sends a list when several validation rules fail at once.
  if (message is List && message.isNotEmpty) return message.join('. ');
  return null;
}

bool isPhoneAlreadyRegisteredError(Object error) {
  return apiErrorMessage(
    error,
  ).toLowerCase().contains('phone already belongs to an existing account');
}
