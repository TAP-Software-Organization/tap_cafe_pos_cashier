import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/services/delivery_regions_service.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/join_tables_drawer.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/move_order_drawer.dart';

/// Moving an order and joining tables both offer "free" tables. Free is what
/// the floor shows — [RestaurantTable.floorStatus] — not merely "no bill":
/// a party seated from a booking is at its table before any order, and a
/// booked table is being kept for guests on their way.

/// A floor held still, so the drawers are asked about known tables.
class _Floor extends TablesControlBloc {
  _Floor(this._state);

  final TablesControlState _state;

  @override
  TablesControlState get state => _state;
}

TableBooking _booking({required bool seated}) => TableBooking(
  id: seated ? 'b-seated' : 'b-held',
  reservedFor: DateTime(2026, 10, 17, 20),
  durationMinutes: 90,
  guestName: 'Aýna',
  guestsCount: 4,
  seated: seated,
);

/// The table the drawer is opened from, and around it one table in each
/// state a cashier could be offered.
List<RestaurantTable> _tables() => [
  const RestaurantTable(
    id: 'head',
    hallId: 'h1',
    name: 'Стол 1',
    openOrdersCount: 1,
  ),
  const RestaurantTable(id: 'free', hallId: 'h1', name: 'Стол 2'),
  RestaurantTable(
    id: 'seated',
    hallId: 'h1',
    name: 'Стол 3',
    booking: _booking(seated: true),
  ),
  RestaurantTable(
    id: 'booked',
    hallId: 'h1',
    name: 'Стол 4',
    booking: _booking(seated: false),
  ),
  const RestaurantTable(
    id: 'held',
    hallId: 'h1',
    name: 'Стол 5',
    status: TableFloorStatus.reserved,
  ),
  const RestaurantTable(
    id: 'billed',
    hallId: 'h1',
    name: 'Стол 6',
    openOrdersCount: 1,
  ),
];

/// Записывает, во что перевели заказ.
class _MovedOrders extends OrderProvider {
  final List<(String, String?, int?)> moved = [];

  @override
  Future<void> changeOrderType({
    required String orderId,
    required String orderType,
    String? deliveryAddress,
    int? deliveryRegionId,
  }) async => moved.add((orderType, deliveryAddress, deliveryRegionId));
}

class _FakeRegions extends DeliveryRegionsService {
  @override
  List<DeliveryRegion> get regions => const [
    DeliveryRegion(id: 7, name: 'Нур, школа 6', fee: 25.5),
  ];

  @override
  Future<List<DeliveryRegion>> load() async => regions;
}

