import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _keySelectedPrinterId = 'selected_printer_id';

/// Holds the printer selected for this device (for order create/print).
/// Persisted in SharedPreferences.
class SelectedPrinterProvider extends ChangeNotifier {
  SelectedPrinterProvider() {
    _load();
  }

  int? _selectedPrinterId;

  int? get selectedPrinterId => _selectedPrinterId;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getInt(_keySelectedPrinterId);
      _selectedPrinterId = id;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setSelectedPrinterId(int? id) async {
    if (_selectedPrinterId == id) return;
    _selectedPrinterId = id;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (id != null) {
        await prefs.setInt(_keySelectedPrinterId, id);
      } else {
        await prefs.remove(_keySelectedPrinterId);
      }
    } catch (_) {}
    notifyListeners();
  }

  /// Synchronous get for use in API layer (e.g. order create).
  /// Returns null if not yet loaded; prefer using [selectedPrinterId] after provider is ready.
  static Future<int?> getSelectedPrinterId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_keySelectedPrinterId);
    } catch (_) {
      return null;
    }
  }
}
