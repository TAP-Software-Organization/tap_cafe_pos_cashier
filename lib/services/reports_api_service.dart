import 'package:dio/dio.dart';

import '../models/report_json.dart';
import '../models/summary_report.dart';
import '../utils/api_error_message.dart';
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

  /// One of the cabinet's reports, served by the box from its own database
  /// (box 1.1.13): `sales`, `dishes`, `staff`, `cancellations`, `events`,
  /// `delivery`, `debts`, `dashboard`, `stock/balances`, `stock/movements`,
  /// `stock/waste`, `stock/turnover`.
  ///
  /// An older box does not have the route and answers 404: that is
  /// [BoxTooOld], so the screen says "update the box" instead of quoting
  /// "Cannot GET /reports/sales". A report that answers with a bare list
  /// (`stock/balances`) comes back as `{items: [...]}`.
  Future<ReportJson> fetchReport(
    String report, {
    Map<String, String> query = const {},
  }) async {
    try {
      final response = await _authService.authenticatedDio.get<dynamic>(
        '/reports/$report',
        queryParameters: query,
      );
      final data = response.data;
      if (data is List) return ReportJson({'items': data});
      if (data is Map) return ReportJson(Map<String, dynamic>.from(data));
      return ReportJson.empty();
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) {
        throw const BoxTooOld('Failed to load the report');
      }
      final data = error.response?.data;
      if (data is Map && data['message'] != null) {
        final m = data['message'];
        throw ApiRefusal(
          'Failed to load the report',
          m is List ? m.join(', ') : '$m',
        );
      }
      throw Exception('Failed to load the report: ${apiErrorMessage(error)}');
    }
  }

  /// The cabinet's «Сводка» (`range` = today | 7d | 30d), or null when the box
  /// cannot answer it — an older box, or no connection. The summary screen
  /// only adds a figure from it, so its absence is not an error there.
  Future<ReportJson?> fetchDashboard(String range) async {
    try {
      return await fetchReport('dashboard', query: {'range': range});
    } catch (_) {
      return null;
    }
  }
}
