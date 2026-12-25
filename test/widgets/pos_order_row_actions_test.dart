import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/utils/api_error_message.dart';
import 'package:tap_console/widgets/pos_order_card.dart';

import 'delivery_test_kit.dart';

/// Кнопки в строке списка доставки («Стекло», макет GlassDelivery).
///
/// Строка не открывает карточку вместо действия: «Назначить курьера»,
/// «Отдать курьеру», «Курьер сдал деньги» и «Доставлен» делают то же, что
/// эти кнопки в панели доставки раскрытой карточки, — с тем же вопросом,
/// теми же правами и тем же вызовом бокса.
Future<DeliveryHarness> _pump(
  WidgetTester tester,
  PosOrder order, {
  CourierDelivery? delivery,
  List<String> permissions = fullCashier,
  VoidCallback? onToggle,
}) async {
  tester.view.physicalSize = const Size(1280, 800);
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

final _assign = find.byKey(const ValueKey('order-row-assign'));
final _courierPaid = find.byKey(const ValueKey('order-row-courier-paid'));
final _delivered = find.byKey(const ValueKey('order-row-delivered'));
final _cardReceived = find.byKey(const ValueKey('order-row-card-received'));

void main() {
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

  testWidgets('готов, курьер назван: «Отдать курьеру» берёт его деньги', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      deliveryOrder(),
      delivery: run(DeliveryRunStatus.assigned),
    );

    expect(find.text('Отдать курьеру'), findsOneWidget);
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
    expect(find.text('Оплатить'), findsNothing);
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
