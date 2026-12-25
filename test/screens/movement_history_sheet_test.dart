import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/stock_movement.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/stock/movement_history_sheet.dart';
import 'package:tap_console/services/stock_api_service.dart';

/// One ingredient's life, read back out of the ledger.
///
/// The screen's job is to answer «where did it go», so what is tested here is
/// that it asks the box the question a person actually pressed — this period,
/// this reason, this ingredient — and shows what came back in the cafe's own
/// words rather than the ledger's enum names.
class _FakeStock extends StockApiService {
  _FakeStock({this.rows, this.total, this.totals, this.failWith});

  final List<StockMovement>? rows;
  final int? total;
  final StockPeriodTotals? totals;
  final String? failWith;

  /// Every call the screen made, in order.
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
      'productId': productId,
      'reason': reason,
      'from': from,
      'take': take,
      'skip': skip,
    });
    if (failWith != null) throw Exception(failWith);
    final all = rows ?? _rows;
    final start = skip ?? 0;
    return StockHistory(
      total: total ?? all.length,
      rows: all.skip(start).take(take ?? 50).toList(),
      totals: totals ?? _totals,
    );
  }
}

StockMovement _move({
  required String id,
  required double qty,
  required String reason,
  String? wasteReason,
  String? note,
  String? who,
  DateTime? at,
}) => StockMovement(
  id: id,
  occurredAt: at ?? DateTime(2026, 11, 10, 8, 30),
  qtyDelta: qty,
  valueDelta: 0,
  reason: reason,
  wasteReason: wasteReason,
  note: note,
  productId: 'p-mince',
  productNameEn: 'Mince',
  productNameRu: 'Фарш',
  unit: 'G',
  placeNameEn: 'Store room',
  placeNameRu: 'Склад',
  who: who,
);

final _rows = [
  _move(id: 'm-1', qty: 20000, reason: 'PURCHASE', who: 'aman'),
  _move(id: 'm-2', qty: -400, reason: 'SALE'),
  _move(
    id: 'm-3',
    qty: -4000,
    reason: 'WASTE',
    wasteReason: 'SPOILED',
    note: 'холодильник стоял',
    who: 'merjen',
  ),
];

const _totals = StockPeriodTotals(
  inward: 20000,
  outward: 4400,
  waste: 4000,
  wasteValue: 18.5,
);

Future<void> _pump(WidgetTester tester, _FakeStock api) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1600, 1800);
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
          body: MovementHistorySheet(
            key: ValueKey(api),
            api: api,
            productId: 'p-mince',
            productName: 'Фарш',
            unit: 'G',
            onHand: 15600,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('asks for this ingredient over the last month', (tester) async {
    final api = _FakeStock();
    await _pump(tester, api);

    final first = api.asked.single;
    expect(first['productId'], 'p-mince');
    expect(first['reason'], isNull);
    // A month is what a stocktake argues over, so that is what opens.
    final days = DateTime.now().difference(first['from'] as DateTime).inDays;
    expect(days, 30);
  });

  testWidgets('месяц в дате движения — на языке кассы', (tester) async {
    await _pump(tester, _FakeStock());
    // Движения в подставных данных — ноябрьские.
    expect(find.textContaining('нояб'), findsWidgets);
    expect(find.textContaining('Nov'), findsNothing);
  });

  testWidgets('says why each movement happened, in the cafe’s words', (
    tester,
  ) async {
    await _pump(tester, _FakeStock());

    // Each word is on a filter chip as well as on its row, so these are
    // «present», not «present once».
    expect(find.text('Приход'), findsWidgets);
    expect(find.text('Продажа'), findsWidgets);
    expect(find.text('Списание'), findsWidgets);
    // The reason a write-off exists at all, and the sentence a person added.
    expect(find.text('Испортилось'), findsOneWidget);
    expect(find.text('холодильник стоял'), findsOneWidget);
    // Where it sat and who was signed in: often the answer on their own.
    expect(find.textContaining('Склад · merjen'), findsOneWidget);
  });

  testWidgets('signs the quantities so a loss is not read as a gain', (
    tester,
  ) async {
    await _pump(tester, _FakeStock());

    expect(find.text('+20000 г'), findsWidgets);
    expect(find.text('−400 г'), findsOneWidget);
    expect(find.text('−4000 г'), findsOneWidget);
  });

  testWidgets('shows the period’s arithmetic beside what is there now', (
    tester,
  ) async {
    await _pump(tester, _FakeStock());

    expect(find.text('+20000 г'), findsWidgets);
    expect(find.text('Пришло'), findsOneWidget);
    // Exactly «Ушло», not the «Ушло в заготовку» chip beside it.
    expect(find.text('Ушло'), findsOneWidget);
    expect(find.text('−4400 г'), findsOneWidget);
    expect(find.text('Сейчас на складе'), findsOneWidget);
    expect(find.text('15600 г'), findsOneWidget);
  });

  testWidgets('asks the box again when the period changes', (tester) async {
    final api = _FakeStock();
    await _pump(tester, api);

    await tester.tap(find.text('7 дней'));
    await tester.pumpAndSettle();

    expect(api.asked, hasLength(2));
    expect(
      DateTime.now().difference(api.asked.last['from'] as DateTime).inDays,
      7,
    );
  });

  testWidgets('asks the box to filter, rather than hiding rows itself', (
    tester,
  ) async {
    // The totals have to match the list. Filtering on the tablet would leave
    // «списано 4000» above a list with no write-offs in it.
    final api = _FakeStock();
    await _pump(tester, api);

    // The reason chips scroll sideways; the write-off one sits off the edge.
    await tester.ensureVisible(find.text('Списание').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Списание').first);
    await tester.pumpAndSettle();

    expect(api.asked.last['reason'], 'WASTE');
  });

  testWidgets('asks for all of it when the period is dropped', (tester) async {
    final api = _FakeStock();
    await _pump(tester, api);

    await tester.tap(find.text('Всё время'));
    await tester.pumpAndSettle();

    expect(api.asked.last['from'], isNull);
  });

  testWidgets('fetches the next page instead of the whole ledger', (
    tester,
  ) async {
    final api = _FakeStock(total: 312);
    await _pump(tester, api);

    expect(find.textContaining('Показано 3 из 312'), findsOneWidget);
    await tester.tap(find.text('Показать ещё'));
    await tester.pumpAndSettle();

    expect(api.asked.last['skip'], 3);
  });

  testWidgets('does not offer more when there is no more', (tester) async {
    await _pump(tester, _FakeStock());

    expect(find.text('Показать ещё'), findsNothing);
  });

  testWidgets('says plainly when nothing has moved', (tester) async {
    await _pump(tester, _FakeStock(rows: const [], total: 0));

    expect(find.text('Пока ничего не двигалось'), findsOneWidget);
  });

  testWidgets('shows a refusal rather than an empty list', (tester) async {
    await _pump(tester, _FakeStock(failWith: 'box is offline'));

    expect(find.text('box is offline'), findsOneWidget);
  });
}
