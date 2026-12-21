@Tags(['preview'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/models/table_time.dart';
import 'package:tap_console/providers/providers.dart';
import 'package:tap_console/screens/orders_control_tab_screen.dart';
import 'package:tap_console/screens/table_time/table_time_billing.dart';
import 'package:tap_console/services/table_time_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/widgets/menu_cart_sidebar.dart';
import 'package:tap_console/widgets/table_bill_choice.dart';

import '../support/table_time_fakes.dart';

/// Бильярд и счета стола (бокс 1.1.43): как выглядят листы и экран стола.
///
///   Перерисовать: flutter test test/preview/table_time_billing_preview_test.dart --run-skipped --update-goldens
Future<void> _loadFonts() async {
  final loader = FontLoader('InterDisplay');
  for (final path in const [
    'assets/fonts/inter/InterDisplay-Regular.ttf',
    'assets/fonts/inter/InterDisplay-Medium.ttf',
    'assets/fonts/inter/InterDisplay-SemiBold.ttf',
    'assets/fonts/inter/InterDisplay-Bold.ttf',
  ]) {
    loader.addFont(
      File(path).readAsBytes().then((b) => ByteData.view(b.buffer)),
    );
  }
  await loader.load();
  for (
    var dir = File(Platform.resolvedExecutable).parent;
    dir.path != dir.parent.path;
    dir = dir.parent
  ) {
    final icons = File('${dir.path}/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final glyphs = FontLoader('MaterialIcons');
      glyphs.addFont(icons.readAsBytes().then((b) => ByteData.view(b.buffer)));
      await glyphs.load();
      break;
    }
  }
}

Future<void> _shot(
  WidgetTester tester,
  Widget child,
  String file, {
  Size size = const Size(640, 1000),
  CartBloc? cart,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    tableTimeApp(
      Align(alignment: Alignment.centerRight, child: child),
      cart: cart,
    ),
  );
  await tester.pumpAndSettle();
  await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
}

/// Стол 1: и едят, и играют.
const _free = RestaurantTable(
  id: 't1',
  hallId: 'h1',
  name: 'Стол 1',
  sellsTime: true,
  pricePerHour: 50,
);
const _busy = RestaurantTable(
  id: 't1',
  hallId: 'h1',
  name: 'Стол 1',
  sellsTime: true,
  pricePerHour: 50,
  openOrdersCount: 2,
  dueTotal: 105,
  timer: TableTimer(
    id: 's1',
    running: true,
    seconds: 5400,
    minutes: 90,
    amount: 75,
    orderId: 'o10',
    orderNumber: 10,
    orderTableId: 't1',
    orderTableName: 'Стол 1',
  ),
);

PosOrder _bill(
  String id,
  int number, {
  String total = '85.00',
  bool asked = false,
}) => billOf(
  id,
  number,
  tableId: 't1',
  tableName: 'Стол 1',
  total: total,
  asked: asked,
);

/// Время есть только у счёта №10; у второго — пусто, как отвечает бокс.
class _OneGameBox extends FakeTableTime {
  _OneGameBox({required super.tiles});

  @override
  Future<OrderGames> orderGames(String orderId) async => OrderGames.fromJson(
    orderId == 'o10'
        ? {
            'orderId': 'o10',
            'running': true,
            'games': [
              {
                'id': 's1',
                'tableId': 't1',
                'tableName': 'Стол 1',
                'status': 'RUNNING',
                'startedAt': '2026-12-15T13:00:00.000Z',
                'minutes': 90,
                'seconds': 5400,
                'amount': '75.00',
              },
            ],
            'settled': const [],
            'timeTotal': '75.00',
            'settledTotal': '0.00',
            'timeDue': '75.00',
          }
        : {'orderId': orderId, 'games': const [], 'settled': const []},
  );
}

/// Экран стола целиком: полоса игры, счета и карточки.
Future<void> _tableScreen(
  WidgetTester tester, {
  String? openOrder,
  required String file,
  Size size = const Size(1180, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final bills = [_bill('o10', 10), _bill('o11', 11, total: '20.00')];
  TableTimeApiService.instance = _OneGameBox(
    tiles: [
      TableTimeTile(
        tableId: 't1',
        tableName: 'Стол 1',
        hallId: 'h1',
        hallName: 'Зал',
        sellsTime: true,
        pricePerHour: 50,
        orderId: 'o10',
        orderNumber: 10,
        orderTableId: 't1',
        orderTableName: 'Стол 1',
        session: TableSessionView(
          id: 's1',
          status: 'RUNNING',
          startedAt: DateTime(2026, 12, 15, 18),
          resumedAt: DateTime(2026, 12, 15, 18),
          seconds: 5400,
          amount: 75,
        ),
      ),
    ],
  );
  await tester.pumpWidget(
    tableTimeApp(
      OrdersControlTabScreen(
        onNewTableOrder: (_) {},
        onNewTableBill: (_) {},
        ordersApi: FakeOrdersApi(bills: bills),
      ),
      orders: SeededOrders(bills),
      tables: const [_busy],
    ),
  );
  await tester.pump();
  tester
      .element(find.byType(OrdersControlTabScreen))
      .read<OrderProvider>()
      .focusOrder(orderId: openOrder, tableId: 't1');
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

const _teaUuid = '11111111-1111-4111-8111-111111111111';

/// Корзина нового заказа на столе, где можно сразу начать играть.
Future<void> _cartShot(
  WidgetTester tester, {
  required bool on,
  required String file,
}) async {
  final registry = MenuIdRegistry.instance;
  registry.registerDishes([
    const MenuDish(
      id: _teaUuid,
      branchId: 'b1',
      categoryIds: [],
      name: 'Чай',
      nameRu: 'Чай зелёный',
      price: 28,
    ),
  ]);
  final cart = CartBloc(
    ordersApiService: FakeOrdersApi(),
    quoteDebounce: Duration.zero,
  );
  addTearDown(cart.close);
  cart.add(
    CartAddProduct(
      product: Product(
        id: registry.productIds.idFor(_teaUuid),
        name: 'Чай',
        nameRu: 'Чай зелёный',
        price: 28,
      ),
      quantity: 1,
    ),
  );
  cart.add(CartUpdateIsExpanded(true));
  cart.add(const CartUpdateTableNumber('Стол 1', tableId: 't1'));
  tester.view.physicalSize = const Size(420, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    tableTimeApp(
      Align(
        alignment: Alignment.centerRight,
        child: MenuCartSidebar(onTrackOrderPressed: () {}),
      ),
      cart: cart,
      tables: const [_free],
    ),
  );
  await tester.pumpAndSettle();
  if (on) {
    await tester.tap(find.byKey(const ValueKey('cart-game-switch')));
    await tester.pumpAndSettle();
  }
  await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
}

/// Снимок после пары касаний: показать надо не чистый экран, а выбранный.
Future<void> _shotAfter(
  WidgetTester tester,
  Widget child,
  String file,
  Future<void> Function(WidgetTester) act,
) async {
  tester.view.physicalSize = const Size(640, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    tableTimeApp(Align(alignment: Alignment.centerRight, child: child)),
  );
  await tester.pumpAndSettle();
  await act(tester);
  await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('рассчитать гостя поровну', (tester) async {
    await _shot(
      tester,
      SettleGuestSheet(
        orderId: 'o12',
        api: FakeTableTime(games: plainGamesJson()),
        orders: FakeOrdersApi(),
      ),
      'billiard_settle.png',
    );
  });

  testWidgets('уходят двое и платят врозь', (tester) async {
    await _shotAfter(
      tester,
      SettleGuestSheet(
        orderId: 'o12',
        api: FakeTableTime(games: plainGamesJson()..['guests'] = 5),
        orders: FakeOrdersApi(),
      ),
      'billiard_settle_two.png',
      (t) async {
        await t.tap(find.byKey(const ValueKey('settle-leaving-2')));
        await t.pumpAndSettle();
        await t.tap(find.text('2 врозь'));
        await t.pumpAndSettle();
      },
    );
  });

  testWidgets('рассчитать по партиям', (tester) async {
    await _shot(
      tester,
      SettleGuestSheet(
        orderId: 'o12',
        api: FakeTableTime(),
        orders: FakeOrdersApi(),
      ),
      'billiard_settle_rounds.png',
    );
  });

  testWidgets('партия закончена', (tester) async {
    await _shot(
      tester,
      RoundSheet(orderId: 'o12', sessionId: 's1', api: FakeTableTime()),
      'billiard_round.png',
    );
  });

  testWidgets('кто играет', (tester) async {
    await _shot(
      tester,
      BillTargetSheet.start(
        bills: [
          _bill('o10', 10, asked: true),
          _bill('o11', 11, total: '20.00'),
        ],
      ),
      'billiard_who_plays.png',
      size: const Size(640, 520),
    );
  });

  testWidgets('корзина: бильярд выключен', (tester) async {
    await _cartShot(tester, on: false, file: 'billiard_cart_off.png');
  });

  testWidgets('корзина: бильярд вместе с заказом', (tester) async {
    await _cartShot(tester, on: true, file: 'billiard_cart_on.png');
  });

  testWidgets('в какой счёт записать блюда', (tester) async {
    final cart = CartBloc(ordersApiService: FakeOrdersApi());
    addTearDown(cart.close);
    await _shot(
      tester,
      SizedBox(
        width: 260,
        child: TableBillChoice(
          cart: const CartState(tableId: 't3', tableNumber: 'Стол 3'),
          orders: FakeOrdersApi(
            bills: [
              billOf('o12', 12, asked: true),
              billOf('o13', 13, splitFrom: 'o12', total: '20.00'),
            ],
          ),
        ),
      ),
      'table_bill_choice.png',
      size: const Size(320, 420),
      cart: cart,
    );
  });

  testWidgets('стол с двумя счетами: время — в №10', (tester) async {
    await _tableScreen(
      tester,
      openOrder: 'o10',
      file: 'billiard_two_bills.png',
      size: const Size(1180, 1500),
    );
  });
}
