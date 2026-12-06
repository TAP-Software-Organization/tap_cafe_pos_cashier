import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/widgets/payment_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Stands in for the till: records what was asked for, and hands back the
/// order as the server would have left it.
class _FakeOrders extends OrderProvider {
  _FakeOrders({required this.order, this.payFails, this.closeFails});

  PosOrder order;
  final String? payFails;
  final String? closeFails;

  final List<({double amount, String type, double? given, String? lastFour})>
  captured = [];
  String? closedWithReason;
  int closeCalls = 0;

  @override
  List<PosOrder> get orders => [order];

  @override
  Future<List<Map<String, dynamic>>> paymentsFor(String orderId) async => [
    for (final p in captured)
      {'type': p.type, 'amount': p.amount, 'status': 'CAPTURED'},
  ];

  @override
  Future<void> payOrder(
    String orderId,
    double amount, {
    String type = 'CASH',
    double? givenAmount,
    String? cardLastFour,
  }) async {
    if (payFails != null) throw Exception(payFails);
    captured.add((
      amount: amount,
      type: type,
      given: givenAmount,
      lastFour: cardLastFour,
    ));
    order = _order(total: order.total, paid: order.amountPaid + amount);
    notifyListeners();
  }

  @override
  Future<void> closeOrder(String orderId, {String? writeOffReason}) async {
    closeCalls++;
    if (closeFails != null) throw Exception(closeFails);
    closedWithReason = writeOffReason;
  }
}

PosOrder _order({double total = 100, double paid = 0}) => PosOrder.fromJson({
  'id': 'o1',
  'orderNumber': 7,
  'orderType': 'DINE_IN',
  'orderStatus': 'OPEN',
  'total': total.toStringAsFixed(2),
  'amountPaid': paid.toStringAsFixed(2),
  'items': <Map<String, dynamic>>[],
});

