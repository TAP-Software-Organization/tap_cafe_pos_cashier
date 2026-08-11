/// Returns a user-facing message from API/service exceptions.
String apiErrorMessage(Object error) {
  var raw = error.toString();
  if (raw.startsWith('Exception: ')) {
    raw = raw.substring('Exception: '.length);
  }

  final separator = raw.lastIndexOf(': ');
  if (separator == -1) return raw;

  final tail = raw.substring(separator + 2).trim();
  return tail.isNotEmpty ? tail : raw;
}

bool isPhoneAlreadyRegisteredError(Object error) {
  return apiErrorMessage(error)
      .toLowerCase()
      .contains('phone already belongs to an existing account');
}
