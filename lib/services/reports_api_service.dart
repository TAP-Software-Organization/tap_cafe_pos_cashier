import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/report_json.dart';
import '../models/report_period.dart';
import '../models/report_shift.dart';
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

  /// Whether the box knows the hours filter (box 1.1.16 on). Its reports of a
  /// period send `period.timeFrom` back — null for whole days — and an older
  /// box leaves the key out. Null until a period report has come back.
  final ValueNotifier<bool?> hoursSupported = ValueNotifier<bool?>(null);

  /// A report of a period ([fetchReport] with `from`/`to` and maybe hours).
  /// Notes in [hoursSupported] whether the box knows hours, and refuses with
  /// [HoursNeedNewerBox] when hours were asked of a box that ignored them —
  /// its figures are whole days and must not be drawn as the evenings.
  Future<ReportJson> fetchPeriodReport(
    String report, {
    Map<String, String> query = const {},
  }) async {
    final data = await fetchReport(report, query: query);
    final period = data['period'];
    if (period is Map) {
      final knows = period.containsKey('timeFrom');
      hoursSupported.value = knows;
      if (!knows && query.containsKey('timeFrom')) {
        throw const HoursNeedNewerBox();
      }
    }
    return data;
  }

  /// The shifts to pick from, newest first (`/reports/shifts`, box 1.1.21 on).
  ///
  /// [back] days of them: a manager picking a shift is picking a recent one,
  /// and a cafe with two shifts a day would otherwise be handed a year of
  /// them. An older box has no such route and answers 404 — that comes back
  /// as [BoxTooOld], and the screen then stays on dates.
  Future<List<ReportShift>> fetchShifts({int back = 30, int limit = 60}) async {
    final today = DateTime.now();
    final from = DateTime(today.year, today.month, today.day - back);
    final data = await fetchReport(
      'shifts',
      query: {
        'from': ReportPeriod.ymd(from),
        'to': ReportPeriod.ymd(today),
        'limit': '$limit',
      },
    );
    return [for (final s in data.l('shifts')) ReportShift.fromJson(s.raw)];
  }

  /// The day the branch closed its first bill — where «Всё время» starts.
  ///
  /// The box already works this out for the summary screen (`period=all`
  /// there starts at the first closed bill, not at the epoch), so the day is
  /// asked of it rather than guessed, and every box that serves the summary
  /// can answer. Kept once asked: a cafe's first day does not move.
  DateTime? _firstDay;

  Future<DateTime> firstDay() async {
    final known = _firstDay;
    if (known != null) return known;
    final day = (await fetchSummary('all')).from;
    return _firstDay = DateTime(day.year, day.month, day.day);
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
