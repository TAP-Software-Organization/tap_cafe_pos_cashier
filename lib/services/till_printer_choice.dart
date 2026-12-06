import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/receipt_printer.dart';
import 'receipt_printers_api_service.dart';

/// Какой `printerId` приложить к счёту.
///
/// Null — не прикладывать, и бокс печатает на принтере филиала, как всегда:
/// ничего не выбрано; бокс старый и списка не знает ([printers] null — поле
/// он бы отверг); выбранного принтера в списке больше нет.
String? choosePrinterIdForBill({
  required String? selectedId,
  required List<ReceiptPrinter>? printers,
}) {
  if (selectedId == null || printers == null) return null;
  return printers.any((p) => p.id == selectedId) ? selectedId : null;
}

/// «Принтер этой кассы» — выбор, который живёт на устройстве, а не на боксе.
///
/// К одному боксу подключено несколько касс, у каждой рядом свой принтер
/// чеков; какой из них «свой», знает только сама касса. Поэтому выбор лежит
/// в shared_preferences, и сделать его может любой, кто открыл раздел, а
/// не только тот, кому можно править сам список.
class TillPrinterChoice extends ChangeNotifier {
  TillPrinterChoice({Future<List<ReceiptPrinter>?> Function()? fetch})
    : _fetch = fetch ?? (() => ReceiptPrintersApiService().fetchAll());

  static final TillPrinterChoice instance = TillPrinterChoice();

  @visibleForTesting
  static const String prefsKey = 'till_receipt_printer_id';

  final Future<List<ReceiptPrinter>?> Function() _fetch;

  bool _loaded = false;
  String? _selectedId;

  /// Последний список с бокса. Null — ещё не спрашивали или бокс старый.
  List<ReceiptPrinter>? _printers;

  String? get selectedId => _selectedId;
  List<ReceiptPrinter>? get printers => _printers;

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    _selectedId = prefs.getString(prefsKey);
    _loaded = true;
    notifyListeners();
  }

  /// Null — «Принтер филиала по умолчанию».
  Future<void> select(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    _loaded = true;
    _selectedId = id;
    if (id == null) {
      await prefs.remove(prefsKey);
    } else {
      await prefs.setString(prefsKey, id);
    }
    notifyListeners();
  }

  /// Запоминает, что ответил бокс. Если выбранного принтера в свежем списке
  /// нет — его удалили, и выбор сбрасывается на принтер филиала.
  Future<void> remember(List<ReceiptPrinter>? printers) async {
    _printers = printers;
    if (printers != null &&
        _selectedId != null &&
        !printers.any((p) => p.id == _selectedId)) {
      await select(null);
    } else {
      notifyListeners();
    }
  }

  /// Что приложить к `POST /orders/:id/bill`.
  ///
  /// Список перечитывается перед счётом, только если что-то выбрано: принтер
  /// могли удалить с другой кассы. Не дозвонились — решаем по прошлому
  /// списку; бокс сам вернётся к принтеру филиала, если этот выключен.
  Future<String?> printerIdForBill() async {
    try {
      await load();
    } catch (_) {
      // Нет доступа к настройкам устройства — печатаем на принтере филиала.
      return null;
    }
    if (_selectedId == null) return null;
    try {
      await remember(await _fetch());
    } catch (_) {
      // Счёт важнее выбора принтера: печатаем по тому, что знали.
    }
    return choosePrinterIdForBill(selectedId: _selectedId, printers: _printers);
  }
}
