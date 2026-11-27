import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Supported API language codes: tm (Turkmen), ru (Russian), en (English).
/// Flutter locale: tk for Turkmen (tm not in ISO 639-1).
class LanguageProvider extends ChangeNotifier {
  LanguageProvider._();
  static final LanguageProvider _instance = LanguageProvider._();
  static LanguageProvider get instance => _instance;

  static const List<String> _supported = ['tm', 'ru', 'en'];

  /// Касса открывается по-русски.
  ///
  /// По-английски её не читает никто: кассы стоят в Ашхабаде, и первым, что
  /// видел человек, включивший кассу, был чужой язык и таблетка «EN» в
  /// углу, которую надо нажать дважды. Туркменский и английский остаются —
  /// их выбирают, а не получают по умолчанию.
  String _lang = 'ru';

  /// Current language code for API: tm, ru, or en.
  String get lang => _lang;

  /// Display label (uppercase): TM, RU, EN.
  String get displayLabel => _lang.toUpperCase();

  /// Flutter Locale for MaterialApp. Use 'en' when tm (Material delegates don't support tk).
  Locale get flutterLocale => Locale(_lang == 'tm' ? 'en' : _lang);

  /// Cycles through tm -> ru -> en -> tm.
  void cycleLanguage() {
    final idx = _supported.indexOf(_lang);
    final nextIdx = (idx + 1) % _supported.length;
    _lang = _supported[nextIdx];
    notifyListeners();
  }

  void setLanguage(String lang) {
    final normalized = lang.toLowerCase();
    if (_supported.contains(normalized) && _lang != normalized) {
      _lang = normalized;
      notifyListeners();
    }
  }
}
