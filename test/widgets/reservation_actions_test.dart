import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/reservation.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/reservation_provider.dart';
import 'package:tap_console/blocs/tables_control/tables_control.dart';
import 'package:tap_console/models/models.dart';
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

Reservation _booking({
  String status = 'CONFIRMED',
  String? tableId,
  DateTime? reservedFor,
  int durationMinutes = 90,
}) => Reservation.fromJson({
  'id': 'b1',
  'customerNameSnapshot': 'Aman',
  'customerPhoneSnapshot': '+99365000000',
  'guestsCount': 4,
  'durationMinutes': durationMinutes,
  'reservedFor': (reservedFor ?? DateTime.now().add(const Duration(hours: 3)))
      .toIso8601String(),
  'status': status,
  'tableId': tableId,
  'table': tableId == null ? null : {'name': 'Стол 5'},
});

/// Зал из одного стола — того самого, на который брони и садят.
class _Floor extends TablesControlBloc {
  @override
  TablesControlState get state => const TablesControlState(
    halls: [RestaurantHall(id: 'h1', branchId: 'b1', name: 'Зал')],
    tables: [RestaurantTable(id: 't5', hallId: 'h1', name: 'Стол 5')],
  );
}

/// Открывает «Изменить» у брони: за ней стол, предзаказ, «не пришли» и
/// отказ — действия, которым на макете строки нет своей кнопки.
Future<void> _openChange(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('booking-change')).first);
  await tester.pumpAndSettle();
}

Future<void> _pumpAll(WidgetTester tester, List<Reservation> bookings) async {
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
          create: (_) => _Bookings(bookings),
        ),
        BlocProvider<TablesControlBloc>(create: (_) => _Floor()),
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
        // Список броней раскладывается по столам и берёт их порядок с плана
        // зала, так что пол под ним должен быть.
        BlocProvider<TablesControlBloc>(create: (_) => _Floor()),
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
    await _openChange(tester);

    expect(find.text('Назначить стол'), findsOneWidget);
    expect(find.text('Поменять стол'), findsNothing);
  });

  testWidgets('a booking that has one is offered a different table', (
    tester,
  ) async {
    await _pump(tester, _booking(tableId: 't5'));
    await _openChange(tester);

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

  testWidgets('брони идут одним списком, стол назван в строке', (tester) async {
    // «Стекло», макет GlassBookings (25 дек 2026): книга — строки по
    // времени без шапок столов; стол и зал стоят фишкой в самой строке, и
    // действие видно сразу, раскрывать нечего.
    await _pumpAll(tester, [
      _booking(status: 'CONFIRMED', tableId: 't5'),
      _booking(status: 'CONFIRMED', tableId: 't5'),
    ]);

    expect(find.text('Стол 5 · Зал'), findsNWidgets(2));
    expect(find.text('Посадить'), findsNWidgets(2));
  });

  testWidgets('бронь без стола так и подписана', (tester) async {
    await _pumpAll(tester, [_booking(status: 'CONFIRMED', tableId: null)]);

    expect(find.textContaining('Стол 5'), findsNothing);
    expect(find.text('стол не назначен'), findsOneWidget);
  });

  testWidgets('неотвеченная бронь сразу предлагает подтвердить', (
    tester,
  ) async {
    // Она ждёт человека: ради неё книгу и открывают.
    await _pumpAll(tester, [_booking(status: 'PENDING', tableId: 't5')]);

    expect(find.text('Подтвердить'), findsOneWidget);
  });

  testWidgets('«не пришли» и отказ — за «Изменить», и они работают', (
    tester,
  ) async {
    await _pumpAll(tester, [_booking(status: 'CONFIRMED', tableId: 't5')]);
    await _openChange(tester);

    expect(find.text('Поменять стол'), findsOneWidget);
    expect(find.byKey(const ValueKey('booking-move-preorder')), findsOneWidget);
    expect(find.byKey(const ValueKey('booking-move-noShow')), findsOneWidget);
    expect(find.byKey(const ValueKey('booking-move-decline')), findsOneWidget);
  });

  testWidgets('бронь показывает, до какого часа держат стол', (tester) async {
    // Расул, 19 дек 2026: «с 14:00 до 20:00» — зал должен видеть обе границы,
    // иначе не знает, когда стол можно отдать следующим.
    await _pumpAll(tester, [
      _booking(
        status: 'CONFIRMED',
        tableId: 't5',
        reservedFor: DateTime(2026, 12, 20, 14),
        durationMinutes: 360,
      ),
    ]);

    expect(find.textContaining('14:00 – 20:00'), findsOneWidget);
  });

  testWidgets('в новой брони есть оба времени, начало и конец', (tester) async {
    await _pumpAll(tester, []);

    await tester.tap(find.text('Новая бронь').first);
    await tester.pumpAndSettle();

    expect(find.text('Когда'), findsOneWidget);
    expect(find.text('До'), findsOneWidget);
  });

  testWidgets('новая бронь начинается без конца', (tester) async {
    // Час ухода гость обычно не знает сам, и большинство броней заводят так
    // (Расул, 19 дек 2026). Пустое поле — не забытое, а осознанное: стол
    // держат, сколько гость просидит.
    await _pumpAll(tester, []);

    await tester.tap(find.text('Новая бронь').first);
    await tester.pumpAndSettle();

    expect(find.text('Сколько захотят'), findsOneWidget);
    // И сразу сказано, по какому правилу зал отдаст стол дальше.
    expect(find.textContaining('Стол свободен с'), findsOneWidget);
  });

  testWidgets('бронь без конца держит стол полтора часа', (tester) async {
    // Кассир конца не назвал, бокс поставил своё — и зал видит, до какого
    // часа стол занят. Для кабинета кафе и гостевого сайта это тот же
    // полуторачасовой срок, так что стол нигде не числится свободным
    // по-разному (Расул, 19 дек 2026).
    await _pumpAll(tester, [
      _booking(tableId: 't5', reservedFor: DateTime(2026, 12, 18, 14)),
    ]);

    expect(find.textContaining('14:00 – 15:30'), findsOneWidget);
  });
}
