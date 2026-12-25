import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/receiving.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/stock/receiving_sheet.dart';
import 'package:tap_console/services/stock_api_service.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/sections_stock_forms.dart';

/// Typing in a delivery while the driver waits (card #114).
///
/// The sheet is the piece of paper it replaces: every product in one list,
/// and a quantity only against what actually came.
class _FakeStock extends StockApiService {
  _FakeStock(this.options);

  final ReceivingOptions options;
  final List<Map<String, dynamic>> posted = [];
  String? failWith;

  @override
  Future<ReceivingOptions> receivingOptions() async => options;

  @override
  Future<void> receive({
    String? supplierId,
    String? number,
    required List<Map<String, dynamic>> lines,
  }) async {
    if (failWith != null) throw Exception(failWith);
    posted.add({'supplierId': supplierId, 'number': number, 'lines': lines});
  }
}

ReceivingOptions _options() => ReceivingOptions(
  products: const [
    StockProductOption(
      id: 'p-rice',
      nameEn: 'Rice',
      nameRu: 'Рис',
      baseUnit: 'G',
      units: [
        PurchaseUnit(
          id: 'u-sack',
          code: 'мешок',
          factorToBase: 25000,
          isDefault: true,
        ),
      ],
    ),
    StockProductOption(
      id: 'p-salt',
      nameEn: 'Salt',
      nameRu: 'Соль',
      baseUnit: 'G',
      units: [],
    ),
  ],
  suppliers: const [SupplierOption(id: 's-1', name: 'Ак Йол')],
);

/// Клавиша человека: знак и пауза длиннее, чем у сканера.
Future<void> type(
  WidgetTester tester,
  LogicalKeyboardKey key,
  String ch,
) async {
  await tester.sendKeyEvent(key, character: ch);
  await tester.pump(const Duration(milliseconds: 60));
}

