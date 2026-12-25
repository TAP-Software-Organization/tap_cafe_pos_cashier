import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Как касса выглядит на этом устройстве — то, что знает только оно само.
///
/// Две вещи, и обе про экран, а не про кафе:
///
///  * размывать ли фон под стеклом. Размытие — самое дорогое, что рисует
///    новый облик, а у кафе старые POS-компьютеры; поэтому на Windows оно
///    выключено, пока его не включат в настройках. Без размытия стекло —
///    белая заливка 0,86 с той же тенью: раскладка и цвета те же;
///  * раскрыта ли шторка разделов. Кассир выбирает один раз, и касса
///    открывается так же завтра.
///
/// Лежит в shared_preferences, как адрес сервера и «принтер этой кассы»:
/// бокс про это не знает и знать не должен.
class GlassPrefs extends ChangeNotifier {
  GlassPrefs();

  static final GlassPrefs instance = GlassPrefs();

  @visibleForTesting
  static const String blurKey = 'glass_blur_enabled';

  @visibleForTesting
  static const String navExpandedKey = 'shell_nav_expanded';

  bool? _blur;
  bool _navExpanded = false;
  bool _loaded = false;

  /// На Windows — выключено, пока не включат: там стоят старые кассовые
  /// компьютеры. На остальном (планшеты, машина разработчика) — включено.
  static bool get blurByDefault =>
      defaultTargetPlatform != TargetPlatform.windows;

  /// Размывать ли фон под стеклом.
  bool get blur => _blur ?? blurByDefault;

  /// Шторка разделов раскрыта в широкий список. По умолчанию закрыта.
  bool get navExpanded => _navExpanded;

  bool get isLoaded => _loaded;

  /// Читает сохранённое. Ошибку хранилища глотает: облик не повод не
  /// запустить кассу, она просто откроется с умолчаниями.
  Future<void> load() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _blur = prefs.getBool(blurKey);
      _navExpanded = prefs.getBool(navExpandedKey) ?? false;
    } catch (_) {
      // Умолчания уже стоят.
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> setBlur(bool value) async {
    if (_blur == value) return;
    _blur = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(blurKey, value);
    } catch (_) {
      // Выбор действует до закрытия кассы; не сохранился — спросят снова.
    }
  }

  Future<void> setNavExpanded(bool value) async {
    if (_navExpanded == value) return;
    _navExpanded = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(navExpandedKey, value);
    } catch (_) {
      // См. выше.
    }
  }

  /// Только для тестов: вернуть умолчания между прогонами.
  @visibleForTesting
  void resetForTest() {
    _blur = null;
    _navExpanded = false;
    _loaded = false;
  }
}

/// Раздаёт вниз по дереву, размывать ли фон под стеклом.
///
/// Стоит один раз над всем приложением. Стеклянная поверхность спрашивает
/// [GlassScope.blurOf] и перестраивается сама, когда выключатель щёлкнули.
/// Без него (виджет-тест одного компонента) ответ берётся прямо из
/// [GlassPrefs.instance].
class GlassScope extends InheritedNotifier<GlassPrefs> {
  GlassScope({super.key, GlassPrefs? prefs, required super.child})
    : super(notifier: prefs ?? GlassPrefs.instance);

  static bool blurOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<GlassScope>();
    return (scope?.notifier ?? GlassPrefs.instance).blur;
  }
}
