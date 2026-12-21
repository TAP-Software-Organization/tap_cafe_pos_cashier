import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/models/paginated_orders.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/models/table_time.dart';
import 'package:tap_console/providers/providers.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/services/table_time_api_service.dart';

/// Вечер в бильярдной, каким его отдаёт бокс 1.1.43: за третьим столом едят,
/// на VIP 1 играют на тот же счёт №12, один гость уже ушёл.
Map<String, dynamic> orderGamesJson() => {
  'orderId': 'o12',
  'running': true,
  'games': [
    {
      'id': 's1',
      'tableId': 'vip1',
      'tableName': 'VIP 1',
      'status': 'RUNNING',
      'startedAt': '2026-12-15T13:00:00.000Z',
      'endedAt': null,
      'minutes': 90,
      'seconds': 5400,
      'amount': '90.00',
      'minutesBilled': 90,
      'rounds': [
        {
          'name': 'Мурат',
          'payers': ['Мурат'],
          'minutes': 40,
          'amount': '40.00',
        },
        {
          'name': null,
          'payers': ['Мурат', 'Айдар'],
          'minutes': 20,
          'amount': '20.00',
        },
      ],
      'payers': [
        {
          'name': null,
          'minutes': 30,
          'amount': '30.00',
          'settled': '0.00',
          'due': '30.00',
        },
        {
          'name': 'Мурат',
          'minutes': 50,
          'amount': '50.00',
          'settled': '0.00',
          'due': '50.00',
        },
        {
          'name': 'Айдар',
          'minutes': 10,
          'amount': '10.00',
          'settled': '0.00',
          'due': '10.00',
        },
      ],
    },
  ],
  'settled': [
    {
      'orderId': 'o5',
      'orderNumber': 5,
      'name': 'Гость 1',
      'amount': '30.00',
      'paid': false,
    },
  ],
  'timeTotal': '90.00',
  'settledTotal': '30.00',
  'timeDue': '60.00',
};

/// То же без партий: рассчитывают поровну.
Map<String, dynamic> plainGamesJson() {
  final json = orderGamesJson();
  final game = (json['games'] as List).first as Map<String, dynamic>;
  game['rounds'] = <dynamic>[];
  game['payers'] = [
    {'name': null, 'minutes': 90, 'amount': '90.00', 'due': '90.00'},
  ];
  return json;
}

Map<String, dynamic> _item(String id, String name, int qty, String price) => {
  'id': id,
  'itemType': 'DISH',
  'nameSnapshot': name,
  'quantity': qty,
  'unitPrice': price,
  'totalPrice': price,
  'status': 'SERVED',
  'served': true,
  'lockedAt': '2026-12-15T13:00:00.000Z',
  'roundNumber': 1,
};

PosOrder billOf(
  String id,
  int number, {
  String tableId = 't3',
  String tableName = 'Стол 3',
  String total = '85.00',
  bool asked = false,
  String? splitFrom,
}) => PosOrder.fromJson({
  'id': id,
  'orderNumber': number,
  'orderType': 'DINE_IN',
  'orderStatus': 'SERVED',
  'tableId': tableId,
  'table': {'name': tableName},
  'splitFromOrderId': splitFrom,
  if (asked) 'billRequestedAt': '2026-12-15T14:00:00.000Z',
  'subtotal': total,
  'total': total,
  'createdAt': '2026-12-15T13:00:00.000Z',
  'items': [
    _item('i1', 'Чай зелёный', 2, '15.00'),
    _item('i2', 'Шашлык', 1, '55.00'),
  ],
});

class FakeTableTime extends TableTimeApiService {
  FakeTableTime({
    Map<String, dynamic>? games,
    this.tiles = const [],
    this.startRefusal,
    this.tooOld = false,
  }) : games = games ?? orderGamesJson();

  Map<String, dynamic> games;
  List<TableTimeTile> tiles;

  /// Отказ старта, пока не попросили отдельный счёт.
  final String? startRefusal;
  final bool tooOld;
  final List<String> calls = [];

  static DioException _refuse(int code, Object body) {
    final request = RequestOptions(path: '/');
    return DioException(
      requestOptions: request,
      response: Response(requestOptions: request, statusCode: code, data: body),
    );
  }

  @override
  Future<List<TableTimeTile>> board() async => tiles;

  @override
  Future<OrderGames> orderGames(String orderId) async {
    if (tooOld) {
      throw _refuse(404, {'message': 'Cannot GET /table-time/orders/$orderId'});
    }
    return OrderGames.fromJson(games);
  }

  @override
  Future<TableSessionView> start({
    required String tableId,
    int? prepaidMinutes,
    int? startedMinutesAgo,
    int? guestsCount,
    bool overrideBookingHold = false,
    String? note,
    String? orderId,
    bool newBill = false,
  }) async {
    calls.add(
      'start $tableId order=$orderId newBill=$newBill'
      '${startedMinutesAgo != null ? ' ago=$startedMinutesAgo' : ''}',
    );
    if (startRefusal != null && !newBill) {
      throw _refuse(409, {'message': startRefusal});
    }
    return TableSessionView(
      id: 's9',
      status: 'RUNNING',
      startedAt: DateTime.now(),
      resumedAt: DateTime.now(),
    );
  }

  @override
  Future<TableSessionView> stop(String id) async {
    calls.add('stop $id');
    return TableSessionView(
      id: id,
      status: 'CLOSED',
      startedAt: DateTime.now(),
      resumedAt: DateTime.now(),
    );
  }

