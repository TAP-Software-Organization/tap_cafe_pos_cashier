import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/utils/api_error_message.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/widgets/bill_picker_drawer.dart';
import 'package:tap_console/widgets/payment_drawer.dart';
import 'package:tap_console/widgets/pos_order_card.dart';

import 'delivery_test_kit.dart';

/// Кнопки в строке списка доставки («Стекло», макет GlassDelivery).
///
/// Строка не открывает карточку вместо действия: «Назначить курьера»,
/// «Курьер оплатил X», «Курьер сдал деньги» и «Доставлен» делают то же, что
/// эти кнопки в панели доставки раскрытой карточки, — с тем же вопросом,
/// теми же правами и тем же вызовом бокса.
Future<DeliveryHarness> _pump(
  WidgetTester tester,
  PosOrder order, {
  CourierDelivery? delivery,
  List<String> permissions = fullCashier,
  VoidCallback? onToggle,
  Size size = const Size(1280, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final harness = DeliveryHarness(
    runs: {if (delivery != null) order.id: delivery},
    permissions: permissions,
  );
  addTearDown(harness.couriers.close);

  await tester.pumpWidget(
    harness.wrap(
      SingleChildScrollView(
        child: PosOrderCard(
          order: order,
          expanded: false,
          onToggleExpanded: onToggle ?? () {},
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  await harness.loadRoster(tester);
  await tester.pump();
  return harness;
}

/// Заказ не доставки для строки списка: «с собой» или стол.
PosOrder _counterOrder({
  String type = 'TAKEAWAY',
  String status = 'READY',
  bool billed = false,
  bool handedOver = false,
  bool served = true,
}) => PosOrder.fromJson({
  'id': 'w1',
  'orderNumber': 12,
  'orderType': type,
  'orderStatus': status,
  if (type == 'DINE_IN') 'tableId': 't2',
  if (type == 'DINE_IN') 'table': {'id': 't2', 'name': 'Стол 2'},
  'sentAt': '2026-12-25T10:00:00.000Z',
  if (billed) 'billRequestedAt': '2026-12-25T10:20:00.000Z',
  if (handedOver) 'servedAt': '2026-12-25T10:30:00.000Z',
  'customerName': 'Айгуль',
  'customerPhone': '+99363214365',
  'total': '40.00',
  'subtotal': '40.00',
  'amountPaid': status == 'CLOSED' ? '40.00' : '0.00',
  'items': [
    {
      'id': 'l1',
      'itemType': 'DISH',
      'nameSnapshot': 'Плов',
      'quantity': 2,
      'billedQuantity': 2,
      'unitPrice': '20.00',
      'totalPrice': '40.00',
      'status': 'SENT',
      'served': served,
      'lockedAt': '2026-12-25T10:00:00.000Z',
      'extras': const [],
    },
  ],
});

final _main = find.byKey(const ValueKey('order-row-main'));
final _otherPay = find.byKey(const ValueKey('order-row-pay'));
final _assign = find.byKey(const ValueKey('order-row-assign'));
final _courierPaid = find.byKey(const ValueKey('order-row-courier-paid'));
final _delivered = find.byKey(const ValueKey('order-row-delivered'));
final _cardReceived = find.byKey(const ValueKey('order-row-card-received'));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('курьера нет: «Назначить курьера» открывает выбор и назначает', (
    tester,
  ) async {
    var opened = 0;
    final harness = await _pump(
      tester,
      deliveryOrder(status: 'COOKING'),
      delivery: run(null),
      onToggle: () => opened++,
    );

    expect(find.text('Назначить курьера'), findsOneWidget);
    await tester.tap(_assign);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Merdan'));
    await tester.pumpAndSettle();

    expect(harness.couriersApi.assigned.single.courierId, merdan.id);
    expect(opened, 0, reason: 'кнопка действует, а не раскрывает карточку');
  });

  testWidgets('без права раздавать доставки назначить нечем', (tester) async {
    await _pump(
      tester,
      deliveryOrder(status: 'COOKING'),
      delivery: run(null),
      permissions: const [
        AppPermissions.ordersCreate,
        AppPermissions.paymentsCapture,
      ],
    );

    expect(_assign, findsNothing);
    // Остаётся путь внутрь карточки.
    expect(find.text('Открыть'), findsOneWidget);
  });

  testWidgets('готов, курьер назван: «Курьер оплатил X» берёт его деньги', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      deliveryOrder(),
      delivery: run(DeliveryRunStatus.assigned),
    );

    // Кнопка принимает деньги курьера — и подписана про деньги, теми же
    // словами, что в панели доставки. «Отдать курьеру» она не называется:
    // еду она не отдаёт.
    expect(find.text('Курьер оплатил 120.00 m'), findsOneWidget);
    expect(find.text('Отдать курьеру'), findsNothing);
    await tester.tap(_courierPaid);
    await tester.pumpAndSettle();
    // Тот же вопрос, что задаёт панель доставки.
    expect(find.text('Принять 120.00 m от курьера?'), findsOneWidget);
    await tester.tap(find.text('Принять 120.00 m'));
    await tester.pumpAndSettle();

    final payment = harness.ordersApi.payments.single;
    expect(payment.orderId, 'o1');
    expect(payment.amount, 120);
    expect(payment.type, 'CASH');
    expect(payment.given, 120);
  });

  // Список пересортировывается сам, и строка может уехать из-под пальца:
  // окно обязано назвать заказ, о деньгах которого спрашивает.
  testWidgets(
    'окно про деньги курьера называет заказ, гостя, адрес и курьера',
    (tester) async {
      await _pump(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      await tester.tap(_courierPaid);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Заказ № 7 · Aýna · Oguzhan 12, kw. 4'),
        findsOneWidget,
      );
      expect(find.textContaining('kw. 4\nКурьер: Merdan'), findsOneWidget);
      // Прежние слова окна остались.
      expect(find.text('Принять 120.00 m от курьера?'), findsOneWidget);
      expect(
        find.textContaining('Merdan возьмёт с гостя 135.00 m'),
        findsOneWidget,
      );
    },
  );

  testWidgets('окно «Оплата картой получена» называет заказ и адрес', (
    tester,
  ) async {
    await _pump(
      tester,
      deliveryOrder(paymentMethod: 'CARD', status: 'DELIVERED'),
      delivery: run(DeliveryRunStatus.delivered),
    );
    await tester.tap(_cardReceived);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Заказ № 7 · Aýna · Oguzhan 12, kw. 4'),
      findsOneWidget,
    );
    expect(find.textContaining('kw. 4\nКурьер: Merdan'), findsOneWidget);
    expect(find.textContaining('Гость оплатил картой у двери'), findsOneWidget);
  });

  testWidgets('окно «Заказ доставлен?» называет заказ и адрес', (tester) async {
    await _pump(
      tester,
      deliveryOrder(status: 'OUT_FOR_DELIVERY', paid: 120),
      delivery: run(DeliveryRunStatus.onTheRoad),
    );
    await tester.tap(_delivered);
    await tester.pumpAndSettle();

    expect(find.text('Заказ доставлен?'), findsOneWidget);
    expect(
      find.textContaining('Заказ № 7 · Aýna · Oguzhan 12, kw. 4'),
      findsOneWidget,
    );
    expect(find.textContaining('kw. 4\nКурьер: Merdan'), findsOneWidget);
  });

  testWidgets('на узком экране та же кнопка без суммы — сумму называет окно', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      deliveryOrder(),
      delivery: run(DeliveryRunStatus.assigned),
      size: const Size(1024, 768),
    );

    expect(find.text('Курьер оплатил'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(_courierPaid);
    await tester.pumpAndSettle();
    expect(find.text('Принять 120.00 m от курьера?'), findsOneWidget);
    await tester.tap(find.text('Принять 120.00 m'));
    await tester.pumpAndSettle();

    expect(harness.ordersApi.payments.single.amount, 120);
  });

  testWidgets('передумали в вопросе — денег не взяли', (tester) async {
    final harness = await _pump(
      tester,
      deliveryOrder(),
      delivery: run(DeliveryRunStatus.assigned),
    );
    await tester.tap(_courierPaid);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Отмена').last);
    await tester.pumpAndSettle();

    expect(harness.ordersApi.payments, isEmpty);
  });

  testWidgets('без права принимать оплату кнопка есть, но не нажимается', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      deliveryOrder(),
      delivery: run(DeliveryRunStatus.assigned),
      permissions: const [
        AppPermissions.ordersCreate,
        AppPermissions.deliveryAssign,
      ],
    );

    expect(_courierPaid, findsOneWidget);
    await tester.tap(_courierPaid, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Принять 120.00 m от курьера?'), findsNothing);
    expect(harness.ordersApi.payments, isEmpty);
    // И «Оплатить» рядом тоже нет: права те же, что в карточке.
    expect(_otherPay, findsNothing);
  });

  testWidgets('в пути без оплаты: «Курьер сдал деньги» — та же оплата', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      deliveryOrder(status: 'OUT_FOR_DELIVERY'),
      delivery: run(DeliveryRunStatus.onTheRoad),
    );

    expect(find.text('Курьер сдал деньги'), findsOneWidget);
    await tester.tap(_courierPaid);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Принять 120.00 m'));
    await tester.pumpAndSettle();

    expect(harness.ordersApi.payments.single.amount, 120);
  });

  testWidgets('курьер оплатил и уехал: «Доставлен» закрывает заказ', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      deliveryOrder(status: 'OUT_FOR_DELIVERY', paid: 120),
      delivery: run(DeliveryRunStatus.onTheRoad),
    );

    expect(_courierPaid, findsNothing);
    await tester.tap(_delivered);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Доставлен — завершить').last);
    await tester.pumpAndSettle();

    expect(harness.ordersApi.delivered, ['o1']);
  });

  testWidgets('карта у двери: «Оплата картой получена» пишет оплату картой', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      deliveryOrder(paymentMethod: 'CARD', status: 'DELIVERED'),
      delivery: run(DeliveryRunStatus.delivered),
    );

    await tester.tap(_cardReceived);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Принять 135.00 m'));
    await tester.pumpAndSettle();

    final payment = harness.ordersApi.payments.single;
    expect(payment.type, 'CARD');
    expect(payment.amount, 135);
  });

  // «Другая оплата» доставки — редкий случай рядом с деньгами курьера:
  // в строке она значок с подсказкой, а не вторая «Оплатить» во весь рост.
  testWidgets(
    '«Другая оплата» в строке доставки — значок, слабее главного хода',
    (tester) async {
      await _pump(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );

      expect(_otherPay, findsOneWidget);
      expect(find.text('Оплатить'), findsNothing, reason: 'подписи нет');
      expect(find.byTooltip('Другая оплата'), findsOneWidget);
      // Главный ход шире и стоит левее.
      expect(
        tester.getSize(_courierPaid).width,
        greaterThan(tester.getSize(_otherPay).width * 3),
      );
      expect(
        tester.getTopLeft(_courierPaid).dx,
        lessThan(tester.getTopLeft(_otherPay).dx),
      );

      await tester.tap(_otherPay);
      await tester.pumpAndSettle();
      expect(find.byType(PaymentDrawer), findsOneWidget);
    },
  );

  group('«с собой»: «Выдать» в строке', () {
    // Отменить «выдан» в кассе нечем, а строка живая: одно касание мимо —
    // и пакет «выдан» не тому.
    testWidgets('спрашивает, называя номер заказа и гостя', (tester) async {
      final harness = await _pump(tester, _counterOrder());

      expect(find.text('Выдать'), findsOneWidget);
      await tester.tap(_main);
      await tester.pumpAndSettle();

      expect(harness.ordersApi.served, isEmpty, reason: 'ещё только спросили');
      expect(find.text('Выдать заказ № 12?'), findsOneWidget);
      expect(find.textContaining('Айгуль'), findsWidgets);
      expect(find.textContaining('потом не снять'), findsOneWidget);
    });

    testWidgets('«Отмена» ничего не отмечает', (tester) async {
      final harness = await _pump(tester, _counterOrder());
      await tester.tap(_main);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hand-over-no')));
      await tester.pumpAndSettle();

      expect(harness.ordersApi.served, isEmpty);
      expect(find.text('Выдать заказ № 12?'), findsNothing);
    });

    testWidgets('«Выдать» в окне отмечает именно этот заказ', (tester) async {
      final harness = await _pump(tester, _counterOrder());
      await tester.tap(_main);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hand-over-yes')));
      await tester.pumpAndSettle();

      expect(harness.ordersApi.served, ['w1']);
    });
  });

  group('«с собой» и стол: вторая кнопка строки', () {
    final pay = find.byKey(const ValueKey('order-row-pay'));
    final bill = find.byKey(const ValueKey('order-row-bill'));
    final receipt = find.byKey(const ValueKey('order-row-receipt'));

    testWidgets('«Выдать» чёрная, когда пакет готов, и белая, пока готовят', (
      tester,
    ) async {
      await _pump(tester, _counterOrder(status: 'COOKING'));
      final cooking = tester.widget<Material>(
        find.descendant(of: _main, matching: find.byType(Material)).first,
      );
      expect(cooking.color, AppColors.solid);

      await _pump(tester, _counterOrder(status: 'READY'));
      final ready = tester.widget<Material>(
        find.descendant(of: _main, matching: find.byType(Material)).first,
      );
      expect(ready.color, AppColors.selected);
    });

    testWidgets('выданный пакет второй раз не выдают', (tester) async {
      await _pump(tester, _counterOrder(handedOver: true));

      expect(find.text('Выдать'), findsNothing);
    });

    testWidgets('без права вести заказы «Выдать» нет', (tester) async {
      await _pump(
        tester,
        _counterOrder(),
        permissions: const [AppPermissions.paymentsCapture],
      );

      expect(find.text('Выдать'), findsNothing);
    });

    testWidgets('счёт не печатали: «Счёт», а не «Оплатить»', (tester) async {
      await _pump(tester, _counterOrder());

      expect(find.text('Счёт'), findsOneWidget);
      expect(pay, findsNothing);

      await tester.tap(bill);
      await tester.pumpAndSettle();
      // Всё подано — сразу выбор, что печатать.
      expect(find.byType(BillPickerDrawer), findsOneWidget);
    });

    testWidgets('«Счёт» при неподанных блюдах сначала спрашивает', (
      tester,
    ) async {
      await _pump(tester, _counterOrder(served: false));

      await tester.tap(bill);
      await tester.pumpAndSettle();
      expect(find.byType(BillPickerDrawer), findsNothing);
      expect(find.text('Не всё отдано гостю'), findsOneWidget);

      await tester.tap(find.text('Отмена').last);
      await tester.pumpAndSettle();
      expect(find.byType(BillPickerDrawer), findsNothing);
    });

    testWidgets('счёт напечатан: «Оплатить» открывает оплату этого заказа', (
      tester,
    ) async {
      await _pump(tester, _counterOrder(billed: true));

      expect(find.text('Оплатить'), findsOneWidget);
      expect(bill, findsNothing);

      await tester.tap(pay);
      await tester.pumpAndSettle();
      final drawer = tester.widget<PaymentDrawer>(find.byType(PaymentDrawer));
      expect(drawer.order.id, 'w1');
    });

    testWidgets('счёт стола — та же кнопка, «Выдать» у стола нет', (
      tester,
    ) async {
      await _pump(tester, _counterOrder(type: 'DINE_IN', status: 'SERVED'));

      expect(find.text('Выдать'), findsNothing);
      expect(bill, findsOneWidget);
    });

    testWidgets('без права принимать оплату нет ни «Счёт», ни «Оплатить»', (
      tester,
    ) async {
      await _pump(
        tester,
        _counterOrder(billed: true),
        permissions: const [AppPermissions.ordersCreate],
      );

      expect(bill, findsNothing);
      expect(pay, findsNothing);
      expect(receipt, findsNothing);
      // «Выдать» от права на оплату не зависит.
      expect(find.text('Выдать'), findsOneWidget);
    });

    testWidgets('закрытый заказ: «Чек» печатает копию и говорит об этом', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        _counterOrder(status: 'CLOSED', billed: true, handedOver: true),
      );

      expect(find.text('Чек'), findsOneWidget);
      expect(pay, findsNothing);
      expect(bill, findsNothing);

      await tester.tap(receipt);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      expect(harness.ordersApi.bills, ['w1']);
      expect(find.text('Чек отправлен на печать'), findsOneWidget);
      // Заказ при этом не трогают.
      expect(harness.ordersApi.payments, isEmpty);
      expect(harness.ordersApi.served, isEmpty);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('оплачен, но пакет не отдан: «Выдать» и «Чек» рядом', (
      tester,
    ) async {
      await _pump(tester, _counterOrder(status: 'CLOSED', billed: true));

      expect(find.text('Выдать'), findsOneWidget);
      expect(receipt, findsOneWidget);
      expect(pay, findsNothing);
    });

    testWidgets('«Чек» без права на оплату не предлагается', (tester) async {
      await _pump(
        tester,
        _counterOrder(status: 'CLOSED', billed: true, handedOver: true),
        permissions: const [AppPermissions.ordersCreate],
      );

      expect(receipt, findsNothing);
    });
  });

  testWidgets('отказ бокса написан на экране, а не проглочен', (tester) async {
    final harness = await _pump(
      tester,
      deliveryOrder(),
      delivery: run(DeliveryRunStatus.assigned),
    );
    harness.ordersApi.failWith = const ApiRefusal(
      'Failed to pay order',
      'Смена закрыта',
    );

    await tester.tap(_courierPaid);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Принять 120.00 m'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Смена закрыта'), findsOneWidget);
    expect(harness.ordersApi.payments, isEmpty);
    // Снять полосу до конца теста: она держит таймер.
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
  });

  testWidgets('доставка сорвалась: строка открывает карточку, там выбор', (
    tester,
  ) async {
    var opened = 0;
    await _pump(
      tester,
      deliveryOrder(status: 'READY', paid: 120),
      delivery: run(DeliveryRunStatus.failed, failReason: 'NO_ANSWER'),
      onToggle: () => opened++,
    );

    await tester.tap(find.byKey(const ValueKey('order-row-main')));
    await tester.pump();
    expect(opened, 1);
  });

  testWidgets('строка доставки: адрес второй строкой, под суммой — кто везёт', (
    tester,
  ) async {
    await _pump(
      tester,
      deliveryOrder(status: 'COOKING'),
      delivery: run(DeliveryRunStatus.assigned),
    );

    // Вторая строка — только адрес, без «Доставка · N блюд».
    expect(find.text('Oguzhan 12, kw. 4'), findsOneWidget);
    expect(find.text('Курьер: Merdan'), findsOneWidget);
  });
}
