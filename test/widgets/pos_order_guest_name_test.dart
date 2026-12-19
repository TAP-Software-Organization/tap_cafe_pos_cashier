import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/widgets/pos_order_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Имя на заказе: гость представляется, и зал ищет его по имени.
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

/// Запоминает, что касса послала боксу, не ходя в сеть.
class _Orders extends OrderProvider {
  String? sentName;
  String? sentOrderId;

  @override
  Future<void> updateOrderDetails({
    required String orderId,
    String? customerName,
    String? customerPhone,
    String? deliveryAddress,
    String? note,
    bool setDeliveryFee = false,
    double? deliveryFee,
  }) async {
    sentOrderId = orderId;
    sentName = customerName;
  }
}

PosOrder _order({String status = 'SENT_TO_KITCHEN', String? name}) =>
    PosOrder.fromJson({
      'id': 'o1',
      'orderNumber': 3,
      'tableId': '10000000-0000-4000-8000-000000000001',
      'orderType': 'DINE_IN',
      'orderStatus': status,
      'customerName': name,
      'total': '24.00',
      'subtotal': '24.00',
      'items': [
        {
          'id': 'i1',
          'itemType': 'DISH',
          'nameSnapshot': 'Чал стакан',
          'quantity': 1,
          'unitPrice': '20.00',
          'totalPrice': '20.00',
          'status': 'SENT',
          'extras': <Map<String, dynamic>>[],
        },
      ],
    });

Future<void> _pump(
  WidgetTester tester,
  PosOrder order,
  _Orders orders, {
  bool expanded = true,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1600, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => _Cashier()),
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
        home: Scaffold(
          body: SingleChildScrollView(
            child: PosOrderCard(
              order: order,
              expanded: expanded,
              onToggleExpanded: () {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('заказ без имени зовёт его вписать', (tester) async {
    final orders = _Orders();
    await _pump(tester, _order(), orders);

    expect(find.text('Добавить имя'), findsOneWidget);
  });

  testWidgets('имя вписывают прямо на карточке', (tester) async {
    final orders = _Orders();
    await _pump(tester, _order(), orders);

    await tester.tap(find.text('Добавить имя'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '  Мяхри  ');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    // Пробелы по краям до бокса не доходят.
    expect(orders.sentName, 'Мяхри');
    expect(orders.sentOrderId, 'o1');
  });

  testWidgets('вписанное имя видно на карточке', (tester) async {
    await _pump(tester, _order(name: 'Мяхри'), _Orders());

    expect(find.text('Мяхри'), findsOneWidget);
    expect(find.text('Добавить имя'), findsNothing);
  });

  testWidgets('закрытый счёт имени не просит', (tester) async {
    // Что напечатано гостю, то и остаётся: закрытый счёт не переписывают.
    await _pump(tester, _order(status: 'CLOSED'), _Orders());

    expect(find.text('Добавить имя'), findsNothing);
  });

  testWidgets('имя видно в шапке свёрнутой карточки', (tester) async {
    // Зал ищет «заказ Мяхри» среди свёрнутых карточек: пока имя жило только
    // внутри раскрытой, ради него приходилось открывать каждую (Расул, 19
    // дек 2026).
    final orders = _Orders();
    await _pump(tester, _order(name: 'Мяхри'), orders, expanded: false);

    expect(find.text('Мяхри'), findsOneWidget);
    // Свёрнутая карточка низа не показывает — значит имя пришло из шапки.
    expect(find.text('Изменить имя'), findsNothing);
  });
}
