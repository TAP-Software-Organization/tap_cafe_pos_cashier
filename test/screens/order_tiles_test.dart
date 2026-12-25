import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/models/models.dart' show OrderType;
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/screens/order_edit_screen.dart';
import 'package:tap_console/widgets/bill_picker_drawer.dart';
import 'package:tap_console/widgets/courier_drawers.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_order_parts.dart' show GlassSegments;
import 'package:tap_console/widgets/menu_product_card.dart';
import 'package:tap_console/widgets/move_order_drawer.dart';
import 'package:tap_console/widgets/order_delivery_panel.dart';
import 'package:tap_console/widgets/order_money_dialog.dart';
import 'package:tap_console/widgets/order_service_picker.dart';
import 'package:tap_console/widgets/payment_drawer.dart';
import 'package:tap_console/widgets/split_order_drawer.dart';
import 'package:tap_console/widgets/void_payment_drawer.dart';

import '../support/glass_order_demo.dart' show connectDemoRegions;
import '../support/order_tiles_kit.dart';
import '../widgets/delivery_test_kit.dart';

/// Правая колонка плиток экрана заказа: какие плитки видны и нажимаются по
/// правам и состоянию заказа, что каждая делает (тот же ход, что у карточки
/// заказа, — через `OrderActions`), и правило несохранённых правок: поверх
/// них молча не делается ничего.

Finder _key(String key) => find.byKey(ValueKey(key));

/// Плитка по ключу: есть ли она и нажимается ли.
GlassActionTile _tile(WidgetTester tester, String key) =>
    tester.widget<GlassActionTile>(_key(key));

bool _enabled(WidgetTester tester, String key) =>
    _tile(tester, key).onPressed != null;

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(_key(key));
  await tester.tap(_key(key));
  await tester.pumpAndSettle();
}

/// Дописать блюдо из меню: на экране появляются несохранённые правки.
Future<void> _addDish(WidgetTester tester) async {
  await tester.tap(find.byType(MenuProductCard).first);
  await tester.pumpAndSettle();
  expect(_key('order-glass-save'), findsOneWidget);
}

final _unsaved = find.text('Сначала сохраните изменения');
final _screen = find.byType(OrderEditScreen);

const _everyTile = [
  'order-tile-bill',
  'order-tile-courier-paid',
  'order-tile-card-received',
  'order-tile-delivered',
  'order-tile-hand-over',
  'order-tile-courier',
  'order-tile-split',
  'order-glass-move',
  'order-glass-service',
  'order-glass-details',
  'order-tile-void',
  'order-tile-not-taken',
  'order-tile-cancel',
];

/// Какие плитки стоят в колонке, сверху вниз.
List<String> _shown(WidgetTester tester) {
  final shown = [
    for (final key in _everyTile)
      if (_key(key).evaluate().isNotEmpty) key,
  ];
  shown.sort(
    (a, b) =>
        tester.getTopLeft(_key(a)).dy.compareTo(tester.getTopLeft(_key(b)).dy),
  );
  return shown;
}

