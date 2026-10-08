import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/widgets/order_money_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeOrders extends OrderProvider {
  _FakeOrders({this.payments = const [], this.fails});

  final List<Map<String, dynamic>> payments;
  final String? fails;

  @override
  Future<List<Map<String, dynamic>>> paymentsFor(String orderId) async {
    if (fails != null) throw Exception(fails);
    return payments;
  }
}

PosOrder _order(Map<String, dynamic> extra) => PosOrder.fromJson({
  'id': 'o1',
  'orderNumber': 12,
  'orderType': 'DINE_IN',
  'orderStatus': 'CLOSED',
  'table': {'id': 't1', 'name': 'Стол 4'},
  'subtotal': '188.00',
  'total': '179.52',
  'items': <Map<String, dynamic>>[],
  ...extra,
});

Future<void> _pump(
  WidgetTester tester,
  PosOrder order, {
  List<Map<String, dynamic>> payments = const [],
  String? fails,
  String lang = 'ru',
}) async {
  LanguageProvider.instance.setLanguage(lang);
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<OrderProvider>.value(
          value: _FakeOrders(payments: payments, fails: fails),
        ),
      ],
      child: MaterialApp(
        locale: Locale(lang),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: OrderMoneyDialog(order: order)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('it says how the total was arrived at', (tester) async {
    await _pump(
      tester,
      _order({
        'discountTotal': '24.80',
        'taxTotal': '16.32',
        'taxPercent': 10,
      }),
    );

    expect(find.text('188.00 TMT'), findsOneWidget); // subtotal
    expect(find.text('-24.80 TMT'), findsOneWidget); // discount
    expect(find.textContaining('10%'), findsOneWidget); // service charge
    // Total, and again as what is still owed on an untouched bill.
    expect(find.text('179.52 TMT'), findsNWidgets(2));
  });

  testWidgets('the discount says which offer took the money off', (
    tester,
  ) async {
    // This dialog is where a cashier comes to answer a guest asking what the
    // discount was, and it was the last place still answering "Скидка".
    await _pump(
      tester,
      _order({
        'discountTotal': '24.80',
        'orderPromotions': [
          {'nameSnapshot': 'Счастливые часы', 'discountAmount': '20.00'},
        ],
      }),
    );

    expect(find.text('Счастливые часы'), findsOneWidget);
    expect(find.text('-20.00 TMT'), findsOneWidget);
    // What the offers do not explain stays on a plain line, so the figures
    // still add up to the discount beside them.
    expect(find.text('-4.80 TMT'), findsOneWidget);
  });

  testWidgets('names the offer in the language the console is set to', (
    tester,
  ) async {
    // The ledger holds all three names. The console used to show the English
    // one whatever it was set to, because it only ever read that field.
    final promo = {
      'nameSnapshot': '10% breakfast',
      'nameRuSnapshot': '10% завтрак',
      'nameTmSnapshot': '10% ertirlik',
      'discountAmount': '24.80',
    };

    await _pump(
      tester,
      _order({'discountTotal': '24.80', 'orderPromotions': [promo]}),
      lang: 'ru',
    );
    expect(find.text('10% завтрак'), findsOneWidget);
    expect(find.text('10% breakfast'), findsNothing);
  });

  testWidgets('falls back to English when that language is missing', (
    tester,
  ) async {
    // A cafe that only named its promotions in English must still get a named
    // line, and an order that came over sync from an older server has only
    // the English name to give.
    await _pump(
      tester,
      _order({
        'discountTotal': '24.80',
        'orderPromotions': [
          {'nameSnapshot': '10% breakfast', 'discountAmount': '24.80'},
        ],
      }),
      lang: 'ru',
    );

    expect(find.text('10% breakfast'), findsOneWidget);
  });

  testWidgets('two offers each get their own line', (tester) async {
    await _pump(
      tester,
      _order({
        'discountTotal': '30.00',
        'orderPromotions': [
          {'nameSnapshot': 'Счастливые часы', 'discountAmount': '20.00'},
          {'nameSnapshot': 'Два по цене одного', 'discountAmount': '10.00'},
        ],
      }),
    );

    expect(find.text('Счастливые часы'), findsOneWidget);
    expect(find.text('Два по цене одного'), findsOneWidget);
    // Nothing unexplained left, so no plain "Скидка" line on top of them.
    expect(find.text('Скидка'), findsNothing);
  });

  testWidgets('a discount nobody named still shows as a discount', (
    tester,
  ) async {
    // A cashier's own hand-typed discount has no promotion behind it.
    await _pump(tester, _order({'discountTotal': '24.80'}));

    expect(find.text('Скидка'), findsOneWidget);
    expect(find.text('-24.80 TMT'), findsOneWidget);
  });

  testWidgets('a booked table says what the booking cost', (tester) async {
    // The fee is in the total either way. Without a line for it the cashier
    // reads out a figure bigger than the food plus the service and has
    // nothing on screen to account for the difference.
    await _pump(
      tester,
      _order({
        'discountTotal': '24.80',
        'taxTotal': '16.32',
        'taxPercent': 10,
        'bookingFee': '15.00',
        'total': '194.52',
      }),
    );

    expect(find.textContaining('Плата за бронь'), findsOneWidget);
    expect(find.text('15.00 TMT'), findsOneWidget);
  });

  testWidgets('an order with no booking shows no such line', (tester) async {
    await _pump(tester, _order({'taxTotal': '16.32', 'taxPercent': 10}));

    expect(find.textContaining('Плата за бронь'), findsNothing);
  });

  testWidgets('it names each payment, not just the sum', (tester) async {
    // A cashier asked "did they pay cash?" had to go and look in the
    // database — the card only ever showed a running total.
    await _pump(
      tester,
      _order({'amountPaid': '179.52'}),
      payments: const [
        {'type': 'CASH', 'amount': '100.00', 'status': 'CAPTURED'},
        {
          'type': 'CARD',
          'amount': '79.52',
          'status': 'CAPTURED',
          'cardLastFour': '4242',
        },
      ],
    );

    expect(find.text('100.00 TMT'), findsOneWidget);
    expect(find.text('79.52 TMT'), findsOneWidget);
    expect(find.textContaining('•••• 4242'), findsOneWidget);
    expect(find.textContaining('Наличные'), findsOneWidget);
  });

  testWidgets('cash with change says what was handed over', (tester) async {
    await _pump(
      tester,
      _order({'amountPaid': '179.52'}),
      payments: const [
        {
          'type': 'CASH',
          'amount': '179.52',
          'givenAmount': '200.00',
          'changeAmount': '20.48',
          'status': 'CAPTURED',
        },
      ],
    );

    expect(find.textContaining('200.00'), findsOneWidget);
    expect(find.textContaining('20.48'), findsOneWidget);
  });

  testWidgets('a voided payment is struck through, not hidden', (tester) async {
    await _pump(
      tester,
      _order({'amountPaid': '0'}),
      payments: const [
        {'type': 'CARD', 'amount': '50.00', 'status': 'VOIDED'},
      ],
    );

    final amount = tester.widget<Text>(find.text('50.00 TMT'));
    expect(amount.style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets('a write-off shows the amount and the reason', (tester) async {
    await _pump(
      tester,
      _order({
        'amountPaid': '40.00',
        'writeOffAmount': '139.52',
        'writeOffReason': 'Админ ресторана поел в долг',
      }),
      payments: const [
        {'type': 'CASH', 'amount': '40.00', 'status': 'CAPTURED'},
      ],
    );

    expect(find.text('Списано'), findsOneWidget);
    expect(find.text('139.52 TMT'), findsOneWidget);
    expect(find.text('Админ ресторана поел в долг'), findsOneWidget);
    // Nothing is owed any more — the write-off settled it, and showing it as
    // outstanding would have the branch chasing money it gave up.
    expect(find.text('К оплате'), findsNothing);
  });

  testWidgets('an unpaid bill says so rather than showing an empty list', (
    tester,
  ) async {
    await _pump(tester, _order({'amountPaid': '0'}));

    expect(find.text('Оплат ещё не было'), findsOneWidget);
  });

  testWidgets('a failure to load the payments is said, not swallowed', (
    tester,
  ) async {
    await _pump(tester, _order({}), fails: 'Нет связи с сервером');

    expect(find.textContaining('Нет связи с сервером'), findsOneWidget);
  });

  testWidgets('a long list scrolls instead of pushing the dialog off', (
    tester,
  ) async {
    await _pump(
      tester,
      _order({'amountPaid': '179.52'}),
      payments: [
        for (var i = 0; i < 20; i++)
          {'type': 'CASH', 'amount': '8.97', 'status': 'CAPTURED'},
      ],
    );

    expect(tester.takeException(), isNull);
  });
}
