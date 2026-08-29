import 'package:baytown_admin/l10n/app_localizations.dart';
import 'package:baytown_admin/models/pos_order.dart';
import 'package:baytown_admin/providers/language_provider.dart';
import 'package:baytown_admin/providers/order_provider.dart';
import 'package:baytown_admin/widgets/bill_picker_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeOrders extends OrderProvider {
  _FakeOrders({this.fails});

  final String? fails;
  int calls = 0;
  List<({String itemId, int quantity})>? sent;

  @override
  Future<void> requestBill(
    String orderId, {
    List<({String itemId, int quantity})>? lines,
  }) async {
    calls++;
    if (fails != null) throw Exception(fails);
    sent = lines;
  }
}

Map<String, dynamic> _item(
  String id,
  String name,
  double unit,
  int quantity, {
  bool billed = true,
  int round = 1,
  int alreadyBilled = 0,
}) => {
  'roundNumber': round,
  'billedQuantity': alreadyBilled,
  'id': id,
  'itemType': 'DISH',
  'nameSnapshot': name,
  'quantity': quantity,
  'unitPrice': unit.toStringAsFixed(2),
  'totalPrice': (unit * quantity).toStringAsFixed(2),
  'status': 'SERVED',
  'billed': billed,
  if (!billed) 'cancelledAt': '2026-08-28T10:00:00.000Z',
};

/// Two coffees at 10 and one cake at 30 — subtotal 50, no discount, no service.
PosOrder _order({
  double discount = 0,
  double servicePercent = 0,
  List<Map<String, dynamic>>? items,
}) {
  final lines =
      items ??
      [_item('a', 'Капучино', 10, 2), _item('b', 'Чизкейк', 30, 1)];
  final subtotal = lines
      .where((i) => i['billed'] == true)
      .fold<double>(0, (s, i) => s + double.parse('${i['totalPrice']}'));
  final service = (subtotal - discount) * servicePercent / 100;

  return PosOrder.fromJson({
    'id': 'o1',
    'orderNumber': 9,
    'orderType': 'DINE_IN',
    'orderStatus': 'OPEN',
    'subtotal': subtotal.toStringAsFixed(2),
    'discountTotal': discount.toStringAsFixed(2),
    'taxTotal': service.toStringAsFixed(2),
    if (servicePercent > 0) 'taxPercent': servicePercent,
    'total': (subtotal - discount + service).toStringAsFixed(2),
    'items': lines,
  });
}

