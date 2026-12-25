import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/blocs/couriers/couriers_event.dart';
import 'package:tap_console/blocs/couriers/couriers_state.dart';
import 'package:tap_console/blocs/shift/shift_bloc.dart';
import 'package:tap_console/blocs/staff_control/staff_control.dart';
import 'package:tap_console/blocs/tables_control/tables_control.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/providers/reservation_provider.dart';
import 'package:tap_console/screens/orders_control_tab_screen.dart';
import 'package:tap_console/services/sync_api_service.dart';
import 'package:tap_console/theme/app_theme.dart';
import 'package:tap_console/widgets/console_header.dart';

import 'glass_shell.dart';
import 'table_time_fakes.dart' show OpenShift;

// Раздел «Заказы» целиком на подставных данных: зал как на макете GlassHall,
// списки доставки и «с собой», брони, все заказы. Ничего не ходит в сеть.
// Этим пользуются тест раскладки (`test/screens/orders_glass_layout_test.dart`)
// и снимки (`test/preview/orders_glass_preview_test.dart`).

class DemoFloor extends TablesControlBloc {
  DemoFloor(this._state);

  final TablesControlState _state;

  @override
  void add(TablesControlEvent event) {}

  @override
  TablesControlState get state => _state;
}

class DemoStaff extends StaffControlBloc {
  @override
  StaffControlState get state => const StaffControlState(
    staff: [
      StaffMember(
        id: 'w1',
        phone: '+99365000001',
        username: 'Мерген',
        isActive: true,
        mustChangePin: false,
        roleId: 'r2',
        roleName: 'WAITER',
      ),
      StaffMember(
        id: 'w2',
        phone: '+99365000002',
        username: 'Айна',
        isActive: true,
        mustChangePin: false,
        roleId: 'r2',
        roleName: 'WAITER',
      ),
    ],
  );
}

class DemoCouriers extends CouriersBloc {
  DemoCouriers([this._runs]);

  /// Свои доставки вместо макетных — тесту, которому нужны два заказа на
  /// одной стадии.
  final CouriersState? _runs;

  @override
  void add(CouriersEvent event) {}

  // Как на макете доставки: у готовящегося заказа курьера ещё нет, готовый
  // ждёт Доврана, а Керим уже в пути и денег не сдал.
  @override
  CouriersState get state => _runs ?? _mockRuns;

  static const _mockRuns = CouriersState(
    couriers: [demoCourier, _kerim],
    byOrder: {
      'd214': CourierDelivery(orderId: 'd214'),
      'd213': CourierDelivery(orderId: 'd213'),
      'd211': CourierDelivery(orderId: 'd211'),
      'd209': CourierDelivery(
        orderId: 'd209',
        status: DeliveryRunStatus.assigned,
        courier: demoCourier,
      ),
      'd208': CourierDelivery(
        orderId: 'd208',
        status: DeliveryRunStatus.onTheRoad,
        courier: _kerim,
      ),
    },
  );
}

const demoCourier = Courier(
  id: 'c1',
  phone: '+99365700001',
  name: 'Довран',
  vehicle: CourierVehicle.car,
  isActive: true,
  isOnline: true,
  isAvailable: true,
);
const _kerim = Courier(
  id: 'c2',
  phone: '+99365700002',
  name: 'Керим',
  vehicle: CourierVehicle.bike,
  isActive: true,
  isOnline: true,
  isAvailable: false,
);

class DemoAuth extends AuthProvider {
  @override
  AuthUser? get user => const AuthUser(
    id: 'u1',
    phone: '+99365000001',
    username: 'Айна',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [
      AppPermissions.ordersView,
      AppPermissions.ordersCreate,
      AppPermissions.ordersCancel,
      AppPermissions.paymentsCapture,
      AppPermissions.deliveryAssign,
      AppPermissions.shiftsClose,
      AppPermissions.shiftsOpen,
    ],
  );
}

class DemoSync extends SyncApiService {
  @override
  Future<SyncStatus?> fetchStatus() async =>
      const SyncStatus(enabled: true, online: true, pending: 0);
}

/// Список заказов, который показывает то, что у него спросили: вид без
/// стола, стол или всё сразу. Постранично — только «всё».
class DemoOrders extends OrderProvider {
  DemoOrders(this.all);

