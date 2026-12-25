import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/widgets/split_order_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Кассир не закрыл заказ ушедших гостей, новые дозаказали поверх. Шторка
/// выносит часть заказа в новый.
class _SpyOrders extends OrderProvider {
  _SpyOrders({this.fails});

  final String? fails;
  String? orderId;
  List<({String itemId, int quantity})>? sent;

  @override
  Future<({String? id, String? tableId})> splitOrder(
    String orderId, {
    required List<({String itemId, int quantity})> lines,
    String? tableId,
  }) async {
    if (fails != null) throw Exception('Failed to split the order: $fails');
    this.orderId = orderId;
    sent = lines;
    return (id: 'split-1', tableId: 't1');
  }
}

Map<String, dynamic> _item(
  String id,
  String name,
  int quantity, {
  int round = 1,
  String status = 'SERVED',
}) => {
  'id': id,
  'itemType': 'DISH',
  'nameSnapshot': name,
  'quantity': quantity,
  'unitPrice': '10.00',
  'totalPrice': (10 * quantity).toStringAsFixed(2),
  'status': status,
  'roundNumber': round,
};

/// Первые гости: два капучино (заход 1). Новые: чизкейк (заход 2).
/// Плюс отменённый чай, который никуда не переносится.
PosOrder _order() => PosOrder.fromJson({
  'id': 'o1',
  'orderNumber': 12,
  'orderType': 'DINE_IN',
  'orderStatus': 'SERVED',
  'subtotal': '30.00',
  'total': '30.00',
  'items': [
    _item('a', 'Капучино', 2),
    _item('b', 'Чизкейк', 1, round: 2),
    _item('c', 'Чай', 1, round: 2, status: 'CANCELLED'),
  ],
});

Future<_SpyOrders> _pump(WidgetTester tester, {String? fails}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final orders = _SpyOrders(fails: fails);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<OrderProvider>.value(value: orders),
      ],
      child: MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SplitOrderDrawer(order: _order())),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return orders;
}

Future<void> _confirm(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('split-order-confirm')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('nothing picked moves nothing', (tester) async {
    final orders = await _pump(tester);

    expect(find.text('Выберите, что вынести'), findsOneWidget);
    await _confirm(tester);
    expect(orders.sent, isNull);
  });

  testWidgets('a whole round goes out with its quantities', (tester) async {
    final orders = await _pump(tester);

    await tester.tap(find.byKey(const ValueKey('split-round-1')));
    await tester.pumpAndSettle();
    await _confirm(tester);

    expect(orders.orderId, 'o1');
    expect(orders.sent, [(itemId: 'a', quantity: 2)]);
  });

  testWidgets('part of a line goes out by the stepper', (tester) async {
    final orders = await _pump(tester);

    await tester.tap(find.byKey(const ValueKey('split-plus-a')));
    await tester.pumpAndSettle();
    expect(find.text('1 из 2'), findsOneWidget);
    await _confirm(tester);

    expect(orders.sent, [(itemId: 'a', quantity: 1)]);
  });

  testWidgets('the cancelled dish is not offered', (tester) async {
    await _pump(tester);

    expect(find.text('Чай'), findsNothing);
    expect(find.byKey(const ValueKey('split-plus-c')), findsNothing);
  });

  testWidgets('taking everything is refused before it reaches the box', (
    tester,
  ) async {
    final orders = await _pump(tester);

    await tester.tap(find.byKey(const ValueKey('split-round-1')));
    await tester.tap(find.byKey(const ValueKey('split-round-2')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('должно остаться хотя бы одно блюдо'),
      findsOneWidget,
    );
    await _confirm(tester);
    expect(orders.sent, isNull);
  });

  testWidgets('the box refusal is shown in its own words', (tester) async {
    await _pump(tester, fails: 'This order already has money on it');

    await tester.tap(find.byKey(const ValueKey('split-round-1')));
    await tester.pumpAndSettle();
    await _confirm(tester);

    expect(find.text('This order already has money on it'), findsOneWidget);
  });
}