Future<_FakeOrders> _pump(
  WidgetTester tester, {
  PosOrder? order,
  String? fails,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final provider = _FakeOrders(fails: fails);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<OrderProvider>.value(value: provider),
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
        home: Scaffold(body: BillPickerDrawer(order: order ?? _order())),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return provider;
}

void main() {
  testWidgets('every dish starts on the bill', (tester) async {
    // Most bills are the whole order, so the common case stays one press.
    await _pump(tester);

    expect(find.text('Капучино'), findsOneWidget);
    expect(find.text('Чизкейк'), findsOneWidget);
    expect(find.textContaining('50.00 TMT'), findsWidgets);
  });

  testWidgets('the whole order is sent as no selection at all', (tester) async {
    // That is the plain "bill this order" the server has always taken, and it
    // keeps the delivery fee and the full discount on the paper.
    final p = await _pump(tester);

    await tester.tap(find.textContaining('Напечатать счёт'));
    await tester.pumpAndSettle();

    expect(p.calls, 1);
    expect(p.sent, isNull);
  });

  testWidgets('dropping a dish drops it from the figure too', (tester) async {
    await _pump(tester);

    // Take the cake off: 50 → 20.
    await tester.tap(find.byIcon(Icons.remove).last);
    await tester.pumpAndSettle();

    expect(find.textContaining('Напечатать счёт · 20.00 TMT'), findsOneWidget);
  });

  testWidgets('what stays behind is named', (tester) async {
    // So the cashier knows another paper is coming before walking to the
    // table.
    await _pump(tester);

    await tester.tap(find.byIcon(Icons.remove).last);
    await tester.pumpAndSettle();

    expect(find.textContaining('30.00 TMT останется в заказе'), findsOneWidget);
  });

  testWidgets('a line of two can be split down the middle', (tester) async {
    final p = await _pump(tester);

    // One of the two coffees, and nothing else.
    await tester.tap(find.byIcon(Icons.remove).first);
    await tester.tap(find.byIcon(Icons.remove).last);
    await tester.pumpAndSettle();

    expect(find.textContaining('Напечатать счёт · 10.00 TMT'), findsOneWidget);

    await tester.tap(find.textContaining('Напечатать счёт'));
    await tester.pumpAndSettle();

    expect(p.sent, [(itemId: 'a', quantity: 1)]);
  });

  testWidgets('«Ничего» leaves nothing to print', (tester) async {
    await _pump(tester);

    await tester.tap(find.text('Ничего'));
    await tester.pumpAndSettle();

    final button = tester.widget<InkWell>(
      find
          .ancestor(
            of: find.textContaining('Напечатать счёт'),
            matching: find.byType(InkWell),
          )
          .first,
    );
    expect(button.onTap, isNull);
  });

  testWidgets('«Всё» puts it all back', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Ничего'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Всё'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Напечатать счёт · 50.00 TMT'), findsOneWidget);
  });

  testWidgets('a refused dish is not something to choose', (tester) async {
    // It is not on the bill, so it is not on this screen either.
    await _pump(
      tester,
      order: _order(
        items: [
          _item('a', 'Капучино', 10, 1),
          _item('b', 'Эспрессо', 15, 1, billed: false),
        ],
      ),
    );

    expect(find.text('Капучино'), findsOneWidget);
    expect(find.text('Эспрессо'), findsNothing);
  });

  testWidgets('the service charge follows the part being billed', (
    tester,
  ) async {
    // 50 of food at 10% is 55 for everything; half the food is half the
    // service too.
    await _pump(tester, order: _order(servicePercent: 10));

    expect(find.textContaining('Напечатать счёт · 55.00 TMT'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.remove).last);
    await tester.pumpAndSettle();

    expect(find.textContaining('Напечатать счёт · 22.00 TMT'), findsOneWidget);
  });

  testWidgets('a refusal to print is said, and the picks are kept', (
    tester,
  ) async {
    await _pump(tester, fails: 'Принтер не отвечает');

    await tester.tap(find.textContaining('Напечатать счёт'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Принтер не отвечает'), findsOneWidget);
    expect(find.byType(BillPickerDrawer), findsOneWidget);
  });

  group('asking for the rest afterwards', () {
    /// The first paper took the coffees; the cake is still to be paid for.
    PosOrder halfBilled() => _order(
      items: [
        _item('a', 'Капучино', 10, 2, alreadyBilled: 2),
        _item('b', 'Чизкейк', 30, 1),
      ],
    );

    testWidgets('opens on what has not been billed yet', (tester) async {
      // The cashier should not have to remember what the first paper held.
      await _pump(tester, order: halfBilled());

      expect(find.textContaining('Напечатать счёт · 30.00 TMT'), findsOneWidget);
    });

    testWidgets('and sends only that', (tester) async {
      final p = await _pump(tester, order: halfBilled());

      await tester.tap(find.textContaining('Напечатать счёт'));
      await tester.pumpAndSettle();

      expect(p.sent, [(itemId: 'b', quantity: 1)]);
    });

    testWidgets('a line billed in part opens on the remainder', (tester) async {
      // Two of the three coffees went on the first bill.
      await _pump(
        tester,
        order: _order(
          items: [_item('a', 'Капучино', 10, 3, alreadyBilled: 2)],
        ),
      );

      expect(find.textContaining('Напечатать счёт · 10.00 TMT'), findsOneWidget);
    });

    testWidgets('what is already on paper is said, not hidden', (tester) async {
      // Ticking it again is a reprint, which is sometimes what is wanted.
      await _pump(tester, order: halfBilled());

      expect(find.text('2 уже в счёте'), findsOneWidget);
    });

    testWidgets('an order billed in full opens as a reprint', (tester) async {
      await _pump(
        tester,
        order: _order(
          items: [
            _item('a', 'Капучино', 10, 2, alreadyBilled: 2),
            _item('b', 'Чизкейк', 30, 1, alreadyBilled: 1),
          ],
        ),
      );

      expect(find.textContaining('Напечатать счёт · 50.00 TMT'), findsOneWidget);
    });

    testWidgets('a round already paid for goes back on whole', (tester) async {
      // Its checkbox is a reprint of that round, not an empty press.
      await _pump(
        tester,
        order: _order(
          items: [
            _item('a', 'Бургер', 40, 1, alreadyBilled: 1),
            _item('b', 'Торт', 25, 1, round: 2),
          ],
        ),
      );

      await tester.tap(find.text('ЗАКАЗ 1'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Напечатать счёт · 65.00 TMT'), findsOneWidget);
    });
  });

  group('grouped by the trip to the table', () {
    /// Burger and mojito first, cake and tea after — the case from the till.
    PosOrder twoRounds() => _order(
      items: [
        _item('a', 'Бургер', 40, 1),
        _item('b', 'Мохито', 20, 1),
        _item('c', 'Торт', 25, 1, round: 2),
        _item('d', 'Чай', 15, 1, round: 2),
      ],
    );

    testWidgets('each trip gets its own heading', (tester) async {
      await _pump(tester, order: twoRounds());

      expect(find.text('ЗАКАЗ 1'), findsOneWidget);
      expect(find.text('ЗАКАЗ 2'), findsOneWidget);
    });

    testWidgets('one press takes a whole trip off the bill', (tester) async {
      // A table splitting the bill almost always splits it along "what we
      // ordered first" and "what we ordered after".
      final p = await _pump(tester, order: twoRounds());

      await tester.tap(find.text('ЗАКАЗ 2'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Напечатать счёт · 60.00 TMT'), findsOneWidget);

      await tester.tap(find.textContaining('Напечатать счёт'));
      await tester.pumpAndSettle();

      expect(p.sent, [
        (itemId: 'a', quantity: 1),
        (itemId: 'b', quantity: 1),
      ]);
    });

    testWidgets('pressing it again puts the trip back', (tester) async {
      await _pump(tester, order: twoRounds());

      await tester.tap(find.text('ЗАКАЗ 1'));
      await tester.pumpAndSettle();
      expect(find.textContaining('40.00 TMT'), findsWidgets);

      await tester.tap(find.text('ЗАКАЗ 1'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Напечатать счёт · 100.00 TMT'), findsOneWidget);
    });

    testWidgets('a trip can still be split inside itself', (tester) async {
      // The round is the control; the steppers are there for the times it is
      // not that simple.
      final p = await _pump(tester, order: twoRounds());

      await tester.tap(find.text('ЗАКАЗ 2'));
      await tester.pumpAndSettle();
      // Put just the cake back on.
      await tester.tap(find.byIcon(Icons.add).at(2));
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('Напечатать счёт'));
      await tester.pumpAndSettle();

      expect(p.sent, contains((itemId: 'c', quantity: 1)));
      expect(p.sent, isNot(contains((itemId: 'd', quantity: 1))));
    });

    testWidgets('a single trip needs no heading at all', (tester) async {
      // Below two rounds the group is just the order, and heading it "round 1"
      // is noise.
      await _pump(tester);

      expect(find.textContaining('ЗАКАЗ'), findsNothing);
    });
  });
}
