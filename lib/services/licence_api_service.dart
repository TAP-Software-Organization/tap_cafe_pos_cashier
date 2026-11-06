import 'dart:convert';

import 'package:dio/dio.dart';

import 'auth_service.dart';

/// The word a box answers with when it refuses a new order over the licence.
///
/// Also what [OrdersApiService.createOrder] throws, so the basket can say it
/// in the cashier's language rather than quoting the box's English.
const String licenceExpiredCode = 'LICENCE_EXPIRED';

/// How the box's licence stands, for the banner on the till.
class LicenceStatus {
  const LicenceStatus({required this.state, this.daysLeft, this.validUntil});

  /// One of OK, WARNING, GRACE, LIMITED, BLOCKED, or OFF and NONE on a box
  /// where the mechanism is not in play. A later box may add more.
  final String state;

  /// Days left on the current step of the ladder.
  final int? daysLeft;
  final DateTime? validUntil;

  factory LicenceStatus.fromJson(Map<String, dynamic> json) => LicenceStatus(
    state: '${json['state']}',
    daysLeft: (json['daysLeft'] as num?)?.toInt(),
    validUntil: json['validUntil'] == null
        ? null
        : DateTime.tryParse('${json['validUntil']}'),
  );
}

/// Why a pasted licence did not load, for the panel to say in the cashier's
/// language. [code] is the box's own word, or null if no answer came back.
class LicenceImportRefused implements Exception {
  const LicenceImportRefused(this.code);

  final String? code;
}

/// The two fields out of what was pasted, or null if it is not a licence.
/// Only these two go to the box, which turns down anything else in the body.
({String payload, String signature})? parseLicenceText(String text) {
  try {
    final data = jsonDecode(text.trim());
    if (data is! Map) return null;
    final payload = data['payload'];
    final signature = data['signature'];
    if (payload is! String || signature is! String) return null;
    return (payload: payload, signature: signature);
  } on FormatException {
    return null;
  }
}

class LicenceApiService {
  LicenceApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// Null whenever the box has nothing to say: an older box has no such route
  /// and answers 404, and a box that cannot be reached is already shown
  /// elsewhere. Neither is a reason to put anything in front of the cashier.
  Future<LicenceStatus?> fetchStatus() async {
    if (_authService.accessToken == null) return null;
    try {
      final response = await _authService.authenticatedDio.get(
        '/licence/status',
      );
      final data = response.data;
      return data is Map
          ? LicenceStatus.fromJson(data.cast<String, dynamic>())
          : null;
    } on DioException {
      return null;
    }
  }

  /// Hands a licence to the box, which checks it for itself.
  Future<void> importLicence({
    required String payload,
    required String signature,
  }) async {
    try {
      await _authService.authenticatedDio.post(
        '/licence/import',
        data: {'payload': payload, 'signature': signature},
      );
    } on DioException catch (error) {
      final data = error.response?.data;
      throw LicenceImportRefused(data is Map ? data['code'] as String? : null);
    }
  }
}
