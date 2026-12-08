import 'package:dio/dio.dart';

/// The box answered and said no, in its own words — "no open shift", "only a
/// delivery the courier could not complete can come back".
///
/// Thrown instead of a plain [Exception] where a screen has to tell that
/// from the request never arriving: for money, "the box refused, here is why"
/// and "it did not go through, try again" are different instructions. Reads
/// exactly like the plain exception it replaces, so nothing that only prints
/// it changes.
/// The box does not know the route: it is older than this till. The till
/// says "update the box" rather than "not saved".
class BoxTooOld implements Exception {
  const BoxTooOld(this.action);

  final String action;

  @override
  String toString() => 'Exception: $action: the box is too old';
}

/// The box answered a report but ignored the hours asked of it: it is older
/// than 1.1.16 and counted whole days. The report says so rather than show
/// a whole day's figures under an evening's label.
class HoursNeedNewerBox extends BoxTooOld {
  const HoursNeedNewerBox() : super('Failed to load the report');

  @override
  String toString() => 'Exception: $action: the box does not know hours';
}

class ApiRefusal implements Exception {
  const ApiRefusal(this.action, this.message);

  /// What was being attempted, e.g. "Failed to pay order".
  final String action;

  /// What the box said.
  final String message;

  @override
  String toString() => 'Exception: $action: $message';
}

/// Returns a user-facing message from API/service exceptions.
String apiErrorMessage(Object error) {
  if (error is ApiRefusal) return error.message;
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