  final List<PosOrder> all;
  String? _type;
  String? _tableId;
  bool _everything = false;

  /// Что экран искал, по порядку.
  final List<String?> searches = <String?>[];

  @override
  List<PosOrder> get orders => [
    for (final o in all)
      if (_everything ||
          (_type != null && o.orderType == _type) ||
          (_tableId != null && o.tableId == _tableId))
        o,
  ];

  @override
  Map<String, ({int active, int pending})> get tableLessCounts => const {
    'DELIVERY': (active: 7, pending: 2),
    'TAKEAWAY': (active: 2, pending: 0),
    'STAFF': (active: 0, pending: 0),
  };

  @override
  int get totalOrders => _everything ? 128 : orders.length;

  @override
  int get totalPages => _everything ? 16 : 1;

  @override
  bool get hasNextPage => _everything;

  @override
  int get pageLimit => 8;

  @override
  Future<void> fetchOrders() async {}

  @override
  Future<void> loadTableLessCounts() async {}

  @override
  Future<void> showOrderType(String? orderType, {String? status}) async {
    _type = orderType;
    _tableId = null;
    _everything = false;
    notifyListeners();
  }

  @override
  Future<void> showTable(
    String? tableId, {
    bool settledToday = true,
    String? status,
  }) async {
    _type = null;
    _tableId = tableId;
    _everything = tableId == null && !settledToday;
    notifyListeners();
  }

  @override
  Future<void> setStatusFilter(String? status) async {}

  @override
  Future<void> setSearch(String? query) async {
    searches.add(query);
  }

  @override
  Future<void> setDateRange(
    DateTime? from,
    DateTime? to, {
    bool changeStatus = false,
    String? status,
  }) async {}
}

class DemoBookings extends ReservationProvider {
  DemoBookings(this._seed);

  final List<Reservation> _seed;

  @override
  List<Reservation> get reservations => _seed;

  @override
  ReservationCounts get counts => ReservationCounts(
    today: _seed.length,
    pending: _seed.where((r) => r.isUnanswered).length,
  );

  @override
  Future<void> load() async {}

  @override
  Future<void> loadCounts() async {}
}

/// Зал как на макете: «Основной» на двадцать столов и ещё три зала.
TablesControlState demoFloor() {
  const halls = [
    RestaurantHall(id: 'h1', branchId: 'b1', name: 'Основной'),
    RestaurantHall(id: 'h2', branchId: 'b1', name: 'Терраса'),
    RestaurantHall(id: 'h3', branchId: 'b1', name: 'VIP'),
    RestaurantHall(id: 'h4', branchId: 'b1', name: 'Бильярд'),
  ];

  RestaurantTable busy(
    int n,
    double due, {
    String waiter = 'w1',
    int pending = 0,
    int open = 1,
    String hall = 'h1',
  }) => RestaurantTable(
    id: 't$n',
    hallId: hall,
    name: 'Стол $n',
    openOrdersCount: open,
    pendingOrdersCount: pending,
    dueTotal: due,
    assignedWaiterIds: [waiter],
  );
  RestaurantTable free(int n, {int seats = 4, String hall = 'h1'}) =>
      RestaurantTable(
        id: 't$n',
        hallId: hall,
        name: 'Стол $n',
        maxPeople: seats,
      );
  RestaurantTable booked(int n, int hour, int minute, {String hall = 'h1'}) =>
      RestaurantTable(
        id: 't$n',
        hallId: hall,
        name: 'Стол $n',
        maxPeople: 6,
        status: TableFloorStatus.reserved,
        booking: TableBooking(
          id: 'b$n',
          reservedFor: DateTime(2026, 12, 25, hour, minute),
          durationMinutes: 90,
          guestName: 'Довлет',
          guestsCount: 6,
          seated: false,
        ),
      );

  return TablesControlState(
    halls: halls,
    tables: [
      free(1),
      busy(2, 160),
      busy(3, 1284.5, pending: 2, open: 2),
      booked(4, 20, 0),
      busy(5, 418, waiter: 'w2'),
      free(6, seats: 2),
      busy(7, 640.5),
      busy(8, 2450, waiter: 'w2', open: 3),
      free(9),
      const RestaurantTable(
        id: 't10',
        hallId: 'h1',
        name: 'Стол 10',
        openOrdersCount: 1,
        dueTotal: 95,
      ),
      free(11),
      busy(12, 48.75, waiter: 'w2'),
      free(13, seats: 6),
      busy(14, 372),
      free(15),
      busy(16, 810, waiter: 'w2'),
      free(17, seats: 2),
      booked(18, 21, 30),
      const RestaurantTable(
        id: 't19',
        hallId: 'h1',
        name: 'Стол 19',
        openOrdersCount: 1,
        dueTotal: 226.5,
        assignedWaiterIds: ['w1'],
        sellsTime: true,
        timer: TableTimer(
          id: 's19',
          running: true,
          minutes: 37,
          seconds: 2220,
          amount: 30,
        ),
      ),
      free(20, seats: 8),
      for (var n = 21; n <= 28; n++)
        n == 22 || n == 25
            ? busy(n, 134.0 * (n - 20), hall: 'h2')
            : free(n, hall: 'h2'),
      for (var n = 29; n <= 36; n++)
        n == 30
            ? busy(n, 2450, hall: 'h3', waiter: 'w2')
            : n == 33
            ? booked(n, 19, 15, hall: 'h3')
            : free(n, hall: 'h3', seats: 8),
      for (var n = 37; n <= 48; n++)
        RestaurantTable(
          id: 't$n',
          hallId: 'h4',
          name: 'Бильярд ${n - 36}',
          sellsTime: true,
          timeOnly: true,
          pricePerHour: 60,
          timer: n == 38 || n == 41
              ? TableTimer(
                  id: 's$n',
                  running: n == 38,
                  minutes: 75,
                  seconds: 4500,
                  amount: 75,
                )
              : null,
        ),
    ],
  );
}

