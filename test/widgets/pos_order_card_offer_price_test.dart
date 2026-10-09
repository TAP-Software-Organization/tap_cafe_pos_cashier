import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/widgets/pos_order_card.dart';

/// The card showed a dish at its gross price even when an offer had already
/// made it cheaper — the saving appeared once, as a lump at the bottom, with
/// nothing tying it to the food. A guest reading the screen over the cashier's
/// shoulder was being quoted a price nobody was charging.
class _Cashier extends AuthProvider {
  @override
  AuthUser? get user => const AuthUser(
    id: 'u1',
    phone: '+99312000000',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [AppPermissions.paymentsCapture],
  );
}

PosOrder _order({
  String discountAmount = '0',
  String itemStatus = 'SENT',
  bool billed = true,
}) => PosOrder.fromJson({
  'id': 'o1',
  'orderNumber': 3,
  'tableId': '10000000-0000-4000-8000-000000000001',
  'orderType': 'DINE_IN',
  'orderStatus': 'OPEN',
  'total': '8.00',
  'subtotal': '10.00',
  'discountTotal': '2.00',
  'items': [
    {
      'id': 'i1',
      'itemType': 'DISH',
      'nameSnapshot': 'Lemonade',
      'quantity': 1,
      'unitPrice': '10.00',
      'totalPrice': '10.00',
      'discountAmount': discountAmount,
      'status': itemStatus,
      'billed': billed,
      'extras': const [],
    },
  ],
});

Future<void> _pump(WidgetTester tester, PosOrder order) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => _Cashier()),
        ChangeNotifierProvider<OrderProvider>(create: (_) => OrderProvider()),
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
          body: SingleChildScrollView(child: PosOrderCard(order: order)),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// Scoped to the dish's own row: the same figures appear again in the money
/// summary below, and a finder that cannot tell them apart would pass on the
/// wrong one.
Finder _inDishRow(String text) => find.descendant(
  of: find
      .ancestor(of: find.text('Lemonade'), matching: find.byType(Row))
      .first,
  matching: find.text(text),
);

Text _priceCell(WidgetTester tester, String text) =>
    tester.widget<Text>(_inDishRow(text).first);

void main() {
  testWidgets('a dish an offer reached shows what the guest pays', (
    tester,
  ) async {
    await _pump(tester, _order(discountAmount: '2.00'));

    expect(_inDishRow('8.00 TMT'), findsOneWidget);
    expect(_inDishRow('10.00 TMT'), findsOneWidget);
  });

  testWidgets('and strikes the old price, not the new one', (tester) async {
    await _pump(tester, _order(discountAmount: '2.00'));

    expect(
      _priceCell(tester, '10.00 TMT').style?.decoration,
      TextDecoration.lineThrough,
    );
    expect(_priceCell(tester, '8.00 TMT').style?.decoration, isNull);
  });

  testWidgets('a dish no offer reached shows one price, unstruck', (
    tester,
  ) async {
    await _pump(tester, _order());

    expect(_inDishRow('10.00 TMT'), findsOneWidget);
    expect(_inDishRow('8.00 TMT'), findsNothing);
    expect(_priceCell(tester, '10.00 TMT').style?.decoration, isNull);
  });

  /// A cancelled line is already crossed out for being cancelled. Pairing two
  /// prices on it would say two different things with the same mark.
  testWidgets('a cancelled dish is not also given a pair of prices', (
    tester,
  ) async {
    await _pump(
      tester,
      _order(discountAmount: '2.00', itemStatus: 'CANCELLED', billed: false),
    );

    expect(_inDishRow('8.00 TMT'), findsNothing);
    expect(
      _priceCell(tester, '10.00 TMT').style?.decoration,
      TextDecoration.lineThrough,
    );
  });
}
