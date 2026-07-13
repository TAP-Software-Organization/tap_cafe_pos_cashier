import 'package:dio/dio.dart';

/// Builds a [Dio] interceptor that logs every outgoing request and every
/// incoming response/error in full detail (method, full URL, headers,
/// query params, body).
///
/// [tag] is prepended to each log line to distinguish which [Dio] client
/// the log came from when multiple services are used (e.g. `'[Menu]'`).
Interceptor buildApiLoggingInterceptor({String tag = ''}) {
  final prefix = tag.isEmpty ? '' : '$tag ';

  return InterceptorsWrapper(
    onRequest: (options, handler) {
      final buffer = StringBuffer()
        ..writeln('┌── 🌐 ${prefix}REQUEST ${options.method} ${options.uri}')
        ..writeln('│  Headers: ${options.headers}');
      if (options.queryParameters.isNotEmpty) {
        buffer.writeln('│  Query: ${options.queryParameters}');
      }
      if (options.data != null) {
        buffer.writeln('│  Body: ${options.data}');
      }
      buffer.write('└──');
      print(buffer.toString());
      return handler.next(options);
    },
    onResponse: (response, handler) {
      final buffer = StringBuffer()
        ..writeln(
          '┌── ✅ ${prefix}RESPONSE ${response.statusCode} '
          '${response.requestOptions.method} ${response.requestOptions.uri}',
        )
        ..writeln('│  Headers: ${response.headers}')
        ..writeln('│  Body: ${response.data}')
        ..write('└──');
      print(buffer.toString());
      return handler.next(response);
    },
    onError: (error, handler) {
      final requestOptions = error.requestOptions;
      final buffer = StringBuffer()
        ..writeln(
          '┌── ❌ ${prefix}ERROR ${requestOptions.method} ${requestOptions.uri}',
        )
        ..writeln('│  Type: ${error.type}')
        ..writeln('│  Message: ${error.message}');
      if (error.response != null) {
        buffer
          ..writeln('│  Status: ${error.response?.statusCode}')
          ..writeln('│  Response body: ${error.response?.data}');
      }
      buffer.write('└──');
      print(buffer.toString());
      return handler.next(error);
    },
  );
}