Map<String, dynamic> _line(String id, String name, int qty, double price) => {
  'id': id,
  'itemType': 'DISH',
  'nameSnapshot': name,
  'nameRuSnapshot': name,
  'quantity': qty,
  'billedQuantity': qty,
  'unitPrice': price.toStringAsFixed(2),
  'totalPrice': (price * qty).toStringAsFixed(2),
  'status': 'SENT',
  'served': false,
  'extras': const [],
};

/// Заказ для списка. [minutesAgo] — сколько он уже висит.
PosOrder demoOrder({
  required String id,
  required int number,
  required String type,
  required String status,
  required double total,
  int minutesAgo = 10,
  String? guest,
  String? phone,
  String? address,
  String? note,
  String? tableId,
  String? tableName,
  bool awaiting = false,
  bool billRequested = false,
  String? cancelledReason,
}) {
  final at = DateTime.now().subtract(Duration(minutes: minutesAgo)).toUtc();
  return PosOrder.fromJson({
    'id': id,
    'orderNumber': number,
    'orderType': type,
    'orderStatus': status,
    'awaitingAcceptance': awaiting,
    'createdAt': at.toIso8601String(),
    'sentAt': status == 'PENDING' ? null : at.toIso8601String(),
    'updatedAt': at.toIso8601String(),
    if (billRequested) 'billRequestedAt': at.toIso8601String(),
    'deliveryAddress': ?address,
    'customerName': ?guest,
    'customerPhone': ?phone,
    'note': ?note,
    'cancelledReason': ?cancelledReason,
    'tableId': ?tableId,
    if (tableName != null) 'table': {'id': tableId, 'name': tableName},
    'total': total.toStringAsFixed(2),
    'subtotal': total.toStringAsFixed(2),
    'amountPaid': '0.00',
    if (type == 'DELIVERY') ...{
      'deliveryFee': '15.00',
      'courierDue': (total - 15).toStringAsFixed(2),
      'courierDueLeft': (total - 15).toStringAsFixed(2),
    },
    'items': [
      _line('$id-1', 'Плов по-ашхабадски', 2, 45),
      _line('$id-2', 'Салат «Ачык-чучук»', 1, 28),
      _line('$id-3', 'Чай зелёный, чайник', 1, 12),
    ],
  });
}

