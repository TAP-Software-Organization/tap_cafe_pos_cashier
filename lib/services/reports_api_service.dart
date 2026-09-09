import 'package:dio/dio.dart';

import '../models/summary_report.dart';
import 'auth_service.dart';

class ReportsApiService {
  ReportsApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Future<SummaryReport> fetchSummary(String period) async {
    try {
      final response = await _authService.authenticatedDio
          .get<Map<String, dynamic>>(
            '/reports/summary',
            queryParameters: {'period': period},
          );
      return SummaryReport.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      final data = error.response?.data;
      final message = data is Map && data['message'] != null
          ? '${data['message']}'
          : error.message;
      throw Exception('Failed to load the summary: $message');
    }
  }
}