  @override
  Future<OrderGames> moveToBill(String id, String? orderId) async {
    calls.add('move $id order=$orderId');
    return OrderGames.fromJson(games);
  }

  @override
  Future<SettlePreview> settlePreview(
    String orderId, {
    int? parts,
    String? payer,
    int leaving = 1,
    int bills = 1,
  }) async {
    final each = payer != null ? 50.0 : 60 / parts!;
    return SettlePreview(
      timeTotal: 90,
      settledTotal: 30,
      remaining: 60,
      share: each * leaving,
      each: each,
    );
  }

  @override
  Future<({String? id, String? tableId})> settle(
    String orderId, {
    int? parts,
    String? payer,
    int leaving = 1,
    int bills = 1,
    List<({String itemId, int quantity})> lines = const [],
  }) async {
    calls.add(
      'settle parts=$parts payer=$payer leaving=$leaving bills=$bills '
      'lines=$lines',
    );
    return (id: 'o6', tableId: 't3');
  }

  @override
  Future<OrderGames> round(String sessionId, List<String> payers) async {
    calls.add('round ${payers.join('+')}');
    return OrderGames.fromJson(games);
  }

  @override
  Future<OrderGames> undoRound(String sessionId) async {
    calls.add('undo');
    return OrderGames.fromJson(games);
  }
}

class FakeOrdersApi implements OrdersApiService {
  FakeOrdersApi({this.bills = const [], this.delay});

  /// Бокс отвечает не мгновенно: за это время кассир успевает нажать ещё раз.
  final Duration? delay;

  final List<PosOrder> bills;
  final List<String> calls = [];
  final List<Map<String, dynamic>> created = [];

  @override
  Future<PaginatedOrders> fetchOrders({
    int page = 1,
    int limit = 25,
    String? status,
    String? tableId,
    String? search,
    String? orderType,
    DateTime? dateFrom,
    DateTime? dateTo,
    bool settledToday = false,
  }) async {
    final found = [
      for (final bill in bills)
        if (tableId == null || bill.tableId == tableId) bill,
    ];
    return PaginatedOrders(
      items: found,
      total: found.length,
      page: 1,
      limit: limit,
      totalPages: 1,
    );
  }

  @override
  Future<PosOrder> fetchOrder(String orderId) async => billOf(orderId, 12);

  @override
  Future<void> addItems({
    required String orderId,
    required List<Map<String, dynamic>> items,
  }) async => calls.add('batch $orderId ${items.length}');

  @override
  Future<Map<String, dynamic>> createOrder(Map<String, dynamic> body) async {
    created.add(body);
    if (delay != null) await Future<void>.delayed(delay!);
    return {'id': 'o9', 'orderNumber': 9};
  }

  @override
  Future<Map<String, dynamic>> quote(Map<String, dynamic> body) async => {
    'subtotal': '28.00',
    'total': '28.00',
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Кассир бильярдной: пробивает, берёт деньги, продаёт время.
class BilliardCashier extends AuthProvider {
  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000001',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: const [
      AppPermissions.ordersView,
      AppPermissions.ordersCreate,
      AppPermissions.paymentsCapture,
      AppPermissions.ordersTableTime,
    ],
  );
}

/// Заказы, которые уже на экране: в сеть не ходят.
class SeededOrders extends OrderProvider {
  SeededOrders([this.seeded = const []]);

  final List<PosOrder> seeded;

  @override
  List<PosOrder> get orders => seeded;

  @override
  Future<void> fetchOrders() async {}

  @override
  Future<void> showTable(
    String? tableId, {
    bool settledToday = true,
    String? status,
  }) async {}

  @override
  Future<void> loadTableLessCounts() async {}
}

class SeededFloor extends TablesControlBloc {
  SeededFloor(this._tables);

  final List<RestaurantTable> _tables;

  @override
  void add(TablesControlEvent event) {}

  @override
  TablesControlState get state => TablesControlState(
    halls: const [RestaurantHall(id: 'h1', branchId: 'b1', name: 'Зал')],
    tables: _tables,
  );
}

class OpenShift extends ShiftBloc {
  @override
  bool get isClosed => false;

  @override
  ShiftState get state => ShiftState(
    currentShift: Shift(
      id: 's1',
      branchId: 'b1',
      openedBy: 'u1',
      openedAt: DateTime(2026, 12, 15, 9),
      openingCash: 0,
      status: 'OPEN',
    ),
  );
}

Widget tableTimeApp(
  Widget child, {
  OrderProvider? orders,
  CartBloc? cart,
  List<RestaurantTable> tables = const [],
}) {
  LanguageProvider.instance.setLanguage('ru');
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<LanguageProvider>.value(
        value: LanguageProvider.instance,
      ),
      ChangeNotifierProvider<AuthProvider>(create: (_) => BilliardCashier()),
      ChangeNotifierProvider<OrderProvider>.value(
        value: orders ?? SeededOrders(),
      ),
      ChangeNotifierProvider<ReservationProvider>(
        create: (_) => ReservationProvider(),
      ),
      BlocProvider<TablesControlBloc>(create: (_) => SeededFloor(tables)),
      BlocProvider<ShiftBloc>(create: (_) => OpenShift()),
      BlocProvider<StaffControlBloc>(create: (_) => StaffControlBloc()),
      BlocProvider<CouriersBloc>(create: (_) => CouriersBloc()),
      if (cart != null) BlocProvider<CartBloc>.value(value: cart),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ru'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(fontFamily: 'InterDisplay'),
      home: Scaffold(body: child),
    ),
  );
}
