import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/table_time.dart';
import 'package:tap_console/screens/table_time/table_game_strip.dart';

import '../support/table_time_fakes.dart';

/// «Стоп» спрашивает, прежде чем закрыть игру.
///
/// 16 дек 2026 кнопка не отзывалась совсем: вопрос о языке спрашивали из
/// обработчика нажатия с подпиской (`l10nOf`), provider ронял исключение —
/// и диалог не открывался. Тест нажимает кнопку по-настоящему, поэтому
/// любое исключение в обработчике снова его завалит.
void main() {
  TableTimeTile playing() => TableTimeTile(
    tableId: 't1',
    tableName: 'Бильярд 1',
    hallId: 'h1',
    hallName: 'Зал',
    sellsTime: true,
    pricePerHour: 40,
    orderId: 'o10',
    orderNumber: 10,
    orderTableId: 't1',
    orderTableName: 'Бильярд 1',
    session: TableSessionView(
      id: 's1',
      status: 'RUNNING',
      startedAt: DateTime.now().subtract(const Duration(minutes: 20)),
      resumedAt: DateTime.now().subtract(const Duration(minutes: 20)),
      minutes: 20,
    ),
  );

  Future<FakeTableTime> strip(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeTableTime(tiles: [playing()]);
    await tester.pumpWidget(
      tableTimeApp(
        TableGameStrip(tableId: 't1', api: api, orders: FakeOrdersApi()),
      ),
    );
    await tester.pumpAndSettle();
    return api;
  }

  testWidgets('«Стоп» открывает вопрос, а не молчит', (tester) async {
    final api = await strip(tester);

    await tester.tap(find.text('Стоп'));
    await tester.pumpAndSettle();

    expect(find.text('Закрыть время на столе «Бильярд 1»?'), findsOneWidget);
    expect(api.calls, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('отказались — игра идёт дальше', (tester) async {
    final api = await strip(tester);

    await tester.tap(find.text('Стоп'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();

    expect(api.calls, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('подтвердили — игру закрывают', (tester) async {
    final api = await strip(tester);

    await tester.tap(find.text('Стоп'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(InkWell, 'Стоп').last);
    await tester.pumpAndSettle();

    expect(api.calls, ['stop s1']);
    await tester.pumpWidget(const SizedBox());
  });
}
