import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/accounting/accounting_tab_screen.dart';
import 'package:tap_console/screens/reports/report_glass.dart';
import 'package:tap_console/models/report_json.dart';
import 'package:tap_console/screens/accounting/accounting_form.dart';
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
      final tabs = find.byKey(const ValueKey('summary-load-tabs'));
      final byDay = find.descendant(
        of: tabs,
        matching: find.text('По дням недели'),
      );
      if (byDay.hitTestable().evaluate().isEmpty) {
        await tester.tap(
          find.descendant(of: tabs, matching: find.byType(GlassPill)).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('По дням недели').last);
      } else {
        await tester.tap(byDay.hitTestable().first);
      }
      await tester.pumpAndSettle();
      expect(find.text('Вс'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('сводка: «Кухня» строкой под графиком, $tag', (tester) async {
      await pumpGlassSummary(tester, size: size);
      final kitchen = find.byKey(const ValueKey('summary-kitchen'));
      await tester.ensureVisible(kitchen);
      await tester.pumpAndSettle();
      expect(find.text('Отказов кухни').hitTestable(), findsOneWidget);
      // Под карточкой графика, а не сбоку и не над ней.
      expect(
        tester.getTopLeft(kitchen).dy,
        greaterThan(
          tester.getBottomLeft(find.byKey(const ValueKey('summary-load'))).dy,
        ),
      );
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

  testWidgets('сводка на 1024: ячейке вторых чисел — ширина по подписи', (
    tester,
  ) async {
    await pumpGlassSummary(tester, size: const Size(1024, 768));
    final stats = find.byKey(const ValueKey('summary-stats'));
    double width(String label) => tester
        .getSize(
          find
              .ancestor(
                of: find.descendant(of: stats, matching: find.text(label)),
                matching: find.byType(RgStat),
              )
              .first,
        )
        .width;
    // Поровну «Отменённых заказов» в свою шестую часть не входило.
    expect(width('Отменённых заказов'), greaterThan(width('Заказов') * 1.5));
    expect(width('Обслуживание'), greaterThan(width('Скидки')));
    expect(tester.takeException(), isNull);
    // На широком экране ячейки равные, как на макете.
    await pumpGlassSummary(tester, size: const Size(1366, 768));
    expect(
      width('Отменённых заказов'),
      moreOrLessEquals(width('Заказов'), epsilon: 1),
    );
  });

  testWidgets('сводка: название блюда целиком — по касанию', (tester) async {
    await pumpGlassSummary(tester, size: const Size(1024, 768));
    const name = 'Шашлык из баранины';
    expect(find.byTooltip(name), findsOneWidget);
    await tester.tap(find.text(name));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(name), findsNWidgets(2));
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  for (final size in _sizes) {
    final tag = '${size.width.round()}×${size.height.round()}';

    testWidgets('форма расхода: плитки статей и своя панель, $tag', (
      tester,
    ) async {
      await pumpGlassAccounting(tester, size: size);
      await tester.tap(find.byKey(const ValueKey('acc-add-expense')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(GlassNumpad), findsOneWidget);
      GlassActionTile save() => tester.widget<GlassActionTile>(
        find.byKey(const ValueKey('acc-expense-save')),
      );
      // Ни статьи, ни суммы — сохранять нечего.
      expect(save().onPressed, isNull);
      await tester.tap(
        find
            .descendant(
              of: find.byType(AccChoiceGrid<String>),
              matching: find.byType(GlassSurface),
            )
            .first,
      );
      await tester.pumpAndSettle();
      for (final k in ['6', '4', '0', ',', '5']) {
        await tester.tap(
          find.descendant(of: find.byType(GlassNumpad), matching: find.text(k)),
        );
        await tester.pump();
      }
      final amount = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const ValueKey('acc-expense-amount')),
          matching: find.byType(EditableText),
        ),
      );
      expect(amount.controller.text, '640,5');
      expect(save().onPressed, isNotNull);
      expect(tester.takeException(), isNull);
      // Назад — без записи.
      await tester.tap(find.byKey(const ValueKey('acc-form-back')));
      await tester.pumpAndSettle();
      expect(find.byType(GlassNumpad), findsNothing);
    });

    testWidgets('формы регулярного расхода и выплаты помещаются, $tag', (
      tester,
    ) async {
      await pumpGlassAccounting(
        tester,
        size: size,
        section: AccSection.recurring,
      );
      await tester.tap(find.byKey(const ValueKey('acc-add-recurring')));
      await tester.pumpAndSettle();
      expect(find.byType(GlassNumpad), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('acc-form-back')));
      await tester.pumpAndSettle();

      await pumpGlassAccounting(
        tester,
        size: size,
        section: AccSection.payroll,
      );
      await tester.tap(find.text('Аманов Мерет').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Выплатить').first);
      await tester.pumpAndSettle();
      expect(find.byType(GlassNumpad), findsOneWidget);
      expect(find.byKey(const ValueKey('acc-entry-save')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('панель формы: день и месяц набираются с точками сами', () {
    var t = '';
    for (final k in '25122026'.split('')) {
      t = accPadAfterKey(AccPadKind.day, t, k);
    }
    expect(t, '25.12.2026');
    expect(accPadAfterBackspace(AccPadKind.day, t), '25.12.202');
    t = '';
    for (final k in '122026'.split('')) {
      t = accPadAfterKey(AccPadKind.month, t, k);
    }
    expect(t, '12.2026');
    // Сумма: одна запятая и два знака после неё.
    t = '';
    for (final k in ['1', ',', ',', '2', '5', '9']) {
      t = accPadAfterKey(AccPadKind.amount, t, k);
    }
    expect(t, '1,25');
  });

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
      final tile = tester.widget<AccAddTile>(find.byKey(ValueKey(key)));
      expect(tile.onPressed, isNull, reason: key);
      final asked = box.calls.length;
      await tester.tap(find.byKey(ValueKey(key)), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(box.calls, hasLength(asked), reason: key);
    }
  });

  testWidgets('раздел загрузился — «Добавить» включена', (tester) async {
    await pumpGlassAccounting(tester, size: _sizes.first);
    final tile = tester.widget<AccAddTile>(
      find.byKey(const ValueKey('acc-add-expense')),
    );
    expect(tile.onPressed, isNotNull);
    // Подпись плитки — в две строки, не мельче 13 px.
    final label = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('acc-add-expense')),
        matching: find.byType(Text),
      ),
    );
    expect(label.data, 'Добавить\nрасход');
    expect(label.style!.fontSize, greaterThanOrEqualTo(13));
  });

  testWidgets('вкладки бухгалтерии — сегментом', (tester) async {
    for (final size in _sizes) {
      await pumpGlassAccounting(tester, size: size);
      expect(find.byKey(const ValueKey('acc-sections')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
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
    // Форма во весь экран: заголовок — в верхней полосе, рядом «Сохранить».
    expect(find.byKey(const ValueKey('acc-template-save')), findsOneWidget);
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
