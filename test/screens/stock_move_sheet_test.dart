import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/receiving.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/stock/stock_move_sheet.dart';
import 'package:tap_console/services/stock_api_service.dart';

/// Writing stock off and carrying it between places (card #114).
class _FakeStock extends StockApiService {
  final List<Map<String, Object?>> wroteOff = [];
  final List<Map<String, Object?>> moved = [];
  String? failWith;

  @override
  Future<void> writeOff({
    required String productId,
    required double quantity,
    required String reason,
    String? storagePlaceId,
    String? note,
  }) async {
    if (failWith != null) throw Exception(failWith);
    wroteOff.add({
      'productId': productId,
      'quantity': quantity,
      'reason': reason,
      'note': note,
    });
  }

  @override
  Future<void> transfer({
    required String productId,
    required double quantity,
    required String fromPlaceId,
    required String toPlaceId,
  }) async {
    if (failWith != null) throw Exception(failWith);
    moved.add({
      'productId': productId,
      'quantity': quantity,
      'fromPlaceId': fromPlaceId,
      'toPlaceId': toPlaceId,
    });
  }
}

const _rice = StockBalance(
  id: 'p-rice',
  nameEn: 'Rice',
  nameRu: 'Рис',
  unit: 'G',
  onHand: 50000,
  value: 240,
  low: false,
);

const _places = [
  StoragePlaceOption(
    id: 'pl-store',
    nameEn: 'Store',
    nameRu: 'Склад',
    isDefault: true,
  ),
  StoragePlaceOption(
    id: 'pl-kitchen',
    nameEn: 'Kitchen',
    nameRu: 'Кухня',
    isDefault: false,
  ),
];

/// Склад из `n` позиций, чтобы проверить, что список не обрезан.
List<StockBalance> _shelf(int n) => [
  for (var i = 1; i <= n; i++)
    StockBalance(
      id: 'p-$i',
      nameEn: 'Item $i',
      nameRu: 'Позиция $i',
      unit: 'G',
      onHand: 1000,
      value: 10,
      low: false,
    ),
];

