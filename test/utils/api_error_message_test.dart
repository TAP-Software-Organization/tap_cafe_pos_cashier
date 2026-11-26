import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/utils/api_error_message.dart';

DioException withBody(Object? body, {int status = 400}) => DioException(
  requestOptions: RequestOptions(path: '/printers/receipt-logo'),
  response: Response(
    requestOptions: RequestOptions(path: '/printers/receipt-logo'),
    statusCode: status,
    data: body,
  ),
  type: DioExceptionType.badResponse,
);

void main() {
  test('quotes the server, not the http library', () {
    // What the logo card used to show instead: a paragraph about status codes
    // ending in a link to MDN.
    final message = apiErrorMessage(
      withBody({
        'statusCode': 400,
        'message': 'That file is not a PNG the printer can use',
      }),
    );

    expect(message, 'That file is not a PNG the printer can use');
  });

  test('joins the list Nest sends when several rules fail', () {
    final message = apiErrorMessage(
      withBody({
        'message': ['png must be a string', 'png should not be empty'],
      }),
    );

    expect(message, 'png must be a string. png should not be empty');
  });

  test('a body with nothing to say still gives one short line', () {
    expect(apiErrorMessage(withBody(null, status: 413)), 'Server returned 413');
  });

  test('a connection that never got a response says so', () {
    final message = apiErrorMessage(
      DioException(
        requestOptions: RequestOptions(path: '/printers/receipt-logo'),
        type: DioExceptionType.connectionError,
        message: 'Connection refused',
      ),
    );

    expect(message, 'Connection refused');
  });

  test('plain exceptions keep their old handling', () {
    expect(apiErrorMessage(Exception('Failed to fetch dishes: boom')), 'boom');
  });
}