void main() {
  group('стол', () {
    testWidgets('плитки по макету: счёт, разделить, пересадить, услуга, '
        'заметка, отменить', (tester) async {
      await openOrderTiles(tester, tileOrder());

      expect(_shown(tester), [
        'order-tile-bill',
        'order-tile-split',
        'order-glass-move',
        'order-glass-service',
        'order-glass-details',
        'order-tile-cancel',
      ]);
      for (final key in _shown(tester)) {
        expect(_enabled(tester, key), isTrue, reason: key);
      }
      expect(_tile(tester, 'order-tile-bill').label, 'Счёт');
      expect(_tile(tester, 'order-glass-move').label, 'Пересадить');
      expect(_tile(tester, 'order-tile-cancel').label, 'Отменить');
      expect(_tile(tester, 'order-tile-cancel').tone, GlassTileTone.danger);

      // Счёт ещё не печатали: «Оплатить» есть, но ждёт счёта — и сказано
      // чего.
      final pay = tester.widget<GlassPrimaryButton>(_key('order-glass-pay'));
      expect(pay.onPressed, isNull);
      expect(find.text('Сначала напечатайте счёт'), findsOneWidget);
    });

    testWidgets('каждое право открывает свою плитку', (tester) async {
      // Без права на оплату: счёт виден, но закрыт; «Оплатить» нет вовсе.
      await openOrderTiles(
        tester,
        tileOrder(billed: true),
        permissions: withoutPermission(AppPermissions.paymentsCapture),
      );
      expect(_enabled(tester, 'order-tile-bill'), isFalse);
      expect(_key('order-glass-pay'), findsNothing);
      expect(_enabled(tester, 'order-tile-cancel'), isTrue);
    });

    testWidgets('без права отмены: пересадки нет, «Отменить» закрыта', (
      tester,
    ) async {
      await openOrderTiles(
        tester,
        tileOrder(),
        permissions: withoutPermission(AppPermissions.ordersCancel),
      );
      expect(_key('order-glass-move'), findsNothing);
      expect(_enabled(tester, 'order-tile-cancel'), isFalse);
      expect(_enabled(tester, 'order-tile-bill'), isTrue);
    });

    testWidgets('без права вести заказы: делить, услуга и принять закрыты', (
      tester,
    ) async {
      await openOrderTiles(
        tester,
        tileOrder(status: 'PENDING'),
        permissions: withoutPermission(AppPermissions.ordersCreate),
      );
      expect(_enabled(tester, 'order-tile-split'), isFalse);
      expect(_enabled(tester, 'order-glass-service'), isFalse);
      expect(_enabled(tester, 'order-glass-move'), isFalse);
      expect(_key('order-glass-accept'), findsNothing);
    });

    testWidgets('делить нечего — плитка есть, но закрыта', (tester) async {
      await openOrderTiles(tester, tileOrder(lines: 1));
      expect(_enabled(tester, 'order-tile-split'), isFalse);
    });

    testWidgets('«Отменить оплату» — только с правом и деньгами на заказе', (
      tester,
    ) async {
      await openOrderTiles(tester, tileOrder(billed: true, paid: 10));
      expect(_key('order-tile-void'), findsOneWidget);
      await _tap(tester, 'order-tile-void');
      expect(find.byType(VoidPaymentDrawer), findsOneWidget);
    });

    testWidgets('денег на заказе нет — «Отменить оплату» нет', (tester) async {
      await openOrderTiles(tester, tileOrder(billed: true));
      expect(_key('order-tile-void'), findsNothing);
    });

    testWidgets('права на отмену оплаты нет — плитки нет', (tester) async {
      await openOrderTiles(
        tester,
        tileOrder(billed: true, paid: 10),
        permissions: withoutPermission(AppPermissions.paymentsVoid),
      );
      expect(_key('order-tile-void'), findsNothing);
    });

    testWidgets('«Счёт» открывает выбор, что печатать', (tester) async {
      await openOrderTiles(tester, tileOrder());
      await _tap(tester, 'order-tile-bill');
      expect(find.byType(BillPickerDrawer), findsOneWidget);
      // Окно возвращает на экран заказа.
      expect(find.text('К заказу'), findsWidgets);
    });

    testWidgets('«Разделить» открывает окно разделения', (tester) async {
      await openOrderTiles(tester, tileOrder());
      await _tap(tester, 'order-tile-split');
      expect(find.byType(SplitOrderDrawer), findsOneWidget);
    });

    testWidgets('«Пересадить» открывает окно пересадки', (tester) async {
      await openOrderTiles(tester, tileOrder());
      await _tap(tester, 'order-glass-move');
      expect(find.byType(MoveOrderDrawer), findsOneWidget);
    });

    testWidgets('«Услуга» открывает список услуг', (tester) async {
      await openOrderTiles(tester, tileOrder());
      await _tap(tester, 'order-glass-service');
      expect(find.byType(OrderServicePicker), findsOneWidget);
    });

    testWidgets('«Заметка» открывает панель «Детали» и закрывает её', (
      tester,
    ) async {
      await openOrderTiles(tester, tileOrder());
      await _tap(tester, 'order-glass-details');
      expect(_key('order-glass-details-panel'), findsOneWidget);
      expect(_tile(tester, 'order-glass-details').tone, GlassTileTone.selected);
      await _tap(tester, 'order-glass-details');
      expect(_key('order-glass-details-panel'), findsNothing);
    });

    testWidgets('«Отменить» спрашивает причину и отменяет этот заказ', (
      tester,
    ) async {
      final screen = await openOrderTiles(tester, tileOrder());
      await _tap(tester, 'order-tile-cancel');
      expect(find.text('Отменить заказ?'), findsOneWidget);
      // Без причины «Да» закрыта.
      expect(
        tester.widget<GlassPill>(_key('cancel-order-yes')).onPressed,
        isNull,
      );
      await tester.tap(find.text('Передумал'));
      await tester.pumpAndSettle();
      await _tap(tester, 'cancel-order-yes');

      expect(screen.box.said, ['cancelOrder']);
      expect(screen.box.argsOf('cancelOrder'), {
        'orderId': 'o1',
        'reason': 'Передумал',
      });
    });

    testWidgets('таблетка гостя правит имя; на закрытом счёте её нет', (
      tester,
    ) async {
      final screen = await openOrderTiles(tester, tileOrder(guest: 'Аман'));
      expect(tester.widget<GlassPill>(_key('order-tile-guest')).label, 'Аман');
      await _tap(tester, 'order-tile-guest');
      await tester.enterText(find.byType(TextField).last, 'Мерген');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сохранить').last);
      await tester.pumpAndSettle();

      expect(screen.box.said, ['updateOrderDetails']);
      expect(screen.box.argsOf('updateOrderDetails')['orderId'], 'o1');
      expect(screen.box.argsOf('updateOrderDetails')['customerName'], 'Мерген');
    });

    testWidgets('бокс отказал в имени гостя — отказ сказан, а не потерян', (
      tester,
    ) async {
      final screen = await openOrderTiles(tester, tileOrder(guest: 'Аман'));
      screen.box.refuse = 'updateOrderDetails';
      await _tap(tester, 'order-tile-guest');
      await tester.enterText(find.byType(TextField).last, 'Мерген');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сохранить').last);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(screen.box.said, isEmpty);
      expect(find.text('Бокс отказал'), findsOneWidget);
      // Экран на месте, имя прежнее.
      expect(_screen, findsOneWidget);
      expect(tester.widget<GlassPill>(_key('order-tile-guest')).label, 'Аман');
    });

    testWidgets('итог открывает окно платежей заказа', (tester) async {
      await openOrderTiles(tester, tileOrder(billed: true));
      await _tap(tester, 'order-tile-money');
      expect(find.byType(OrderMoneyDialog), findsOneWidget);
    });
  });

  group('главная кнопка чека', () {
    testWidgets('заказ ждёт ответа — «Принять» принимает его', (tester) async {
      final screen = await openOrderTiles(tester, tileOrder(status: 'PENDING'));
      expect(_key('order-glass-save'), findsNothing);
      expect(_key('order-glass-pay'), findsNothing);
      // До приёма красная плитка говорит «Отказать».
      expect(_tile(tester, 'order-tile-cancel').label, 'Отказать');

      screen.box.onCall = (_, _) =>
          screen.box.order = tileOrder(status: 'COOKING');
      await _tap(tester, 'order-glass-accept');

      expect(screen.box.said, ['acceptOrder']);
      expect(screen.box.argsOf('acceptOrder'), {'orderId': 'o1'});
      // Экран остался и показывает принятый заказ.
      expect(_screen, findsOneWidget);
      expect(_key('order-glass-accept'), findsNothing);
      expect(_tile(tester, 'order-tile-cancel').label, 'Отменить');
    });

    testWidgets('два касания «Принять» в одном кадре — один вызов бокса', (
      tester,
    ) async {
      final screen = await openOrderTiles(tester, tileOrder(status: 'PENDING'));
      // Бокс отвечает не сразу: заказ всё ещё «ждёт ответа».
      final answer = Completer<void>();
      screen.box.hold = answer;

      await tester.tap(_key('order-glass-accept'));
      await tester.tap(_key('order-glass-accept'));
      // И соседняя плитка, пока действие идёт, не начинает своё.
      await tester.tap(_key('order-tile-cancel'));
      await tester.pump();

      expect(screen.box.said, ['acceptOrder']);
      expect(find.text('Отменить заказ?'), findsNothing);
      expect(_enabled(tester, 'order-tile-cancel'), isFalse);

      screen.box
        ..hold = null
        ..order = tileOrder(status: 'COOKING');
      answer.complete();
      await tester.pumpAndSettle();
      expect(screen.box.said, ['acceptOrder']);
      // Действие кончилось — плитки снова живые.
      expect(_enabled(tester, 'order-tile-cancel'), isTrue);
    });

    testWidgets('пока действие идёт, плитки, таблетка гостя и главная кнопка '
        'выключены', (tester) async {
      await openOrderTiles(tester, tileOrder(guest: 'Аман'));
      await tester.tap(_key('order-tile-cancel'));
      await tester.pump();

      // Окно причины открыто — действие ещё идёт.
      expect(find.text('Отменить заказ?'), findsOneWidget);
      for (final key in ['order-tile-bill', 'order-tile-split']) {
        expect(_enabled(tester, key), isFalse, reason: key);
      }
      expect(
        tester.widget<GlassPill>(_key('order-tile-guest')).onPressed,
        isNull,
      );
      expect(
        tester.widget<GlassPrimaryButton>(_key('order-glass-pay')).onPressed,
        isNull,
      );

      await tester.pumpAndSettle();
      await _tap(tester, 'cancel-order-no');
      expect(_enabled(tester, 'order-tile-bill'), isTrue);
      expect(
        tester.widget<GlassPill>(_key('order-tile-guest')).onPressed,
        isNotNull,
      );
    });

    testWidgets('счёт напечатан — «Оплатить» открывает оплату', (tester) async {
      await openOrderTiles(tester, tileOrder(billed: true));
      final pay = tester.widget<GlassPrimaryButton>(_key('order-glass-pay'));
      expect(pay.onPressed, isNotNull);
      expect(find.text('Сначала напечатайте счёт'), findsNothing);

      await _tap(tester, 'order-glass-pay');
      expect(find.byType(PaymentDrawer), findsOneWidget);
    });

    testWidgets('есть правки — на кнопке «Сохранить», а не деньги', (
      tester,
    ) async {
      final screen = await openOrderTiles(tester, tileOrder(billed: true));
      await _addDish(tester);

      expect(_key('order-glass-pay'), findsNothing);
      expect(_key('order-glass-accept'), findsNothing);
      await _tap(tester, 'order-glass-save');
      expect(screen.box.said, ['addItems']);
      // «Сохранить» закрывает экран, как и раньше.
      expect(_screen, findsNothing);
    });
  });

  group('с собой', () {
    testWidgets('плитки: чек, выдать, тип заказа, разделить, услуга, '
        'отменить — без «Деталей» и без курьера', (tester) async {
      await openOrderTiles(tester, tileOrder(type: 'TAKEAWAY'));

      expect(_shown(tester), [
        'order-tile-bill',
        'order-tile-hand-over',
        'order-glass-move',
        'order-tile-split',
        'order-glass-service',
        'order-tile-cancel',
      ]);
      expect(_tile(tester, 'order-tile-bill').label, 'Чек');
      expect(_tile(tester, 'order-glass-move').label, 'Тип заказа');
      expect(_tile(tester, 'order-tile-hand-over').label, 'Выдать');
      for (final key in _shown(tester)) {
        expect(_enabled(tester, key), isTrue, reason: key);
      }
    });

    testWidgets('«Выдать» отмечает заказ выданным; экран остаётся, плитка '
        'гаснет', (tester) async {
      final screen = await openOrderTiles(tester, tileOrder(type: 'TAKEAWAY'));
      screen.box.onCall = (_, _) =>
          screen.box.order = tileOrder(type: 'TAKEAWAY', handedOver: true);

      await _tap(tester, 'order-tile-hand-over');
      // Сначала вопрос с номером заказа: снять «выдан» в кассе нечем.
      expect(find.text('Выдать заказ № 12?'), findsOneWidget);
      expect(screen.box.said, isEmpty);
      await _tap(tester, 'hand-over-yes');

      expect(screen.box.said, ['markOrderServed']);
      expect(screen.box.argsOf('markOrderServed'), {'orderId': 'o1'});
      expect(_screen, findsOneWidget);
      expect(_tile(tester, 'order-tile-hand-over').label, 'Выдан');
      expect(_enabled(tester, 'order-tile-hand-over'), isFalse);
    });

    testWidgets('передумали в вопросе «Выдать» — заказ не выдан', (
      tester,
    ) async {
      final screen = await openOrderTiles(tester, tileOrder(type: 'TAKEAWAY'));
      await _tap(tester, 'order-tile-hand-over');
      await _tap(tester, 'hand-over-no');

      expect(screen.box.said, isEmpty);
      expect(_screen, findsOneWidget);
      expect(_enabled(tester, 'order-tile-hand-over'), isTrue);
    });

    testWidgets('без права вести заказы «Выдать» нет', (tester) async {
      await openOrderTiles(
        tester,
        tileOrder(type: 'TAKEAWAY'),
        permissions: withoutPermission(AppPermissions.ordersCreate),
      );
      expect(_key('order-tile-hand-over'), findsNothing);
    });

    testWidgets('панель «Детали» открывает строка телефона в чеке', (
      tester,
    ) async {
      await openOrderTiles(tester, tileOrder(type: 'TAKEAWAY'));
      expect(_key('order-glass-details'), findsNothing);
      await _tap(tester, 'order-glass-row-phone');
      expect(_key('order-glass-details-panel'), findsOneWidget);
      await _tap(tester, 'order-glass-details-done');
      expect(_key('order-glass-details-panel'), findsNothing);
    });
  });

  group('доставка по стадиям', () {
    testWidgets('курьера нет: «Курьер» назначает — отметить и «Назначить»', (
      tester,
    ) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(status: 'COOKING'),
        delivery: run(null),
      );

      expect(_shown(tester), [
        'order-tile-bill',
        'order-tile-courier',
        'order-glass-move',
        'order-glass-service',
        'order-tile-cancel',
      ]);
      expect(_tile(tester, 'order-tile-bill').label, 'Чек');
      expect(_enabled(tester, 'order-tile-courier'), isTrue);
      expect(_enabled(tester, 'order-tile-cancel'), isTrue);
      // В шапке чека сказано, что курьера нет; строки курьера нет.
      expect(find.text('Курьер не назначен'), findsOneWidget);
      expect(_key('order-glass-row-courier'), findsNothing);

      await _tap(tester, 'order-tile-courier');
      expect(find.byType(AssignCourierWindow), findsOneWidget);
      await pickCourierInWindow(tester, merdan);
      await tester.pumpAndSettle();

      expect(screen.couriers.assigned, [(orderId: 'o1', courierId: 'c1')]);
      expect(screen.box.said, isEmpty);
      // Экран показывает, кто теперь везёт.
      expect(_screen, findsOneWidget);
      expect(_key('order-glass-row-courier'), findsOneWidget);
      expect(find.text('Курьер: Merdan'), findsOneWidget);
      expect(find.text('Курьер не назначен'), findsNothing);
    });

    testWidgets('без права раздавать доставки «Курьер» закрыта', (
      tester,
    ) async {
      await openOrderTiles(
        tester,
        deliveryOrder(status: 'COOKING'),
        delivery: run(null),
        permissions: withoutPermission(AppPermissions.deliveryAssign),
      );
      expect(_enabled(tester, 'order-tile-courier'), isFalse);
    });

    testWidgets('готов, курьер назван: «Курьер оплатил» берёт его деньги '
        'наличными', (tester) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );

      expect(_shown(tester), [
        'order-tile-bill',
        'order-tile-courier-paid',
        'order-tile-courier',
        'order-glass-move',
        'order-glass-service',
        'order-tile-cancel',
      ]);
      expect(find.text('Готов · ждёт оплаты курьера'), findsOneWidget);
      // Под итогом — сколько гость отдаст курьеру: 120 за еду и 15 поездка.
      expect(
        find.descendant(
          of: _key('order-glass-row-guest-pays'),
          matching: find.text('Гость платит курьеру'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _key('order-glass-row-guest-pays'),
          matching: find.text('135.00 m'),
        ),
        findsOneWidget,
      );

      screen.box.onCall = (_, _) => screen.box.order = deliveryOrder(paid: 120);
      await _tap(tester, 'order-tile-courier-paid');
      // Сначала вопрос с суммой — молча деньги не записываются.
      expect(screen.box.said, isEmpty);
      await tester.tap(find.text('Принять 120.00 m'));
      await tester.pumpAndSettle();

      expect(screen.box.said, ['payOrder']);
      expect(screen.box.argsOf('payOrder'), {
        'orderId': 'o1',
        'amount': 120.0,
        'type': 'CASH',
        'givenAmount': 120.0,
        'cardLastFour': null,
      });
      // Заказ не закрыт: экран остался и показывает следующий ход.
      expect(_screen, findsOneWidget);
      expect(_key('order-tile-courier-paid'), findsNothing);
      expect(_key('order-tile-delivered'), findsOneWidget);
      expect(find.text('Оплачено курьером'), findsOneWidget);
    });

    testWidgets('передумали в вопросе про деньги курьера — ничего не ушло', (
      tester,
    ) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      await _tap(tester, 'order-tile-courier-paid');
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(screen.box.said, isEmpty);
      expect(_screen, findsOneWidget);
    });

    testWidgets('без права на оплату «Курьер оплатил» видна, но закрыта', (
      tester,
    ) async {
      await openOrderTiles(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
        permissions: withoutPermission(AppPermissions.paymentsCapture),
      );
      expect(_key('order-tile-courier-paid'), findsOneWidget);
      expect(_enabled(tester, 'order-tile-courier-paid'), isFalse);
    });

    testWidgets('бокс отказал в оплате курьера — отказ написан в чеке', (
      tester,
    ) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      screen.box.refuse = 'payOrder';
      await _tap(tester, 'order-tile-courier-paid');
      await tester.tap(find.text('Принять 120.00 m'));
      await tester.pumpAndSettle();

      expect(screen.box.said, isEmpty);
      expect(
        find.descendant(
          of: _key('order-tile-error'),
          matching: find.text('Бокс отказал'),
        ),
        findsOneWidget,
      );
      expect(_enabled(tester, 'order-tile-courier-paid'), isTrue);
    });

    testWidgets('курьер оплатил и в пути: «Доставлен» закрывает заказ и '
        'экран; вместо отмены — «Не взял»', (tester) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(status: 'OUT_FOR_DELIVERY', paid: 120),
        delivery: run(DeliveryRunStatus.onTheRoad),
      );

      expect(_shown(tester), [
        'order-tile-bill',
        'order-tile-delivered',
        'order-tile-courier',
        'order-glass-move',
        'order-glass-service',
        'order-tile-not-taken',
      ]);
      // Курьер уехал — сменить его отсюда нельзя.
      expect(_enabled(tester, 'order-tile-courier'), isFalse);
      expect(_tile(tester, 'order-tile-not-taken').tone, GlassTileTone.danger);
      expect(find.text('Оплачено курьером · в пути'), findsOneWidget);

      screen.box.onCall = (_, _) =>
          screen.box.order = deliveryOrder(status: 'CLOSED', paid: 120);
      await _tap(tester, 'order-tile-delivered');
      expect(screen.box.said, isEmpty);
      await tester.tap(find.text('Доставлен — завершить').last);
      await tester.pumpAndSettle();

      expect(screen.box.said, ['markDelivered']);
      expect(screen.box.argsOf('markDelivered'), {'orderId': 'o1'});
      // Заказ закрыт — экран закрылся туда, откуда открыт.
      expect(_screen, findsNothing);
    });

    testWidgets('«Не взял» спрашивает и возвращает курьеру деньги', (
      tester,
    ) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(status: 'OUT_FOR_DELIVERY', paid: 120),
        delivery: run(DeliveryRunStatus.onTheRoad),
      );
      screen.box.onCall = (_, _) =>
          screen.box.order = deliveryOrder(status: 'CANCELLED');

      await _tap(tester, 'order-tile-not-taken');
      expect(find.text('Клиент не взял заказ?'), findsOneWidget);
      expect(screen.box.said, isEmpty);
      await tester.tap(find.text('Отменить заказ'));
      await tester.pumpAndSettle();

      expect(screen.box.said, ['courierReturned']);
      expect(screen.box.argsOf('courierReturned'), {
        'orderId': 'o1',
        'cancel': true,
        'notTaken': true,
      });
      expect(_screen, findsNothing);
    });

    testWidgets('доставлен, ждёт карту: «Карта получена» записывает оплату '
        'картой', (tester) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(status: 'DELIVERED', paymentMethod: 'CARD'),
        delivery: run(DeliveryRunStatus.delivered),
      );

      expect(_key('order-tile-card-received'), findsOneWidget);
      expect(_key('order-tile-courier-paid'), findsNothing);
      expect(_key('order-tile-delivered'), findsNothing);
      expect(find.text('Доставлен · ждёт оплаты картой'), findsOneWidget);
      expect(find.text('Гость платит картой'), findsOneWidget);

      screen.box.onCall = (_, _) => screen.box.order = deliveryOrder(
        status: 'CLOSED',
        paymentMethod: 'CARD',
        paid: 135,
      );
      await _tap(tester, 'order-tile-card-received');
      expect(screen.box.said, isEmpty);
      await tester.tap(find.text('Принять 135.00 m'));
      await tester.pumpAndSettle();

      expect(screen.box.said, ['payOrder']);
      expect(screen.box.argsOf('payOrder')['type'], 'CARD');
      expect(screen.box.argsOf('payOrder')['amount'], 135.0);
      expect(_screen, findsNothing);
    });

    testWidgets('доставка сорвалась: одной плиткой не сказать — в чеке '
        'панель с выбором', (tester) async {
      await openOrderTiles(
        tester,
        deliveryOrder(paid: 120),
        delivery: run(DeliveryRunStatus.failed, failReason: 'NO_ANSWER'),
      );

      expect(_key('order-tile-courier-paid'), findsNothing);
      expect(_key('order-tile-delivered'), findsNothing);
      expect(find.byType(OrderDeliveryPanel), findsOneWidget);
      expect(_key('food-returned'), findsOneWidget);
      expect(_key('failed-reassign'), findsOneWidget);
    });

    testWidgets('доставку не делят и оплату отсюда не отменяют', (
      tester,
    ) async {
      await openOrderTiles(
        tester,
        deliveryOrder(status: 'OUT_FOR_DELIVERY', paid: 120),
        delivery: run(DeliveryRunStatus.onTheRoad),
      );
      expect(_key('order-tile-split'), findsNothing);
      expect(_key('order-tile-void'), findsNothing);
      expect(_key('order-tile-hand-over'), findsNothing);
      expect(_key('order-glass-details'), findsNothing);
    });

    testWidgets('бокс без оплаты курьером: стадий нет, курьера назначают', (
      tester,
    ) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(withCourierFields: false),
        delivery: run(null),
      );
      expect(_shown(tester), [
        'order-tile-bill',
        'order-tile-courier',
        'order-glass-move',
        'order-glass-service',
        'order-tile-cancel',
      ]);
      expect(_enabled(tester, 'order-tile-courier'), isTrue);

      await _tap(tester, 'order-tile-courier');
      await pickCourierInWindow(tester, aman);
      expect(screen.couriers.assigned, [(orderId: 'o1', courierId: 'c2')]);
    });
  });

  group('полоса и шапка чека', () {
    Finder bar(String text) => find.textContaining(text, findRichText: true);

    testWidgets('стол: в полосе стол и номер заказа; шапки чека нет', (
      tester,
    ) async {
      await openOrderTiles(tester, tileOrder());
      expect(bar('Стол 7'), findsOneWidget);
      expect(bar('Заказ № 12'), findsOneWidget);
      expect(_key('order-glass-check-head'), findsNothing);
      expect(_key('order-glass-row-guest-pays'), findsNothing);
    });

    testWidgets('«с собой»: «С собой № N» и чип состояния', (tester) async {
      await openOrderTiles(tester, tileOrder(type: 'TAKEAWAY'));
      expect(bar('С собой № 12'), findsOneWidget);
      expect(
        tester.widget<GlassChip>(_key('order-glass-stage')).label,
        'Готовится',
      );
      expect(_key('order-glass-head-aside'), findsNothing);
      expect(_key('order-glass-row-guest-pays'), findsNothing);
    });

    testWidgets('доставка: «Доставка № N», чип стадии и кто везёт', (
      tester,
    ) async {
      await openOrderTiles(
        tester,
        deliveryOrder(status: 'COOKING'),
        delivery: run(DeliveryRunStatus.assigned),
      );
      expect(bar('Доставка № 7'), findsOneWidget);
      // Стадии «готовится» своего слова нет — чип говорит состояние заказа.
      expect(
        tester.widget<GlassChip>(_key('order-glass-stage')).label,
        'Готовится',
      );
      // Курьер назван — он строкой в чеке, а не подписью в шапке.
      expect(_key('order-glass-head-aside'), findsNothing);
      expect(find.text('Курьер: Merdan'), findsOneWidget);
    });

    testWidgets('доставка ждёт приёма: чип об этом, а не о деньгах', (
      tester,
    ) async {
      await openOrderTiles(
        tester,
        deliveryOrder(status: 'PENDING', inTheKitchen: false),
        delivery: run(null),
      );
      final chip = tester.widget<GlassChip>(_key('order-glass-stage'));
      expect(chip.label, 'Новый');
      expect(chip.kind, GlassChipKind.brand);
      expect(find.text('Курьер не назначен'), findsOneWidget);
      // Курьера на еду, которую никто не готовит, не назначают.
      expect(_enabled(tester, 'order-tile-courier'), isFalse);
      expect(_key('order-glass-accept'), findsOneWidget);
    });

    testWidgets('«Гость платит курьеру»: сумма — пока курьер не заплатил', (
      tester,
    ) async {
      await openOrderTiles(
        tester,
        deliveryOrder(status: 'OUT_FOR_DELIVERY', paid: 120),
        delivery: run(DeliveryRunStatus.onTheRoad),
      );
      final row = _key('order-glass-row-guest-pays');
      expect(
        find.descendant(of: row, matching: find.text('Гость платит курьеру')),
        findsOneWidget,
      );
      // Курьер кафе уже заплатил: «15.00 m» было бы только поездкой, а не
      // счётом гостя, — суммы нет. И строка не нажимается.
      expect(
        find.descendant(of: row, matching: find.textContaining(' m')),
        findsNothing,
      );
      expect(tester.widget<GlassInfoRow>(row).onTap, isNull);
    });

    testWidgets('бокс без оплаты курьером: кто платит сказано, суммы нет', (
      tester,
    ) async {
      await openOrderTiles(
        tester,
        deliveryOrder(withCourierFields: false),
        delivery: run(null),
      );
      final row = _key('order-glass-row-guest-pays');
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.textContaining(' m')),
        findsNothing,
      );
    });
  });

  group('несохранённые правки', () {
    testWidgets('плитка сначала спрашивает; «Отмена» ничего не делает', (
      tester,
    ) async {
      final screen = await openOrderTiles(tester, tileOrder());
      await _addDish(tester);

      await _tap(tester, 'order-tile-bill');
      expect(_unsaved, findsOneWidget);
      expect(find.byType(BillPickerDrawer), findsNothing);

      await _tap(tester, 'order-unsaved-cancel');
      expect(_unsaved, findsNothing);
      expect(find.byType(BillPickerDrawer), findsNothing);
      expect(screen.box.said, isEmpty);
      // Набранное осталось на экране.
      expect(_key('order-glass-save'), findsOneWidget);
      expect(find.text('Новое · ещё не сохранено'), findsOneWidget);
    });

    testWidgets('«Сохранить и продолжить» сохраняет, потом делает действие', (
      tester,
    ) async {
      final screen = await openOrderTiles(tester, tileOrder());
      await _addDish(tester);

      await _tap(tester, 'order-tile-cancel');
      expect(_unsaved, findsOneWidget);
      expect(find.text('Отменить заказ?'), findsNothing);
      await _tap(tester, 'order-unsaved-save');

      // Правки уехали, экран остался, и открылся вопрос самого действия.
      expect(screen.box.said, ['addItems']);
      expect(_screen, findsOneWidget);
      expect(find.text('Отменить заказ?'), findsOneWidget);

      await tester.tap(find.text('Передумал'));
      await tester.pumpAndSettle();
      await _tap(tester, 'cancel-order-yes');
      expect(screen.box.said, ['addItems', 'cancelOrder']);
    });

    testWidgets('после сохранения правок на экране нет — второй раз не '
        'спрашивают', (tester) async {
      final screen = await openOrderTiles(tester, tileOrder());
      await _addDish(tester);

      await _tap(tester, 'order-glass-service');
      await _tap(tester, 'order-unsaved-save');
      expect(find.byType(OrderServicePicker), findsOneWidget);
      expect(screen.box.said, ['addItems']);
      expect(find.text('Новое · ещё не сохранено'), findsNothing);
    });

    testWidgets('деньги курьера поверх правок молча не берут', (tester) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      await _addDish(tester);

      await _tap(tester, 'order-tile-courier-paid');
      // Ни вопроса про деньги, ни оплаты — сначала правки.
      expect(_unsaved, findsOneWidget);
      expect(find.text('Принять 120.00 m'), findsNothing);
      expect(screen.box.said, isEmpty);

      await _tap(tester, 'order-unsaved-cancel');
      expect(find.text('Принять 120.00 m'), findsNothing);
      expect(screen.box.said, isEmpty);
    });

    testWidgets('деньги курьера берут с заказа, каким он стал после '
        'сохранения', (tester) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      await _addDish(tester);
      // Дописали блюдо — бокс пересчитал, сколько должен курьер.
      screen.box.onCall = (method, _) {
        if (method == 'addItems') {
          screen.box.order = deliveryOrder(total: 230);
        }
      };

      await _tap(tester, 'order-tile-courier-paid');
      await _tap(tester, 'order-unsaved-save');

      expect(screen.box.said, ['addItems']);
      // Спрашивают уже новую сумму, а не ту, что была на экране до правок.
      expect(find.text('Принять 120.00 m'), findsNothing);
      await tester.tap(find.text('Принять 215.00 m'));
      await tester.pumpAndSettle();

      expect(screen.box.said, ['addItems', 'payOrder']);
      expect(screen.box.calls.last.$2['amount'], 215.0);
    });

    testWidgets('список отстал от бокса — деньги спрашивают с заказа, '
        'прочитанного у бокса', (tester) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      await _addDish(tester);
      // Бокс пересчитал заказ, но обновление списка обогнал запрос по
      // событию: в списке кассы остался заказ до сохранения.
      final old = deliveryOrder();
      screen.box
        ..listAs = ((_) => old)
        ..onCall = (method, _) {
          if (method == 'addItems') {
            screen.box.order = deliveryOrder(total: 230);
          }
        };

      await _tap(tester, 'order-tile-courier-paid');
      await _tap(tester, 'order-unsaved-save');

      expect(screen.box.said, ['addItems']);
      expect(screen.orders.orderById('o1')!.total, 135.0);
      expect(screen.box.reads, 1);
      // Окно денег — с новой суммой, а не с той, что в списке.
      expect(find.text('Принять 120.00 m'), findsNothing);
      await tester.tap(find.text('Принять 215.00 m'));
      await tester.pumpAndSettle();

      expect(screen.box.said, ['addItems', 'payOrder']);
      expect(screen.box.calls.last.$2['amount'], 215.0);
    });

    testWidgets('заказ после сохранения прочитать не удалось — действие не '
        'делается, правки сохранены', (tester) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      await _addDish(tester);
      screen.box.refuseRead = true;

      await _tap(tester, 'order-tile-courier-paid');
      await _tap(tester, 'order-unsaved-save');

      expect(screen.box.said, ['addItems']);
      expect(find.textContaining('Принять'), findsNothing);
      expect(find.text('Не удалось загрузить заказ'), findsOneWidget);
      // Правки уехали и на экране их больше нет; экран на месте.
      expect(find.text('Новое · ещё не сохранено'), findsNothing);
      expect(_screen, findsOneWidget);
      expect(_enabled(tester, 'order-tile-courier-paid'), isTrue);
    });

    testWidgets('действие, которого после сохранения уже нет, не делается', (
      tester,
    ) async {
      final screen = await openOrderTiles(tester, tileOrder());
      await _addDish(tester);
      // Пока сохраняли, заказ на боксе отменили.
      screen.box.onCall = (_, _) =>
          screen.box.order = tileOrder(cancelled: 'CANCELLED');

      await _tap(tester, 'order-tile-bill');
      await _tap(tester, 'order-unsaved-save');

      expect(screen.box.said, ['addItems']);
      expect(find.byType(BillPickerDrawer), findsNothing);
      // И сказано почему, а не тишина.
      expect(find.text('Заказ уже закрыт'), findsOneWidget);
    });

    testWidgets('сохранённое сняло само действие — сказано, что его нет', (
      tester,
    ) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      await _addDish(tester);
      // Пока сохраняли, курьер уже отдал деньги с другой кассы.
      screen.box.onCall = (_, _) => screen.box.order = deliveryOrder(paid: 120);

      await _tap(tester, 'order-tile-courier-paid');
      await _tap(tester, 'order-unsaved-save');

      expect(screen.box.said, ['addItems']);
      expect(find.textContaining('Принять'), findsNothing);
      expect(
        find.text('Это действие для заказа сейчас недоступно'),
        findsOneWidget,
      );
      expect(_screen, findsOneWidget);
    });

    testWidgets('бокс отказал в сохранении — действие не делается, правки '
        'на месте', (tester) async {
      final screen = await openOrderTiles(tester, tileOrder());
      await _addDish(tester);
      screen.box.refuse = 'addItems';

      await _tap(tester, 'order-tile-cancel');
      await _tap(tester, 'order-unsaved-save');

      expect(screen.box.said, isEmpty);
      expect(find.text('Отменить заказ?'), findsNothing);
      expect(find.textContaining('Бокс отказал'), findsOneWidget);
      expect(find.text('Новое · ещё не сохранено'), findsOneWidget);
      expect(_screen, findsOneWidget);
    });

    testWidgets('«Принять» при правках нет: сначала «Сохранить»', (
      tester,
    ) async {
      final screen = await openOrderTiles(tester, tileOrder(status: 'PENDING'));
      await _addDish(tester);
      expect(_key('order-glass-accept'), findsNothing);
      expect(screen.box.said, isEmpty);
    });

    testWidgets('таблетка гостя и строка курьера тоже спрашивают', (
      tester,
    ) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      await _addDish(tester);

      await _tap(tester, 'order-tile-guest');
      expect(_unsaved, findsOneWidget);
      await _tap(tester, 'order-unsaved-cancel');

      await _tap(tester, 'order-glass-row-courier');
      expect(_unsaved, findsOneWidget);
      expect(find.byType(AssignCourierWindow), findsNothing);
      await _tap(tester, 'order-unsaved-cancel');
      expect(screen.box.said, isEmpty);
      expect(screen.couriers.assigned, isEmpty);
    });

    testWidgets('сорванная доставка: панель с деньгами под правками закрыта', (
      tester,
    ) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(paid: 120),
        delivery: run(DeliveryRunStatus.failed, failReason: 'NO_ANSWER'),
      );
      await _addDish(tester);

      await tester.ensureVisible(_key('food-returned'));
      await tester.tap(_key('food-returned'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(_unsaved, findsOneWidget);
      expect(find.text('Отменить заказ?'), findsNothing);
      await _tap(tester, 'order-unsaved-cancel');
      expect(screen.box.said, isEmpty);
    });
  });

  group('«было» после сохранения — с бокса, а не с экрана', () {
    /// Та же доставка, которую бокс перевёл в «с собой»: адреса, района и
    /// цены поездки у неё больше нет.
    PosOrder asTakeaway() => PosOrder.fromJson({
      'id': 'o1',
      'orderNumber': 7,
      'orderType': 'TAKEAWAY',
      'orderStatus': 'COOKING',
      'sentAt': '2026-10-17T11:00:00.000Z',
      'customerName': 'Aýna',
      'total': '120.00',
      'subtotal': '120.00',
      'amountPaid': '0.00',
      'items': [tileLine('i1', quantity: 2)],
    });

    testWidgets('район, выбранный у доставки и не ушедший с типом «С собой», '
        'уходит, когда вернули доставку', (tester) async {
      connectDemoRegions();
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(status: 'COOKING'),
        delivery: run(null),
      );
      screen.box.onCall = (method, _) {
        if (method == 'changeOrderType') screen.box.order = asTakeaway();
      };

      // У доставки выбрали район и тут же сменили тип на «С собой».
      await _tap(tester, 'order-glass-row-phone');
      await _tap(tester, 'region-2');
      await tester.tap(
        find.descendant(
          of: find.byType(GlassSegments<OrderType>),
          matching: find.text('С собой'),
        ),
      );
      await tester.pumpAndSettle();

      // Сохранили, оставшись на экране: действие просит сохранить правки.
      await _tap(tester, 'order-tile-guest');
      await _tap(tester, 'order-unsaved-save');
      await tester.tap(find.text('Отмена').last);
      await tester.pumpAndSettle();

      // Район в бокс не уходил: заказ стал «с собой».
      expect(screen.box.said, ['changeOrderType']);
      expect(screen.box.argsOf('changeOrderType')['orderType'], 'TAKEAWAY');
      // И несохранённым он не считается: сохранять его у «с собой» нечем.
      expect(find.text('Сначала сохраните изменения'), findsNothing);
      await _tap(tester, 'order-tile-guest');
      expect(_unsaved, findsNothing);
      await tester.tap(find.text('Отмена').last);
      await tester.pumpAndSettle();

      // Вернули «Доставка»: район на экране всё ещё выбран.
      screen.box.calls.clear();
      await tester.tap(
        find.descendant(
          of: find.byType(GlassSegments<OrderType>),
          matching: find.text('Доставка'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: _key('edit-phone'),
          matching: find.byType(TextField),
        ),
        '65123456',
      );
      await tester.pumpAndSettle();
      await _tap(tester, 'order-glass-details-done');
      await _tap(tester, 'order-glass-save');

      expect(screen.box.said, ['changeOrderType', 'updateOrderDetails']);
      final sent = screen.box.argsOf('updateOrderDetails');
      expect(sent['setDeliveryRegion'], isTrue);
      expect(sent['deliveryRegionId'], 2);
    });
  });

  group('заказ выпал из списка', () {
    /// Список кассы — страница живых заказов этого вида: заказа в ней
    /// больше нет, хотя у бокса он читается.
    Future<void> dropFromList(
      WidgetTester tester,
      TileScreen screen,
      PosOrder onTheBox,
    ) async {
      screen.box
        ..order = onTheBox
        ..listAs = (_) => null;
      // Событие сокета: тихое обновление списка.
      await screen.orders.softRefresh();
      await tester.pumpAndSettle();
    }

    testWidgets('оплатили с другой кассы — экран закрывается и говорит '
        'почему', (tester) async {
      final screen = await openOrderTiles(tester, tileOrder(billed: true));
      expect(_enabled(tester, 'order-tile-bill'), isTrue);

      await dropFromList(
        tester,
        screen,
        tileOrder(billed: true, paid: 40, cancelled: 'CLOSED'),
      );

      expect(screen.box.reads, 1);
      expect(_screen, findsNothing);
      expect(find.text('Заказ уже закрыт'), findsOneWidget);
      expect(find.text('открыть'), findsOneWidget);
      expect(screen.box.said, isEmpty);
    });

    testWidgets('отменили с другой кассы — экран закрывается', (tester) async {
      final screen = await openOrderTiles(tester, tileOrder());
      await dropFromList(tester, screen, tileOrder(cancelled: 'CANCELLED'));
      expect(_screen, findsNothing);
      expect(find.text('Заказ уже закрыт'), findsOneWidget);
    });

    testWidgets('сменил вид и ушёл из фильтра — экран показывает заказ, '
        'каким его отдал бокс', (tester) async {
      final screen = await openOrderTiles(tester, tileOrder(billed: true));
      expect(_key('order-tile-hand-over'), findsNothing);

      await dropFromList(
        tester,
        screen,
        tileOrder(type: 'TAKEAWAY', billed: true),
      );

      expect(_screen, findsOneWidget);
      expect(find.text('Заказ уже закрыт'), findsNothing);
      // Плитки и полоса — уже заказа «с собой».
      expect(_key('order-tile-hand-over'), findsOneWidget);
      expect(_tile(tester, 'order-glass-move').label, 'Тип заказа');
      expect(
        find.textContaining('С собой № 12', findRichText: true),
        findsOneWidget,
      );

      // Следующее событие — снова чтение у бокса: заказ тем временем
      // оплатили.
      await dropFromList(
        tester,
        screen,
        tileOrder(type: 'TAKEAWAY', paid: 40, cancelled: 'CLOSED'),
      );
      expect(screen.box.reads, 2);
      expect(_screen, findsNothing);
    });

    testWidgets('пока заказ дочитывается, плитки и главная кнопка выключены', (
      tester,
    ) async {
      final screen = await openOrderTiles(tester, tileOrder(billed: true));
      final answer = Completer<void>();
      screen.box
        ..holdRead = answer
        ..listAs = (_) => null;
      await screen.orders.softRefresh();
      await tester.pump();

      for (final key in ['order-tile-bill', 'order-tile-cancel']) {
        expect(_enabled(tester, key), isFalse, reason: key);
      }
      expect(
        tester.widget<GlassPrimaryButton>(_key('order-glass-pay')).onPressed,
        isNull,
      );
      // Касание в это время не делает ничего.
      await tester.tap(_key('order-glass-pay'), warnIfMissed: false);
      await tester.pump();
      expect(find.byType(PaymentDrawer), findsNothing);

      screen.box.holdRead = null;
      answer.complete();
      await tester.pumpAndSettle();
      expect(_screen, findsOneWidget);
      expect(_enabled(tester, 'order-tile-bill'), isTrue);
      expect(
        tester.widget<GlassPrimaryButton>(_key('order-glass-pay')).onPressed,
        isNotNull,
      );
    });

    testWidgets('прочитать не удалось — действие сначала дочитывает заказ и '
        'без него не делается', (tester) async {
      final screen = await openOrderTiles(tester, tileOrder(billed: true));
      screen.box
        ..refuseRead = true
        ..listAs = (_) => null;
      await screen.orders.softRefresh();
      await tester.pumpAndSettle();
      // Снимок остался на экране.
      expect(_screen, findsOneWidget);

      await _tap(tester, 'order-glass-pay');
      expect(find.byType(PaymentDrawer), findsNothing);
      expect(find.text('Не удалось загрузить заказ'), findsOneWidget);

      // Бокс снова отвечает: заказ тем временем оплатили — оплаты нет.
      screen.box
        ..refuseRead = false
        ..order = tileOrder(billed: true, paid: 40, cancelled: 'CLOSED');
      await _tap(tester, 'order-glass-pay');
      expect(find.byType(PaymentDrawer), findsNothing);
      expect(screen.box.said, isEmpty);
      // И экран закрылся: заказа больше нет. (Почему — сказано следом за
      // прежним сообщением: они идут по очереди.)
      expect(_screen, findsNothing);
    });

    testWidgets('заказа в списке нет, снимок устарел — действие идёт по '
        'заказу, прочитанному у бокса', (tester) async {
      final screen = await openOrderTiles(tester, tileOrder(billed: true));
      screen.box
        ..refuseRead = true
        ..listAs = (_) => null;
      await screen.orders.softRefresh();
      await tester.pumpAndSettle();
      screen.box
        ..refuseRead = false
        ..order = tileOrder(billed: true, paid: 10);
      final reads = screen.box.reads;

      await _tap(tester, 'order-glass-pay');

      expect(screen.box.reads, greaterThan(reads));
      expect(find.byType(PaymentDrawer), findsOneWidget);
      // Окно оплаты — по заказу с бокса: десять уже внесено.
      expect(
        tester
            .widget<PaymentDrawer>(find.byType(PaymentDrawer))
            .order
            .amountPaid,
        10.0,
      );
    });

    testWidgets('доставку сделали «с собой» при открытом списке доставки — '
        '«Курьер оплатил» не проходит', (tester) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      // Список кассы — доставки: заказ другого вида в него не попадает.
      screen.box
        ..listAs = ((order) =>
            order != null && order.orderType == 'DELIVERY' ? order : null)
        ..onCall = (method, _) {
          if (method == 'changeOrderType') {
            screen.box.order = tileOrder(type: 'TAKEAWAY');
          }
        };

      await _tap(tester, 'order-glass-row-phone');
      await tester.tap(
        find.descendant(
          of: find.byType(GlassSegments<OrderType>),
          matching: find.text('С собой'),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, 'order-tile-courier-paid');
      await _tap(tester, 'order-unsaved-save');

      // Тип уехал; денег курьера никто не спросил и не записал.
      expect(screen.box.said, ['changeOrderType']);
      expect(find.textContaining('Принять'), findsNothing);
      expect(
        find.text('Это действие для заказа сейчас недоступно'),
        findsOneWidget,
      );
      // Экран остался и показывает заказ «с собой»: плиток доставки нет.
      expect(_screen, findsOneWidget);
      expect(_key('order-tile-courier-paid'), findsNothing);
      expect(_key('order-tile-courier'), findsNothing);
      expect(_key('order-tile-hand-over'), findsOneWidget);
    });

    testWidgets('«Еда вернулась» — заказ отменён, экран закрывается, второй '
        'раз не нажать', (tester) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(paid: 120),
        delivery: run(DeliveryRunStatus.failed, failReason: 'NO_ANSWER'),
      );
      // Бокс вернул курьеру деньги и отменил заказ; из живых он ушёл.
      screen.box
        ..listAs = ((order) => order != null && !order.isSettled ? order : null)
        ..onCall = (method, _) {
          if (method == 'courierReturned') {
            screen.box.order = deliveryOrder(status: 'CANCELLED');
          }
        };

      await tester.ensureVisible(_key('food-returned'));
      await tester.tap(_key('food-returned'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Вернуть 120.00 m'));
      await tester.pumpAndSettle();

      expect(screen.box.said, ['courierReturned']);
      expect(_screen, findsNothing);
      expect(_key('food-returned'), findsNothing);
      expect(find.text('Заказ уже закрыт'), findsOneWidget);
    });
  });

  group('сорванная доставка под «занято»', () {
    testWidgets('пока идёт действие, панель с деньгами закрыта заслоном', (
      tester,
    ) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(paid: 120),
        delivery: run(DeliveryRunStatus.failed, failReason: 'NO_ANSWER'),
      );
      // Без правок и без действия панель открыта.
      expect(_key('order-failed-guard'), findsNothing);

      // Действие идёт: открыто окно имени гостя.
      await _tap(tester, 'order-tile-guest');
      expect(_key('order-failed-guard'), findsOneWidget);

      await tester.tap(find.text('Отмена').last);
      await tester.pumpAndSettle();
      expect(_key('order-failed-guard'), findsNothing);
      expect(screen.box.said, isEmpty);
    });

    testWidgets('пока правки сохраняются, панель закрыта и молчит', (
      tester,
    ) async {
      final screen = await openOrderTiles(
        tester,
        deliveryOrder(paid: 120),
        delivery: run(DeliveryRunStatus.failed, failReason: 'NO_ANSWER'),
      );
      await _addDish(tester);
      final answer = Completer<void>();
      screen.box.hold = answer;
      await tester.tap(_key('order-glass-save'));
      await tester.pump();

      // Бокс ещё не ответил на сохранение: касание панели не делает ничего.
      expect(screen.box.said, ['addItems']);
      expect(_key('order-failed-guard'), findsOneWidget);
      await tester.tap(_key('order-failed-guard'), warnIfMissed: false);
      await tester.pump();
      expect(_unsaved, findsNothing);
      expect(screen.box.said, ['addItems']);

      screen.box.hold = null;
      answer.complete();
      await tester.pumpAndSettle();
    });
  });

  group('после действия', () {
    testWidgets('отменили — экран закрывается', (tester) async {
      final screen = await openOrderTiles(tester, tileOrder());
      screen.box.onCall = (_, _) =>
          screen.box.order = tileOrder(cancelled: 'CANCELLED');

      await _tap(tester, 'order-tile-cancel');
      await tester.tap(find.text('Передумал'));
      await tester.pumpAndSettle();
      await _tap(tester, 'cancel-order-yes');

      expect(screen.box.said, ['cancelOrder']);
      expect(_screen, findsNothing);
      expect(find.text('открыть'), findsOneWidget);
    });

    testWidgets('заказ ушёл из списка — экран закрывается', (tester) async {
      final screen = await openOrderTiles(tester, tileOrder(type: 'TAKEAWAY'));
      screen.box.onCall = (_, _) => screen.box.order = null;

      await _tap(tester, 'order-tile-hand-over');
      await _tap(tester, 'hand-over-yes');

      expect(_screen, findsNothing);
    });

    testWidgets('передумали в окне — экран остаётся как был', (tester) async {
      final screen = await openOrderTiles(tester, tileOrder());
      await _tap(tester, 'order-tile-cancel');
      await _tap(tester, 'cancel-order-no');

      expect(screen.box.said, isEmpty);
      expect(_screen, findsOneWidget);
      expect(_enabled(tester, 'order-tile-cancel'), isTrue);
    });
  });

  group('поиск блюд', () {
    Finder card(String name) => find.descendant(
      of: find.byType(MenuProductCard),
      matching: find.text(name),
    );

    testWidgets('лупа открывает строку поиска; ищет по всем разделам', (
      tester,
    ) async {
      await openOrderTiles(tester, tileOrder());
      expect(card('Шашлык из баранины'), findsOneWidget);
      expect(_key('order-glass-search-row'), findsNothing);

      await _tap(tester, 'order-glass-search');
      expect(_key('order-glass-search-row'), findsOneWidget);
      // Пока ничего не набрано, раздел показан как был.
      expect(card('Шашлык из баранины'), findsOneWidget);

      await tester.enterText(
        find.descendant(
          of: _key('order-glass-search-field'),
          matching: find.byType(TextField),
        ),
        'кебаб',
      );
      await tester.pumpAndSettle();
      expect(card('Люля-кебаб'), findsOneWidget);
      expect(card('Кебаб из индейки'), findsOneWidget);
      expect(card('Шашлык из баранины'), findsNothing);
      expect(find.byType(MenuProductCard), findsNWidgets(2));

      // Блюдо другого раздела находится, не меняя раздел.
      await tester.enterText(
        find.descendant(
          of: _key('order-glass-search-field'),
          matching: find.byType(TextField),
        ),
        'ПЛОВ',
      );
      await tester.pumpAndSettle();
      expect(card('Плов по-ашхабадски'), findsOneWidget);
      expect(find.byType(MenuProductCard), findsOneWidget);
    });

    testWidgets('найденное блюдо кладётся в чек той же плиткой', (
      tester,
    ) async {
      final screen = await openOrderTiles(tester, tileOrder());
      await _tap(tester, 'order-glass-search');
      await tester.enterText(
        find.descendant(
          of: _key('order-glass-search-field'),
          matching: find.byType(TextField),
        ),
        'пахлава',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(MenuProductCard).first);
      await tester.pumpAndSettle();

      expect(find.text('Новое · ещё не сохранено'), findsOneWidget);
      await _tap(tester, 'order-glass-save');
      expect(screen.box.said, ['addItems']);
    });

    testWidgets('ничего не нашлось — так и сказано; закрыли — раздел на '
        'месте', (tester) async {
      await openOrderTiles(tester, tileOrder());
      await _tap(tester, 'order-glass-search');
      await tester.enterText(
        find.descendant(
          of: _key('order-glass-search-field'),
          matching: find.byType(TextField),
        ),
        'суши',
      );
      await tester.pumpAndSettle();
      expect(_key('order-glass-search-none'), findsOneWidget);
      expect(find.text('Ничего не найдено'), findsOneWidget);
      expect(find.byType(MenuProductCard), findsNothing);

      await _tap(tester, 'order-glass-search-close');
      expect(_key('order-glass-search-row'), findsNothing);
      expect(_key('order-glass-search'), findsOneWidget);
      expect(card('Шашлык из баранины'), findsOneWidget);
    });
  });
}
