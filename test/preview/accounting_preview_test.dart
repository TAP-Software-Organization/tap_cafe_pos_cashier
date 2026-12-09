@Tags(['preview'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/screens/accounting/accounting_tab_screen.dart';

import '../support/accounting_fake_box.dart';

/// «Бухгалтерия» на кассе: как выглядят вкладки на данных бокса. Картинка,
/// потому что это вещь, на которую смотрят; поведение держит
/// test/screens/accounting_tab_screen_test.dart.
///
///   Посмотреть:  flutter test --tags preview --run-skipped
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens
Future<void> _loadFonts() async {
  final loader = FontLoader('InterDisplay');
  for (final path in const [
    'assets/fonts/inter/InterDisplay-Regular.ttf',
    'assets/fonts/inter/InterDisplay-Medium.ttf',
    'assets/fonts/inter/InterDisplay-SemiBold.ttf',
    'assets/fonts/inter/InterDisplay-Bold.ttf',
  ]) {
    loader.addFont(
      File(path).readAsBytes().then((b) => ByteData.view(b.buffer)),
    );
  }
  await loader.load();

  for (
    var dir = File(Platform.resolvedExecutable).parent;
    dir.path != dir.parent.path;
    dir = dir.parent
  ) {
    final icons = File('${dir.path}/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final glyphs = FontLoader('MaterialIcons');
      glyphs.addFont(icons.readAsBytes().then((b) => ByteData.view(b.buffer)));
      await glyphs.load();
      break;
    }
  }
}

void main() {
  setUpAll(_loadFonts);

  for (final (section, file) in const [
    (AccSection.expenses, 'accounting_expenses.png'),
    (AccSection.recurring, 'accounting_recurring.png'),
    (AccSection.profit, 'accounting_profit.png'),
    (AccSection.cash, 'accounting_cash.png'),
    (AccSection.payroll, 'accounting_payroll.png'),
    (AccSection.categories, 'accounting_categories.png'),
  ]) {
    testWidgets('$section', (tester) async {
      await pumpAccounting(
        tester,
        section: section,
        size: const Size(1280, 860),
      );
      await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
    });
  }

  testWidgets('an older box', (tester) async {
    await pumpAccounting(
      tester,
      box: AccFakeBox(tooOld: true),
      size: const Size(1280, 600),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('accounting_box_too_old.png'),
    );
  });
}