Future<void> _pump(WidgetTester tester, _FakeStock api) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1600, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ChangeNotifierProvider<LanguageProvider>.value(
      value: LanguageProvider.instance,
      child: MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ReceivingSheet(key: ValueKey(api), api: api),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// A catalogue long enough that the list runs off the bottom of the screen.
ReceivingOptions _longCatalogue() => ReceivingOptions(
  products: [
    for (var i = 0; i < 60; i++)
      StockProductOption(
        id: 'p-$i',
        nameEn: 'Product $i',
        nameRu: 'Товар $i',
        baseUnit: 'G',
        units: const [],
      ),
  ],
  suppliers: const [],
);

void main() {
  testWidgets(
    'keeps the total and the button on screen however long the list',
    (tester) async {
      // Every product the cafe holds is on this sheet. If the button sat at the
      // end of it, a cashier with a hundred ingredients would scroll past
      // ninety-seven of them to post three lines — with the driver waiting.
      await _pump(tester, _FakeStock(_longCatalogue()));

      final screen =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      final button = tester.getRect(find.text('Принять'));
      final total = tester.getRect(find.text('Итого по накладной'));

      expect(button.bottom, lessThanOrEqualTo(screen));
      expect(total.bottom, lessThanOrEqualTo(screen));
      // И список длиннее панели: дальние строки не просто за краем — они
      // вовсе не построены. Лист ленивый, иначе на складе в 718 позиций
      // касса строила бы полторы тысячи полей ввода на каждый кадр
      // прокрутки.
      expect(find.text('Товар 0'), findsOneWidget);
      expect(find.text('Товар 59'), findsNothing);
    },
  );

  testWidgets('posts without scrolling to the bottom of the catalogue', (
    tester,
  ) async {
    final api = _FakeStock(_longCatalogue());
    await _pump(tester, api);

    await typeReceiving(tester, 'Товар 0', qty: '5');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Принять'));
    await tester.pumpAndSettle();

    expect((api.posted.single['lines'] as List).length, 1);
  });

  testWidgets('lists every product with what it is bought by', (tester) async {
    await _pump(tester, _FakeStock(_options()));

    expect(find.text('Рис'), findsOneWidget);
    expect(find.text('Соль'), findsOneWidget);

    // В чём набирают — в карточке выбранной строки.
    await tester.tap(find.text('Рис'));
    await tester.pumpAndSettle();
    // Says plainly what one unit means on the shelf, so nobody types sacks
    // into a box that counts grams.
    expect(find.widgetWithText(GlassPill, 'мешок'), findsOneWidget);
    expect(find.text('25000 г'), findsOneWidget);
    // Each row can also be typed in its own base unit.
    expect(find.widgetWithText(GlassPill, 'г'), findsOneWidget);

    await tester.tap(find.text('Соль'));
    await tester.pumpAndSettle();
    expect(find.text('мешок'), findsNothing);
    expect(find.widgetWithText(GlassPill, 'г'), findsOneWidget);
  });

  testWidgets('sends only the rows somebody filled in', (tester) async {
    final api = _FakeStock(_options());
    await _pump(tester, api);

    await typeReceiving(tester, 'Рис', qty: '2');
    await typeReceiving(tester, 'Рис', price: '120');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Принять'));
    await tester.pumpAndSettle();

    expect(api.posted.single['lines'], [
      {
        'productId': 'p-rice',
        'quantity': 2.0,
        'unitId': 'u-sack',
        'unitPrice': 120.0,
      },
    ]);
  });

  testWidgets('leaves the unit out for something bought as it is counted', (
    tester,
  ) async {
    final api = _FakeStock(_options());
    await _pump(tester, api);

    await typeReceiving(tester, 'Соль', qty: '500');
    await typeReceiving(tester, 'Соль', price: '0.02');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Принять'));
    await tester.pumpAndSettle();

    final line = (api.posted.single['lines'] as List).single as Map;
    expect(line.containsKey('unitId'), isFalse);
    expect(line['quantity'], 500.0);
  });

  testWidgets('после смены строки клавиатура пишет в количество новой строки, '
      'и обведено одно поле', (tester) async {
    final api = _FakeStock(_options());
    await _pump(tester, api);
    TextField field(String key) => tester.widget<TextField>(
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextField),
      ),
    );

    // Цена строки «Рис» — с клавиатуры: фокус в поле цены.
    await tester.tap(find.text('Рис').first);
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('rcv_price')),
        matching: find.byType(TextField),
      ),
    );
    await tester.pump();
    tester.testTextInput.enterText('120');
    await tester.pump();
    expect(field('rcv_price').controller!.text, '120');
    expect(field('rcv_price').focusNode!.hasFocus, isTrue);

    // Касание другой строки: активным становится её количество — туда же
    // должен уйти и фокус.
    await tester.tap(find.text('Соль').first);
    await tester.pump();
    await tester.pump();
    expect(field('rcv_qty').focusNode!.hasFocus, isTrue);
    expect(field('rcv_price').focusNode!.hasFocus, isFalse);

    tester.testTextInput.enterText('5');
    await tester.pump();
    expect(field('rcv_qty').controller!.text, '5');
    expect(field('rcv_price').controller!.text, isEmpty);

    // И ушло это в «Соль», а цена «Риса» осталась при нём.
    await tester.tap(find.text('Принять'));
    await tester.pumpAndSettle();
    // Рис без количества в накладную не идёт — только строка соли.
    final lines = api.posted.single['lines'] as List;
    expect(lines.single['productId'], 'p-salt');
    expect(lines.single['quantity'], 5);
  });

  testWidgets('касание строки пальцем фокуса полю не даёт (системная '
      'клавиатура не поднимается), а настоящая клавиатура всё равно пишет в '
      'активное поле', (tester) async {
    final api = _FakeStock(_options());
    await _pump(tester, api);
    TextField field(String key) => tester.widget<TextField>(
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextField),
      ),
    );

    // Два касания подряд: ни первая, ни вторая строка фокуса не получают.
    await tester.tap(find.text('Рис').first);
    await tester.pump();
    await tester.pump();
    expect(field('rcv_qty').focusNode!.hasFocus, isFalse);
    await tester.tap(find.text('Соль').first);
    await tester.pump();
    await tester.pump();
    expect(field('rcv_qty').focusNode!.hasFocus, isFalse);
    expect(field('rcv_price').focusNode!.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);

    // USB-блок цифр: «12,5», лишний разделитель не проходит, Backspace
    // стирает последний знак.
    await type(tester, LogicalKeyboardKey.digit1, '1');
    await type(tester, LogicalKeyboardKey.digit2, '2');
    await type(tester, LogicalKeyboardKey.comma, ',');
    await type(tester, LogicalKeyboardKey.period, '.');
    await type(tester, LogicalKeyboardKey.digit5, '5');
    await type(tester, LogicalKeyboardKey.digit7, '7');
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(field('rcv_qty').controller!.text, '12,5');
    expect(field('rcv_price').controller!.text, isEmpty);
  });

  testWidgets('после клавиши касание ПАЛЬЦЕМ по строке фокуса не ставит', (
    tester,
  ) async {
    await _pump(tester, _FakeStock(_options()));
    TextField field(String key) => tester.widget<TextField>(
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextField),
      ),
    );
    await tester.tap(find.text('Рис').first);
    await tester.pump();
    await type(tester, LogicalKeyboardKey.digit3, '3');
    expect(field('rcv_qty').controller!.text, '3');

    await tester.tap(find.text('Соль').first);
    await tester.pump();
    await tester.pump();
    expect(field('rcv_qty').focusNode!.hasFocus, isFalse);
    expect(field('rcv_price').focusNode!.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('серия сканера (знаки чаще 30 мс) в количество не пишется; '
      'длина числа с клавиатуры ограничена', (tester) async {
    await _pump(tester, _FakeStock(_options()));
    TextField field(String key) => tester.widget<TextField>(
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextField),
      ),
    );
    await tester.tap(find.text('Рис').first);
    await tester.pump();

    // Штрихкод: тринадцать цифр по 5 мс.
    for (final ch in '4601234567893'.split('')) {
      await tester.sendKeyEvent(
        LogicalKeyboardKey(0x30 + int.parse(ch)),
        character: ch,
      );
      await tester.pump(const Duration(milliseconds: 5));
    }
    await tester.pump(const Duration(milliseconds: 100));
    expect(field('rcv_qty').controller!.text, isEmpty);

    // После серии человек печатает как обычно.
    await type(tester, LogicalKeyboardKey.digit7, '7');
    expect(field('rcv_qty').controller!.text, '7');

    // Больше двенадцати знаков поле с клавиатуры не берёт.
    for (var i = 0; i < 20; i++) {
      await type(tester, LogicalKeyboardKey.digit1, '1');
    }
    expect(field('rcv_qty').controller!.text.length, 12);
  });

  testWidgets('тому, кто печатает на настоящей клавиатуре, выбор строки '
      'ставит фокус в поле', (tester) async {
    final api = _FakeStock(_options());
    await _pump(tester, api);
    TextField field(String key) => tester.widget<TextField>(
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextField),
      ),
    );

    await tester.tap(find.text('Рис').first);
    await tester.pump();
    await tester.pump();
    expect(field('rcv_qty').focusNode!.hasFocus, isFalse);

    // Напечатал количество на клавиатуре — следующая выбранная строка
    // получает фокус: дальше он печатает как в обычном поле.
    await type(tester, LogicalKeyboardKey.digit3, '3');
    expect(field('rcv_qty').controller!.text, '3');

    // Строку выбирают мышью — человек за клавиатурой.
    await tester.tap(find.text('Соль').first, kind: PointerDeviceKind.mouse);
    await tester.pump();
    await tester.pump();
    expect(field('rcv_qty').focusNode!.hasFocus, isTrue);
    expect(field('rcv_qty').controller!.text, isEmpty);

    tester.testTextInput.enterText('8');
    await tester.pump();
    expect(field('rcv_qty').controller!.text, '8');
  });

  testWidgets('adds the invoice up as it is typed', (tester) async {
    await _pump(tester, _FakeStock(_options()));

    await typeReceiving(tester, 'Рис', qty: '2');
    await typeReceiving(tester, 'Рис', price: '120');
    await tester.pumpAndSettle();

    // The cashier checks this against the paper before pressing anything.
    expect(find.textContaining('240'), findsWidgets);
  });

  /// Расул, 17 дек 2026: «написал, пришло 2 килограмма по 10 манат — рядом
  /// должна появиться общая сумма 20 манат». Считать в уме на каждой строке
  /// накладной приходилось до этого.
  testWidgets('показывает сумму каждой строки, а не только итог', (
    tester,
  ) async {
    await _pump(tester, _FakeStock(_options()));

    await typeReceiving(tester, 'Рис', qty: '2');
    await typeReceiving(tester, 'Рис', price: '10');
    await tester.pumpAndSettle();

    // Два по десять — двадцать, и это видно у самой строки.
    expect(find.text('Сумма'), findsWidgets);
    expect(find.textContaining('20'), findsWidgets);
  });

  /// Пусто, пока не заполнено и то, и другое: нулём накладная не сходится.
  testWidgets('без цены сумма строки молчит', (tester) async {
    await _pump(tester, _FakeStock(_options()));

    await typeReceiving(tester, 'Рис', qty: '2');
    await tester.pumpAndSettle();

    expect(find.text('—'), findsWidgets);
  });

  testWidgets('refuses an empty invoice and says what to do', (tester) async {
    final api = _FakeStock(_options());
    await _pump(tester, api);

    await tester.tap(find.text('Принять'));
    await tester.pumpAndSettle();

    expect(api.posted, isEmpty);
    expect(find.textContaining('количество против того'), findsOneWidget);
  });

  testWidgets('carries the supplier when one is chosen', (tester) async {
    final api = _FakeStock(_options());
    await _pump(tester, api);

    await tester.tap(find.text('Ак Йол'));
    await tester.pumpAndSettle();
    await typeReceiving(tester, 'Рис', qty: '1');
    await typeReceiving(tester, 'Рис', price: '120');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Принять'));
    await tester.pumpAndSettle();

    expect(api.posted.single['supplierId'], 's-1');
  });

  testWidgets('shows what the box said when it refuses', (tester) async {
    final api = _FakeStock(_options())
      ..failWith = 'That purchase unit does not belong';
    await _pump(tester, api);

    await typeReceiving(tester, 'Рис', qty: '1');
    await typeReceiving(tester, 'Рис', price: '120');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Принять'));
    await tester.pumpAndSettle();

    expect(find.textContaining('does not belong'), findsOneWidget);
  });

  testWidgets(
    'says what is left and what it cost last time, in the unit chosen',
    (tester) async {
      final api = _FakeStock(
        ReceivingOptions(
          products: const [
            StockProductOption(
              id: 'p-rice',
              nameEn: 'Rice',
              nameRu: 'Рис',
              baseUnit: 'G',
              onHand: 50000,
              lastPricePerBase: 0.0048,
              units: [
                PurchaseUnit(
                  id: 'u-sack',
                  code: 'мешок',
                  factorToBase: 25000,
                  isDefault: true,
                ),
              ],
            ),
          ],
          suppliers: const [],
        ),
      );
      await _pump(tester, api);

      // В строке таблицы — одной серой строкой.
      expect(
        find.text('Остаток: 2 мешок · Последняя цена: 120.00 m / мешок'),
        findsOneWidget,
      );
      // Единицы и «Подставить» — в карточке выбранной строки.
      await tester.tap(find.text('Рис'));
      await tester.pumpAndSettle();
      // 50 000 g is two sacks; 0.0048 a gram is 120 a sack.
      expect(find.text('Остаток: 2 мешок'), findsOneWidget);
      expect(find.text('Последняя цена: 120.00 m / мешок'), findsOneWidget);

      await tester.tap(find.text('г'));
      await tester.pumpAndSettle();
      expect(find.text('Остаток: 50000 г'), findsOneWidget);

      await tester.tap(find.text('мешок'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Подставить'));
      await tester.pumpAndSettle();
      await typeReceiving(tester, 'Рис', qty: '2');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Принять'));
      await tester.pumpAndSettle();

      expect(api.posted.single['lines'], [
        {
          'productId': 'p-rice',
          'quantity': 2.0,
          'unitId': 'u-sack',
          'unitPrice': 120.0,
        },
      ]);
    },
  );

  testWidgets('offers кг for grams nobody gave a unit, and sends grams', (
    tester,
  ) async {
    final api = _FakeStock(
      ReceivingOptions.fromJson({
        'products': [
          {
            'id': 'p-tom',
            'nameEn': 'Tomato',
            'nameRu': 'Помидоры',
            'baseUnit': 'G',
            'units': [],
          },
        ],
        'suppliers': [],
      }),
    );
    await _pump(tester, api);

    await tester.tap(find.text('Помидоры'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(GlassPill, 'кг'), findsOneWidget);
    // 5 kg at 30 a kilo: the box has no кг row, so it gets grams and a price per gram.
    await typeReceiving(tester, 'Помидоры', qty: '5');
    await typeReceiving(tester, 'Помидоры', price: '30');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Принять'));
    await tester.pumpAndSettle();

    final line = (api.posted.single['lines'] as List).single as Map;
    expect(line.containsKey('unitId'), isFalse);
    expect(line['quantity'], 5000.0);
    expect(line['unitPrice'], closeTo(0.03, 1e-9));
  });

  testWidgets('narrows the list as the cashier searches', (tester) async {
    await _pump(tester, _FakeStock(_options()));

    // Поиск открывает лупа в шапке листа.
    await tester.tap(find.byTooltip('Найти продукт'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(DsSearchField),
        matching: find.byType(TextField),
      ),
      'сол',
    );
    await tester.pumpAndSettle();

    expect(find.text('Соль'), findsOneWidget);
    expect(find.text('Рис'), findsNothing);
  });
}
