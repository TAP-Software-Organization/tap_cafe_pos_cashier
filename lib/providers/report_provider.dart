import 'package:flutter/foundation.dart';

import '../models/report_json.dart';
import '../models/summary_report.dart';
import '../services/reports_api_service.dart';

/// The summary screen's state: which window is being looked at, and the last
/// answer for it.
class ReportProvider extends ChangeNotifier {
  ReportProvider({ReportsApiService? api}) : _api = api ?? ReportsApiService();

  final ReportsApiService _api;

  /// today | week | month — the three questions a manager actually asks.
  String period = 'today';

  SummaryReport? report;

  /// The cabinet's «Сводка» for the same window, from box 1.1.13 on: it is
  /// where «Получено денег» comes from. Null on an older box and for «Всё
  /// время», which the cabinet's Сводка has no window for.
  ReportJson? dashboard;

  bool isLoading = false;
  String? error;

  /// The cabinet's range for this screen's period. `week` and `month` are the
  /// last 7 and 30 days counted to today on both, so the figures agree.
  static String? dashboardRange(String period) => switch (period) {
    'today' => 'today',
    'week' => '7d',
    'month' => '30d',
    _ => null,
  };

  Future<void> load({String? period}) async {
    if (period != null) this.period = period;
    final asked = this.period;
    isLoading = true;
    notifyListeners();
    final range = dashboardRange(asked);
    final money = range == null
        ? Future<ReportJson?>.value(null)
        : _api.fetchDashboard(range);
    try {
      report = await _api.fetchSummary(asked);
      error = null;
    } catch (e) {
      error = e.toString();
    }
    final dash = await money;
    // A slow answer for a period the manager has already left is dropped.
    if (asked == this.period) dashboard = dash;
    isLoading = false;
    notifyListeners();
  }
}
