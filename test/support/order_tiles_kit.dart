import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/blocs/couriers/couriers_event.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/models/paginated_orders.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/screens/order_edit_screen.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/utils/api_error_message.dart';

import '../widgets/delivery_test_kit.dart';
import 'glass_order_demo.dart';

/// Экран заказа с плитками действий на подставном боксе — общее для тестов
/// поведения плиток и их раскладки.

/// Бокс: помнит, что ему сказали, и отвечает списком из одного заказа —
/// таким, каким тест его сейчас держит.
class TileBox implements OrdersApiService {
  TileBox(this.order);

  /// Заказ, как он лежит на боксе. Null — из списка он ушёл.
  PosOrder? order;

  /// Вызовы по порядку: имя метода и его именованные аргументы.
  final List<(String, Map<String, Object?>)> calls = [];

  /// Что бокс делает с заказом в ответ на вызов.
  void Function(String method, Map<String, Object?> args)? onCall;

  /// Метод, на который бокс отвечает отказом.
  String? refuse;

  /// Что бокс отдаёт списком, когда список расходится с заказом на боксе:
  /// отстал (обновление списка обогнал другой запрос — вернуть прежний
  /// заказ) или заказа в нём нет (ушёл из фильтра — вернуть null), хотя
  /// сам заказ у бокса прочитать можно.
  PosOrder? Function(PosOrder? order)? listAs;

  /// Прямое чтение заказа (`fetchOrder`) не удаётся.
  bool refuseRead = false;

  /// Сколько раз заказ читали у бокса напрямую.
  int reads = 0;

  /// Прямое чтение ждёт, пока тест его отпустит.
  Completer<void>? holdRead;

  /// Бокс думает: пока задано, ответ на вызов приходит, только когда тест
  /// его отпустит.
  Completer<void>? hold;

  /// Только то, что меняет заказ: чтение списка не считается.
  List<String> get said => [for (final (name, _) in calls) name];

  Map<String, Object?> argsOf(String method) =>
      calls.firstWhere((call) => call.$1 == method).$2;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = RegExp(
      r'"(.+)"',
    ).firstMatch('${invocation.memberName}')!.group(1)!;
    if (name == 'fetchOrder') {
      reads++;
      Future<PosOrder> answer() {
        final order = this.order;
        return refuseRead || order == null
            ? Future<PosOrder>.error(Exception('Failed to load order'))
            : Future.value(order);
      }

      return holdRead?.future.then((_) => answer()) ?? answer();
    }
    if (name == 'fetchOrders') {
      final listAs = this.listAs;
      final order = listAs == null ? this.order : listAs(this.order);
      return Future.value(
        PaginatedOrders(
          items: [?order],
          total: order == null ? 0 : 1,
          page: 1,
          limit: 25,
          totalPages: 1,
        ),
      );
    }
    if (name == 'listPayments') {
      return Future.value(<Map<String, dynamic>>[]);
    }
    final args = <String, Object?>{
      for (final entry in invocation.namedArguments.entries)
        RegExp(r'"(.+)"').firstMatch('${entry.key}')!.group(1)!: entry.value,
    };
    if (refuse == name) {
      return Future<void>.error(const ApiRefusal('Failed', 'Бокс отказал'));
    }
    calls.add((name, args));
    onCall?.call(name, args);
    return hold?.future ?? Future<void>.value();
  }
}

Map<String, Object?> tileLine(
  String id, {
  int quantity = 1,
  String status = 'SENT',
}) => {
  'id': id,
  'itemType': 'DISH',
  'nameSnapshot': 'Плов $id',
  'nameRuSnapshot': 'Плов $id',
  'quantity': quantity,
  'billedQuantity': quantity,
  'unitPrice': '20.00',
  'totalPrice': '${20 * quantity}.00',
  'status': status,
  'served': true,
  'lockedAt': status == 'PENDING' ? null : '2026-12-25T10:00:00.000Z',
  'extras': const <Object>[],
};

