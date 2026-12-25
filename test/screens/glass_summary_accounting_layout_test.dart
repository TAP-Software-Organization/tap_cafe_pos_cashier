import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/accounting/accounting_tab_screen.dart';
import 'package:tap_console/screens/summary_tab_screen.dart';
import 'package:tap_console/models/report_json.dart';
import 'package:tap_console/screens/accounting/accounting_kit.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/accounting_fake_box.dart';

import '../support/glass_summary_acc_fixture.dart';

/// «Сводка» и «Бухгалтерия» «Стекла» на трёх окнах кассы: ничего не
/// переполняется (переполнение Flutter считает ошибкой теста).
const _sizes = [Size(1366, 768), Size(1138, 710), Size(1024, 768)];

/// Бокс, у которого часть маршрутов не отвечает (сеть, сбой — не 404).
class _Broken extends AccFakeBox {
  _Broken(this.paths);

  final Set<String> paths;

  @override
  Future<ReportJson> request(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, dynamic>? body,
  }) {
    if (paths.contains(path)) {
      calls.add((method, path, query, body));
      throw Exception('connection reset');
    }
    return super.request(method, path, query: query, body: body);
  }
}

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

    testWidgets('сводка листается до «Кухни», $tag', (tester) async {
      await pumpGlassSummary(tester, size: size);
      await tester.drag(
        find.descendant(
          of: find.byType(SummaryTabScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(find.text('Отказов кухни').hitTestable(), findsOneWidget);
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

  testWidgets('статьи не пришли — «Добавить» говорит об этом, а не падает', (
    tester,
  ) async {
    for (final (section, key) in const [
      (AccSection.expenses, 'acc-add-expense'),
      (AccSection.recurring, 'acc-add-recurring'),
    ]) {
      await pumpGlassAccounting(
        tester,
        size: _sizes.first,
        section: section,
        box: _Broken(const {'/accounting/categories'}),
      );
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: key);
      expect(find.byType(SnackBar), findsOneWidget, reason: key);
      expect(find.byKey(const ValueKey('acc-expense-save')), findsNothing);
    }
  });

  testWidgets('раздел не загрузился — «Добавить» выключена', (tester) async {
    for (final (section, key, path) in const [
      (AccSection.expenses, 'acc-add-expense', '/accounting/expenses'),
      (AccSection.recurring, 'acc-add-recurring', '/accounting/recurring'),
    ]) {
      final box = _Broken({path});
      await pumpGlassAccounting(
        tester,
        size: _sizes.first,
        section: section,
        box: box,
      );
      expect(find.byType(AccProblem), findsOneWidget, reason: key);
      final tile = tester.widget<GlassActionTile>(find.byKey(ValueKey(key)));
      expect(tile.onPressed, isNull, reason: key);
      final asked = box.calls.length;
      await tester.tap(find.byKey(ValueKey(key)), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(box.calls, hasLength(asked), reason: key);
    }
  });

  testWidgets('раздел загрузился — «Добавить» включена', (tester) async {
    await pumpGlassAccounting(tester, size: _sizes.first);
    final tile = tester.widget<GlassActionTile>(
      find.byKey(const ValueKey('acc-add-expense')),
    );
    expect(tile.onPressed, isNotNull);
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