/// Opens the drawer the way the till does, through its `show…` function.
Future<void> _open(
  WidgetTester tester,
  Future<void> Function(BuildContext context) show, {
  OrderProvider? orders,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<OrderProvider>(
          create: (_) => orders ?? OrderProvider(),
        ),
        BlocProvider<TablesControlBloc>(
          create: (_) => _Floor(
            TablesControlState(
              halls: const [
                RestaurantHall(id: 'h1', branchId: 'b1', name: 'Главный зал'),
              ],
              tables: _tables(),
            ),
          ),
        ),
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
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => show(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'an order moves to a free or a busy table, never to one kept for a booking',
    (tester) async {
      // 8 дек 2026: за занятый стол заказ встаёт отделённым счётом, так что
      // занятый — тоже место. Забронированный и придержанный — нет.
      await _open(
        tester,
        (context) => showMoveOrderDrawer(
          context,
          order: const PosOrder(
            id: 'o1',
            orderNumber: 7,
            orderType: 'DINE_IN',
            orderStatus: 'OPEN',
            total: 12,
            items: [],
            tableId: 'head',
            tableName: 'Стол 1',
          ),
        ),
      );

      // Столы — плитками с номером; выбрать можно только живую плитку.
      // Бронь и придержанный стол на виду, но не нажимаются.
      Finder tile(String id) => find.byKey(ValueKey('move-table-$id'));
      bool offered(String id) =>
          tester.widget<GlassSurface>(tile(id)).onTap != null;

      expect(tile('head'), findsNothing, reason: 'свой стол');
      expect(offered('free'), isTrue, reason: 'свободный стол');
      expect(offered('seated'), isTrue, reason: 'за бронью сели');
      expect(offered('booked'), isFalse, reason: 'бронь ждёт гостей');
      expect(offered('held'), isFalse, reason: 'стол придержан');
      expect(offered('billed'), isTrue, reason: 'занят — отдельным счётом');
      // Касание брони ничего не выбирает: пересаживать некуда.
      await tester.tap(tile('booked'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<GlassPrimaryButton>(find.byType(GlassPrimaryButton))
            .onPressed,
        isNull,
      );
      // И без стола: «С собой», «Доставка», «Персонал».
      expect(find.text('С собой'), findsOneWidget);
      expect(find.text('Доставка'), findsOneWidget);
      expect(find.text('Персонал'), findsOneWidget);
    },
  );

  test('a table-less order is offered every table and the other two kinds', () {
    const order = PosOrder(
      id: 'o2',
      orderNumber: 8,
      orderType: 'STAFF',
      orderStatus: 'OPEN',
      total: 5,
      items: [],
    );
    final t = moveTargetsFor(order, _tables());
    expect(t.tables.map((x) => x.id), ['head', 'free', 'seated', 'billed']);
    expect(t.kinds, [OrderType.takeaway, OrderType.delivery]);
  });

  PosOrder takeaway(
    String id,
    int n, {
    String status = 'OPEN',
    String type = 'TAKEAWAY',
  }) => PosOrder(
    id: id,
    orderNumber: n,
    orderType: type,
    orderStatus: status,
    total: 10,
    items: const [],
  );

  test('a takeaway merges only into another live takeaway', () {
    // 8 дек 2026: «С собой» в «С собой», доставка в доставку.
    final me = takeaway('me', 3);
    final targets = mergeTargetsFor(me, [
      me,
      takeaway('live', 4),
      takeaway('cooking', 5, status: 'COOKING'),
      takeaway('closed', 6, status: 'CLOSED'),
      takeaway('cancelled', 7, status: 'CANCELLED'),
      takeaway('pending', 8, status: 'PENDING'),
      takeaway('delivery', 9, type: 'DELIVERY'),
    ]);
    expect(targets.map((o) => o.id), ['live', 'cooking']);
  });

  test('a table order is not merged — it moves to a table', () {
    const atTable = PosOrder(
      id: 't',
      orderNumber: 1,
      orderType: 'DINE_IN',
      orderStatus: 'OPEN',
      total: 1,
      items: [],
      tableId: 'head',
    );
    expect(
      mergeTargetsFor(atTable, [takeaway('x', 2, type: 'DINE_IN')]),
      isEmpty,
    );
  });

  testWidgets('the drawer of a takeaway lists open takeaways to merge into', (
    tester,
  ) async {
    await _open(
      tester,
      (context) => showMoveOrderDrawer(
        context,
        order: takeaway('me', 3),
        loadMergeTargets: (type) async {
          expect(type, 'TAKEAWAY');
          return [
            takeaway('me', 3),
            takeaway('other', 12),
            takeaway('done', 13, status: 'CLOSED'),
          ];
        },
      ),
    );

    expect(find.text('В другой заказ'), findsOneWidget);
    expect(find.byKey(const ValueKey('merge-into-other')), findsOneWidget);
    expect(find.byKey(const ValueKey('merge-into-done')), findsNothing);
    expect(find.byKey(const ValueKey('merge-into-me')), findsNothing);
  });

  testWidgets('no other open order of that kind says so', (tester) async {
    await _open(
      tester,
      (context) => showMoveOrderDrawer(
        context,
        order: takeaway('me', 3, type: 'DELIVERY'),
        loadMergeTargets: (_) async => const [],
      ),
    );

    expect(find.text('Других открытых заказов этого вида нет'), findsOneWidget);
  });

  testWidgets(
    'any table of the hall joins a party — busy and booked too (11 Dec 2026)',
    (tester) async {
      await _open(
        tester,
        (context) => showJoinTablesDrawer(context, table: _tables().first),
      );

      // Расул, 11 дек 2026: «объединение столов, если даже стол занят или
      // забронирован». Счёт занятого стола переезжает отдельным.
      for (final name in ['Стол 2', 'Стол 3', 'Стол 4', 'Стол 5', 'Стол 6']) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      // Столы — плитками, как в окне «Пересадить» на макете; у каждого своя.
      expect(
        find.byWidgetPredicate((w) {
          final key = w.key;
          return key is ValueKey<String> && key.value.startsWith('join-table-');
        }),
        findsNWidgets(5),
      );
      // Пока ничего не выбрано, соединять нечего.
      expect(
        tester
            .widget<GlassPrimaryButton>(
              find.byKey(const ValueKey('join-apply')),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Стол 3'));
      await tester.pump();
      expect(
        tester
            .widget<GlassPrimaryButton>(
              find.byKey(const ValueKey('join-apply')),
            )
            .onPressed,
        isNotNull,
      );
    },
  );

  testWidgets('заказ, ставший доставкой, сразу получает район', (tester) async {
    DeliveryRegionsService.instance = _FakeRegions();
    addTearDown(
      () => DeliveryRegionsService.instance = DeliveryRegionsService(),
    );
    final orders = _MovedOrders();
    await _open(
      tester,
      (context) => showMoveOrderDrawer(
        context,
        order: const PosOrder(
          id: 'o1',
          orderNumber: 7,
          orderType: 'TAKEAWAY',
          orderStatus: 'OPEN',
          total: 12,
          items: [],
          customerPhone: '+99365112233',
          deliveryAddress: 'Мир 3',
        ),
        loadMergeTargets: (_) async => const [],
      ),
      orders: orders,
    );
    expect(find.byKey(const ValueKey('delivery-region')), findsNothing);

    await tester.tap(find.text('Доставка'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('delivery-region')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('region-7')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Пересадить').last);
    await tester.pumpAndSettle();

    expect(orders.moved, [('DELIVERY', 'Мир 3', 7)]);
  });
}
