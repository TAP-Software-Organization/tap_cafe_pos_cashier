import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/reports/reports_tab_screen.dart';
import 'package:tap_console/utils/glass_prefs.dart';

import '../support/glass_reports_fixture.dart';
import '../support/preview_fonts.dart';

/// Отчёт «Блюда»: категории в две колонки, и таблице блюд на экране
/// 1366×768 хватает места на пять строк.
///
/// Тест идёт настоящими шрифтами кассы: высоты считаются те же, что увидит
/// кассир (в шрифте Ahem подписи шире и переносятся иначе).
const _screen = Size(1366, 768);

/// Категория подставного бокса.
Map<String, dynamic> _cat(String name, int qty, int revenue) => {
  'category': name,
  'categoryRu': name,
  'categoryId': name,
  'qty': qty,
  'revenue': revenue,
};

void main() {
  setUpAll(loadPreviewFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  Finder cat(String name) => find.byKey(ValueKey('dishes-cat-$name'));

  /// Сколько первых строк таблицы блюд видно целиком, не листая.
  int rowsOnScreen(WidgetTester tester) {
    var n = 0;
    while (true) {
      final row = find.byKey(ValueKey('dish-row-$n'));
      if (row.evaluate().isEmpty) return n;
      final rect = tester.getRect(row);
      if (rect.bottom > _screen.height) return n;
      if (row.hitTestable().evaluate().isEmpty) return n;
      n++;
    }
  }

  testWidgets('таблица блюд показывает не меньше пяти строк на 1366×768', (
    tester,
  ) async {
    await pumpGlassReports(tester, size: _screen);
    await openGlassReport(tester, ReportSection.dishes);
    expect(rowsOnScreen(tester), greaterThanOrEqualTo(5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('категорий много — пять строк блюд всё равно на экране', (
    tester,
  ) async {
    final answers = glassReportAnswers();
    final dishes = answers['dishes']! as Map<String, dynamic>;
    dishes['categories'] = [
      for (var i = 0; i < 14; i++) _cat('Категория ${i + 1}', 20 - i, 900 - i),
    ];
    await pumpGlassReports(tester, size: _screen, answers: answers);
    await openGlassReport(tester, ReportSection.dishes);
    expect(rowsOnScreen(tester), greaterThanOrEqualTo(5));
    // Категории, которые не вошли, листаются внутри своей карточки.
    final card = tester.getRect(
      find.byKey(const ValueKey('dishes-categories')),
    );
    expect(cat('Категория 1').hitTestable(), findsOneWidget);
    expect(cat('Категория 14').hitTestable(), findsNothing);
    await tester.drag(cat('Категория 3'), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(cat('Категория 14').hitTestable(), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const ValueKey('dishes-categories'))),
      card,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('категории — в две колонки, ячейки по 44 px и не налезают', (
    tester,
  ) async {
    await pumpGlassReports(tester, size: _screen);
    await openGlassReport(tester, ReportSection.dishes);
    final names = ['Шашлыки', 'Горячие блюда', 'Бар', 'Салаты', 'Кальян'];
    final rects = [for (final n in names) tester.getRect(cat(n))];
    // По порядку денег: слева направо и вниз.
    expect(rects[0].top, rects[1].top);
    expect(rects[0].left, lessThan(rects[1].left));
    expect(rects[2].top, greaterThan(rects[0].top));
    expect(rects[2].left, rects[0].left);
    expect(rects[3].top, rects[2].top);
    expect(rects[4].left, rects[0].left);
    for (var i = 0; i < rects.length; i++) {
      expect(rects[i].height, greaterThanOrEqualTo(44), reason: names[i]);
      expect(rects[i].width, greaterThanOrEqualTo(150), reason: names[i]);
      for (var j = i + 1; j < rects.length; j++) {
        expect(
          rects[i].overlaps(rects[j]),
          isFalse,
          reason: '${names[i]} / ${names[j]}',
        );
      }
    }
    // В ячейке — то же, что было в строке: штуки, сумма и доля.
    for (final t in ['73 шт', '6190.00 m', '57%']) {
      expect(
        find.descendant(of: cat('Шашлыки'), matching: find.text(t)),
        findsOneWidget,
        reason: t,
      );
    }
    // Карточка ABC — той же высоты, рядом.
    final cats = tester.getRect(
      find.byKey(const ValueKey('dishes-categories')),
    );
    final abc = tester.getRect(find.byKey(const ValueKey('dishes-abc')));
    expect(abc.top, cats.top);
    expect(abc.height, cats.height);
    expect(abc.left, greaterThanOrEqualTo(cats.right));
  });

  testWidgets('касание ячейки открывает категорию', (tester) async {
    await pumpGlassReports(tester, size: _screen);
    await openGlassReport(tester, ReportSection.dishes);
    await tester.tap(cat('Бар'));
    await tester.pumpAndSettle();
    expect(find.text('Все блюда'), findsOneWidget);
    expect(find.textContaining('доля считается внутри'), findsOneWidget);
  });

  testWidgets('на 1024 и 1138 ряд категорий не переполняется', (tester) async {
    for (final size in const [Size(1138, 710), Size(1024, 768)]) {
      await pumpGlassReports(tester, size: size);
      await openGlassReport(tester, ReportSection.dishes);
      expect(cat('Шашлыки'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$size');
    }
  });
}
