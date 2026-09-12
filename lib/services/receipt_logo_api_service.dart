import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'auth_service.dart';

/// What the printer would put at the top of a bill.
class ReceiptLogo {
  const ReceiptLogo({
    required this.preview,
    required this.width,
    required this.height,
  });

  /// The picture as the printer will print it: one bit, already scaled and
  /// centred. Shown so nobody finds out what the cut did by feeding paper.
  final Uint8List preview;
  final int width;
  final int height;
}

/// The logo at the top of the guest's bill.
class ReceiptLogoApiService {
  ReceiptLogoApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// Null when the cafe has not given the till a logo.
  Future<ReceiptLogo?> fetch() async {
    final response = await _authService.authenticatedDio.get<List<int>>(
      '/printers/receipt-logo',
      options: Options(responseType: ResponseType.bytes),
    );
    if (response.statusCode == 204 || (response.data?.isEmpty ?? true)) {
      return null;
    }
    return ReceiptLogo(
      preview: Uint8List.fromList(response.data!),
      width: int.tryParse('${response.headers.value('x-logo-width')}') ?? 0,
      height: int.tryParse('${response.headers.value('x-logo-height')}') ?? 0,
    );
  }

  /// Send a PNG. The server is the one that decides whether it prints.
  Future<void> save(Uint8List png) async {
    await _authService.authenticatedDio.post<Map<String, dynamic>>(
      '/printers/receipt-logo',
      data: {'png': base64Encode(png)},
    );
  }

  Future<void> clear() async {
    await _authService.authenticatedDio.delete('/printers/receipt-logo');
  }
}
