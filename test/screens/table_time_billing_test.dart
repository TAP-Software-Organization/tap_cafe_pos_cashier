import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/models/table_time.dart';
import 'package:tap_console/screens/table_time/order_games_panel.dart';
import 'package:tap_console/screens/table_time/table_game_strip.dart';
import 'package:tap_console/screens/table_time/table_time_billing.dart';
import 'package:tap_console/widgets/ds/ds.dart';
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

PosOrder _bill(
  String id,
  int number, {
  String table = 't1',
  bool asked = false,
}) => billOf(id, number, tableId: table, tableName: 'Стол 1', asked: asked);

/// Стол 1: и едят, и играют. [billTable] — игра уже идёт, и счёт за ним.
TableTimeTile _stol1({String? billTable}) => TableTimeTile(
  tableId: 't1',
  tableName: 'Стол 1',
  hallId: 'h1',
  hallName: 'Зал',
  sellsTime: true,
  pricePerHour: 50,
  orderId: billTable == null ? null : 'o10',
  orderNumber: billTable == null ? null : 10,
  orderTableId: billTable,
  orderTableName: billTable == 't1' ? 'Стол 1' : 'Стол 3',
  session: billTable == null
      ? null
      : TableSessionView(
          id: 's1',
          status: 'RUNNING',
          startedAt: DateTime.now(),
          resumedAt: DateTime.now(),
        ),
);

