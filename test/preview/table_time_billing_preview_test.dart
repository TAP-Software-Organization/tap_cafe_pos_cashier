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

const _vip1 = RestaurantTable(
  id: 'vip1',
  hallId: 'h1',
  name: 'VIP 1',
  sellsTime: true,
  pricePerHour: 60,
);
const _table3 = RestaurantTable(
  id: 't3',
  hallId: 'h1',
  name: 'Стол 3',
  openOrdersCount: 2,
  dueTotal: 105,
);

/// Экран стола целиком: полоса счетов, игра и карточка.
Future<void> _tableScreen(
  WidgetTester tester, {
  required String tableId,
  String? openOrder,
  required String file,
  Size size = const Size(1180, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  TableTimeApiService.instance = FakeTableTime(
    tiles: [
      TableTimeTile(
        tableId: 'vip1',
        tableName: 'VIP 1',
        hallId: 'h1',
        hallName: 'Зал',
        sellsTime: true,
        pricePerHour: 60,
        orderId: 'o12',
        orderNumber: 12,
        orderTableId: 't3',
        orderTableName: 'Стол 3',
        session: TableSessionView(
          id: 's1',
          status: 'RUNNING',
          startedAt: DateTime(2026, 12, 15, 18),
          resumedAt: DateTime(2026, 12, 15, 18),
          seconds: 5400,
          amount: 90,
        ),
      ),
    ],
  );
  final orders = SeededOrders([
    billOf('o12', 12, asked: true),
    billOf('o13', 13, splitFrom: 'o12', total: '20.00'),
  ]);
  await tester.pumpWidget(
    tableTimeApp(
      OrdersControlTabScreen(onNewTableOrder: (_) {}, onNewTableBill: (_) {}),
      orders: orders,
      tables: const [_vip1, _table3],
    ),
  );
  await tester.pump();
  tester
      .element(find.byType(OrdersControlTabScreen))
      .read<OrderProvider>()
      .focusOrder(orderId: openOrder, tableId: tableId);
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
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

  testWidgets('на чей счёт', (tester) async {
    await _shot(
      tester,
      BillTargetSheet(
        offerSeparate: true,
        orders: FakeOrdersApi(
          bills: [
            billOf('o12', 12, asked: true),
            billOf('o14', 14, tableId: 't5', tableName: 'Стол 5'),
          ],
        ),
      ),
      'billiard_bill_target.png',
    );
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

  testWidgets('стол с едой: игра идёт на VIP 1', (tester) async {
    await _tableScreen(
      tester,
      tableId: 't3',
      openOrder: 'o12',
      file: 'billiard_food_table.png',
    );
  });

  testWidgets('бильярдный стол: счёт за третьим', (tester) async {
    await _tableScreen(
      tester,
      tableId: 'vip1',
      file: 'billiard_game_table.png',
      size: const Size(1180, 420),
    );
  });
}
