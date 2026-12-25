import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/blocs/couriers/couriers_state.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/utils/api_error_message.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/orders_glass_demo.dart';

/// Кнопки с деньгами в строках списка доставки и то, что список живой: он
/// пересортировывается от каждого события, пока бокс отвечает на запрос.
/// «Занято» держится по заказу, а не по месту строки.

/// Список, у которого оплата и перечитывание ждут, пока тест их отпустит.
class _HeldOrders extends DemoOrders {
  _HeldOrders(super.all);

  final List<String> paid = <String>[];
  Completer<void>? payGate;
  Object? payFails;
  Completer<void>? refreshGate;

  @override
  Future<void> payOrder(
    String orderId,
    double amount, {
    String type = 'CASH',
    double? givenAmount,
    String? cardLastFour,
  }) async {
    paid.add(orderId);
    await payGate?.future;
    if (payFails != null) throw payFails!;
  }

  @override
  Future<void> softRefresh() async {
    await refreshGate?.future;
  }

  /// Бокс прислал список в другом порядке.
  void swap() {
    final first = all.removeAt(0);
    all.add(first);
    notifyListeners();
  }
}

PosOrder _delivery(String id, int number, String guest) => demoOrder(
  id: id,
  number: number,
  type: 'DELIVERY',
  status: 'READY',
  total: 215,
  guest: guest,
  address: 'Гурлушыкчылар 17',
);

const _runs = CouriersState(
  couriers: [demoCourier],
  byOrder: {
    'a': CourierDelivery(
      orderId: 'a',
      status: DeliveryRunStatus.assigned,
      courier: demoCourier,
    ),
    'b': CourierDelivery(
      orderId: 'b',
      status: DeliveryRunStatus.assigned,
      courier: demoCourier,
    ),
  },
);

Finder _moneyButton(String orderId) => find.descendant(
  of: find.byKey(ValueKey<String>(orderId)),
  matching: find.byKey(const ValueKey('order-row-courier-paid')),
);

bool _enabled(WidgetTester tester, String orderId) =>
    tester
        .widget<InkWell>(
          find.descendant(
            of: _moneyButton(orderId),
            matching: find.byType(InkWell),
          ),
        )
        .onTap !=
    null;

Future<_HeldOrders> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1366, 768);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final orders = _HeldOrders([
    _delivery('a', 301, 'Майса'),
    _delivery('b', 302, 'Бегенч'),
  ]);
  await tester.pumpWidget(ordersDemoApp(provider: orders, runs: _runs));
  await tester.pump();
  await tester.pump();
  await openOrdersSection(tester, 'delivery');
  return orders;
}

Future<void> _confirm(WidgetTester tester, String orderId) async {
  await tester.tap(_moneyButton(orderId));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.tap(find.text('Принять 200.00 m'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  testWidgets('запрос в пути, список пересортирован: занят тот же заказ, '
      'сосед свободен, второй запрос не уходит', (tester) async {
    final orders = await _open(tester);
    orders.payGate = Completer<void>();

    expect(
      tester.getTopLeft(_moneyButton('a')).dy,
      lessThan(tester.getTopLeft(_moneyButton('b')).dy),
    );

    await _confirm(tester, 'a');
    expect(orders.paid, ['a']);
    expect(_enabled(tester, 'a'), isFalse);
    expect(_enabled(tester, 'b'), isTrue);

    // Пока бокс отвечает, список пришёл в другом порядке.
    orders.swap();
    await tester.pump();
    await tester.pump();
    expect(
      tester.getTopLeft(_moneyButton('a')).dy,
      greaterThan(tester.getTopLeft(_moneyButton('b')).dy),
      reason: 'строки поменялись местами',
    );

    expect(_enabled(tester, 'a'), isFalse, reason: 'занят заказ, а не место');
    expect(_enabled(tester, 'b'), isTrue);

    // Второе нажатие по занятому заказу не спрашивает и не платит.
    await tester.tap(_moneyButton('a'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Принять 200.00 m от курьера?'), findsNothing);
    expect(orders.paid, ['a']);
    // И карточку мимоходом не раскрывает: занятая кнопка гасит касание.
    expect(find.byKey(const ValueKey('delivery-panel')), findsNothing);

    // Сосед работает как работал — и окно называет именно его.
    await tester.tap(_moneyButton('b'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('· Бегенч · Гурлушыкчылар 17'), findsOneWidget);
    await tester.tap(find.text('Отмена').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(orders.paid, ['a']);

    orders.payGate!.complete();
    await tester.pump();
    await tester.pump();
    expect(_enabled(tester, 'a'), isTrue, reason: 'бокс ответил');

    await _close(tester);
  });

  testWidgets('отказ по деньгам из строки: карточка заказа раскрыта, отказ '
      'стоит под кнопкой сразу и сам не уходит', (tester) async {
    final orders = await _open(tester);
    orders.payFails = const ApiRefusal('Failed to pay order', 'Смена закрыта');
    orders.refreshGate = Completer<void>();

    await _confirm(tester, 'b');

    // Список ещё перечитывается, а отказ уже на экране — в карточке того
    // заказа, по которому нажимали, под кнопкой панели доставки.
    final card = find.byKey(const ValueKey<String>('b'));
    final refusal = find.descendant(
      of: card,
      matching: find.byKey(const ValueKey('delivery-error')),
    );
    expect(refusal, findsOneWidget);
    expect(
      find.descendant(of: refusal, matching: find.text('Смена закрыта')),
      findsOneWidget,
    );
    // Не полосой внизу экрана.
    expect(find.byType(SnackBar), findsNothing);
    // Сосед остался строкой.
    expect(_moneyButton('a'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('a')),
        matching: find.byKey(const ValueKey('delivery-panel')),
      ),
      findsNothing,
    );

    // «Занято» держится до конца перечитывания: вдруг бокс деньги взял.
    GlassPill panelButton() => tester.widget<GlassPill>(
      find.descendant(
        of: card,
        matching: find.byKey(const ValueKey('courier-paid')),
      ),
    );
    expect(panelButton().onPressed, isNull);

    orders.refreshGate!.complete();
    await tester.pump();
    await tester.pump();
    expect(panelButton().onPressed, isNotNull);

    // Отказ не исчезает сам, сколько бы ни прошло.
    await tester.pump(const Duration(minutes: 2));
    expect(find.text('Смена закрыта'), findsOneWidget);

    await _close(tester);
  });
}
