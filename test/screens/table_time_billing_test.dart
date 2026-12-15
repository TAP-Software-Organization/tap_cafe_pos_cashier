import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/models/table_time.dart';
import 'package:tap_console/screens/table_time/order_games_panel.dart';
import 'package:tap_console/screens/table_time/table_game_strip.dart';
import 'package:tap_console/screens/table_time/table_time_billing.dart';
import 'package:tap_console/widgets/table_bill_choice.dart';

import '../support/table_time_fakes.dart';

/// Игра и деньги за неё: кто уходит, кто платит и на чей счёт.
Future<void> _pump(WidgetTester tester, Widget child, {CartBloc? cart}) async {
  tester.view.physicalSize = const Size(1280, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(tableTimeApp(child, cart: cart));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('поровну: расчёт виден, счёт делается с блюдами', (tester) async {
    final api = FakeTableTime(games: plainGamesJson());
    await _pump(
      tester,
      SettleGuestSheet(orderId: 'o12', api: api, orders: FakeOrdersApi()),
    );

    expect(find.text('Время: 60.00 ÷ 2 = 30.00'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('settle-parts-3')));
    await tester.pumpAndSettle();
    expect(find.text('Время: 60.00 ÷ 3 = 20.00'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settle-plus-i1')));
    await tester.pumpAndSettle();
    expect(find.text('35.00 m'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settle-guest-confirm')));
    await tester.pumpAndSettle();
    expect(api.calls, [
      'settle parts=3 payer=null lines=[(itemId: i1, quantity: 1)]',
    ]);
  });

  testWidgets('партии записаны — рассчитывают игрока', (tester) async {
    final api = FakeTableTime();
    await _pump(
      tester,
      SettleGuestSheet(orderId: 'o12', api: api, orders: FakeOrdersApi()),
    );

    await tester.tap(find.byKey(const ValueKey('settle-payer-Мурат')));
    await tester.pumpAndSettle();
    expect(find.text('Партии · Мурат: 50.00'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('settle-guest-confirm')));
    await tester.pumpAndSettle();
    expect(api.calls, ['settle parts=null payer=Мурат lines=[]']);
  });

  testWidgets('партию платят выбранный и только что набранный', (tester) async {
    final api = FakeTableTime();
    await _pump(tester, RoundSheet(orderId: 'o12', sessionId: 's1', api: api));

    await tester.tap(find.byKey(const ValueKey('round-name-Мурат')));
    await tester.enterText(find.byType(TextField), 'Керим');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('round-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('round-undo')));
    await tester.pumpAndSettle();
    expect(api.calls, ['round Мурат+Керим', 'undo']);
  });

  testWidgets('прошлые не заплатили — новой компании свой счёт', (
    tester,
  ) async {
    final api = FakeTableTime(
      startRefusal: 'Счёт №7 за прошлую игру ещё не оплачен',
      tiles: const [
        TableTimeTile(
          tableId: 'vip1',
          tableName: 'VIP 1',
          hallId: 'h1',
          hallName: 'Зал',
          sellsTime: true,
          pricePerHour: 60,
        ),
      ],
    );
    await _pump(tester, TableGameStrip(tableId: 'vip1', api: api));

    expect(find.byKey(const ValueKey('strip-new-company')), findsNothing);
    await tester.tap(find.text('Старт'));
    await tester.pumpAndSettle();
    expect(find.text('Счёт №7 за прошлую игру ещё не оплачен'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('strip-new-company')));
    await tester.pumpAndSettle();
    expect(api.calls.last, 'start vip1 order=null newBill=true');
  });

  testWidgets('в счёте видно игру с другого стола и ушедшего', (tester) async {
    await _pump(
      tester,
      SingleChildScrollView(
        child: OrderGamesPanel(orderId: 'o12', api: FakeTableTime()),
      ),
    );
    expect(find.textContaining('VIP 1'), findsOneWidget);
    expect(
      find.text('Гость 1 рассчитался · счёт №5 · −30.00 · ждёт оплаты'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('order-add-game')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('старый бокс: ни плашки, ни ошибки', (tester) async {
    await _pump(
      tester,
      OrderGamesPanel(orderId: 'o12', api: FakeTableTime(tooOld: true)),
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('order-add-game')), findsNothing);
  });

  testWidgets('чай к бильярду — на счёт тех, кто играет', (tester) async {
    final cart = CartBloc(ordersApiService: FakeOrdersApi());
    addTearDown(cart.close);
    await tester.pumpWidget(
      tableTimeApp(
        TableBillChoice(
          cart: const CartState(tableId: 'vip1', tableNumber: 'VIP 1'),
          orders: FakeOrdersApi(),
        ),
        cart: cart,
        tables: const [
          RestaurantTable(
            id: 'vip1',
            hallId: 'h1',
            name: 'VIP 1',
            timer: TableTimer(
              id: 's1',
              running: true,
              seconds: 60,
              minutes: 1,
              amount: 1,
              orderId: 'o12',
              orderNumber: 12,
              orderTableId: 't3',
              orderTableName: 'Стол 3',
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Стол 3 · 85.00 m'), findsOneWidget);
    expect(cart.state.billOrderId, 'o12');
  });

  testWidgets('корзина спрашивает, в какой счёт, и предлагает новый', (
    tester,
  ) async {
    final cart = CartBloc(ordersApiService: FakeOrdersApi());
    addTearDown(cart.close);
    await _pump(
      tester,
      TableBillChoice(
        cart: const CartState(
          orderType: OrderType.dineIn,
          tableId: 't3',
          tableNumber: 'Стол 3',
        ),
        orders: FakeOrdersApi(
          bills: [
            billOf('o13', 13, splitFrom: 'o12', total: '20.00'),
            billOf('o12', 12, asked: true),
          ],
        ),
      ),
      cart: cart,
    );

    expect(find.text('85.00 m · Попросили счёт'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('bill-choice-o13')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(cart.state.billOrderId, 'o13');
    await tester.tap(find.byKey(const ValueKey('bill-choice-new')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(cart.state.newBill, isTrue);
    expect(cart.state.billOrderId, isNull);
  });
}
