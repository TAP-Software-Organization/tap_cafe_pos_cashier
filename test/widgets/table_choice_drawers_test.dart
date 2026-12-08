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
import 'package:tap_console/widgets/join_tables_drawer.dart';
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

/// Opens the drawer the way the till does, through its `show…` function.
Future<void> _open(
  WidgetTester tester,
  Future<void> Function(BuildContext context) show,
) async {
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
        ChangeNotifierProvider<OrderProvider>(create: (_) => OrderProvider()),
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

void _expectOnlyTheFreeTableOffered() {
  expect(find.text('Стол 2'), findsOneWidget, reason: 'свободный стол');
  expect(find.text('Стол 3'), findsNothing, reason: 'за бронью уже сели');
  expect(find.text('Стол 4'), findsNothing, reason: 'бронь ждёт гостей');
  expect(find.text('Стол 5'), findsNothing, reason: 'стол придержан вручную');
  expect(find.text('Стол 6'), findsNothing, reason: 'на столе свой счёт');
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

      expect(find.text('Стол 1'), findsNothing, reason: 'свой стол');
      expect(find.text('Стол 2'), findsOneWidget, reason: 'свободный стол');
      expect(find.text('Стол 3'), findsOneWidget, reason: 'за бронью сели');
      expect(find.text('Стол 4'), findsNothing, reason: 'бронь ждёт гостей');
      expect(find.text('Стол 5'), findsNothing, reason: 'стол придержан');
      expect(find.text('Стол 6'), findsOneWidget, reason: 'занят — отдельным счётом');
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

  testWidgets('only a table the floor shows free joins a party', (
    tester,
  ) async {
    await _open(
      tester,
      (context) => showJoinTablesDrawer(context, table: _tables().first),
    );

    _expectOnlyTheFreeTableOffered();
    expect(find.byType(CheckboxListTile), findsOneWidget);
  });
}
