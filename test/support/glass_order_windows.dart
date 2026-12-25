import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/tables_control/tables_control.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/models/table_time.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/screens/table_time/table_time_sheets.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/services/settings_api_service.dart';
import 'package:tap_console/services/table_time_api_service.dart';
import 'package:tap_console/services/tables_api_service.dart';
import 'package:tap_console/widgets/bill_picker_drawer.dart';
import 'package:tap_console/widgets/glass_order_window_parts.dart';
import 'package:tap_console/widgets/courier_drawers.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/move_order_drawer.dart';
import 'package:tap_console/widgets/order_money_dialog.dart';
import 'package:tap_console/widgets/order_service_picker.dart';
import 'package:tap_console/widgets/order_view_sheet.dart';
import 'package:tap_console/widgets/split_order_drawer.dart';
import 'package:tap_console/widgets/void_payment_drawer.dart';

import 'glass_order_demo.dart';

/// Окна заказа, которые открываются своей функцией поверх любого экрана.
/// Имя — оно же часть имени снимка.
final glassOrderWindows = <String, Future<void> Function(BuildContext)>{
  'split': (context) => showSplitOrder(context, order: demoRoundsOrder()),
  'bill': (context) =>
      showBillPicker(context, order: demoRoundsOrder(firstPrinted: true)),
  'money': (context) => showOrderMoneyDialog(context, order: demoRoundsOrder()),
  'services': (context) => showGlassOrderWindow<bool>(
    context: context,
    builder: (_) => OrderServicePicker(
      orderId: 'o1',
      applied: const {'s1'},
      settings: DemoServices(),
    ),
  ),
  'view': (context) => showOrderViewSheet(
    context,
    orderId: 'o1',
    api: DemoOrderApi(
      note:
          'Гость просил позвонить за десять минут до подачи горячего, счёт '
          'разделить на двоих, торт вынести в конце вместе со свечами',
    ),
  ),
  'game_move': (context) => showMoveTargetDrawer(context, [
    for (var i = 1; i <= 7; i++)
      TableTimeTile(
        tableId: 'b$i',
        tableName: 'Бильярд $i',
        hallId: 'h3',
        hallName: 'Бильярд',
        sellsTime: true,
      ),
  ]),
  // Правило цены: вечер в VIP-зале, пн–пт.
  'tariff': (context) => showTableTariffEditor(
    context,
    api: DemoTariffs(),
    tariff: const TableTariff(
      id: 'r1',
      name: 'Вечер',
      hallId: 'h2',
      daysMask: 31,
      fromMinute: 18 * 60,
      toMinute: 1440,
      pricePerHour: 60,
      minMinutes: 30,
      roundingMinutes: 15,
    ),
    places: demoTariffPlaces,
  ),
  // Список правил цены окном (режим `inDrawer`): тем же каркасом, что и
  // редактор правила.
  'tariffs': (context) => showGlassOrderWindow<bool>(
    context: context,
    builder: (_) => TableTariffsSheet(api: DemoTariffs()),
  ),
  'move': (context) => showMoveOrderDrawer(context, order: demoOrder()),
  // Четыре зала и двадцать столов, как на макете `GlassMove.png`.
  'move_hall': (context) {
    final bloc = TablesControlBloc(apiService: DemoFloor())
      ..add(const TablesControlFetchAll());
    return showGlassOrderWindow<void>(
      context: context,
      builder: (_) => BlocProvider<TablesControlBloc>.value(
        value: bloc,
        child: MoveOrderDrawer(order: demoRoundsOrder()),
      ),
    ).whenComplete(bloc.close);
  },
  // Заказ «с собой»: и столы, и заказы, в которые его можно влить.
  'move_merge': (context) => showMoveOrderDrawer(
    context,
    order: demoOrder(orderType: 'TAKEAWAY'),
    loadMergeTargets: (_) async => [
      PosOrder.fromJson(const {
        'id': 'o7',
        'orderNumber': 207,
        'orderType': 'TAKEAWAY',
        'orderStatus': 'COOKING',
        'items': <Map<String, dynamic>>[],
        'total': '145.00',
        'customerName': 'Лейла',
      }),
      PosOrder.fromJson(const {
        'id': 'o8',
        'orderNumber': 209,
        'orderType': 'TAKEAWAY',
        'orderStatus': 'COOKING',
        'items': <Map<String, dynamic>>[],
        'total': '60.00',
      }),
    ],
  ),
  'void': (context) => showVoidPayment(context, order: demoOrder()),
  // Как на макете `GlassCourier.png`: заказ, кто везёт сейчас, снять.
  'courier': (context) => showAssignCourierDrawer(
    context: context,
    order: demoDeliveryOrder(),
    delivery: CourierDelivery(
      orderId: 'o210',
      status: DeliveryRunStatus.pendingAcceptance,
      assignedAt: DateTime(2026, 12, 25, 19, 38),
      courier: const Courier(
        id: 'c9',
        phone: '+99365000009',
        name: 'Керим',
        vehicle: CourierVehicle.car,
        isActive: true,
        isOnline: true,
        isAvailable: false,
      ),
    ),
    onUnassign: () {},
    couriers: [
      for (final (i, name) in const [
        'Довлет',
        'Керим',
        'Сердар',
        'Батыр',
      ].indexed)
        Courier(
          id: 'c$i',
          phone: '+9936500000$i',
          name: name,
          vehicle: CourierVehicle.values[i % CourierVehicle.values.length],
          isActive: true,
          isOnline: i != 3,
          isAvailable: i.isEven,
        ),
    ],
  ),
};