List<PosOrder> demoOrders() => [
  demoOrder(
    id: 'd214',
    number: 214,
    type: 'DELIVERY',
    status: 'PENDING',
    total: 283,
    minutesAgo: 6,
    guest: 'Гость с сайта',
    phone: '+99365123456',
    address: 'Парахат 4, дом 12, кв. 8',
    note: 'Позвонить за десять минут',
  ),
  demoOrder(
    id: 'd213',
    number: 213,
    type: 'DELIVERY',
    status: 'PENDING',
    total: 356,
    minutesAgo: 11,
    guest: 'Огулджан',
    phone: '+99361445566',
    address: 'мкр. Мир 2, дом 5',
  ),
  demoOrder(
    id: 'd211',
    number: 211,
    type: 'DELIVERY',
    status: 'COOKING',
    total: 148,
    minutesAgo: 30,
    guest: 'Сердар',
    phone: '+99362102030',
    address: '10 йыл Абаданчылык 44',
  ),
  demoOrder(
    id: 'd209',
    number: 209,
    type: 'DELIVERY',
    status: 'READY',
    total: 215,
    minutesAgo: 44,
    guest: 'Майса',
    phone: '+99363778899',
    address: 'Гурлушыкчылар 17, офис 3',
  ),
  demoOrder(
    id: 'd208',
    number: 208,
    type: 'DELIVERY',
    status: 'OUT_FOR_DELIVERY',
    total: 132,
    minutesAgo: 62,
    guest: 'Бегенч',
    phone: '+99364001122',
    address: 'Беркарар, башня В, 9 этаж',
  ),
  demoOrder(
    id: 'w201',
    number: 201,
    type: 'TAKEAWAY',
    status: 'PENDING',
    total: 124,
    minutesAgo: 4,
    guest: 'Гость с сайта',
    phone: '+99365405060',
  ),
  demoOrder(
    id: 'w198',
    number: 198,
    type: 'TAKEAWAY',
    status: 'COOKING',
    total: 148,
    minutesAgo: 22,
    guest: 'Сердар',
    phone: '+99362102030',
  ),
  demoOrder(
    id: 'w195',
    number: 195,
    type: 'TAKEAWAY',
    status: 'READY',
    total: 312,
    minutesAgo: 40,
    guest: 'Айгуль',
    phone: '+99363214365',
    billRequested: true,
  ),
  demoOrder(
    id: 'h58',
    number: 58,
    type: 'DINE_IN',
    status: 'COOKING',
    total: 160,
    minutesAgo: 25,
    tableId: 't2',
    tableName: 'Стол 2',
    guest: 'Мяхри',
  ),
  demoOrder(
    id: 'h56',
    number: 56,
    type: 'DINE_IN',
    status: 'SERVED',
    total: 845.5,
    minutesAgo: 72,
    tableId: 't7',
    tableName: 'Стол 7',
    billRequested: true,
  ),
  demoOrder(
    id: 'h53',
    number: 53,
    type: 'DINE_IN',
    status: 'CLOSED',
    total: 1284.5,
    minutesAgo: 150,
    tableId: 't3',
    tableName: 'Стол 3',
  ),
  demoOrder(
    id: 'h52',
    number: 52,
    type: 'DINE_IN',
    status: 'CANCELLED',
    total: 95,
    minutesAgo: 180,
    tableId: 't9',
    tableName: 'Стол 9',
    cancelledReason: 'Передумал',
  ),
  demoOrder(
    id: 's51',
    number: 51,
    type: 'STAFF',
    status: 'CLOSED',
    total: 45,
    minutesAgo: 260,
    guest: 'Мерген',
  ),
];

