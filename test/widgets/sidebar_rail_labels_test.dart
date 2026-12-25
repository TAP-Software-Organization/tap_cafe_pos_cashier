import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/models/dashboard_tab.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/console_sidebar.dart';

import '../support/glass_shell.dart';
import '../support/preview_fonts.dart';

/// Подпись под значком закрытой шторки — 12 px и не мельче.
///
/// Она лежит в `FittedBox(scaleDown)`: если слово шире плашки, оно молча
/// ужимается — «Бухгалтерия» в полосе 72 px рисовалась примерно в 10 px.
/// Тест меряет настоящим шрифтом (Nunito), а не квадратами Ahem: на каждом
/// языке, для каждого раздела, выбранного (жирнее и шире) и нет, в обычной
/// полосе и в узкой, подпись должна входить без ужатия.
void main() {
  setUpAll(loadPreviewFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
  });

  tearDown(() => LanguageProvider.instance.setLanguage('ru'));

  for (final size in const [
    Size(1366, 768),
    Size(1024, 768),
    Size(1138, 710),
  ]) {
    for (final lang in const ['ru', 'tm', 'en']) {
      testWidgets('подписи шторки не ужимаются: '
          '${size.width.toInt()}×${size.height.toInt()}, $lang', (
        tester,
      ) async {
        LanguageProvider.instance.setLanguage(lang);

        for (final selected in DashboardTab.values) {
          await pumpShell(tester, size: size, selected: selected);
          await tester.pump();
          expect(tester.takeException(), isNull);

          final boxes = find.descendant(
            of: find.byType(ConsoleSidebar),
            // Только подписи: контурный значок тоже лежит в FittedBox, но
            // вписан целиком (`contain`), а не ужимается.
            matching: find.byWidgetPredicate(
              (w) => w is FittedBox && w.fit == BoxFit.scaleDown,
            ),
          );
          // Двенадцать разделов и «Выйти».
          expect(boxes, findsNWidgets(DashboardTab.values.length + 1));

          for (final box in boxes.evaluate()) {
            final fitted = box.renderObject! as RenderBox;
            final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(
                of: find.byElementPredicate((e) => e == box),
                matching: find.byType(RichText),
              ),
            );
            final label = paragraph.text.toPlainText();
            expect(
              paragraph.text.style!.fontSize,
              12,
              reason: 'подпись «$label» задана не 12 px',
            );
            expect(
              paragraph.size.width,
              lessThanOrEqualTo(fitted.size.width + 0.01),
              reason:
                  '«$label» ($lang, выбран ${selected.name}) шире плашки: '
                  '${paragraph.size.width.toStringAsFixed(1)} > '
                  '${fitted.size.width.toStringAsFixed(1)} — FittedBox ужмёт '
                  'её мельче 12 px',
            );
          }
        }
      });
    }
  }

  testWidgets('короткая подпись — только под значком: подсказка и раскрытая '
      'шторка называют раздел полностью', (tester) async {
    LanguageProvider.instance.setLanguage('ru');
    await pumpShell(tester, size: const Size(1024, 768));

    expect(find.text('Управл.'), findsOneWidget);
    expect(find.text('Проверка'), findsOneWidget);
    expect(find.text('Бухгалт.'), findsOneWidget);
    expect(find.byTooltip('Управление'), findsOneWidget);
    expect(find.byTooltip('На проверке'), findsOneWidget);
    expect(find.byTooltip('Бухгалтерия'), findsOneWidget);

    await pumpShell(tester, size: const Size(1024, 768), expanded: true);
    expect(find.text('Управление'), findsOneWidget);
    expect(find.text('На проверке'), findsOneWidget);
    expect(find.text('Бухгалтерия'), findsOneWidget);
    expect(find.text('Управл.'), findsNothing);
  });

  testWidgets('в обычной полосе 88 px «Управление» и «Акции» — полностью', (
    tester,
  ) async {
    LanguageProvider.instance.setLanguage('ru');
    await pumpShell(tester, size: const Size(1366, 768));

    expect(find.text('Управление'), findsOneWidget);
    expect(find.text('Акции'), findsOneWidget);
    expect(find.text('Управл.'), findsNothing);
  });
}