/// Доставка № 210 с макета `GlassCourier.png`: курьер платит при получении
/// 76, с гостя берёт 96, из них 20 — доставка.
PosOrder demoDeliveryOrder() => PosOrder.fromJson({
  'id': 'o210',
  'orderNumber': 210,
  'orderType': 'DELIVERY',
  'orderStatus': 'COOKING',
  'customerName': 'Лейла',
  'customerPhone': '+99365708090',
  'deliveryAddress': 'Андалиб 21, кв. 3',
  'items': [
    for (final (id, name, price, status) in const [
      ('d1', 'Манты с бараниной', 46.0, 'COOKING'),
      ('d2', 'Салат «Ачык-чучук»', 30.0, 'READY'),
    ])
      {
        'id': id,
        'roundNumber': 1,
        'itemType': 'DISH',
        'nameSnapshot': name,
        'nameRuSnapshot': name,
        'quantity': 1,
        'unitPrice': price.toStringAsFixed(2),
        'totalPrice': price.toStringAsFixed(2),
        'status': status,
        'lockedAt': '2026-12-25T14:05:00.000Z',
        'createdAt': '2026-12-25T14:05:00.000Z',
      },
  ],
  'subtotal': '76.00',
  'deliveryFee': '20.00',
  'total': '96.00',
  'courierDue': '76.00',
  'courierDueLeft': '76.00',
  'createdAt': '2026-12-25T14:05:00.000Z',
});

/// Что нажать в окне перед снимком, чтобы оно стояло как на макете.
final glassWindowPose = <String, Future<void> Function(WidgetTester)>{
  'move_hall': (tester) async {
    await tester.tap(find.byKey(const ValueKey('move-table-t11')));
  },
  'split': (tester) async {
    await tester.tap(find.byKey(const ValueKey('split-round-2')));
    await tester.tap(find.byKey(const ValueKey('split-plus-i1')));
  },
  'bill': (tester) async {
    await tester.tap(find.text('Все заказы одним счётом'));
  },
  'courier': (tester) async {
    await tester.tap(find.byKey(const ValueKey('courier-pick-c0')));
  },
};

/// Поднимает пустой экран с сиянием и открывает над ним окно [name].
Future<void> pumpGlassWindow(
  WidgetTester tester, {
  required Size size,
  required String name,
}) async {
  late BuildContext root;
  await pumpGlassOrder(
    tester,
    size: size,
    orders: DemoOrders(),
    withTables: true,
    home: (context) {
      root = context;
      return const GlassBackground(
        child: Scaffold(backgroundColor: Colors.transparent),
      );
    },
  );
  glassOrderWindows[name]!(root);
  await tester.pumpAndSettle();
}