void main() {
  testWidgets('поровну: расчёт виден, счёт делается на время', (tester) async {
    final api = FakeTableTime(games: plainGamesJson());
    await _pump(
      tester,
      SettleGuestSheet(orderId: 'o12', api: api, orders: FakeOrdersApi()),
    );

    expect(find.text('Время: 60.00 ÷ 2 = 30.00'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('settle-parts-3')));
    await tester.pumpAndSettle();
    expect(find.text('Время: 60.00 ÷ 3 = 20.00'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settle-guest-confirm')));
    await tester.pumpAndSettle();
    expect(api.calls, ['settle parts=3 payer=null leaving=1 bills=1 lines=[]']);
  });

  testWidgets('уходят двое: одна бумага на двоих', (tester) async {
    final api = FakeTableTime(games: plainGamesJson());
    await _pump(
      tester,
      SettleGuestSheet(orderId: 'o12', api: api, orders: FakeOrdersApi()),
    );

    await tester.tap(find.byKey(const ValueKey('settle-parts-5')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settle-leaving-2')));
    await tester.pumpAndSettle();

    // Доля одного — 12, уходят двое, бумага одна: 24.
    expect(find.text('Время: 60.00 ÷ 5 × 2 = 24.00'), findsOneWidget);
    expect(find.byKey(const ValueKey('settle-each-bill')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('settle-guest-confirm')));
    await tester.pumpAndSettle();
    expect(api.calls, ['settle parts=5 payer=null leaving=2 bills=1 lines=[]']);
  });

  testWidgets('уходят двое и платят врозь: две бумаги по доле', (tester) async {
    final api = FakeTableTime(games: plainGamesJson());
    await _pump(
      tester,
      SettleGuestSheet(orderId: 'o12', api: api, orders: FakeOrdersApi()),
    );

    await tester.tap(find.byKey(const ValueKey('settle-parts-5')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settle-leaving-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2 врозь'));
    await tester.pumpAndSettle();

    expect(find.text('2 чека, в каждом 12.00'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('settle-guest-confirm')));
    await tester.pumpAndSettle();
    expect(api.calls, ['settle parts=5 payer=null leaving=2 bills=2 lines=[]']);
  });

  testWidgets('уходить больше, чем играет, нельзя', (tester) async {
    final api = FakeTableTime(games: plainGamesJson());
    await _pump(
      tester,
      SettleGuestSheet(orderId: 'o12', api: api, orders: FakeOrdersApi()),
    );

    await tester.tap(find.byKey(const ValueKey('settle-parts-5')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settle-leaving-4')));
    await tester.pumpAndSettle();
    // Играющих стало меньше уходящих — уходящих столько и осталось.
    await tester.tap(find.byKey(const ValueKey('settle-parts-3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('settle-leaving-4')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('settle-guest-confirm')));
    await tester.pumpAndSettle();
    expect(api.calls, ['settle parts=3 payer=null leaving=3 bills=1 lines=[]']);
  });

  testWidgets('сколько осталось за столом, касса знает сама', (tester) async {
    // Село пятеро, один уже рассчитался — значит делить на четверых.
    // Держать это в голове было делом кассира, и ошибка стоила денег:
    // выбрал бы снова пять — остальные недоплатили бы.
    final games = plainGamesJson()..['guests'] = 5;
    final api = FakeTableTime(games: games);
    await _pump(
      tester,
      SettleGuestSheet(orderId: 'o12', api: api, orders: FakeOrdersApi()),
    );

    expect(find.text('Время: 60.00 ÷ 4 = 15.00'), findsOneWidget);
  });

  testWidgets('игра без числа гостей — делят как раньше', (tester) async {
    final api = FakeTableTime(games: plainGamesJson());
    await _pump(
      tester,
      SettleGuestSheet(orderId: 'o12', api: api, orders: FakeOrdersApi()),
    );

    expect(find.text('Время: 60.00 ÷ 2 = 30.00'), findsOneWidget);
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
    expect(api.calls, [
      'settle parts=null payer=Мурат leaving=1 bills=1 lines=[]',
    ]);
  });

  testWidgets('партию платит тот, кто её проиграл — один', (tester) async {
    final api = FakeTableTime();
    await _pump(tester, RoundSheet(orderId: 'o12', sessionId: 's1', api: api));

    await tester.tap(find.byKey(const ValueKey('round-name-Мурат')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('round-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('round-undo')));
    await tester.pumpAndSettle();
    expect(api.calls, ['round Мурат', 'undo']);
  });

  testWidgets('второй выбор снимает первый: проиграл кто-то один', (
    tester,
  ) async {
    // Отметить обоих можно было раньше, когда спрашивали «кто платит»:
    // время делилось пополам. Партию проигрывает один (Расул, 16 дек 2026).
    final api = FakeTableTime();
    await _pump(tester, RoundSheet(orderId: 'o12', sessionId: 's1', api: api));

    // Второго игрока заводим так же, как кассир за столом: набрал и добавил.
    await tester.enterText(find.byType(TextField), 'Аман');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Добавить'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('round-name-Мурат')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('round-name-Аман')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('round-save')));
    await tester.pumpAndSettle();
    expect(api.calls, ['round Аман']);
  });

  testWidgets('набранное имя идёт вместо отмеченного, а не вместе с ним', (
    tester,
  ) async {
    final api = FakeTableTime();
    await _pump(tester, RoundSheet(orderId: 'o12', sessionId: 's1', api: api));

    await tester.tap(find.byKey(const ValueKey('round-name-Мурат')));
    await tester.enterText(find.byType(TextField), 'Керим');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('round-save')));
    await tester.pumpAndSettle();
    expect(api.calls, ['round Керим']);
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
    await _pump(
      tester,
      TableGameStrip(tableId: 'vip1', api: api, orders: FakeOrdersApi()),
    );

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
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('второй счёт — только еда: про игру на нём ни слова', (
    tester,
  ) async {
    await _pump(
      tester,
      OrderGamesPanel(
        orderId: 'o11',
        stripTableId: 't1',
        api: FakeTableTime(games: const {'orderId': 'o11', 'games': []}),
      ),
    );
    expect(find.byType(Text), findsNothing);
    expect(find.byType(DsButton), findsNothing);
    expect(find.byType(GlassPill), findsNothing);
  });

  group('«Старт» на столе', () {
    Future<FakeTableTime> start(
      WidgetTester tester,
      List<PosOrder> bills, {
      String? refusal,
    }) async {
      final api = FakeTableTime(tiles: [_stol1()], startRefusal: refusal);
      await _pump(
        tester,
        TableGameStrip(
          tableId: 't1',
          api: api,
          orders: FakeOrdersApi(bills: bills),
        ),
      );
      await tester.tap(find.text('Старт'));
      await tester.pumpAndSettle();
      return api;
    }

    testWidgets('счетов нет — сразу, без вопроса', (tester) async {
      final api = await start(tester, [_bill('o3', 3, table: 't9')]);
      expect(api.calls, ['start t1 order=null newBill=false']);
    });

    testWidgets('один обычный счёт — сразу, без вопроса', (tester) async {
      final api = await start(tester, [_bill('o10', 10)]);
      expect(api.calls, ['start t1 order=null newBill=false']);
    });

    testWidgets('два счёта — «Кто играет?», время в выбранный', (tester) async {
      final api = await start(tester, [_bill('o10', 10), _bill('o11', 11)]);
      expect(api.calls, isEmpty);
      expect(find.text('Кто играет?'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('bill-target-o11')));
      await tester.pumpAndSettle();
      expect(api.calls, ['start t1 order=o11 newBill=false']);
    });

    testWidgets('единственный попросил счёт — спросить, новым свой', (
      tester,
    ) async {
      final api = await start(tester, [_bill('o10', 10, asked: true)]);
      expect(find.text('Попросили счёт'), findsOneWidget);
      await tester.tap(find.text('Новые гости — новый счёт'));
      await tester.pumpAndSettle();
      expect(api.calls, ['start t1 order=null newBill=true']);
    });

    testWidgets('передумали — время не пошло', (tester) async {
      final api = await start(tester, [_bill('o10', 10), _bill('o11', 11)]);
      Navigator.of(tester.element(find.text('Кто играет?'))).pop();
      await tester.pumpAndSettle();
      expect(api.calls, isEmpty);
    });

    testWidgets('отказ «не оплачен»: те же гости играют дальше', (
      tester,
    ) async {
      final api = await start(tester, [
        _bill('o10', 10),
      ], refusal: 'Счёт №10 за прошлую игру не оплачен');
      expect(find.byKey(const ValueKey('strip-new-company')), findsOneWidget);
      await tester.tap(find.text('Те же гости — счёт №10'));
      await tester.pumpAndSettle();
      expect(api.calls.last, 'start t1 order=o10 newBill=false');
    });
  });

  group('«На другой счёт…»', () {
    Future<FakeTableTime> strip(
      WidgetTester tester,
      List<PosOrder> bills, {
      String onTable = 't1',
    }) async {
      final api = FakeTableTime(tiles: [_stol1(billTable: onTable)]);
      await _pump(
        tester,
        TableGameStrip(
          tableId: 't1',
          api: api,
          orders: FakeOrdersApi(bills: bills),
        ),
      );
      return api;
    }

    final button = find.byKey(const ValueKey('strip-other-bill'));

    testWidgets('счёт один — кнопки нет, видно номер', (tester) async {
      await strip(tester, [_bill('o10', 10)]);
      expect(find.text('Счёт №10'), findsOneWidget);
      expect(button, findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('в списке только другой счёт этого стола', (tester) async {
      final api = await strip(tester, [
        _bill('o10', 10),
        _bill('o11', 11),
        _bill('o3', 3, table: 't9'),
      ]);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('bill-target-o10')), findsNothing);
      expect(find.byKey(const ValueKey('bill-target-o3')), findsNothing);
      expect(find.text('Отдельный счёт'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('bill-target-o11')));
      await tester.pumpAndSettle();
      expect(api.calls, ['move s1 order=o11']);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('счёт за чужим столом (1.6.38) — можно отделить', (
      tester,
    ) async {
      final api = await strip(tester, const [], onTable: 't3');
      expect(find.text('Счёт №10 · Стол 3'), findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отдельный счёт'));
      await tester.pumpAndSettle();
      expect(api.calls, ['move s1 order=null']);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('старый бокс: ни плашки, ни ошибки', (tester) async {
    await _pump(
      tester,
      OrderGamesPanel(orderId: 'o12', api: FakeTableTime(tooOld: true)),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(DsButton), findsNothing);
    expect(find.byType(GlassPill), findsNothing);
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

    // Обе суммы видны сразу, без переключения счетов: кассир выбирает по
    // сумме. Вопрос и подпись у «+» — тоже на виду.
    expect(find.text('85.00 m · Попросили счёт'), findsOneWidget);
    expect(find.text('20.00 m'), findsOneWidget);
    expect(find.text('№12'), findsOneWidget);
    expect(find.text('№13'), findsOneWidget);
    expect(
      find.text('За столом уже есть счёт. Куда записать блюда?'),
      findsOneWidget,
    );
    expect(find.text('Новый счёт'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('bill-choice-o13')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(cart.state.billOrderId, 'o13');
    await tester.tap(find.byKey(const ValueKey('bill-choice-new')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(cart.state.newBill, isTrue);
    expect(cart.state.billOrderId, isNull);
  });
}
