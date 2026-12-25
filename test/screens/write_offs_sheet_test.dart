import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/receiving.dart';
import 'package:tap_console/models/stock_movement.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/stock/write_offs_sheet.dart';
import 'package:tap_console/services/stock_api_service.dart';

/// Все списания кафе одним списком (Расул, 18 дек 2026): «добавим экран где
/// можно смотреть все списания, так же с фильтрами».
///
/// Журнал одной позиции отвечает на «куда делся рис», а этот экран — на «что
/// мы вообще выбрасываем». Поэтому проверяется, что он спрашивает у коробки
/// именно списания, что чипы меняют вопрос, и что сумма видна: килограммы
/// разных позиций не складываются, а манаты складываются.
class _FakeStock extends StockApiService {
  _FakeStock({this.rows, this.total, this.wasteValue, this.places});

  final List<StockMovement>? rows;
  final int? total;
  final double? wasteValue;
  final List<StoragePlaceOption>? places;

  final List<Map<String, dynamic>> asked = [];

  @override
  Future<StockHistory> movements({
    String? productId,
    String? storagePlaceId,
    String? reason,
    String? wasteReason,
    DateTime? from,
    DateTime? to,
    int? take,
    int? skip,
  }) async {
    asked.add({
      'reason': reason,
      'wasteReason': wasteReason,
      'storagePlaceId': storagePlaceId,
      'from': from,
      'take': take,
      'skip': skip,
    });
    final all = rows ?? _rows;
    final start = skip ?? 0;
    return StockHistory(
      total: total ?? all.length,
      rows: all.skip(start).take(take ?? 50).toList(),
      wasteValue: wasteValue ?? 48.5,
    );
  }

  @override
  Future<ReceivingOptions> receivingOptions() async => ReceivingOptions(
    products: const [],
    suppliers: const [],
    places: places ?? const [],
  );
}

StockMovement _move({
  required String id,
  required double qty,
  required String wasteReason,
  String nameRu = 'Фарш',
  String? note,
  String? who,
}) => StockMovement(
  id: id,
  occurredAt: DateTime(2026, 12, 14, 21, 5),
  qtyDelta: qty,
  valueDelta: 0,
  reason: 'WASTE',
  wasteReason: wasteReason,
  note: note,
  productId: 'p-$id',
  productNameEn: 'Mince',
  productNameRu: nameRu,
  unit: 'G',
  placeNameEn: 'Store room',
  placeNameRu: 'Кухня',
  who: who,
);

final _rows = [
  _move(
    id: 'w-1',
    qty: -4000,
    wasteReason: 'SPOILED',
    note: 'холодильник стоял',
    who: 'merjen',
  ),
  _move(id: 'w-2', qty: -500, wasteReason: 'BROKEN', nameRu: 'Стакан'),
];

Future<void> _pump(
  WidgetTester tester,
  _FakeStock api, {
  Size size = const Size(1600, 1800),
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
        home: Scaffold(
          body: WriteOffsSheet(key: ValueKey(api), api: api),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('спрашивает у коробки списания за месяц', (tester) async {
    final api = _FakeStock();
    await _pump(tester, api);

    final first = api.asked.first;
    expect(first['reason'], 'WASTE');
    expect(first['wasteReason'], isNull);
    final days = DateTime.now().difference(first['from'] as DateTime).inDays;
    expect(days, 30);
  });

  testWidgets('показывает позицию, причину, подпись и кто списал', (
    tester,
  ) async {
    await _pump(tester, _FakeStock());

    expect(find.text('Фарш'), findsOneWidget);
    expect(find.text('Стакан'), findsOneWidget);
    // Слово причины есть и на чипе, и на строке.
    expect(find.text('Испортилось'), findsWidgets);
    expect(find.text('Бой'), findsWidgets);
    expect(find.text('холодильник стоял'), findsOneWidget);
    expect(find.textContaining('Кухня · merjen'), findsOneWidget);
    // Списание всегда уносит — знак в строке об этом и говорит.
    expect(find.text('−4000 г'), findsOneWidget);
  });

  testWidgets('во что обошлось: сумма за весь период, а не за страницу', (
    tester,
  ) async {
    await _pump(tester, _FakeStock(total: 120, wasteValue: 318.4));

    expect(find.text('Списано'), findsWidgets);
    expect(find.textContaining('318.4'), findsOneWidget);
    expect(find.text('120 строк'), findsOneWidget);
  });

  testWidgets('причина сужает вопрос, а не фильтрует уже показанное', (
    tester,
  ) async {
    final api = _FakeStock();
    await _pump(tester, api);

    await tester.tap(find.text('Испортилось').first);
    await tester.pumpAndSettle();

    final last = api.asked.last;
    // Одна причина — это уже не «все списания»: коробке уходит она, а не WASTE.
    expect(last['wasteReason'], 'SPOILED');
    expect(last['reason'], isNull);
  });

  testWidgets('склад спрашивается у коробки, когда складов больше одного', (
    tester,
  ) async {
    final api = _FakeStock(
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

    expect(api.asked.last['storagePlaceId'], 'pl-bar');
  });

  testWidgets('период меняет вопрос', (tester) async {
    final api = _FakeStock();
    await _pump(tester, api);

    await tester.tap(find.text('90 дней'));
    await tester.pumpAndSettle();

    expect(
      DateTime.now().difference(api.asked.last['from'] as DateTime).inDays,
      90,
    );
  });

  testWidgets('длинный список добирается по кнопке', (tester) async {
    final api = _FakeStock(total: 90);
    await _pump(tester, api);

    await tester.tap(find.text('Показать ещё'));
    await tester.pumpAndSettle();

    expect(api.asked.last['skip'], 2);
  });

  // Облик «Стекло»: журнал — лист в карточке, возврат слева вверху и
  // плиткой внизу справа. Три окна кассы.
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
          places: const [
            StoragePlaceOption(
              id: 'pl1',
              nameEn: 'Kitchen',
              nameRu: 'Кухня',
              isDefault: true,
            ),
            StoragePlaceOption(
              id: 'pl2',
              nameEn: 'Bar',
              nameRu: 'Бар',
              isDefault: false,
            ),
          ],
        ),
        size: size,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Фарш'), findsOneWidget);
    });
  }
}
