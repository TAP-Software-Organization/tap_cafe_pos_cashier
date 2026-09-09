import 'package:flutter/foundation.dart';

import '../models/summary_report.dart';
import '../services/reports_api_service.dart';

/// The summary screen's state: which window is being looked at, and the last
/// answer for it.
class ReportProvider extends ChangeNotifier {
  ReportProvider({ReportsApiService? api})
    : _api = api ?? ReportsApiService();

  final ReportsApiService _api;

  /// today | week | month — the three questions a manager actually asks.
  String period = 'today';

  SummaryReport? report;
  bool isLoading = false;
  String? error;

  Future<void> load({String? period}) async {
    if (period != null) this.period = period;
    isLoading = true;
    notifyListeners();
    try {
      report = await _api.fetchSummary(this.period);
      error = null;
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
