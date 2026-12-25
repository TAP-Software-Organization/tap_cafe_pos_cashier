import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/theme/app_theme.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/ds/ds.dart';

// Общее для тестов и снимков группы «Оплата, смена, вход, люди».

/// Окна, в которых касса обязана помещаться.
const glassWide = Size(1366, 768);
const glassWindows = Size(1138, 710);
const glassNarrow = Size(1024, 768);

const glassSizes = [glassWide, glassWindows, glassNarrow];

String sizeTag(Size s) => '${s.width.toInt()}';

Future<void> setGlassSize(
  WidgetTester tester,
  Size size, {
  bool softShadows = false,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  // Для снимка тени включают до первого кадра; [glassSnap] вернёт как было.
  if (softShadows) debugDisableShadows = false;
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// Приложение кассы вокруг экрана: тема «Стекла», русский язык, размытие
/// выключено (как на Windows).
Widget glassApp({required Widget home}) {
  final prefs = GlassPrefs()..setBlur(false);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    locale: const Locale('ru'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    // Как в `main.dart`: место под свою клавиатуру отдаётся один раз, над
    // всеми экранами и диалогами.
    builder: (context, page) => GlassScope(
      prefs: prefs,
      child: GlassKeyboardAvoider(child: page!),
    ),
    home: home,
  );
}

/// Снимок с мягкими тенями. В тестах Flutter рисует тени сплошной копией
/// фигуры; для снимка, который смотрят глазами, их включают — и обязательно
/// возвращают как было.
Future<void> glassSnap(WidgetTester tester, String file) async {
  debugDisableShadows = false;
  try {
    await tester.pump();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
  } finally {
    debugDisableShadows = true;
  }
}
