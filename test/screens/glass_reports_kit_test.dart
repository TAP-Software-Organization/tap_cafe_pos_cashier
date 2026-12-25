import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/reports/report_glass.dart';
import 'package:tap_console/utils/glass_prefs.dart';

import '../support/glass_shell.dart';

/// Кирпичи отчётов «Стекла»: таблица, которой тесно, даты в ячейках и
/// названия в полосах.
Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1024, 768);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    shellApp(
      home: Scaffold(body: Center(child: child)),
    ),
  );
  await tester.pumpAndSettle();
}

/// Таблица из двадцати строк и пяти столбцов.
RgTable _table({double date = 110}) => RgTable(
  rowHeight: 46,
  minFlexWidth: 120,
  columns: [
    const RgCol('Сотрудник'),
    RgCol('Открыта', width: date),
    const RgCol('Заказы', width: 110, right: true),
    const RgCol('Выручка', width: 110, right: true),
    const RgCol('Чаевые', width: 110, right: true),
  ],
  rows: [
    for (var i = 0; i < 20; i++)
      RgRow([
        RgText('Сотрудник $i'),
        const RgText('24.12 21:05', color: Colors.black54),
        RgNum('$i'),
        const RgNum('1250.00 m'),
        const RgNum('12.00 m'),
      ]),
  ],
  total: const [RgText('Итого'), null, null, RgNum('25000.00 m'), null],
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  group('таблица листается вбок', () {
    const side = ValueKey('rg-table-sideways');

    testWidgets('полоса прокрутки видна всегда', (tester) async {
      // Нужно 12 + 120 + 440 + 40 = 612; дали 360 — столбцы не ужать.
      await _pump(tester, SizedBox(width: 360, height: 300, child: _table()));
      expect(find.byKey(side), findsOneWidget);
      final bar = tester.widget<Scrollbar>(
        find.ancestor(of: find.byKey(side), matching: find.byType(Scrollbar)),
      );
      expect(bar.thumbVisibility, isTrue);
      // Последний столбец за краем: без полосы об этом не узнать.
      expect(find.text('Чаевые').hitTestable(), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('подвал со стрелками вбок не едет и виден всегда', (
      tester,
    ) async {
      await _pump(tester, SizedBox(width: 360, height: 300, child: _table()));
      final more = find.byType(RgMore);
      expect(more, findsOneWidget);
      // Подвал — не внутри боковой прокрутки.
      expect(
        find.descendant(of: find.byKey(side), matching: more),
        findsNothing,
      );
      final down = find.byIcon(Icons.keyboard_arrow_down);
      expect(down.hitTestable(), findsOneWidget);
      final before = tester.getTopLeft(down);
      final table = tester.getRect(find.byType(RgTable));
      expect(tester.getRect(more).right, lessThanOrEqualTo(table.right));

      await tester.drag(find.byKey(side), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.text('Чаевые').hitTestable(), findsOneWidget);
      // Стрелки на том же месте и нажимаются.
      expect(tester.getTopLeft(down), before);
      expect(down.hitTestable(), findsOneWidget);
      final first = find.text('Сотрудник 0');
      expect(first.hitTestable(), findsOneWidget);
      await tester.tap(down);
      await tester.pumpAndSettle();
      expect(first.hitTestable(), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('таблица, которая входит, — без боковой прокрутки', (
      tester,
    ) async {
      await _pump(tester, SizedBox(width: 700, height: 300, child: _table()));
      expect(find.byKey(side), findsNothing);
      expect(find.byType(RgMore), findsOneWidget);
    });
  });

  group('дата и время не обрезаются', () {
    testWidgets('в ужатом столбце дата стоит целиком', (tester) async {
      // 612 нужно, 520 дали: жёсткие столбцы ужаты до 0,79 — дате остаётся
      // 87 px из 110.
      await _pump(tester, SizedBox(width: 520, height: 300, child: _table()));
      expect(find.byKey(const ValueKey('rg-table-sideways')), findsNothing);
      final date = find.text('24.12 21:05').first;
      final text = tester.widget<Text>(date);
      expect(text.softWrap, isFalse);
      expect(text.overflow, isNot(TextOverflow.ellipsis));
      // Текст не обрезан: нарисован целиком, в одну строку.
      final p = tester.renderObject<RenderParagraph>(date);
      expect(p.didExceedMaxLines, isFalse);
      expect(p.size.width, greaterThanOrEqualTo(p.getMaxIntrinsicWidth(100)));
      expect(tester.takeException(), isNull);
    });

    testWidgets('совсем узкий столбец: дата ужата, но целая', (tester) async {
      await _pump(
        tester,
        const SizedBox(width: 48, child: RgText('24.12.2026 21:05')),
      );
      final date = find.text('24.12.2026 21:05');
      final p = tester.renderObject<RenderParagraph>(date);
      expect(p.didExceedMaxLines, isFalse);
      expect(p.size.width, greaterThanOrEqualTo(p.getMaxIntrinsicWidth(100)));
      // На экране она не шире своего места.
      expect(tester.getSize(find.byType(FittedBox)).width, 48);
    });

    test('что считается датой или временем', () {
      for (final t in [
        '24.12',
        '24.12 21:05',
        '24.12.2026',
        '24.12.2026 21:05',
        '21:05',
        '09:00 – 18:30',
        '25.12 09:02 – …',
        '01.12.2026 – 09.12.2026',
      ]) {
        expect(RgText.isWhen(t), isTrue, reason: t);
      }
      for (final t in [
        'Говядина вырезка',
        'Стол 12',
        '12.00 m',
        'с 10.2026, пока не остановят',
        '—',
        '',
      ]) {
        expect(RgText.isWhen(t), isFalse, reason: t);
      }
    });

    testWidgets('название многоточием режется как раньше', (tester) async {
      await _pump(
        tester,
        const SizedBox(width: 60, child: RgText('Говядина вырезка')),
      );
      expect(find.byType(FittedBox), findsNothing);
      expect(
        tester.widget<Text>(find.text('Говядина вырезка')).overflow,
        TextOverflow.ellipsis,
      );
    });
  });

  group('равенство строкой', () {
    // В шрифте тестов буква подписи — 13 px, цифра числа — 19 px.
    const steps = [
      RgStep('Погашено долгов оплата один', '150.00 m'),
      RgStep('Получено денег', '11930.00 m', op: '='),
    ];

    /// Ужато ли число: FittedBox рисует его уже, чем оно есть.
    bool squeezed(WidgetTester tester, String value) {
      final text = find.text(value);
      final box = find.ancestor(of: text, matching: find.byType(FittedBox));
      return tester.getSize(box.first).width + 0.5 < tester.getSize(text).width;
    }

    testWidgets('тесно: подпись в две строки, число — целиком и не мельче '
        'соседних', (tester) async {
      // Подписи в одну строку: 351 + 190 и поля — в 520 не входят. Раньше
      // ширину делили по буквам подписи, и «Получено денег» получало
      // треть ряда — меньше, чем нужно его числу.
      await _pump(
        tester,
        const SizedBox(width: 520, child: RgBridge(fit: true, steps: steps)),
      );
      expect(squeezed(tester, '11930.00 m'), isFalse);
      expect(squeezed(tester, '150.00 m'), isFalse);
      // Длинная подпись стоит в две строки, без многоточия.
      final label = tester.renderObject<RenderParagraph>(
        find.text('Погашено долгов оплата один'),
      );
      expect(label.didExceedMaxLines, isFalse);
      expect(label.size.height, greaterThan(17));
      expect(tester.takeException(), isNull);
    });

    testWidgets('просторно: подписи в одну строку', (tester) async {
      await _pump(
        tester,
        const SizedBox(width: 760, child: RgBridge(fit: true, steps: steps)),
      );
      final label = tester.renderObject<RenderParagraph>(
        find.text('Погашено долгов оплата один'),
      );
      expect(label.size.height, lessThanOrEqualTo(17));
      expect(squeezed(tester, '11930.00 m'), isFalse);
    });

    testWidgets('число за чертой считается так же', (tester) async {
      await _pump(
        tester,
        const SizedBox(
          width: 720,
          child: RgBridge(
            fit: true,
            steps: steps,
            tail: RgStat(
              label: 'В долг три заказа',
              labelLines: 2,
              value: '700.00 m',
            ),
          ),
        ),
      );
      for (final v in ['11930.00 m', '150.00 m', '700.00 m']) {
        expect(squeezed(tester, v), isFalse, reason: v);
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('название в полосе', () {
    Widget bars({VoidCallback? onTap}) => SizedBox(
      width: 520,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final n in ['Мясо филе', 'Мясо шея'])
            RgBarRow(
              key: ValueKey(n),
              label: n,
              share: 0.5,
              value: '120.00 m',
              sub: '3 накладных',
              pct: '50%',
              onTap: onTap,
            ),
        ],
      ),
    );

    // В шрифте тестов буква — 15 px: «Мясо филе» (135 px) в одну строку
    // места названия (104 px) не входит, как «Говядина вырезка» на кассе.
    testWidgets('в две строки — похожие названия различимы', (tester) async {
      await _pump(tester, bars());
      for (final n in ['Мясо филе', 'Мясо шея']) {
        final label = find.text(n);
        expect(tester.widget<Text>(label).maxLines, 2);
        final p = tester.renderObject<RenderParagraph>(label);
        // Название вошло целиком: без многоточия.
        expect(p.didExceedMaxLines, isFalse, reason: n);
        // И в высоту строки полосы.
        expect(p.size.height, lessThanOrEqualTo(48));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('касание названия показывает его целиком', (tester) async {
      const long = 'Говядина вырезка охлаждённая высший сорт фермерская';
      await _pump(
        tester,
        const SizedBox(
          width: 520,
          child: RgBarRow(label: long, share: 1, value: '120.00 m'),
        ),
      );
      expect(
        tester.renderObject<RenderParagraph>(find.text(long)).didExceedMaxLines,
        isTrue,
      );
      expect(find.byTooltip(long), findsOneWidget);
      await tester.tap(find.text(long));
      await tester.pump(const Duration(milliseconds: 100));
      // Подсказка — второй текст с полным названием, поверх экрана.
      expect(find.text(long), findsNWidgets(2));
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('строка, которая нажимается, по касанию делает своё', (
      tester,
    ) async {
      var taps = 0;
      await _pump(tester, bars(onTap: () => taps++));
      await tester.tap(find.text('Мясо филе'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(taps, 1);
      expect(find.text('Мясо филе'), findsOneWidget);
      // Полное название — по долгому касанию.
      expect(
        tester.widget<Tooltip>(find.byType(Tooltip).first).triggerMode,
        TooltipTriggerMode.longPress,
      );
    });
  });
}
