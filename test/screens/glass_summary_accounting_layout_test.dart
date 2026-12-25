import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/accounting/accounting_tab_screen.dart';
import 'package:tap_console/utils/glass_prefs.dart';

import '../support/glass_summary_acc_fixture.dart';

/// «Сводка» и «Бухгалтерия» «Стекла» на трёх окнах кассы: ничего не
/// переполняется (переполнение Flutter считает ошибкой теста).
const _sizes = [Size(1366, 768), Size(1138, 710), Size(1024, 768)];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  for (final size in _sizes) {
    final tag = '${size.width.round()}×${size.height.round()}';

    testWidgets('сводка помещается, $tag', (tester) async {
      await pumpGlassSummary(tester, size: size);
      expect(find.text('Получено денег'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('По дням недели'));
      await tester.pumpAndSettle();
      expect(find.text('Вс'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final section in AccSection.values) {
      testWidgets('бухгалтерия, ${section.name}, помещается, $tag', (
        tester,
      ) async {
        await pumpGlassAccounting(tester, size: size, section: section);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('«Добавить» — в правой колонке, у расходов и регулярных', (
    tester,
  ) async {
    await pumpGlassAccounting(tester, size: _sizes.first);
    expect(find.byKey(const ValueKey('acc-add-expense')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('acc-add-expense')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('acc-expense-save')), findsOneWidget);
  });

  testWidgets('регулярные: «Добавить» открывает форму шаблона', (tester) async {
    await pumpGlassAccounting(
      tester,
      size: _sizes.first,
      section: AccSection.recurring,
    );
    expect(find.byKey(const ValueKey('acc-add-expense')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('acc-add-recurring')));
    await tester.pumpAndSettle();
    expect(find.text('Добавить регулярный расход'), findsWidgets);
  });

  testWidgets('без права вести бухгалтерию «Добавить» нет нигде', (
    tester,
  ) async {
    for (final section in AccSection.values) {
      await pumpGlassAccounting(
        tester,
        size: _sizes.first,
        section: section,
        canManage: false,
      );
      expect(find.byIcon(Icons.add), findsNothing, reason: section.name);
    }
  });

  testWidgets('у прибыли, кассы, зарплаты и статей «Добавить» нет', (
    tester,
  ) async {
    for (final section in const [
      AccSection.categories,
      AccSection.profit,
      AccSection.cash,
      AccSection.payroll,
    ]) {
      await pumpGlassAccounting(tester, size: _sizes.first, section: section);
      expect(find.byKey(const ValueKey('acc-add-expense')), findsNothing);
      expect(find.byKey(const ValueKey('acc-add-recurring')), findsNothing);
    }
  });
}
