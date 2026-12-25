import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/utils/date_locale.dart';

/// Даты на экране — на языке кассы, а не всегда по-английски.
void main() {
  final day = DateTime(2026, 12, 25, 18, 5);

  setUpAll(() => initializeDateFormatting('ru'));
  tearDown(() => LanguageProvider.instance.setLanguage('ru'));

  test('русская касса: месяц по-русски', () {
    LanguageProvider.instance.setLanguage('ru');
    expect(cashierDateFormat('d MMM').format(day), startsWith('25 дек'));
    expect(cashierDateFormat('d MMMM').format(day), '25 декабря');
  });

  test('английская касса: общий вид', () {
    LanguageProvider.instance.setLanguage('en');
    expect(cashierDateFormat('d MMM').format(day), '25 Dec');
  });

  test('туркменская касса: названий в intl нет — общий вид, без падения', () {
    LanguageProvider.instance.setLanguage('tm');
    expect(cashierDateFormat('d MMM').format(day), '25 Dec');
  });

  test('числовые образцы от языка не зависят', () {
    for (final lang in const ['ru', 'en', 'tm']) {
      LanguageProvider.instance.setLanguage(lang);
      expect(
        cashierDateFormat('dd.MM.yyyy HH:mm').format(day),
        '25.12.2026 18:05',
      );
      expect(cashierDateFormat('HH:mm').format(day), '18:05');
    }
  });
}
