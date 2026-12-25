import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/reports/report_kit.dart';
import 'package:tap_console/screens/reports/reports_tab_screen.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/glass_reports_fixture.dart';

/// Отчёты «Стекла» на трёх окнах кассы: ни один раздел не переполняется.
/// Переполнение Flutter считает ошибкой теста, так что «открылся и не
/// упал» и есть проверка.
const _sizes = [Size(1366, 768), Size(1138, 710), Size(1024, 768)];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  for (final size in _sizes) {
    final tag = '${size.width.round()}×${size.height.round()}';

    testWidgets('каждый раздел отчётов помещается, $tag', (tester) async {
      await pumpGlassReports(tester, size: size);
      for (final s in ReportSection.values) {
        if (s == ReportSection.tableTime) continue;
        await openGlassReport(tester, s);
        expect(tester.takeException(), isNull, reason: '$s');
        expect(find.text('Не удалось построить отчёт.'), findsNothing);
      }
    });

    testWidgets('вкладки «Продаж» помещаются, $tag', (tester) async {
      await pumpGlassReports(tester, size: size);
      for (final label in [
        'Откуда выручка',
        'По каналам',
        'По часам',
        'По дням недели',
        'Выручка по дням',
        'По дням',
      ]) {
        // В тестовом шрифте карточки выше, и вкладки уезжают под экран.
        await tester.ensureVisible(find.byType(GlassTabs<String>));
        await tester.pumpAndSettle();
        final tab = find.descendant(
          of: find.byType(RpTabs),
          matching: find.text(label),
        );
        if (tab.hitTestable().evaluate().isEmpty) {
          // Не вошла в ряд — лежит в списке под последней таблеткой.
          await tester.tap(
            find.descendant(
              of: find.byType(RpTabs),
              matching: find.byIcon(Icons.expand_more),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(label), findsWidgets, reason: label);
          await tester.tap(find.text(label).last);
        } else {
          await tester.tap(tab.hitTestable().first);
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: label);
      }
    });

    testWidgets('экран категории блюд помещается, $tag', (tester) async {
      await pumpGlassReports(tester, size: size);
      await openGlassReport(tester, ReportSection.dishes);
      await tester.tap(find.text('Шашлыки').first);
      await tester.pumpAndSettle();
      expect(find.text('Все блюда'), findsOneWidget);
      expect(find.text('Назад'), findsOneWidget);
      expect(find.text('Печать'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Назад'));
      await tester.pumpAndSettle();
      expect(find.text('Все блюда'), findsNothing);
    });
  }

  testWidgets('«Общий отчёт» стоит первым, но открываются «Продажи»', (
    tester,
  ) async {
    final box = await pumpGlassReports(tester, size: _sizes.first);
    final first = tester.getTopLeft(
      find.byKey(const ValueKey('report-section-complex')),
    );
    final sales = tester.getTopLeft(
      find.byKey(const ValueKey('report-section-sales')),
    );
    expect(first.dy, lessThan(sales.dy));
    // Заход во вкладку — один отчёт, как и раньше.
    // (Второй раз — когда бокс прислал смены и период стал текущей сменой.)
    expect(box.asked.map((a) => a.$1).toSet(), {'shifts', 'sales'});
  });

  testWidgets('«Общий отчёт» спрашивает только существующие отчёты', (
    tester,
  ) async {
    final box = await pumpGlassReports(tester, size: _sizes.first);
    box.asked.clear();
    await openGlassReport(tester, ReportSection.complex);
    expect(box.asked.map((a) => a.$1).toSet(), {
      'sales',
      'dishes',
      'staff',
      'cancellations',
      'debts',
      'shift-cash',
    });
    // За ту же смену, что и остальные отчёты.
    expect(box.asked.firstWhere((a) => a.$1 == 'sales').$2, {
      'shiftIds': 's-today',
    });
    expect(box.asked.firstWhere((a) => a.$1 == 'debts').$2, {'status': 'open'});
    expect(find.text('Оплаты'), findsOneWidget);
    expect(find.text('Типы заказа'), findsOneWidget);
    expect(find.text('Шашлык из баранины'), findsOneWidget);
    expect(find.text('Мерген'), findsOneWidget);
    expect(find.text('Отмены и долги'), findsOneWidget);
  });

  testWidgets('«Общий отчёт»: чего бокс не отдал, того на листе нет', (
    tester,
  ) async {
    final answers = glassReportAnswers()
      ..remove('dishes')
      ..remove('staff')
      ..remove('cancellations')
      ..remove('debts')
      ..remove('shift-cash');
    await pumpGlassReports(tester, size: _sizes.first, answers: answers);
    await openGlassReport(tester, ReportSection.complex);
    expect(find.text('Оплаты'), findsOneWidget);
    expect(find.text('Отмены и долги'), findsNothing);
    expect(find.text('Должно быть в кассе'), findsNothing);
    expect(find.text('Обновите бокс до 1.1.13'), findsNothing);
  });

  testWidgets('касса: «В кассе на открытие» — число бокса, как есть', (
    tester,
  ) async {
    await pumpGlassReports(tester, size: _sizes.first);
    await openGlassReport(tester, ReportSection.cash);
    final line = find.byKey(const ValueKey('shift-opening-cash'));
    expect(line, findsNWidgets(2));
    expect(
      find.descendant(of: line.first, matching: find.text('+1380.00 m')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: line.last, matching: find.text('+300.00 m')),
      findsOneWidget,
    );
  });

  testWidgets('касса: бокс без суммы на открытие — строки нет', (tester) async {
    final answers = glassReportAnswers();
    final cash = answers['shift-cash']! as Map<String, dynamic>;
    for (final s in cash['shifts'] as List) {
      (s as Map<String, dynamic>).remove('openingCash');
    }
    await pumpGlassReports(tester, size: _sizes.first, answers: answers);
    await openGlassReport(tester, ReportSection.cash);
    expect(find.byKey(const ValueKey('shift-opening-cash')), findsNothing);
    expect(find.text('В кассе на открытие'), findsNothing);
  });
}