List<Reservation> demoBookings() {
  Reservation r(
    String id,
    String name,
    String phone,
    int hour,
    int minute,
    int guests,
    String status, {
    String? tableId,
    String? tableName,
    String? notes,
    Preorder? preorder,
  }) => Reservation(
    id: id,
    preorder: preorder,
    customerName: name,
    customerPhone: phone,
    guestsCount: guests,
    reservedFor: DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
      hour,
      minute,
    ),
    status: status,
    tableId: tableId,
    tableName: tableName,
    notes: notes,
  );

  return [
    r(
      'b1',
      'Гульшат',
      '+993 63 55-66-77',
      20,
      30,
      8,
      'PENDING',
      notes: 'День рождения',
    ),
    r(
      'b2',
      'Довлет',
      '+993 61 10-20-30',
      20,
      0,
      6,
      'CONFIRMED',
      tableId: 't4',
      tableName: 'Стол 4',
      notes: 'У окна',
    ),
    r(
      'b3',
      'Сердар',
      '+993 62 77-00-11',
      21,
      30,
      4,
      'CONFIRMED',
      tableId: 't18',
      tableName: 'Стол 18',
      // Еда уже на кухне: править предзаказ поздно, состав — только
      // посмотреть («Изменить» → «Предзаказ»).
      preorder: Preorder(
        id: 'p31',
        orderNumber: 31,
        status: 'COOKING',
        total: 191,
        sentAt: DateTime(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day,
          20,
          45,
        ),
        items: const [
          PreorderLine(
            id: 'p31-1',
            name: 'Плов по-ашхабадски',
            quantity: 2,
            total: 90,
          ),
          PreorderLine(
            id: 'p31-2',
            name: 'Шашлык из баранины',
            quantity: 1,
            total: 73,
            note: 'Прожарка средняя, без лука',
          ),
          PreorderLine(
            id: 'p31-3',
            name: 'Салат «Ачык-чучук»',
            quantity: 1,
            total: 28,
          ),
        ],
      ),
    ),
    r(
      'b4',
      'Мая',
      '+993 64 31-41-51',
      22,
      0,
      3,
      'PENDING',
      tableId: 't33',
      tableName: 'Стол 33',
    ),
  ];
}

/// Только смотрит: заказы создавать не может.
class DemoViewer extends AuthProvider {
  @override
  AuthUser? get user => const AuthUser(
    id: 'u2',
    phone: '+99365000002',
    username: 'Гость',
    roleId: 'r3',
    roleName: 'VIEWER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [AppPermissions.ordersView],
  );
}

/// Что экран попросил снаружи: какой заказ начать и за каким столом.
class OrdersDemoAsked {
  final List<String> types = <String>[];
  final List<RestaurantTable> tables = <RestaurantTable>[];
  final List<RestaurantTable> bills = <RestaurantTable>[];
}

/// Экран «Заказы» внутри оболочки кассы, на подставных данных.
Widget ordersDemoApp({
  TablesControlState? floor,
  List<PosOrder>? orders,
  OrdersDemoAsked? asked,
  bool mayCreate = true,
  DemoOrders? provider,
  CouriersState? runs,
  // Боевая правая часть верхней полосы — с кнопкой языка и часами; подменена
  // только сеть.
  bool liveTopBar = false,
  bool sidebarExpanded = false,
  String lang = 'ru',
}) {
  LanguageProvider.instance.setLanguage(lang);
  // Провайдеры — над приложением, как в кассе: шторки и диалоги открываются
  // в корневом навигаторе и должны видеть те же блоки, что и экран.
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<LanguageProvider>.value(
        value: LanguageProvider.instance,
      ),
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => mayCreate ? DemoAuth() : DemoViewer(),
      ),
      ChangeNotifierProvider<OrderProvider>(
        create: (_) => provider ?? DemoOrders(orders ?? demoOrders()),
      ),
      ChangeNotifierProvider<ReservationProvider>(
        create: (_) => DemoBookings(demoBookings()),
      ),
      BlocProvider<TablesControlBloc>(
        create: (_) => DemoFloor(floor ?? demoFloor()),
      ),
      BlocProvider<StaffControlBloc>(create: (_) => DemoStaff()),
      BlocProvider<CouriersBloc>(create: (_) => DemoCouriers(runs)),
      BlocProvider<ShiftBloc>(create: (_) => OpenShift()),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: LanguageProvider.instance.flutterLocale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: GlassShellDemo(
        selected: DashboardTab.orders,
        ordersBadge: 2,
        showHeader: false,
        expanded: sidebarExpanded,
        body: OrdersControlTabScreen(
          onNewOrder: (type) => asked?.types.add(type),
          onNewTableOrder: (table) => asked?.tables.add(table),
          onNewTableBill: (table) => asked?.bills.add(table),
          syncApi: DemoSync(),
          topBarActions: liveTopBar
              ? null
              : [
                  ConsoleStatusActions(
                    showLanguage: false,
                    syncApi: DemoSync(),
                  ),
                ],
        ),
      ),
    ),
  );
}

/// Нажать плитку правой колонки: `floor`, `delivery`, `takeaway`, `staff`,
/// `bookings`, `all`.
Future<void> openOrdersSection(WidgetTester tester, String section) async {
  await tester.tap(find.byKey(ValueKey('orders-section-$section')));
  await tester.pump();
  await tester.pump();
}
