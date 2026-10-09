import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/reservation.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/reservation_provider.dart';
import 'package:tap_console/widgets/reservations_drawer.dart';

/// The buttons on a booking. Three of them said the wrong thing: assigning a
/// table and moving it to another read the same, and a guest could be seated
/// at a booking nobody had answered — which took the table and started the
/// kitchen while "confirm" was still on offer.
class _Bookings extends ReservationProvider {
  _Bookings(this.rows);

  final List<Reservation> rows;

  @override
  List<Reservation> get reservations => rows;

  @override
  Future<void> load() async {}

  @override
  Future<void> loadCounts() async {}
}

Reservation _booking({String status = 'CONFIRMED', String? tableId}) =>
    Reservation.fromJson({
      'id': 'b1',
      'customerNameSnapshot': 'Aman',
      'customerPhoneSnapshot': '+99365000000',
      'guestsCount': 4,
      'reservedFor': DateTime.now()
          .add(const Duration(hours: 3))
          .toIso8601String(),
      'status': status,
      'tableId': tableId,
      'table': tableId == null ? null : {'name': 'Стол 5'},
    });

Future<void> _pump(WidgetTester tester, Reservation booking) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<ReservationProvider>(
          create: (_) => _Bookings([booking]),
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
        home: const Scaffold(body: ReservationsDrawer()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a booking with no table is offered one', (tester) async {
    await _pump(tester, _booking(tableId: null));

    expect(find.text('Назначить стол'), findsOneWidget);
    expect(find.text('Поменять стол'), findsNothing);
  });

  testWidgets('a booking that has one is offered a different table', (
    tester,
  ) async {
    await _pump(tester, _booking(tableId: 't5'));

    expect(find.text('Поменять стол'), findsOneWidget);
    expect(find.text('Назначить стол'), findsNothing);
  });

  testWidgets('seating waits for the booking to be answered', (tester) async {
    await _pump(tester, _booking(status: 'PENDING', tableId: 't5'));

    expect(find.text('Подтвердить'), findsOneWidget);
    expect(find.text('Посадить'), findsNothing);
  });

  testWidgets('and is offered once it is confirmed', (tester) async {
    await _pump(tester, _booking(status: 'CONFIRMED', tableId: 't5'));

    expect(find.text('Посадить'), findsOneWidget);
    expect(find.text('Подтвердить'), findsNothing);
  });

  testWidgets('a confirmed booking with nowhere to sit cannot be seated', (
    tester,
  ) async {
    await _pump(tester, _booking(status: 'CONFIRMED', tableId: null));

    expect(find.text('Посадить'), findsNothing);
  });
}
