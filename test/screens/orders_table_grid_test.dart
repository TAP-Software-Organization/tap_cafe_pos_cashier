import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/staff_control/staff_control.dart';
import 'package:tap_console/blocs/tables_control/tables_control.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/providers/reservation_provider.dart';
import 'package:tap_console/screens/orders_table_grid.dart';

/// The floor as the grid was handed it. No events are ever added, so the
/// bloc never leaves this state and never reaches for a service.
class _SeededTables extends TablesControlBloc {
  _SeededTables(this._seed);

  final TablesControlState _seed;

  @override
  TablesControlState get state => _seed;
}

TablesControlState _floor() {
  const hall = RestaurantHall(id: 'h1', branchId: 'b1', name: 'Главный зал');
  return const TablesControlState(
    halls: [hall],
    tables: [
      RestaurantTable(id: 't1', hallId: 'h1', name: '1'),
      RestaurantTable(id: 't2', hallId: 'h1', name: '2', openOrdersCount: 1),
      RestaurantTable(
        id: 't3',
        hallId: 'h1',
        name: '3',
        status: TableFloorStatus.reserved,
      ),
    ],
  );
}

Future<int> pump(
  WidgetTester tester, {
  Size size = const Size(1280, 900),
}) async {
  var opened = 0;

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  LanguageProvider.instance.setLanguage('ru');

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<OrderProvider>(create: (_) => OrderProvider()),
        ChangeNotifierProvider<ReservationProvider>(
          create: (_) => ReservationProvider(),
        ),
        BlocProvider<TablesControlBloc>(create: (_) => _SeededTables(_floor())),
        BlocProvider<StaffControlBloc>(create: (_) => StaffControlBloc()),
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
          body: OrdersTableGrid(
            onTableSelected: (_, _) {},
            onOrderTypeSelected: (_) {},
            onShowAllOrders: () => opened++,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return opened;
}

void main() {
  /// The floor answers "what is on table 4". It cannot answer "where is that
  /// order" when nobody remembers which table it was on — and every order
  /// the branch has was reachable only one table at a time.
  testWidgets('offers a way off the floor plan, into every order at once', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Все заказы'), findsOneWidget);
  });

  testWidgets('pressing it asks the screen for the whole list', (tester) async {
    var opened = 0;
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    LanguageProvider.instance.setLanguage('ru');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<LanguageProvider>.value(
            value: LanguageProvider.instance,
          ),
          ChangeNotifierProvider<OrderProvider>(create: (_) => OrderProvider()),
          ChangeNotifierProvider<ReservationProvider>(
            create: (_) => ReservationProvider(),
          ),
          BlocProvider<TablesControlBloc>(
            create: (_) => _SeededTables(_floor()),
          ),
          BlocProvider<StaffControlBloc>(create: (_) => StaffControlBloc()),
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
            body: OrdersTableGrid(
              onTableSelected: (_, _) {},
              onOrderTypeSelected: (_) {},
              onShowAllOrders: () => opened++,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Все заказы'));
    await tester.pump();

    expect(opened, 1);
  });

  /// The bar already carried a three-way filter, a count and a search box,
  /// and a card carried a figure and a label. Both are the kind of thing
  /// that fits on the machine it was written on and is clipped on the till.
  testWidgets('the floor fits the width the till actually gives it', (
    tester,
  ) async {
    // The console at its narrowest: the 1138-wide tablet, menu expanded.
    await pump(tester, size: const Size(930, 900));
    await tester.pump();

    expect(find.text('Все заказы'), findsOneWidget);
    expect(
      tester.takeException(),
      isNull,
      reason: 'экран заказов переполнился по ширине',
    );
  });

  testWidgets('says which table is booked, in words and not only in colour', (
    tester,
  ) async {
    // A booked table used to be drawn exactly like a free one — the card
    // read isBusy and nothing else, so the one fact a host needs before
    // seating anybody was the one it did not show.
    await pump(tester);

    expect(find.text('Забронирован'), findsOneWidget);
    expect(find.text('Свободен'), findsOneWidget);
  });
}