/// Заказ стола или «с собой» из двух поданных блюд.
PosOrder tileOrder({
  String type = 'DINE_IN',
  String status = 'COOKING',
  bool billed = false,
  double paid = 0,
  bool handedOver = false,
  String? guest,
  String? cancelled,
  int lines = 2,
}) => PosOrder.fromJson({
  'id': 'o1',
  'orderNumber': 12,
  'orderType': type,
  'orderStatus': cancelled ?? status,
  'sentAt': status == 'PENDING' ? null : '2026-12-25T10:00:00.000Z',
  if (billed) 'billRequestedAt': '2026-12-25T10:20:00.000Z',
  if (handedOver) 'servedAt': '2026-12-25T10:30:00.000Z',
  if (type == 'DINE_IN') ...{
    'tableId': 't7',
    'table': const {'name': 'Стол 7'},
  },
  'customerName': ?guest,
  'customerPhone': '+99365123456',
  'total': '${20 * lines}.00',
  'subtotal': '${20 * lines}.00',
  'amountPaid': paid.toStringAsFixed(2),
  'createdAt': '2026-12-25T10:00:00.000Z',
  'items': [for (var i = 0; i < lines; i++) tileLine('l$i')],
});

const allTilePermissions = [
  AppPermissions.ordersView,
  AppPermissions.ordersCreate,
  AppPermissions.ordersCancel,
  AppPermissions.paymentsCapture,
  AppPermissions.paymentsVoid,
  AppPermissions.deliveryAssign,
];

List<String> withoutPermission(String permission) => [
  for (final p in allTilePermissions)
    if (p != permission) p,
];

class TileScreen {
  TileScreen(this.box, this.couriers, this.orders);

  final TileBox box;
  final FakeCouriersApi couriers;
  final OrderProvider orders;
}

/// Открывает экран заказа поверх кнопки «открыть» — чтобы было видно, когда
/// он закрылся.
Future<TileScreen> openOrderTiles(
  WidgetTester tester,
  PosOrder order, {
  List<String> permissions = allTilePermissions,
  CourierDelivery? delivery,
  Size size = const Size(1366, 768),
}) async {
  final box = TileBox(order);
  final orders = OrderProvider(
    ordersApiService: box,
    billPrinterId: () async => null,
  );
  await orders.fetchOrders();

  final couriersApi = FakeCouriersApi({
    order.id: delivery ?? CourierDelivery(orderId: order.id),
  });
  final couriers = CouriersBloc(apiService: couriersApi)
    ..add(const CouriersFetchAll());
  addTearDown(couriers.close);

  await pumpGlassOrder(
    tester,
    size: size,
    orders: orders,
    couriers: couriers,
    auth: TestCashier(permissions),
    withTables: true,
    home: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => OrderEditScreen(order: order, api: box),
            ),
          ),
          child: const Text('открыть'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('открыть'));
  await tester.pumpAndSettle();
  return TileScreen(box, couriersApi, orders);
}

const orderTileLongName = 'Абдырахман Гурбангулыевич Бердымухаммедов-оглы';

/// Заказы, на которых колонка и чек самые полные.
final orderTileCases =
    <String, ({PosOrder Function() order, CourierDelivery? Function() run})>{
      'стол, есть оплата (семь плиток)': (
        order: () =>
            tileOrder(billed: true, paid: 10, guest: orderTileLongName),
        run: () => null,
      ),
      'стол, ждёт приёма': (
        order: () => tileOrder(status: 'PENDING'),
        run: () => null,
      ),
      'с собой': (
        order: () => tileOrder(type: 'TAKEAWAY', guest: orderTileLongName),
        run: () => null,
      ),
      'с собой, есть оплата': (
        order: () => tileOrder(type: 'TAKEAWAY', billed: true, paid: 10),
        run: () => null,
      ),
      'доставка, курьера нет': (
        order: () => deliveryOrder(status: 'COOKING'),
        run: () => run(null),
      ),
      'доставка, готовится': (
        order: () => deliveryOrder(status: 'COOKING'),
        run: () => run(DeliveryRunStatus.assigned),
      ),
      'доставка, курьер платит': (
        order: () => deliveryOrder(),
        run: () => run(DeliveryRunStatus.assigned),
      ),
      'доставка, в пути': (
        order: () => deliveryOrder(status: 'OUT_FOR_DELIVERY', paid: 120),
        run: () => run(DeliveryRunStatus.onTheRoad),
      ),
      'доставка, ждёт карту': (
        order: () => deliveryOrder(status: 'DELIVERED', paymentMethod: 'CARD'),
        run: () => run(DeliveryRunStatus.delivered),
      ),
      'доставка сорвалась': (
        order: () => deliveryOrder(paid: 120),
        run: () => run(DeliveryRunStatus.failed, failReason: 'NO_ANSWER'),
      ),
    };
