import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/widgets/change_order_type_drawer.dart';

/// Перевод заказа между «с собой» и доставкой.
///
/// Тип заказа писался один раз, при создании. Гость передумал — и кассиру
/// оставалось отменить заказ и набрать заново, потеряв номер, время и то,
/// что кухня уже готовит.
class _CapturingOrders extends OrderProvider {
  String? sentType;
  String? sentAddress;
  Object? failWith;

  @override
  Future<void> changeOrderType({
    required String orderId,
    required String orderType,
    String? deliveryAddress,
  }) async {
    if (failWith != null) throw failWith!;
    sentType = orderType;
    sentAddress = deliveryAddress;
  }
}

PosOrder _order({
  required String type,
  String? address,
  String? phone,
  double fee = 10,
}) => PosOrder(
  id: 'o1',
  orderNumber: 7,
  orderType: type,
  orderStatus: 'COOKING',
  items: const [],
  total: 100,
  deliveryFee: fee,
  deliveryAddress: address,
  customerPhone: phone,
);

Future<_CapturingOrders> _pump(WidgetTester tester, PosOrder order) async {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  LanguageProvider.instance.setLanguage('ru');
  final orders = _CapturingOrders();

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
        home: Scaffold(body: ChangeOrderTypeDrawer(order: order)),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return orders;
}

void main() {
  testWidgets('доставку отдают гостю на руки — и говорят про деньги', (
    tester,
  ) async {
    // Что будет со счётом, кассир читает до нажатия, а не узнаёт после.
    final orders = await _pump(
      tester,
      _order(type: 'DELIVERY', address: 'Мир 3', phone: '+99362363231'),
    );

    expect(find.textContaining('уходит из счёта'), findsOneWidget);
    expect(find.textContaining('аннулируется'), findsOneWidget);

    await tester.tap(find.text('С собой'));
    await tester.pumpAndSettle();

    expect(orders.sentType, 'TAKEAWAY');
  });

  testWidgets('бесплатную доставку не объявляют деньгами', (tester) async {
    // «Уходит из счёта 0.00» — это шум: сумма не двигается, и напечатанный
    // счёт остаётся в силе.
    await _pump(
      tester,
      _order(type: 'DELIVERY', address: 'Мир 3', phone: '+99362363231', fee: 0),
    );

    expect(find.textContaining('уходит из счёта'), findsNothing);
    expect(find.textContaining('аннулируется'), findsNothing);
  });

  testWidgets('в доставку без адреса не переводят', (tester) async {
    final orders = await _pump(tester, _order(type: 'TAKEAWAY'));

    await tester.tap(find.text('Доставка'));
    await tester.pumpAndSettle();

    expect(orders.sentType, isNull, reason: 'отправили заказ без адреса');
  });

  testWidgets('адрес, набранный здесь, уезжает вместе с типом', (tester) async {
    final orders = await _pump(
      tester,
      _order(type: 'TAKEAWAY', phone: '+99362363231'),
    );

    await tester.enterText(find.byType(TextField), 'Мир 7, дом 2');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Доставка'));
    await tester.pumpAndSettle();

    expect(orders.sentType, 'DELIVERY');
    expect(orders.sentAddress, 'Мир 7, дом 2');
  });

  testWidgets('доставка без телефона — курьеру некому звонить', (tester) async {
    await _pump(tester, _order(type: 'TAKEAWAY', address: 'Мир 3'));

    expect(find.textContaining('некому будет позвонить'), findsOneWidget);
  });

  testWidgets('отказ бокса показывают его словами', (tester) async {
    // Курьер уже везёт, деньги уже прошли — причину называет бокс, и
    // проглатывать её нельзя.
    final orders = await _pump(
      tester,
      _order(type: 'DELIVERY', address: 'Мир 3'),
    );
    orders.failWith = Exception('A courier is already carrying this order');

    await tester.tap(find.text('С собой'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('A courier is already carrying this order'),
      findsOneWidget,
    );
  });
}
