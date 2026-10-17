@Tags(['preview'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:tap_console/utils/colors.dart';

/// The floor of the Orders tab with a card in every state it can be in: the
/// number large on the left in the colour of the status, the rest beside it.
/// A picture because this is a thing to be looked at, not asserted: the test
/// beside it (test/screens/orders_table_grid_test.dart) holds the behaviour.
///
///   Look at it:  flutter test --tags preview --run-skipped
///   Redraw it:   flutter test --tags preview --run-skipped --update-goldens
Future<void> _loadFonts() async {
  final loader = FontLoader('InterDisplay');
  for (final path in const [
    'assets/fonts/inter/InterDisplay-Regular.ttf',
    'assets/fonts/inter/InterDisplay-Medium.ttf',
    'assets/fonts/inter/InterDisplay-SemiBold.ttf',
    'assets/fonts/inter/InterDisplay-Bold.ttf',
  ]) {
    loader.addFont(
      File(path).readAsBytes().then((b) => ByteData.view(b.buffer)),
    );
  }
  await loader.load();

  // The seat, waiter and link glyphs are Material icons, and `flutter test`
  // does not load that font — without it the cards show empty squares.
  for (
    var dir = File(Platform.resolvedExecutable).parent;
    dir.path != dir.parent.path;
    dir = dir.parent
  ) {
    final icons = File('${dir.path}/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final glyphs = FontLoader('MaterialIcons');
      glyphs.addFont(icons.readAsBytes().then((b) => ByteData.view(b.buffer)));
      await glyphs.load();
      break;
    }
  }
}

class _Floor extends TablesControlBloc {
  _Floor(this._state);

  final TablesControlState _state;

  @override
  TablesControlState get state => _state;
}

class _Staff extends StaffControlBloc {
  @override
  StaffControlState get state => const StaffControlState(
    staff: [
      StaffMember(
        id: 'w1',
        phone: '+99365000001',
        username: 'Merdan',
        isActive: true,
        mustChangePin: false,
        roleId: 'r2',
        roleName: 'WAITER',
      ),
      StaffMember(
        id: 'w2',
        phone: '+99365000002',
        username: 'Aýnabat Gurbanmyradowa',
        isActive: true,
        mustChangePin: false,
        roleId: 'r2',
        roleName: 'WAITER',
      ),
    ],
  );
}

TablesControlState _floor() {
  final evening = DateTime(2026, 10, 17, 20);
  return TablesControlState(
    halls: const [
      RestaurantHall(id: 'h1', branchId: 'b1', name: 'Main hall'),
      RestaurantHall(id: 'h2', branchId: 'b1', name: 'Terrace'),
    ],
    tables: [
      // Free.
      const RestaurantTable(id: 't1', hallId: 'h1', name: 'Table 1'),
      // Busy, with the money and the waiter.
      const RestaurantTable(
        id: 't2',
        hallId: 'h1',
        name: 'Table 2',
        openOrdersCount: 1,
        dueTotal: 160,
        assignedWaiterIds: ['w1'],
      ),
      // Busy, with orders nobody has accepted yet.
      const RestaurantTable(
        id: 't3',
        hallId: 'h1',
        name: 'Table 3',
        openOrdersCount: 3,
        pendingOrdersCount: 2,
        dueTotal: 1284.5,
        assignedWaiterIds: ['w2'],
      ),
      // Booked for the evening.
      RestaurantTable(
        id: 't4',
        hallId: 'h1',
        name: 'Table 4',
        maxPeople: 6,
        booking: TableBooking(
          id: 'b1',
          reservedFor: evening,
          durationMinutes: 120,
          guestName: 'Aýna',
          guestsCount: 5,
          seated: false,
        ),
      ),
      // Booked, and the party already sat down.
      RestaurantTable(
        id: 't5',
        hallId: 'h1',
        name: 'Table 5',
        booking: TableBooking(
          id: 'b2',
          reservedFor: evening,
          durationMinutes: 120,
          guestName: 'Aýna',
          guestsCount: 4,
          seated: true,
        ),
      ),
      // Held by hand, with no booking behind it.
      const RestaurantTable(
        id: 't6',
        hallId: 'h1',
        name: 'VIP-3',
        status: TableFloorStatus.reserved,
      ),
      // A banquet: the head table with the two pushed against it.
      const RestaurantTable(
        id: 't7',
        hallId: 'h1',
        name: 'Table 7',
        seats: 12,
        openOrdersCount: 2,
        dueTotal: 2450,
        assignedWaiterIds: ['w1', 'w2'],
        joinedTables: [
          JoinedTable(id: 't8', name: 'Table 8', maxPeople: 4),
          JoinedTable(id: 't9', name: 'Table 9', maxPeople: 4),
        ],
      ),
      const RestaurantTable(id: 't10', hallId: 'h1', name: '128'),
      // A long word over the number.
      const RestaurantTable(
        id: 't11',
        hallId: 'h2',
        name: 'Terrace 12',
        openOrdersCount: 1,
        dueTotal: 48.75,
        assignedWaiterIds: ['w2'],
      ),
      // No number to pull out.
      const RestaurantTable(id: 't12', hallId: 'h2', name: 'Bar'),
      const RestaurantTable(
        id: 't13',
        hallId: 'h2',
        name: 'Table 10A',
        openOrdersCount: 1,
        dueTotal: 12,
      ),
      const RestaurantTable(
        id: 't14',
        hallId: 'h2',
        name: 'Window corner',
        status: TableFloorStatus.reserved,
      ),
    ],
  );
}

Future<void> _drawFloor(
  WidgetTester tester, {
  required String language,
  required Size size,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  LanguageProvider.instance.setLanguage(language);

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
        BlocProvider<TablesControlBloc>(create: (_) => _Floor(_floor())),
        BlocProvider<StaffControlBloc>(create: (_) => _Staff()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: Locale(language),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          backgroundColor: AppColors.backgroundDefault,
          body: OrdersTableGrid(
            onTableSelected: (_, _) {},
            onOrderTypeSelected: (_) {},
            onShowAllOrders: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(_loadFonts);

  // The width the floor gets on the 1280 till with the menu folded.
  testWidgets('table cards, every state', (tester) async {
    await _drawFloor(tester, language: 'en', size: const Size(1180, 640));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('table_cards.png'),
    );
  });

  // The narrowest the till gives it — the tablet with the menu open — in
  // the language with the longest words.
  testWidgets('table cards, narrow, Russian', (tester) async {
    await _drawFloor(tester, language: 'ru', size: const Size(930, 900));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('table_cards_narrow_ru.png'),
    );
  });
}
