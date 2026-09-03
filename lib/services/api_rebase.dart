import 'package:dio/dio.dart';

/// Points a request at the address as it stands right now.
///
/// Dio takes its base URL when the client is built, but a development build
/// can be moved to another backend while it is running — so every request
/// asks again instead of keeping the address it was born with.
Interceptor rebaseOn(String Function() baseUrl) => InterceptorsWrapper(
  onRequest: (options, handler) {
    options.baseUrl = baseUrl();
    handler.next(options);
  },
);
