import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/table_time.dart';
import 'package:tap_console/screens/table_time/table_game_strip.dart';

import '../support/table_time_fakes.dart';

/// Забыли запустить игру.
///
/// Расул, 16 дек 2026: «чтобы если вдруг забыли запустить игру, которая идёт,
/// можно было написать, что игра уже идёт 10 минут». До этого у кассира было
/// два выхода — подарить время или дописать его руками в счёт мимо отчёта.
void main() {
  TableTimeTile idle() => TableTimeTile(
    tableId: 't1',
    tableName: 'Бильярд 1',
    hallId: 'h1',
    hallName: 'Зал',
    sellsTime: true,
    pricePerHour: 40,
    tariffName: 'День',
  );

  Future<FakeTableTime> strip(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeTableTime(tiles: [idle()]);
    await tester.pumpWidget(
      tableTimeApp(
        TableGameStrip(tableId: 't1', api: api, orders: FakeOrdersApi()),
      ),
    );
    await tester.pumpAndSettle();
    return api;
  }

  testWidgets('кассир пишет, что игра идёт десять минут', (tester) async {
    final api = await strip(tester);

    await tester.enterText(
      find.widgetWithText(TextField, '10').first,
      '10',
    );
    await tester.tap(find.text('Старт'));
    await tester.pumpAndSettle();

    expect(api.calls, ['start t1 order=null newBill=false ago=10']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('поле пустое — игра начинается с этой минуты', (tester) async {
    final api = await strip(tester);

    await tester.tap(find.text('Старт'));
    await tester.pumpAndSettle();

    expect(api.calls, ['start t1 order=null newBill=false']);
    await tester.pumpWidget(const SizedBox());
  });

  /// Лишний ноль — сутки игры в подарок. Кассир узнал бы об этом на оплате,
  /// когда счёт уже у гостя.
  testWidgets('опечатку ловят до отправки', (tester) async {
    final api = await strip(tester);

    await tester.enterText(find.widgetWithText(TextField, '10').first, '6000');
    await tester.tap(find.text('Старт'));
    await tester.pumpAndSettle();

    expect(api.calls, isEmpty);
    expect(
      find.text('Не больше 12 часов — проверьте, сколько минут'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });
}
