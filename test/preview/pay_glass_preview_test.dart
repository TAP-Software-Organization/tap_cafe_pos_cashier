@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/widgets/payment_drawer.dart';

import '../support/pay_glass_support.dart';
import '../support/preview_fonts.dart';

/// Экран оплаты в «Стекле» — снимки, чтобы сравнить с макетом `GlassPay.png`.
///
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens test/preview/pay_glass_preview_test.dart

class _Orders extends OrderProvider {
  _Orders(this.order, {this.payments = const []});

  final PosOrder order;
  final List<Map<String, dynamic>> payments;

  @override
  List<PosOrder> get orders => [order];

  @override
  Future<List<Map<String, dynamic>>> paymentsFor(String orderId) async =>
      payments;
}

class _Auth extends AuthProvider {
  @override
  AuthUser? get user => const AuthUser(
    id: 'u1',
    phone: '+99365000001',
    username: 'Айна',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [AppPermissions.ordersDebt],
  );
}

Map<String, dynamic> _item(String id, String name, int qty, double total) => {
  'id': id,
  'itemType': 'DISH',
  'nameSnapshot': name,
  'nameRuSnapshot': name,
  'quantity': qty,
  'unitPrice': (total / qty).toStringAsFixed(2),
  'totalPrice': total.toStringAsFixed(2),
  'status': 'ACCEPTED',
};

PosOrder previewOrder({double paid = 0}) => PosOrder.fromJson({
  'id': 'o1',
  'orderNumber': 7,
  'orderType': 'DINE_IN',
  'orderStatus': 'OPEN',
  'table': {'name': 'Стол 7'},
  'subtotal': '805.00',
  'taxTotal': '80.50',
  'taxPercent': 10,
  'discountTotal': '40.00',
  'total': '845.50',
  'amountPaid': paid.toStringAsFixed(2),
  'items': [
    _item('1', 'Шашлык из баранины', 2, 190),
    _item('2', 'Салат «Цезарь» с курицей', 1, 65),
    _item('3', 'Лаваш', 4, 20),
    _item('4', 'Чай зелёный, чайник', 1, 25),
    _item('5', 'Шашлык из баранины', 2, 190),
    _item('6', 'Люля-кебаб', 1, 60),
  ],
});

Future<void> _pump(
  WidgetTester tester,
  Size size, {
  double paid = 0,
  List<Map<String, dynamic>> payments = const [],
}) async {
  await setGlassSize(tester, size, softShadows: true);
  final order = previewOrder(paid: paid);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => _Auth()),
        ChangeNotifierProvider<OrderProvider>(
          create: (_) => _Orders(order, payments: payments),
        ),
      ],
      child: glassApp(
        home: Scaffold(body: PaymentDrawer(order: order)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final size in const [glassWide, glassNarrow]) {
    final tag = sizeTag(size);

    testWidgets('оплата наличными со сдачей, $tag', (tester) async {
      await _pump(tester, size);
      await tester.tap(find.text('900'));
      await glassSnap(tester, 'pay_glass_cash_$tag.png');
    });

    testWidgets('оплата картой, часть уже оплачена, $tag', (tester) async {
      await _pump(
        tester,
        size,
        paid: 400,
        payments: const [
          {'type': 'CASH', 'amount': 200, 'status': 'CAPTURED'},
          {'type': 'CARD', 'amount': 200, 'status': 'CAPTURED'},
        ],
      );
      await tester.tap(find.text('Карта'));
      await tester.pump();
      await tester.tap(find.text('Половина'));
      await glassSnap(tester, 'pay_glass_card_$tag.png');
    });

    testWidgets('закрыть без оплаты, $tag', (tester) async {
      await _pump(tester, size);
      await tester.tap(find.text('Закрыть без оплаты'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Гость ушёл');
      await glassSnap(tester, 'pay_glass_writeoff_$tag.png');
    });
  }
}
