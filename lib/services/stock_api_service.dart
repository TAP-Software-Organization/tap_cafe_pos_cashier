import 'package:dio/dio.dart';

import '../models/producible.dart';
import '../models/receiving.dart';
import 'auth_service.dart';

/// The till's window on the stock ledger (`/stock`).
class StockApiService {
  StockApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// What the kitchen can make, with its recipe and what is on hand.
  ///
  /// Every name comes back in all three languages; which one is shown is the
  /// screen's business, and it changes the moment the cafe switches language.
  Future<List<Producible>> producibles() async {
    try {
      final response = await _authService.authenticatedDio.get('/stock/producibles');
      final data = response.data;
      if (data is! List) throw Exception('Unexpected producibles response format');
      return data
          .map((e) => Producible.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw Exception('Failed to load producibles: ${_message(error)}');
    }
  }

  /// Record a batch. The ingredients leave and the batch arrives together.
  Future<void> produce({
    required String productId,
    required int batches,
    required double outputQty,
    String? note,
  }) async {
    try {
      await _authService.authenticatedDio.post(
        '/stock/production',
        data: {
          'productId': productId,
          'batches': batches,
          'outputQty': outputQty,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// What the branch holds, what it is worth, and what is running low.
  Future<List<StockBalance>> balances() async {
    try {
      final response = await _authService.authenticatedDio.get('/stock/balances');
      final data = response.data;
      if (data is! List) throw Exception('Unexpected balances response format');
      return data.map((e) => StockBalance.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (error) {
      throw Exception('Failed to load balances: ${_message(error)}');
    }
  }

  /// Something is gone and nobody sold it.
  Future<void> writeOff({
    required String productId,
    required double quantity,
    required String reason,
    String? storagePlaceId,
    String? note,
  }) async {
    try {
      await _authService.authenticatedDio.post('/stock/write-off', data: {
        'productId': productId,
        'quantity': quantity,
        'reason': reason,
        if (storagePlaceId != null) 'storagePlaceId': storagePlaceId,
        if (note != null && note.isNotEmpty) 'note': note,
      });
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// Stock moves from one place in the branch to another.
  Future<void> transfer({
    required String productId,
    required double quantity,
    required String fromPlaceId,
    required String toPlaceId,
  }) async {
    try {
      await _authService.authenticatedDio.post('/stock/transfer', data: {
        'productId': productId,
        'quantity': quantity,
        'fromPlaceId': fromPlaceId,
        'toPlaceId': toPlaceId,
      });
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// What a receiving line can name: products, their purchase units, suppliers.
  Future<ReceivingOptions> receivingOptions() async {
    try {
      final response = await _authService.authenticatedDio.get('/stock/receiving-options');
      return ReceivingOptions.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to load receiving options: ${_message(error)}');
    }
  }

  /// Goods came in: the invoice and the stock move together, or neither does.
  Future<void> receive({
    String? supplierId,
    String? number,
    required List<Map<String, dynamic>> lines,
  }) async {
    try {
      await _authService.authenticatedDio.post(
        '/stock/receive',
        data: {
          if (supplierId != null) 'supplierId': supplierId,
          if (number != null && number.isNotEmpty) 'number': number,
          'lines': lines,
        },
      );
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  // ----- stocktaking (card #115) -----

  /// Open a count sheet: every product, and what the books say right now.
  Future<StockCount> startCount({String? storagePlaceId}) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/stock/counts',
        data: {if (storagePlaceId != null) 'storagePlaceId': storagePlaceId},
      );
      return StockCount.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to start the count: ${_message(error)}');
    }
  }

  /// Save the sheet as it stands — the whole sheet, every time, so a till
  /// that was offline needs to know nothing about what the box already has.
  Future<StockCount> saveCount(String id, List<Map<String, dynamic>> lines) async {
    try {
      final response = await _authService.authenticatedDio.patch(
        '/stock/counts/$id',
        data: {'lines': lines},
      );
      return StockCount.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to save the count: ${_message(error)}');
    }
  }

  /// Post it: one movement per difference, each with its reason.
  Future<StockCount> postCount(String id) async {
    try {
      final response = await _authService.authenticatedDio.post('/stock/counts/$id/post');
      return StockCount.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to post the count: ${_message(error)}');
    }
  }

  String _message(DioException error) {
    final data = error.response?.data;
    if (data is Map && data['message'] != null) return '${data['message']}';
    return error.message ?? 'Network error';
  }
}