Future<void> _pump(
  WidgetTester tester,
  _FakeStock api,
  StockMove move, {
  List<StockBalance> balances = const [_rice],
}) async {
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
          body: StockMoveSheet(
            key: ValueKey('$move'),
            api: api,
            move: move,
            balances: balances,
            places: _places,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Поле «Сколько» рядом с цифровой панелью.
final _qtyField = find.descendant(
  of: find.byKey(const ValueKey('move_qty')),
  matching: find.byType(TextField),
);

Future<void> _pickRice(WidgetTester tester) async {
  await tester.tap(find.text('Рис'));
  await tester.pumpAndSettle();
}

void main() {
  group('writing stock off', () {
    testWidgets('sends the quantity with the reason attached', (tester) async {
      final api = _FakeStock();
      await _pump(tester, api, StockMove.writeOff);
      await _pickRice(tester);

      await tester.enterText(_qtyField, '2000');
      await tester.tap(find.text('Просрочено'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Списать'));
      await tester.pumpAndSettle();

      expect(api.wroteOff.single['quantity'], 2000.0);
      expect(api.wroteOff.single['reason'], 'EXPIRED');
    });

    testWidgets('will not write off without a quantity', (tester) async {
      final api = _FakeStock();
      await _pump(tester, api, StockMove.writeOff);
      await _pickRice(tester);

      await tester.tap(find.text('Списать'));
      await tester.pumpAndSettle();

      expect(api.wroteOff, isEmpty);
      expect(find.text('Укажите количество'), findsOneWidget);
    });

    testWidgets('will not write off without a product', (tester) async {
      final api = _FakeStock();
      await _pump(tester, api, StockMove.writeOff);

      await tester.tap(find.text('Списать'));
      await tester.pumpAndSettle();

      expect(api.wroteOff, isEmpty);
      expect(find.text('Сначала выберите продукт'), findsOneWidget);
    });

    testWidgets('lets a wrong pick be undone without closing the sheet', (
      tester,
    ) async {
      await _pump(tester, _FakeStock(), StockMove.writeOff);
      await _pickRice(tester);
      expect(find.text('Причина'), findsOneWidget);

      // Второе касание выбранной строки снимает выбор.
      await tester.tap(find.text('Рис').first);
      await tester.pumpAndSettle();

      // The list and the search never left; the form did.
      expect(find.text('Причина'), findsNothing);
      expect(find.text('Рис'), findsOneWidget);
    });
  });

  testWidgets('смена позиции очищает количество, причина и заметка остаются', (
    tester,
  ) async {
    final api = _FakeStock();
    await _pump(tester, api, StockMove.writeOff, balances: _shelf(3));

    await tester.tap(find.text('Позиция 1'));
    await tester.pumpAndSettle();
    await tester.enterText(_qtyField, '500');
    await tester.tap(find.text('Просрочено'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Позиция 2'));
    await tester.pumpAndSettle();

    // Пятьсот набирали для первой позиции — у второй поле пустое.
    expect(tester.widget<TextField>(_qtyField).controller!.text, isEmpty);

    await tester.enterText(_qtyField, '7');
    await tester.tap(find.text('Списать'));
    await tester.pumpAndSettle();
    expect(api.wroteOff.single['productId'], 'p-2');
    expect(api.wroteOff.single['quantity'], 7);
    // Причину выбирали до смены позиции — она осталась.
    expect(api.wroteOff.single['reason'], 'EXPIRED');
  });

  group('moving stock between places', () {
    testWidgets('sends both ends of the move', (tester) async {
      final api = _FakeStock();
      await _pump(tester, api, StockMove.transfer);
      await _pickRice(tester);

      await tester.enterText(_qtyField, '20000');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Переместить'));
      await tester.pumpAndSettle();

      // Defaults: out of the default place, into the other one — which is the
      // move a cafe makes all day.
      expect(api.moved.single, {
        'productId': 'p-rice',
        'quantity': 20000.0,
        'fromPlaceId': 'pl-store',
        'toPlaceId': 'pl-kitchen',
      });
    });

    testWidgets('shows what the box said when it refuses', (tester) async {
      final api = _FakeStock()
        ..failWith = 'Moving it to where it already is changes nothing';
      await _pump(tester, api, StockMove.transfer);
      await _pickRice(tester);

      await tester.enterText(_qtyField, '100');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Переместить'));
      await tester.pumpAndSettle();

      expect(find.textContaining('changes nothing'), findsOneWidget);
    });
  });

  group('выбор позиции', () {
    testWidgets('список показывает весь склад, а не первые восемь', (
      tester,
    ) async {
      // У «Алтын Бильярда» 154 позиции: обрезанный список прятал всё, что
      // ниже восьмой строки, и перенести такую позицию было нечем.
      final api = _FakeStock();
      await _pump(tester, api, StockMove.transfer, balances: _shelf(20));

      await tester.dragUntilVisible(
        find.text('Позиция 20'),
        find.byType(ListView),
        const Offset(0, -200),
      );

      expect(find.text('Позиция 20'), findsOneWidget);
    });

    testWidgets('поиск сужает список, а не режет его по счёту', (tester) async {
      final api = _FakeStock();
      await _pump(tester, api, StockMove.transfer, balances: _shelf(20));

      await tester.enterText(find.byType(TextField).first, 'Позиция 1');
      await tester.pumpAndSettle();

      // Позиция 1 и десятки: 1, 10–19.
      expect(find.text('Позиция 19'), findsOneWidget);
    });
  });

  testWidgets('находит русское название, когда набирают латиницей', (
    tester,
  ) async {
    // Расул набирает транслитом, кладовщик кириллицей, в прайсе половина
    // позиций по-английски (16 дек 2026).
    await _pump(
      tester,
      _FakeStock(),
      StockMove.writeOff,
      balances: const [
        StockBalance(
          id: 'p-cola',
          nameEn: 'Coca-Cola 0.5',
          nameRu: 'Кока-кола 0,5',
          unit: 'PCS',
          onHand: 12,
          value: 60,
          low: false,
        ),
        StockBalance(
          id: 'p-tea',
          nameEn: 'Tea',
          nameRu: 'Чай',
          unit: 'G',
          onHand: 500,
          value: 20,
          low: false,
        ),
      ],
    );

    await tester.enterText(find.byType(TextField).first, 'cay');
    await tester.pumpAndSettle();

    expect(find.text('Чай'), findsOneWidget);
    expect(find.text('Кока-кола 0,5'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'kola 05');
    await tester.pumpAndSettle();

    expect(find.text('Кока-кола 0,5'), findsOneWidget);
    expect(find.text('Чай'), findsNothing);
  });

  /// Расул, 21 дек 2026: кнопку прошлых списаний — внутрь самого списания,
  /// как прошлые приходы у прихода и прошлые пересчёты у инвентаризации.
  testWidgets('списание открывает свою историю плиткой справа', (tester) async {
    final api = _FakeStock();
    await _pump(tester, api, StockMove.writeOff);
    expect(find.text('Списания'), findsOneWidget);
  });

  testWidgets('у перемещения истории списаний нет', (tester) async {
    final api = _FakeStock();
    await _pump(tester, api, StockMove.transfer);
    expect(find.text('Списания'), findsNothing);
  });
}
