import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/widgets/bill_picker_drawer.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeOrders extends OrderProvider {
  _FakeOrders({this.fails});

  final String? fails;
  int calls = 0;
  List<({String itemId, int quantity})>? sent;
  final List<double> bookingFees = [];

  @override
  Future<void> setBookingFee(String orderId, double bookingFee) async {
    bookingFees.add(bookingFee);
  }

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
  double bookingFee = 0,
  List<Map<String, dynamic>>? items,
  List<Map<String, dynamic>>? services,
}) {
  final lines =
      items ?? [_item('a', 'Капучино', 10, 2), _item('b', 'Чизкейк', 30, 1)];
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
    'bookingFee': bookingFee.toStringAsFixed(2),
    'total': (subtotal - discount + service + bookingFee).toStringAsFixed(2),
    'items': lines,
    if (services != null) 'serviceCharges': services,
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

/// Окно «Счёт»: слева рабочая карточка, справа — чек заказа, в нём те же
/// блюда и суммы. Утверждения здесь — о рабочей карточке.
class _Sheet {
  const _Sheet();

  Finder _in(Finder inner) => find.descendant(
    of: find.byKey(const ValueKey('order-window-sheet')),
    matching: inner,
  );

  Finder text(String text) => _in(find.text(text));
  Finder textContaining(Pattern text) => _in(find.textContaining(text));
  Finder byIcon(IconData icon) => _in(find.byIcon(icon));
}

const _s = _Sheet();

void main() {
  /// Two coffees at 10 and one cake at 30, all on one trip to the table.
  group('a bill covers whole rounds', () {
    testWidgets('opens with everything unbilled picked', (tester) async {
      final provider = await _pump(tester);

      await tester.tap(_s.textContaining('Напечатать счёт на заказ'));
      await tester.pumpAndSettle();

      // The whole order goes as no selection at all — the plain "bill this
      // order" the server has always taken.
      expect(provider.calls, 1);
      expect(provider.sent, isNull);
    });

    testWidgets('names the dishes without offering to split them', (
      tester,
    ) async {
      await _pump(tester);

      // The dishes are there to be read...
      expect(_s.text('Капучино'), findsOneWidget);
      expect(_s.text('2 × 10'), findsOneWidget);
      // ...and there is nothing to press on them. A stepper promised a split
      // the printer cannot make.
      expect(_s.byIcon(Icons.add), findsNothing);
      expect(_s.byIcon(Icons.remove), findsNothing);
    });

    testWidgets('a cancelled dish is struck through, not chosen', (
      tester,
    ) async {
      await _pump(
        tester,
        order: _order(
          items: [
            _item('a', 'Капучино', 10, 2),
            _item('b', 'Чизкейк', 30, 1, billed: false),
          ],
        ),
      );

      // Still listed — a total short of the menu price needs explaining.
      expect(_s.text('Чизкейк'), findsOneWidget);
      expect(_s.textContaining('1 отменено'), findsOneWidget);
    });
  });

  group('several rounds', () {
    PosOrder twoRounds({int alreadyBilled = 0}) => _order(
      items: [
        _item('a', 'Капучино', 10, 2, round: 1, alreadyBilled: alreadyBilled),
        _item('b', 'Чизкейк', 30, 1, round: 2),
      ],
    );

    testWidgets('each trip is its own card with its own total', (tester) async {
      await _pump(tester, order: twoRounds());

      expect(_s.textContaining('Заказ 1'), findsWidgets);
      expect(_s.textContaining('Заказ 2'), findsWidgets);
    });

    testWidgets('one press takes a trip off the bill', (tester) async {
      final provider = await _pump(tester, order: twoRounds());

      // Both start picked; dropping the first leaves the second.
      await tester.tap(_s.textContaining('Заказ 1').first);
      await tester.pumpAndSettle();
      await tester.tap(_s.textContaining('Напечатать счёт на заказ 2'));
      await tester.pumpAndSettle();

      expect(provider.sent, isNotNull);
      expect(provider.sent!.map((l) => l.itemId), ['b']);
      // Whole lines only: the quantity is the line's own, never a part of it.
      expect(provider.sent!.single.quantity, 1);
    });

    testWidgets('a round already on paper is locked, not ticked', (
      tester,
    ) async {
      await _pump(tester, order: twoRounds(alreadyBilled: 2));

      expect(_s.byIcon(Icons.lock_outline), findsOneWidget);
      expect(_s.text('счёт уже напечатан'), findsOneWidget);
      // It cannot be picked, so the button speaks for the other round alone.
      expect(_s.textContaining('Напечатать счёт на заказ 2'), findsOneWidget);
    });

    testWidgets('asking again for a printed round is a button of its own', (
      tester,
    ) async {
      final provider = await _pump(tester, order: twoRounds(alreadyBilled: 2));

      await tester.tap(_s.text('Напечатать повторно'));
      await tester.pumpAndSettle();

      // Only that round, and only whole lines of it.
      expect(provider.sent!.map((l) => l.itemId), ['a']);
    });

    testWidgets('everything on one bill is a row, not a pair of buttons', (
      tester,
    ) async {
      final provider = await _pump(tester, order: twoRounds());

      await tester.tap(_s.text('Все заказы одним счётом'));
      await tester.pumpAndSettle();
      await tester.tap(_s.text('Напечатать один счёт на всё'));
      await tester.pumpAndSettle();

      // The whole order, so no selection is sent at all.
      expect(provider.sent, isNull);
      expect(_s.text('Всё'), findsNothing);
      expect(_s.text('Ничего'), findsNothing);
    });
  });

  group('the money', () {
    testWidgets('the footer adds up what was picked', (tester) async {
      await _pump(tester, order: _order(servicePercent: 10));

      // 50 of food, 10% service — the figure the paper will carry.
      expect(_s.textContaining(RegExp(r'(?<![\d.])50(?![\d.])')), findsWidgets);
      expect(_s.text('Сервис 10%'), findsOneWidget);
      expect(_s.textContaining(RegExp(r'(?<![\d.])55(?![\d.])')), findsWidgets);
    });

    testWidgets('picking nothing leaves nothing to print', (tester) async {
      await _pump(tester);

      await tester.tap(_s.textContaining('Заказ 1').first);
      await tester.pumpAndSettle();

      expect(_s.text('Ничего не выбрано'), findsOneWidget);
      final button = tester.widget<GlassPrimaryButton>(
        find.byKey(const ValueKey('bill-picker-print')),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('a refusal to print is said, and the picks are kept', (
      tester,
    ) async {
      await _pump(tester, fails: 'принтер недоступен');

      await tester.tap(_s.textContaining('Напечатать счёт на заказ'));
      await tester.pumpAndSettle();

      expect(_s.textContaining('принтер недоступен'), findsOneWidget);
      // The drawer stays open with the choice intact, so the cashier can try
      // again rather than rebuild it.
      expect(_s.text('Все заказы одним счётом'), findsOneWidget);
    });
  });

  group('the table charge on the bill', () {
    /// The fee lands by itself on an order opened at a booked table, which is
    /// right nearly always and wrong sometimes. It used not to show on this
    /// screen at all, so a cashier could neither see it nor take it off.
    testWidgets('shows what the table was charged for being held', (
      tester,
    ) async {
      await _pump(tester, order: _order(bookingFee: 20));

      expect(_s.text('Плата за бронь'), findsOneWidget);
      expect(_s.text('20'), findsOneWidget);
    });

    testWidgets('adds it to what the paper will say', (tester) async {
      // 50 of food and 20 for the table.
      await _pump(tester, order: _order(bookingFee: 20));

      expect(_s.text('70 m'), findsOneWidget);
    });

    testWidgets('says nothing about it when the table was not charged', (
      tester,
    ) async {
      await _pump(tester);

      expect(_s.text('Плата за бронь'), findsNothing);
    });

    testWidgets('taking the tick off waives it on the order, not just here', (
      tester,
    ) async {
      // A bill that drops the fee on screen while the order still carries it
      // is the wrong bill.
      final provider = await _pump(tester, order: _order(bookingFee: 20));

      await tester.tap(find.byKey(const ValueKey('bill-booking-fee')));
      await tester.pumpAndSettle();

      expect(provider.bookingFees, [0]);
      expect(_s.text('50 m'), findsOneWidget);
    });

    testWidgets('putting it back charges it again', (tester) async {
      final provider = await _pump(tester, order: _order(bookingFee: 20));
      await tester.tap(find.byKey(const ValueKey('bill-booking-fee')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('bill-booking-fee')));
      await tester.pumpAndSettle();

      expect(provider.bookingFees, [0, 20]);
      expect(_s.text('70 m'), findsOneWidget);
    });
  });

  /// Расул, 17 дек 2026: на бильярде счёт — это время, и процент услуги
  /// должен считаться от него тоже. Правило живёт на коробке
  /// (`order-pricing.ts`), а этот экран обязан показать ту же цифру.
  group('время стола в базе процента', () {
    Map<String, dynamic> time(double amount, {bool discount = false}) => {
      'id': discount ? 'time-off' : 'time-on',
      'serviceChargeId': '',
      'nameSnapshot': 'Время, 60 мин',
      'direction': discount ? 'DISCOUNT' : 'CHARGE',
      'chargeType': 'FIXED',
      'amount': amount.toStringAsFixed(2),
      'total': amount.toStringAsFixed(2),
      'tableSessionId': 's1',
    };

    Map<String, dynamic> percent(double rate, {bool discount = true}) => {
      'id': 'svc',
      'serviceChargeId': 'sc1',
      'nameSnapshot': 'Персонал',
      'direction': discount ? 'DISCOUNT' : 'CHARGE',
      'chargeType': 'PERCENT',
      'amount': rate.toStringAsFixed(2),
      'total': '0.00',
      'tableSessionId': null,
    };

    testWidgets('скидка снимает и с еды, и с игры', (tester) async {
      await _pump(tester, order: _order(services: [time(100), percent(20)]));

      // 50 еды и 100 игры: минус пятая часть от 150 — к оплате 120.
      expect(
        _s.textContaining(RegExp(r'(?<![\d.])120(?![\d.])')),
        findsWidgets,
      );
    });

    testWidgets('доля ушедшего гостя из базы вычтена', (tester) async {
      await _pump(
        tester,
        order: _order(
          services: [time(100), time(40, discount: true), percent(50)],
        ),
      );

      // Игры осталось 60, еды 50: половина от 110 — к оплате 55.
      expect(_s.textContaining(RegExp(r'(?<![\d.])55(?![\d.])')), findsWidgets);
    });
  });
}
