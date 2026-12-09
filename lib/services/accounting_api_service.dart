import 'package:dio/dio.dart';

import '../models/report_json.dart';
import '../utils/api_error_message.dart';
import 'auth_service.dart';

/// «Бухгалтерия» on the box (box 1.1.26 on): the cabinet's section, answered
/// by the box from its own database, so it works with the internet down.
/// The routes are the cabinet's `restaurant/accounting/…` under
/// `accounting/…`, with the same JSON.
///
/// An older box has no such route and answers 404 «Cannot GET …»: that is
/// [BoxTooOld], and the screen says to update the box. A 404 the box words
/// itself («No such expense») is an ordinary refusal.
class AccountingApiService {
  AccountingApiService({AuthService? authService}) : _authService = authService;

  final AuthService? _authService;

  /// One call to the box. Lists come back as `{items: [...]}`. Overridden in
  /// tests.
  Future<ReportJson> request(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, dynamic>? body,
  }) async {
    final dio = (_authService ?? AuthService.instance).authenticatedDio;
    try {
      final response = await dio.request<dynamic>(
        path,
        queryParameters: query,
        data: body,
        options: Options(method: method),
      );
      final data = response.data;
      if (data is List) return ReportJson({'items': data});
      if (data is Map) return ReportJson(Map<String, dynamic>.from(data));
      return ReportJson.empty();
    } on DioException catch (error) {
      final data = error.response?.data;
      final m = data is Map ? data['message'] : null;
      final text = m is List ? m.join(', ') : (m == null ? null : '$m');
      if (error.response?.statusCode == 404 &&
          (text == null || text.startsWith('Cannot '))) {
        throw const BoxTooOld('Failed to open accounting');
      }
      if (text != null) throw ApiRefusal('Accounting', text);
      throw Exception('Accounting: ${apiErrorMessage(error)}');
    }
  }

  // ------------------------------------------------------------- reading

  Future<ReportJson> categories({bool archived = false}) => request(
    'GET',
    '/accounting/categories',
    query: {if (archived) 'archived': '1'},
  );

  /// `month` is YYYY-MM.
  Future<ReportJson> expenses(String month, {bool deleted = false}) => request(
    'GET',
    '/accounting/expenses',
    query: {'from': month, 'to': month, if (deleted) 'deleted': '1'},
  );

  Future<ReportJson> templates({bool stopped = true}) => request(
    'GET',
    '/accounting/recurring',
    query: {if (stopped) 'stopped': '1'},
  );

  /// `groupBy` day or month; `from`/`to` days (or months for month).
  Future<ReportJson> profit(String groupBy, String from, String to) => request(
    'GET',
    '/accounting/profit',
    query: {'groupBy': groupBy, 'from': from, 'to': to},
  );

  Future<ReportJson> profitByShifts(List<String> shiftIds) => request(
    'GET',
    '/accounting/profit',
    query: {'groupBy': 'shift', 'shiftIds': shiftIds.join(',')},
  );

  Future<ReportJson> payroll(String month) =>
      request('GET', '/accounting/payroll', query: {'month': month});

  /// The till's own money rows in [from, to) — cash_movements, read-only here.
  Future<ReportJson> cashMovements(DateTime from, DateTime to) => request(
    'GET',
    '/cash-movements',
    query: {
      'from': from.toUtc().toIso8601String(),
      'to': to.toUtc().toIso8601String(),
      'limit': '500',
    },
  );

  // ------------------------------------------------------------- writing

  /// [body] carries the till's own `id`, so pressing again after a dropped
  /// connection finds the row it already made.
  Future<ReportJson> createExpense(Map<String, dynamic> body) =>
      request('POST', '/accounting/expenses', body: body);

  Future<ReportJson> updateExpense(String id, Map<String, dynamic> body) =>
      request('PATCH', '/accounting/expenses/$id', body: body);

  Future<ReportJson> deleteExpense(String id) =>
      request('DELETE', '/accounting/expenses/$id');

  Future<ReportJson> restoreExpense(String id) =>
      request('POST', '/accounting/expenses/$id/restore');

  Future<ReportJson> createTemplate(Map<String, dynamic> body) =>
      request('POST', '/accounting/recurring', body: body);

  Future<ReportJson> stopTemplate(String id) =>
      request('DELETE', '/accounting/recurring/$id');

  /// A payout, bonus or deduction.
  Future<ReportJson> createEntry(Map<String, dynamic> body) =>
      request('POST', '/accounting/payroll/entries', body: body);

  Future<ReportJson> deleteEntry(String id) =>
      request('DELETE', '/accounting/payroll/entries/$id');
}

/// `2026-12` from a date.
String accMonth(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

/// `2026-12-09` from a date.
String accDay(DateTime d) =>
    '${accMonth(d)}-${d.day.toString().padLeft(2, '0')}';

/// The body of POST /accounting/expenses — only the keys the box knows: it
/// refuses unknown ones.
Map<String, dynamic> expenseBody({
  String? id,
  required String categoryId,
  required double amount,
  required String paidOn,
  String? periodMonth,
  String? comment,
}) => {
  if (id != null) 'id': id,
  'categoryId': categoryId,
  'amount': double.parse(amount.toStringAsFixed(2)),
  'paidOn': paidOn,
  if (periodMonth != null) 'periodMonth': periodMonth,
  'comment': (comment ?? '').trim().isEmpty ? null : comment!.trim(),
};