/// Заказ стола из двух заходов со своим временем — как чек на макетах
/// `GlassSplit.png`, `GlassMove.png`, `GlassBill.png`.
PosOrder demoRoundsOrder({bool firstPrinted = false, String? note}) {
  Map<String, dynamic> line(
    String id,
    String name,
    int quantity,
    double price,
    int round, {
    bool served = false,
  }) => {
    'id': id,
    'roundNumber': round,
    'itemType': 'DISH',
    'nameSnapshot': name,
    'nameRuSnapshot': name,
    'quantity': quantity,
    'unitPrice': price.toStringAsFixed(2),
    'totalPrice': (price * quantity).toStringAsFixed(2),
    'status': 'COOKING',
    'served': served,
    'billedQuantity': firstPrinted && round == 1 ? quantity : 0,
    'lockedAt': round == 1
        ? '2026-12-25T13:50:00.000Z'
        : '2026-12-25T14:31:00.000Z',
    'createdAt': round == 1
        ? '2026-12-25T13:50:00.000Z'
        : '2026-12-25T14:31:00.000Z',
  };
  return PosOrder.fromJson({
    'id': 'o1',
    'orderNumber': 214,
    'orderType': 'DINE_IN',
    'orderStatus': 'COOKING',
    'tableId': 't-vip-2',
    'table': {'name': 'VIP 2'},
    'items': [
      line('i1', 'Шашлык куриный', 2, 55, 1, served: true),
      line('i2', 'Салат «Цезарь» с курицей', 1, 65, 1, served: true),
      line('i3', 'Лаваш', 2, 5, 1, served: true),
      line('i4', 'Чай зелёный, чайник', 1, 25, 1, served: true),
      line('i5', 'Шашлык из баранины', 1, 95, 2),
      line('i6', 'Люля-кебаб', 1, 60, 2),
      line('i7', 'Овощи на мангале', 1, 35, 2),
    ],
    'subtotal': '400.00',
    'discountTotal': '20.00',
    'taxTotal': '38.00',
    'taxPercent': 10,
    'bookingFee': '100.00',
    'total': '518.00',
    'note': ?note,
    'createdAt': '2026-12-25T13:50:00.000Z',
  });
}

/// Четыре зала; в первом двадцать столов в тех же состояниях, что на макете.
class DemoFloor extends TablesApiService {
  static const _halls = ['Основной', 'Терраса', 'VIP', 'Бильярд'];

  // Стол → состояние первого зала: f свободен, b занят, r бронь.
  static const _main = 'fbbrbfbbfbfbfbfbfrbf';
  static const _seats = [4, 2, 4, 4, 2, 2, 4, 6, 4, 4, 4, 2, 6, 4, 4, 8];

  @override
  Future<List<RestaurantHall>> fetchHalls() async => [
    for (final (i, name) in _halls.indexed)
      RestaurantHall.fromJson({'id': 'h$i', 'branchId': 'b1', 'name': name}),
  ];

  @override
  Future<List<RestaurantTable>> fetchTables({String? hallId}) async => [
    for (var i = 0; i < _main.length; i++)
      RestaurantTable.fromJson({
        'id': 't${i + 1}',
        'hallId': 'h0',
        'name': 'Стол ${i + 1}',
        'seats': i == 19 ? 8 : _seats[i % _seats.length],
        'status': switch (_main[i]) {
          'b' => 'OCCUPIED',
          'r' => 'RESERVED',
          _ => 'FREE',
        },
        'openOrdersCount': _main[i] == 'b' ? 1 : 0,
      }),
    for (final (hall, count, busy) in const [(1, 8, 2), (2, 8, 1), (3, 12, 2)])
      for (var i = 0; i < count; i++)
        RestaurantTable.fromJson({
          'id': 't-$hall-$i',
          'hallId': 'h$hall',
          'name': '${_halls[hall]} ${i + 1}',
          'seats': 4,
          'status': i < busy ? 'OCCUPIED' : 'FREE',
          'openOrdersCount': i < busy ? 1 : 0,
        }),
  ];
}

/// Справочник услуг филиала для окна «Услуги заказа».
class DemoServices extends SettingsApiService {
  @override
  Future<List<ServiceChargeRow>> fetchServiceCharges() async => const [
    ServiceChargeRow(
      id: 's1',
      name: 'Обслуживание',
      chargeType: 'PERCENT',
      amount: 10,
      isAuto: true,
    ),
    ServiceChargeRow(
      id: 's2',
      name: 'VIP-комната',
      chargeType: 'FIXED',
      amount: 50,
    ),
    ServiceChargeRow(
      id: 's3',
      name: 'Пробковый сбор',
      chargeType: 'FIXED',
      amount: 30,
    ),
    ServiceChargeRow(
      id: 's4',
      name: 'Персонал',
      direction: 'DISCOUNT',
      chargeType: 'PERCENT',
      amount: 20,
    ),
  ];
}

/// Заказ и его оплаты для окна просмотра заказа.
class DemoOrderApi extends OrdersApiService {
  DemoOrderApi({this.note});

  /// Комментарий к заказу.
  final String? note;

  @override
  Future<PosOrder> fetchOrder(String orderId) async =>
      demoRoundsOrder(note: note);

  @override
  Future<List<Map<String, dynamic>>> listPayments(String orderId) async => [
    {
      'id': 'p1',
      'type': 'CASH',
      'amount': '200.00',
      'status': 'CAPTURED',
      'createdAt': '2026-12-25T14:40:00.000Z',
    },
  ];
}

/// Зал и столы как их отдал бокс — для случаев, когда зал стола неизвестен.
class DemoLooseFloor extends TablesApiService {
  DemoLooseFloor({required this.halls, required this.tables});