Future<_FakeOrders> _pump(
  WidgetTester tester, {
  PosOrder? order,
  String? payFails,
  String? closeFails,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final provider = _FakeOrders(
    order: order ?? _order(),
    payFails: payFails,
    closeFails: closeFails,
  );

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
        home: Scaffold(body: PaymentDrawer(order: provider.order)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return provider;
}

void main() {
  group('what the screen is about', () {
    testWidgets('the amount still owed is the figure set apart', (
      tester,
    ) async {
      await _pump(tester, order: _order(total: 100, paid: 40));

      expect(find.text('100.00 m'), findsOneWidget); // total
      expect(find.text('40.00 m'), findsOneWidget); // taken so far
      // The remainder is both in the summary and preset in the field.
      expect(find.text('60.00 m'), findsWidgets);
    });

    testWidgets('the amount defaults to the remainder, not the total', (
      tester,
    ) async {
      await _pump(tester, order: _order(total: 100, paid: 40));

      final field = tester.widget<TextField>(find.byType(TextField).first);
      expect(field.controller?.text, '60.00');
    });

    testWidgets('there is one number to type, not two', (tester) async {
      // It used to ask for a "payment amount" and then, for cash, a separate
      // "given by the guest" — two fields for the one thing the cashier
      // knows: what was handed over.
      await _pump(tester);

      expect(find.text('Сколько получено'), findsOneWidget);
      expect(find.text('Получено от гостя'), findsNothing);
      expect(find.text('Сумма платежа'), findsNothing);
    });

    testWidgets('both methods are on screen at once', (tester) async {
      // Cash or card is the one choice here, so it is two things to press
      // rather than a segment to discover.
      await _pump(tester);

      expect(find.text('Наличные'), findsOneWidget);
      expect(find.text('Карта'), findsOneWidget);
    });
  });

  group('taking money', () {
    testWidgets('a full payment closes the drawer', (tester) async {
      final p = await _pump(tester, order: _order(total: 100));

      await tester.tap(find.textContaining('Принять'));
      await tester.pumpAndSettle();

      expect(p.captured.single.amount, 100);
      expect(find.byType(PaymentDrawer), findsNothing);
    });

    testWidgets('a part payment keeps the drawer open, the field empty', (
      tester,
    ) async {
      // The second half is what happens next. It used to close, leaving the
      // cashier to find the order again and work out what was left.
      final p = await _pump(tester, order: _order(total: 100));

      await tester.tap(find.text('Половина'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Принять'));
      await tester.pumpAndSettle();

      expect(p.captured.single.amount, 50);
      expect(find.byType(PaymentDrawer), findsOneWidget);

      // Пусто, а не остаток: второе случайное «Принять» оплачивало
      // следующий заход (Lounge Bar, 6 дек).
      final field = tester.widget<TextField>(find.byType(TextField).first);
      expect(field.controller?.text, '');
      await tester.tap(find.textContaining('Принять'));
      await tester.pumpAndSettle();
      expect(p.captured, hasLength(1));

      await tester.tap(find.text('Всё'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        '50.00',
      );
    });

    testWidgets('two taps in one frame take the money once', (tester) async {
      final p = await _pump(tester, order: _order(total: 100));

      await tester.tap(find.text('Половина'));
      await tester.pumpAndSettle();
      // Без pump между ними: второе нажатие застаёт кнопку ещё живой.
      await tester.tap(find.textContaining('Принять'));
      await tester.tap(find.textContaining('Принять'));
      await tester.pumpAndSettle();

      expect(p.captured, hasLength(1));
    });

    testWidgets('one drawer, however many times Pay is pressed', (
      tester,
    ) async {
      LanguageProvider.instance.setLanguage('ru');
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final provider = _FakeOrders(order: _order(total: 100));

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
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () =>
                      showPaymentDrawer(context, order: provider.order),
                  child: const Text('pay'),
                ),
              ),
            ),
          ),
        ),
      );

      // Карточка перерисовывается долго — нажатия копятся до кадра.
      await tester.tap(find.text('pay'));
      await tester.tap(find.text('pay'));
      await tester.tap(find.text('pay'));
      await tester.pumpAndSettle();

      expect(find.byType(PaymentDrawer), findsOneWidget);

      // Закрыли — открывается снова.
      Navigator.of(tester.element(find.byType(PaymentDrawer))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('pay'));
      await tester.pumpAndSettle();
      expect(find.byType(PaymentDrawer), findsOneWidget);
    });

    testWidgets('a mixed bill says which half went where', (tester) async {
      // 20 in cash and 20 on a card is a different conversation with the
      // guest than 40 on a card.
      final p = await _pump(tester, order: _order(total: 100));

      await tester.enterText(find.byType(TextField).first, '40');
      await tester.tap(find.textContaining('Принять'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Карта'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '30');
      await tester.pump();
      await tester.tap(find.textContaining('Принять'));
      await tester.pumpAndSettle();

      expect(p.captured.map((c) => c.type), ['CASH', 'CARD']);
      expect(find.textContaining('Наличные 40.00'), findsOneWidget);
    });

    testWidgets('a refusal is shown, and nothing is lost', (tester) async {
      await _pump(tester, payFails: 'Смена закрыта');

      await tester.tap(find.textContaining('Принять'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Смена закрыта'), findsOneWidget);
      expect(find.byType(PaymentDrawer), findsOneWidget);
    });

    testWidgets(
      'cash over the bill becomes change, and the bill takes its own',
      (tester) async {
        // The guest hands over 200 on a 100 bill: the till takes 100 and gives
        // 100 back. The cashier types what was handed over, not the arithmetic.
        final p = await _pump(tester, order: _order(total: 100));

        await tester.enterText(find.byType(TextField).first, '200');
        await tester.pumpAndSettle();

        expect(find.text('Сдача'), findsOneWidget);
        expect(find.textContaining('Принять 100.00'), findsOneWidget);

        await tester.tap(find.textContaining('Принять'));
        await tester.pumpAndSettle();

        expect(p.captured.single.amount, 100);
        expect(p.captured.single.given, 200);
      },
    );

    testWidgets('less than the bill says what is left after it', (
      tester,
    ) async {
      await _pump(tester, order: _order(total: 100));

      await tester.enterText(find.byType(TextField).first, '40');
      await tester.pumpAndSettle();

      expect(find.text('Пойдёт в счёт'), findsOneWidget);
      expect(find.textContaining('К оплате 60.00'), findsOneWidget);
      expect(find.text('Сдача'), findsNothing);
    });

    testWidgets('a card is never charged more than is owed', (tester) async {
      await _pump(tester, order: _order(total: 100));
      await tester.tap(find.text('Карта'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '150');
      await tester.pumpAndSettle();

      expect(find.text('Картой нельзя взять больше остатка'), findsOneWidget);
      final button = tester.widget<InkWell>(
        find
            .ancestor(
              of: find.textContaining('Принять'),
              matching: find.byType(InkWell),
            )
            .first,
      );
      expect(button.onTap, isNull);
    });
  });

  group('closing a bill that will not be paid', () {
    testWidgets('the way in is plain and at the bottom', (tester) async {
      // It is the rare case and it costs the branch money, so it does not
      // compete with taking the money.
      await _pump(tester);

      expect(find.text('Закрыть без оплаты'), findsOneWidget);
    });

    testWidgets('it says what is being given up, in money', (tester) async {
      await _pump(tester, order: _order(total: 100, paid: 40));

      await tester.tap(find.text('Закрыть без оплаты'));
      await tester.pumpAndSettle();

      expect(find.textContaining('60.00 m не будут получены'), findsOneWidget);
      expect(find.text('Причина'), findsOneWidget);
    });

    testWidgets('nothing is written off without a reason', (tester) async {
      final p = await _pump(tester, order: _order(total: 100, paid: 40));
      await tester.tap(find.text('Закрыть без оплаты'));
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('Списать'));
      await tester.pumpAndSettle();

      expect(p.closeCalls, 0);
    });

    testWidgets('a reason closes the bill and travels with it', (tester) async {
      final p = await _pump(tester, order: _order(total: 100, paid: 40));
      await tester.tap(find.text('Закрыть без оплаты'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        'Админ ресторана поел в долг',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Списать 60.00'));
      await tester.pumpAndSettle();

      expect(p.closedWithReason, 'Админ ресторана поел в долг');
      expect(find.byType(PaymentDrawer), findsNothing);
    });

    testWidgets('a refusal from the server keeps the bill open', (
      tester,
    ) async {
      final p = await _pump(
        tester,
        order: _order(total: 100, paid: 40),
        closeFails: 'Заказ уже закрыт',
      );
      await tester.tap(find.text('Закрыть без оплаты'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Гость ушёл');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Списать'));
      await tester.pumpAndSettle();

      expect(p.closeCalls, 1);
      expect(find.textContaining('Заказ уже закрыт'), findsOneWidget);
      expect(find.byType(PaymentDrawer), findsOneWidget);
    });

    testWidgets('the cashier can go back to taking the money', (tester) async {
      await _pump(tester);
      await tester.tap(find.text('Закрыть без оплаты'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Назад'));
      await tester.pumpAndSettle();

      expect(find.text('Наличные'), findsOneWidget);
      expect(find.text('Причина'), findsNothing);
    });
  });
}
