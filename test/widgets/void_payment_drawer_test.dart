import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/utils/api_error_message.dart';
import 'package:tap_console/widgets/void_payment_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Оплатили не тот заказ или не той суммой — оплату снимают.
class _FakeOrders extends OrderProvider {
  _FakeOrders({this.refuses});

  final String? refuses;
  final List<String> voided = [];
  List<Map<String, dynamic>> rows = [
    {
      'id': 'p1',
      'type': 'CASH',
      'amount': '40.00',
      'status': 'CAPTURED',
      'createdByName': 'aylar',
      'createdAt': '2026-12-06T10:15:00.000Z',
    },
    {
      'id': 'p2',
      'type': 'CARD',
      'amount': '8.00',
      'status': 'VOIDED',
      'createdByName': 'aylar',
      'createdAt': '2026-12-06T10:10:00.000Z',
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> paymentsFor(String orderId) async => rows;

  @override
  Future<void> voidPayment(String paymentId) async {
    if (refuses != null) throw ApiRefusal('Failed to void payment', refuses!);
    voided.add(paymentId);
    rows = [
      for (final r in rows)
        r['id'] == paymentId ? {...r, 'status': 'VOIDED'} : r,
    ];
  }
}

PosOrder _order() => PosOrder.fromJson({
  'id': 'o1',
  'orderNumber': 5,
  'orderType': 'DINE_IN',
  'orderStatus': 'CLOSED',
  'total': '40.00',
  'amountPaid': '40.00',
  'items': <Map<String, dynamic>>[],
});

Future<_FakeOrders> _pump(WidgetTester tester, {String? refuses}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final orders = _FakeOrders(refuses: refuses);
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
        home: Scaffold(body: VoidPaymentDrawer(order: _order())),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return orders;
}

/// Кнопка «Отменить» в строке оплаты (не в диалоге подтверждения).
Finder get _rowVoid => find.widgetWithText(InkWell, 'Отменить').first;

void main() {
  testWidgets('lists the payments, who took them, and offers to void the '
      'captured one only', (tester) async {
    await _pump(tester);

    expect(find.textContaining('Наличные'), findsOneWidget);
    expect(find.textContaining('aylar'), findsNWidgets(2));
    expect(find.textContaining('отменена'), findsOneWidget);
    expect(find.text('Отменить'), findsOneWidget);
  });

  testWidgets('asks first, then voids that payment once', (tester) async {
    final orders = await _pump(tester);

    await tester.tap(_rowVoid);
    await tester.pumpAndSettle();
    expect(find.textContaining('Заказ снова станет неоплаченным'), findsOne);

    await tester.tap(find.text('Отменить').last);
    await tester.pumpAndSettle();

    expect(orders.voided, ['p1']);
    // Обе теперь отменены — кнопки не осталось.
    expect(find.text('Отменить'), findsNothing);
  });

  testWidgets('backing out voids nothing', (tester) async {
    final orders = await _pump(tester);

    await tester.tap(_rowVoid);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Назад').last);
    await tester.pumpAndSettle();

    expect(orders.voided, isEmpty);
  });

  testWidgets('the box refusal is shown in its words', (tester) async {
    await _pump(
      tester,
      refuses: 'The shift this payment was taken in is closed',
    );

    await tester.tap(_rowVoid);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Отменить').last);
    await tester.pumpAndSettle();

    expect(
      find.text('The shift this payment was taken in is closed'),
      findsOneWidget,
    );
  });
}