  /// Названия залов; id — `h0`, `h1`…
  final List<String> halls;

  /// Стол: id → id зала.
  final Map<String, String> tables;

  @override
  Future<List<RestaurantHall>> fetchHalls() async => [
    for (final (i, name) in halls.indexed)
      RestaurantHall.fromJson({'id': 'h$i', 'branchId': 'b1', 'name': name}),
  ];

  @override
  Future<List<RestaurantTable>> fetchTables({String? hallId}) async => [
    for (final entry in tables.entries)
      RestaurantTable.fromJson({
        'id': entry.key,
        'hallId': entry.value,
        'name': 'Стол ${entry.key}',
        'seats': 4,
        'status': 'FREE',
        'openOrdersCount': 0,
      }),
  ];
}

/// Открывает «Пересадить» над полом [floor].
Future<void> pumpMoveWindow(
  WidgetTester tester, {
  required Size size,
  required TablesApiService floor,
}) async {
  late BuildContext root;
  await pumpGlassOrder(
    tester,
    size: size,
    orders: DemoOrders(),
    withTables: true,
    home: (context) {
      root = context;
      return const Scaffold();
    },
  );
  final bloc = TablesControlBloc(apiService: floor)
    ..add(const TablesControlFetchAll());
  addTearDown(bloc.close);
  showGlassOrderWindow<void>(
    context: root,
    builder: (_) => BlocProvider<TablesControlBloc>.value(
      value: bloc,
      child: MoveOrderDrawer(order: demoRoundsOrder()),
    ),
  );
  await tester.pumpAndSettle();
}

/// Бокс, который отвечает, когда скажут: между нажатием и ответом кассир
/// успевает нажать что-нибудь ещё.
class SlowOrders extends OrderProvider {
  final answer = Completer<void>();
  String? focused;

  @override
  Future<({String? id, String? tableId})> splitOrder(
    String orderId, {
    required List<({String itemId, int quantity})> lines,
    String? tableId,
  }) async {
    await answer.future;
    return (id: 'split-1', tableId: 't1');
  }

  @override
  Future<void> requestBill(
    String orderId, {
    List<({String itemId, int quantity})>? lines,
  }) => answer.future;

  @override
  void focusOrder({String? orderId, String? tableId, String? orderType}) {
    focused = orderId;
  }
}

/// Залы и столы для выбора «кому» в правиле цены.
final List<TableTimeTile> demoTariffPlaces = [
  for (final hall in const [
    ('h1', 'Основной', 6),
    ('h2', 'VIP', 3),
    ('h3', 'Бильярд', 5),
  ])
    for (var i = 1; i <= hall.$3; i++)
      TableTimeTile(
        tableId: '${hall.$1}-$i',
        tableName: '${hall.$2} $i',
        hallId: hall.$1,
        hallName: hall.$2,
        sellsTime: true,
      ),
];

/// Правила цены: помнит, что сохранили и что убрали.
class DemoTariffs extends TableTimeApiService {
  final List<Map<String, Object?>> saved = [];
  final List<String> deleted = [];

  @override
  Future<TableTariff> saveTariff({
    String? id,
    required String name,
    String? hallId,
    String? tableId,
    required int daysMask,
    required int fromMinute,
    required int toMinute,
    required double pricePerHour,
    required int minMinutes,
    required int roundingMinutes,
    bool? isActive,
  }) async {
    saved.add({
      'id': id,
      'name': name,
      'hallId': hallId,
      'tableId': tableId,
      'daysMask': daysMask,
      'fromMinute': fromMinute,
      'toMinute': toMinute,
      'pricePerHour': pricePerHour,
      'minMinutes': minMinutes,
      'roundingMinutes': roundingMinutes,
    });
    return TableTariff(id: id ?? 'new', name: name);
  }

  @override
  Future<void> deleteTariff(String id) async => deleted.add(id);

  @override
  Future<List<TableTariff>> tariffs() async => const [
    TableTariff(
      id: 'r0',
      name: 'День',
      fromMinute: 10 * 60,
      toMinute: 18 * 60,
      pricePerHour: 40,
    ),
    TableTariff(
      id: 'r1',
      name: 'Вечер',
      hallId: 'h2',
      daysMask: 31,
      fromMinute: 18 * 60,
      toMinute: 1440,
      pricePerHour: 60,
      minMinutes: 30,
      roundingMinutes: 15,
    ),
    TableTariff(
      id: 'r2',
      name: 'Выходные в бильярдной, вечер и ночь',
      hallId: 'h3',
      daysMask: 96,
      pricePerHour: 80,
      minMinutes: 60,
    ),
  ];

  @override
  Future<List<TableTimeTile>> board() async => demoTariffPlaces;
}
