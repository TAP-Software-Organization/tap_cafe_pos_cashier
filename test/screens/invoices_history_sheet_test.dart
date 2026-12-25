import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/receiving.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/stock/invoices_history_sheet.dart';
import 'package:tap_console/screens/stock/movement_history_sheet.dart';
import 'package:tap_console/services/stock_api_service.dart';

/// Прошлые приходы (Расул, 16 дек 2026): «давай сделаем так, чтобы можно
/// было видеть прежние приходы, точно так же как мы сделали инвентаризацию».
///
/// Смотреть сюда идут, когда себестоимость выглядит дико — например, багет
/// по сто манатов за килограмм.
class _FakeStock extends StockApiService {
  _FakeStock({this.list, this.full, this.failWith, this.suppliers});

  final List<SupplyInvoiceSummary>? list;
  final SupplyInvoiceFull? full;
  final String? failWith;
  final List<SupplierOption>? suppliers;
  final List<String> opened = [];

  /// Фильтры (Расул, 18 дек 2026): экран спрашивает период, поставщика и
  /// склад, а подделка запоминает, с чем её позвали.
  Map<String, dynamic> lastAsk = const {};

  @override
  Future<List<SupplyInvoiceSummary>> invoices({
    String? supplierId,
    String? storagePlaceId,
    DateTime? from,
    DateTime? to,
    int? take,
    int? skip,
  }) async {
    lastAsk = {
      'supplierId': supplierId,
      'storagePlaceId': storagePlaceId,
      'from': from,
      'take': take,
      'skip': skip,
    };
    if (failWith != null) throw Exception(failWith);
    if ((skip ?? 0) > 0) return const [];
    return list ?? const [];
  }

  @override
  Future<ReceivingOptions> receivingOptions() async => ReceivingOptions(
    products: const [],
    suppliers: suppliers ?? const [],
    places: const [],
  );

  @override
  Future<SupplyInvoiceFull> invoice(String id) async {
    opened.add(id);
    return full ?? SupplyInvoiceFull(summary: _summary(), lines: const []);
  }
}

SupplyInvoiceSummary _summary({
  String? supplier = 'Хлебозавод',
  String? number = 'A-17',
  double total = 1000,
  int lines = 1,
  String? who = 'kladovshchik',
}) => SupplyInvoiceSummary(
  id: 'inv-1',
  receivedAt: DateTime(2026, 12, 15, 14, 5),
  total: total,
  lines: lines,
  number: number,
  supplier: supplier,
  placeNameEn: 'Store',
  placeNameRu: 'Склад',
  receivedBy: who,
);

