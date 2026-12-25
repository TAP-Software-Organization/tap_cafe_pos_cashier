import 'package:intl/intl.dart';

import '../providers/language_provider.dart';

/// Формат даты на языке кассы: «25 дек.», а не «25 Dec» в русской кассе.
///
/// `DateFormat(pattern)` без локали берёт `Intl.defaultLocale`, а его касса
/// не выставляет — названия месяцев и дней выходили по-английски при любом
/// языке. Туркменских названий в intl нет: там остаётся общий вид, как и у
/// английской кассы.
///
/// Данные языка подгружает `GlobalMaterialLocalizations` при старте; если
/// их ещё нет (тест без делегатов, очень ранний кадр), общий вид лучше, чем
/// падение.
DateFormat cashierDateFormat(String pattern) {
  final locale = cashierDateLocale;
  if (locale != null) {
    try {
      return DateFormat(pattern, locale);
    } catch (_) {
      // Данные языка не загружены.
    }
  }
  return DateFormat(pattern);
}

/// Локаль intl для языка кассы; null — общий (английский) вид.
String? get cashierDateLocale => switch (LanguageProvider.instance.lang) {
  'ru' => 'ru',
  _ => null,
};
