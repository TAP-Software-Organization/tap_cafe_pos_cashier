import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/receiving.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/stock/counts_history_sheet.dart';
import 'package:tap_console/services/stock_api_service.dart';

/// Список проведённых инвентаризаций (Расул, 15 дек 2026).
///
/// Это доказательство, а не отчёт: когда считали, какое место, сколько строк
/// разошлось и кто считал. Строки листа тянутся только по нажатию.
class _FakeStock extends StockApiService {
  _FakeStock({this.list, this.full, this.failWith, this.places});

  final List<StockCountSummary>? list;
  final StockCount? full;
  final String? failWith;
  final List<StoragePlaceOption>? places;
  final List<String> opened = [];

  /// С чем экран позвал коробку в последний раз (Расул, 18 дек 2026).
  Map<String, dynamic> lastAsk = const {};

  @override
  Future<List<StockCountSummary>> counts({
    String? storagePlaceId,
    DateTime? from,
    DateTime? to,
    int? take,
    int? skip,
  }) async {
    lastAsk = {
      'storagePlaceId': storagePlaceId,
      'from': from,
      'take': take,
      'skip': skip,
    };
    if ((skip ?? 0) > 0) return const [];
    if (failWith != null) throw Exception(failWith);
    return list ?? const [];
  }

  @override
  Future<ReceivingOptions> receivingOptions() async => ReceivingOptions(
    products: const [],
    suppliers: const [],
    places: places ?? const [],
  );

  @override
  Future<StockCount> count(String id) async {
    opened.add(id);
    return full ??
        const StockCount(id: 'c-1', status: 'POSTED', lines: <CountLine>[]);
  }
}

StockCountSummary _summary({
  int differences = 1,
  int typedLines = 3,
  String status = 'POSTED',
  String? who = 'kladovshchik',
}) => StockCountSummary(
  id: 'c-1',
  status: status,
  countedAt: DateTime(2026, 12, 15, 21, 30),
  typedLines: typedLines,
  differences: differences,
  placeNameEn: 'Store',
  placeNameRu: 'Склад',
  countedBy: who,
);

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
        home: Scaffold(body: CountsHistorySheet(api: api)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('строка говорит дату, место, расхождения и кто считал', (
    tester,
  ) async {
    await _pump(tester, _FakeStock(list: [_summary()]));

    expect(find.text('15.12 21:30'), findsOneWidget);
    expect(find.text('Склад'), findsOneWidget);
    expect(
      find.text('3 строк · 1 разошлось · считал: kladovshchik'),
      findsOneWidget,
    );
  });

  testWidgets('пересчёт без расхождений так и говорит', (tester) async {
    await _pump(
      tester,
      _FakeStock(list: [_summary(differences: 0, who: null)]),
    );

    expect(find.text('3 строк · всё сошлось'), findsOneWidget);
  });

  testWidgets('строки листа тянутся только по нажатию', (tester) async {
    final api = _FakeStock(
      list: [_summary()],
      full: const StockCount(
        id: 'c-1',
        status: 'POSTED',
        lines: [
          CountLine(
            productId: 'p-rice',
            nameEn: 'Rice',
            nameRu: 'Рис',
            unit: 'G',
            expectedQty: 50000,
            countedQty: 49000,
            diffQty: -1000,
            reason: 'SHRINKAGE',
          ),
          // Непосчитанная позиция в доказательстве не нужна.
          CountLine(
            productId: 'p-oil',
            nameEn: 'Oil',
            nameRu: 'Масло',
            unit: 'ML',
            expectedQty: 3000,
          ),
        ],
      ),
    );
    await _pump(tester, api);

    expect(api.opened, isEmpty);

    await tester.tap(find.text('15.12 21:30'));
    await tester.pumpAndSettle();

    expect(api.opened, ['c-1']);
    expect(find.text('Рис'), findsOneWidget);
    expect(find.text('50000 → 49000 г'), findsOneWidget);
    expect(find.text('-1000'), findsOneWidget);
    expect(find.text('Масло'), findsNothing);
  });

  testWidgets('пересчётов ещё не было — так и написано', (tester) async {
    await _pump(tester, _FakeStock(list: const []));

    expect(find.text('Пока никто не считал'), findsOneWidget);
  });

  testWidgets('бокс отказал — ошибка на экране, а не пустота', (tester) async {
    await _pump(tester, _FakeStock(failWith: 'нет связи с боксом'));

    expect(find.text('нет связи с боксом'), findsOneWidget);
  });

  group('фильтры (Расул, 18 дек 2026)', () {
    testWidgets('открывается кварталом: пересчитывают не каждую неделю', (
      tester,
    ) async {
      final api = _FakeStock(list: [_summary()]);
      await _pump(tester, api);

      expect(api.lastAsk['storagePlaceId'], isNull);
      expect(api.lastAsk['take'], 50);
      final days = DateTime.now()
          .difference(api.lastAsk['from'] as DateTime)
          .inDays;
      expect(days, 90);
    });

    testWidgets('период меняет вопрос к коробке', (tester) async {
      final api = _FakeStock(list: [_summary()]);
      await _pump(tester, api);

      await tester.tap(find.text('30 дней'));
      await tester.pumpAndSettle();

      expect(
        DateTime.now().difference(api.lastAsk['from'] as DateTime).inDays,
        30,
      );
    });

    testWidgets('склад спрашивается, когда складов больше одного', (
      tester,
    ) async {
      final api = _FakeStock(
        list: [_summary()],
        places: const [
          StoragePlaceOption(
            id: 'pl-kitchen',
            nameEn: 'Kitchen',
            nameRu: 'Кухня',
            isDefault: true,
          ),
          StoragePlaceOption(
            id: 'pl-bar',
            nameEn: 'Bar',
            nameRu: 'Бар',
            isDefault: false,
          ),
        ],
      );
      await _pump(tester, api);

      await tester.tap(find.text('Бар'));
      await tester.pumpAndSettle();

      expect(api.lastAsk['storagePlaceId'], 'pl-bar');
    });
  });
}
