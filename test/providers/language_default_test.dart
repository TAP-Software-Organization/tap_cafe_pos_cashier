import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/providers/language_provider.dart';

/// Касса открывается по-русски.
///
/// Кассы стоят в Ашхабаде, и первым, что видел человек, включивший кассу,
/// был английский — язык, на котором её здесь не читает никто, — и таблетка
/// «EN» в углу, которую надо нажать дважды, чтобы дойти до русского.
void main() {
  test('язык по умолчанию — русский', () {
    expect(LanguageProvider.instance.lang, 'ru');
  });

  test('остальные языки на месте, их выбирают', () {
    final lang = LanguageProvider.instance;
    addTearDown(() => lang.setLanguage('ru'));

    lang.cycleLanguage();
    expect(lang.lang, 'en');
    lang.cycleLanguage();
    expect(lang.lang, 'tm');
    lang.cycleLanguage();
    expect(lang.lang, 'ru');
  });
}