Future<void> _pump(
  WidgetTester tester,
  _FakeStock api, {
  Size size = const Size(1600, 1200),
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = size;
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
        home: Scaffold(body: InvoicesHistorySheet(api: api)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('строка говорит дату, поставщика, номер и сумму', (tester) async {
    await _pump(tester, _FakeStock(list: [_summary()]));

    expect(find.text('15.12 14:05'), findsOneWidget);
    expect(find.text('Хлебозавод'), findsOneWidget);
    expect(find.text('№ A-17'), findsOneWidget);
    expect(find.text('1000.00'), findsOneWidget);
    expect(find.text('1 строк · Склад · принял: kladovshchik'), findsOneWidget);
  });

  testWidgets('приход без поставщика так и помечен', (tester) async {
    await _pump(
      tester,
      _FakeStock(list: [_summary(supplier: null, number: null)]),
    );

    expect(find.text('без поставщика'), findsOneWidget);
  });

  testWidgets('строки тянутся по нажатию и показаны в том, чем принимали', (
    tester,
  ) async {
    final api = _FakeStock(
      list: [_summary()],
      full: SupplyInvoiceFull(
        summary: _summary(),
        lines: const [
          SupplyInvoiceLine(
            productId: 'p-baget',
            nameEn: 'Baguette',
            nameRu: 'Багет',
            enteredQty: 10,
            enteredUnit: 'кг',
            unitPrice: 100,
            lineTotal: 1000,
            baseQty: 10000,
            baseUnit: 'G',
          ),
        ],
      ),
    );
    await _pump(tester, api);

    expect(api.opened, isEmpty);

    await tester.tap(find.text('15.12 14:05'));
    await tester.pumpAndSettle();

    expect(api.opened, ['inv-1']);
    expect(find.text('Багет'), findsOneWidget);
    // Так, как принимали: десять килограммов по сто, а не граммы.
    expect(find.text('10 кг × 100.00'), findsOneWidget);
    expect(find.text('10000 г'), findsOneWidget);
    expect(find.text('1000.00'), findsWidgets);
  });

  testWidgets('приходов ещё не было — так и написано', (tester) async {
    await _pump(tester, _FakeStock(list: const []));

    expect(find.text('Приходов ещё не было'), findsOneWidget);
  });

  testWidgets('бокс отказал — ошибка на экране', (tester) async {
    await _pump(tester, _FakeStock(failWith: 'нет связи с боксом'));

    expect(find.text('нет связи с боксом'), findsOneWidget);
  });

  testWidgets('отменённый в кабинете приход помечен: кто, когда и почему', (
    tester,
  ) async {
    final gone = SupplyInvoiceSummary.fromJson({
      'id': 'inv-2',
      'receivedAt': '2026-12-15T14:05:00.000Z',
      'total': '570',
      'lines': 2,
      'cancelled': {
        'at': '2026-12-16T10:00:00.000Z',
        'by': 'owner',
        'note': 'внесли дважды',
      },
    });
    await _pump(tester, _FakeStock(list: [gone]));

    expect(find.text('отменён'), findsOneWidget);
    expect(find.textContaining('owner'), findsOneWidget);
    expect(find.textContaining('внесли дважды'), findsOneWidget);
    final total = tester.widget<Text>(find.text('570.00'));
    expect(total.style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets('бокс постарше ничего не говорит об отмене — приход обычный', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeStock(
        list: [
          SupplyInvoiceSummary.fromJson({
            'id': 'inv-3',
            'receivedAt': '2026-12-15T14:05:00.000Z',
            'total': '570',
            'lines': 2,
          }),
        ],
      ),
    );
    expect(find.text('отменён'), findsNothing);
    expect(find.text('570.00'), findsOneWidget);
  });

  group('фильтры (Расул, 18 дек 2026)', () {
    testWidgets('открывается месяцем, без поставщика и склада', (tester) async {
      final api = _FakeStock(list: [_summary()]);
      await _pump(tester, api);

      expect(api.lastAsk['supplierId'], isNull);
      expect(api.lastAsk['storagePlaceId'], isNull);
      expect(api.lastAsk['take'], 50);
      final days = DateTime.now()
          .difference(api.lastAsk['from'] as DateTime)
          .inDays;
      expect(days, 30);
    });

    testWidgets('период меняет вопрос к коробке, а не вид списка', (
      tester,
    ) async {
      final api = _FakeStock(list: [_summary()]);
      await _pump(tester, api);

      await tester.tap(find.text('90 дней'));
      await tester.pumpAndSettle();

      expect(
        DateTime.now().difference(api.lastAsk['from'] as DateTime).inDays,
        90,
      );
    });

    testWidgets('всё время — это без периода вовсе', (tester) async {
      final api = _FakeStock(list: [_summary()]);
      await _pump(tester, api);

      await tester.tap(find.text('Всё время'));
      await tester.pumpAndSettle();

      expect(api.lastAsk['from'], isNull);
    });

    testWidgets('поставщик уходит в коробку его собственным id', (
      tester,
    ) async {
      final api = _FakeStock(
        list: [_summary()],
        suppliers: const [
          SupplierOption(id: 's-bread', name: 'Хлебозавод'),
          SupplierOption(id: 's-bazar', name: 'Базар'),
        ],
      );
      await _pump(tester, api);

      await tester.tap(find.text('Базар'));
      await tester.pumpAndSettle();

      expect(api.lastAsk['supplierId'], 's-bazar');

      await tester.tap(find.text('Все поставщики'));
      await tester.pumpAndSettle();

      expect(api.lastAsk['supplierId'], isNull);
    });
  });

  test('движение отмены называется отменой, а не приходом с минусом', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('ru'));
    expect(movementWord(l10n, 'PURCHASE', 5), 'Приход');
    expect(movementWord(l10n, 'PURCHASE', -5), 'Отмена прихода');
    expect(movementWord(l10n, 'WASTE', -5), 'Списание');
    expect(movementWord(l10n, 'WASTE', 5), 'Отмена списания');
    expect(movementWord(l10n, 'COUNT_ADJ', -5), 'Инвентаризация');
  });

  // Облик «Стекло»: журнал — лист в карточке, возврат слева вверху и
  // плиткой внизу справа. Три окна кассы, строка раскрыта.
  for (final size in const [
    Size(1366, 768),
    Size(1138, 710),
    Size(1024, 768),
  ]) {
    testWidgets('без переполнений: '
        '${size.width.toInt()}×${size.height.toInt()}', (tester) async {
      await _pump(
        tester,
        _FakeStock(
          list: [_summary()],
          full: SupplyInvoiceFull(
            summary: _summary(),
            lines: const [
              SupplyInvoiceLine(
                productId: 'p1',
                nameEn: 'Baguette',
                nameRu: 'Багет французский',
                enteredQty: 10,
                unitPrice: 100,
                lineTotal: 1000,
                baseQty: 10000,
                baseUnit: 'G',
              ),
            ],
          ),
          suppliers: const [
            SupplierOption(id: 's1', name: 'Хлебозавод'),
            SupplierOption(id: 's2', name: 'Мясной двор на Гёроглы'),
            SupplierOption(id: 's3', name: 'Овощная база'),
          ],
        ),
        size: size,
      );
      expect(tester.takeException(), isNull);

      // Раскрытая накладная — самое широкое, что здесь бывает.
      await tester.tap(find.text('Хлебозавод').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
