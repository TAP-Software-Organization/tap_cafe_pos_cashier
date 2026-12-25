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
import 'package:tap_console/widgets/ds/ds.dart';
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

  /// Что книга попросила у бокса, по порядку: «noShow b1», «cancel b1».
  final List<String> asked = <String>[];

  /// Бокс отказывает этими словами.
  Object? failWith;

  Future<void> _ask(String what) async {
    if (failWith != null) throw failWith!;
    asked.add(what);
  }

  @override
  Future<void> confirm(String id) => _ask('confirm $id');

  @override
  Future<void> seat(String id) => _ask('seat $id');

  @override
  Future<void> noShow(String id) => _ask('noShow $id');

  @override
  Future<void> cancel(String id, {String? reason}) => _ask('cancel $id');
}

_Bookings _book(WidgetTester tester) =>
    Provider.of<ReservationProvider>(
          tester.element(find.byType(ReservationsDrawer)),
          listen: false,
        )
        as _Bookings;

Reservation _booking({
  String id = 'b1',
  String name = 'Aman',
  String phone = '+99365000000',
  String status = 'CONFIRMED',
  String? tableId,
  String tableName = 'Стол 5',
  DateTime? reservedFor,
  int durationMinutes = 90,
  bool preorder = false,
  bool cooking = false,
}) => Reservation.fromJson({
  'id': id,
  'customerNameSnapshot': name,
  'customerPhoneSnapshot': phone,
  if (preorder)
    'order': {
      'id': 'p1',
      'orderNumber': 31,
      'orderStatus': cooking ? 'COOKING' : 'OPEN',
      'total': '118.00',
      if (cooking) 'sentAt': '2026-12-25T15:40:00.000Z',
      'items': [
        {
          'id': 'pl1',
          'nameSnapshot': 'Плов',
          'quantity': 2,
          'totalPrice': '90.00',
          'note': 'без лука',
        },
        {
          'id': 'pl2',
          'nameSnapshot': 'Салат',
          'quantity': 1,
          'totalPrice': '28.00',
        },
      ],
    },
  'guestsCount': 4,
  'durationMinutes': durationMinutes,
  'reservedFor': (reservedFor ?? DateTime.now().add(const Duration(hours: 3)))
      .toIso8601String(),
  'status': status,
  'tableId': tableId,
  'table': tableId == null ? null : {'name': tableName},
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

/// Книга броней разделом экрана «Заказы»: с вкладками дней и поиском.
Future<void> _pumpPanel(WidgetTester tester, List<Reservation> bookings) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1366, 768);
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
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(12),
            child: ReservationsPanel(),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Вкладка раздела по подписи: её счётчик и красный кружок.
({String? count, String? alert}) _tab(WidgetTester tester, String label) {
  final tabs =
      (tester.widget(find.byWidgetPredicate((w) => w is GlassTabs)) as dynamic)
              .tabs
          as List;
  final tab = tabs.firstWhere((t) => (t as dynamic).label == label) as dynamic;
  return (count: tab.count as String?, alert: tab.alert as String?);
}

void main() {
  group('предзаказ брони', () {
    testWidgets('пока еда не на кухне, «Изменить» ведёт к правке предзаказа', (
      tester,
    ) async {
      await _pump(tester, _booking(tableId: 't5', preorder: true));
      await _openChange(tester);

      expect(
        find.byKey(const ValueKey('booking-move-preorder')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('booking-move-viewPreorder')),
        findsNothing,
      );
    });

    testWidgets('ушёл на кухню: «Предзаказ» показывает состав, править нечем', (
      tester,
    ) async {
      await _pump(
        tester,
        _booking(tableId: 't5', preorder: true, cooking: true),
      );
      await _openChange(tester);

      // Правки нет — еда уже готовится.
      expect(find.byKey(const ValueKey('booking-move-preorder')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('booking-move-viewPreorder')));
      await tester.pumpAndSettle();

      final dialog = find.byKey(const ValueKey('booking-preorder-dialog'));
      expect(dialog, findsOneWidget);
      Finder inDialog(Finder what) =>
          find.descendant(of: dialog, matching: what);
      expect(inDialog(find.text('Предзаказ · № 31')), findsOneWidget);
      expect(inDialog(find.text('Плов')), findsOneWidget);
      expect(inDialog(find.text('2 ×')), findsOneWidget);
      expect(inDialog(find.text('без лука')), findsOneWidget);
      expect(inDialog(find.text('Салат')), findsOneWidget);
      expect(inDialog(find.text('90.00 m')), findsOneWidget);
      expect(inDialog(find.text('118.00 m')), findsOneWidget);
      // Только для чтения: в окне одна кнопка — закрыть.
      expect(inDialog(find.byType(GlassPill)), findsOneWidget);
      expect(inDialog(find.byType(TextField)), findsNothing);

      await tester.tap(find.byKey(const ValueKey('booking-preorder-close')));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
    });

    testWidgets('гостей посадили: «Изменить» нет, а состав посмотреть можно', (
      tester,
    ) async {
      await _pump(
        tester,
        _booking(
          status: 'SEATED',
          tableId: 't5',
          preorder: true,
          cooking: true,
        ),
      );

      expect(find.byKey(const ValueKey('booking-change')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('booking-preorder-view')));
      await tester.pumpAndSettle();

      expect(find.text('Плов'), findsOneWidget);
      expect(find.text('118.00 m'), findsOneWidget);
    });

    testWidgets('у брони без предзаказа смотреть нечего', (tester) async {
      await _pump(tester, _booking(status: 'SEATED', tableId: 't5'));

      expect(find.byKey(const ValueKey('booking-preorder-view')), findsNothing);
    });
  });

  group('поиск по книге броней', () {
    final at12 = _booking(
      id: 'a',
      name: 'Aman',
      phone: '+99365000000',
      tableId: 't12',
      tableName: 'Стол 12',
    );
    final phone12 = _booking(
      id: 'b',
      name: 'Maral',
      phone: '+99365121200',
      tableId: 't5',
      tableName: 'Стол 5',
    );
    final at112 = _booking(
      id: 'c',
      name: 'Serdar',
      phone: '+99361000000',
      tableId: 't112',
      tableName: 'Стол 112',
    );
    final noTable = _booking(id: 'd', name: 'Jeren', phone: '+99365120000');

    List<String> found(String query) => [
      for (final b in [at12, phone12, at112, noTable])
        if (bookingMatchesQuery(b, query)) b.id,
    ];

    test('«стол 12» ищет стол, а не телефоны с «12»', () {
      expect(found('стол 12'), ['a']);
      expect(found('Стол 12'), ['a']);
      expect(found('stol 12'), ['a']);
      expect(found('table 12'), ['a']);
    });

    test('одна–три цифры — тоже номер стола', () {
      expect(found('12'), ['a']);
      expect(found('5'), ['b']);
      expect(found('112'), ['c']);
      // Такого стола нет — и телефоны с «650» не подставляются.
      expect(found('650'), isEmpty);
    });

    test('слово «стол» без номера — брони, у которых стол есть', () {
      expect(found('стол'), ['a', 'b', 'c']);
    });

    test('иначе — имя или телефон', () {
      expect(found('mar'), ['b']);
      expect(found('6512'), ['b', 'd']);
      expect(found('+993 65 12'), ['b', 'd']);
      // Имя с цифрами телефон не ищет.
      expect(found('aman 12'), isEmpty);
      expect(found(''), ['a', 'b', 'c', 'd']);
    });

    testWidgets('в разделе: «стол 12» оставляет одну бронь', (tester) async {
      await _pumpPanel(tester, [at12, phone12, at112, noTable]);
      expect(find.text('Maral'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('bookings-search-open')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('bookings-search')),
        'стол 12',
      );
      await tester.pumpAndSettle();

      expect(find.text('Aman'), findsOneWidget);
      expect(find.text('Maral'), findsNothing);
      expect(find.text('Serdar'), findsNothing);
      expect(find.text('Jeren'), findsNothing);
    });
  });

  testWidgets('бронь без стола на дату дальше недели видна счётчиком «Все»', (
    tester,
  ) async {
    final now = DateTime.now();
    await _pumpPanel(tester, [
      _booking(id: 'near', tableId: 't5', reservedFor: now),
      // Подтверждена, стола нет, через три недели: ни в «Сегодня», ни в
      // «Завтра», ни в «Этой неделе» её нет.
      _booking(
        id: 'far',
        name: 'Jeren',
        reservedFor: now.add(const Duration(days: 21)),
      ),
    ]);

    expect(_tab(tester, 'Эта неделя').count, '1');
    expect(_tab(tester, 'Все').count, '2');
    expect(find.text('Jeren'), findsNothing);

    await tester.tap(find.text('Все'));
    await tester.pumpAndSettle();
    expect(find.text('Jeren'), findsOneWidget);
    expect(find.text('стол не назначен'), findsOneWidget);
  });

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

  group('пункты «Изменить» доходят до бокса', () {
    testWidgets('«Не пришли» отмечает неявку этой брони', (tester) async {
      await _pumpAll(tester, [_booking(status: 'CONFIRMED', tableId: 't5')]);
      await _openChange(tester);
      await tester.tap(find.byKey(const ValueKey('booking-move-noShow')));
      await tester.pumpAndSettle();

      expect(_book(tester).asked, ['noShow b1']);
    });

    testWidgets('«Отказать» отменяет эту бронь', (tester) async {
      await _pumpAll(tester, [_booking(status: 'PENDING', tableId: 't5')]);
      await _openChange(tester);
      await tester.tap(find.byKey(const ValueKey('booking-move-decline')));
      await tester.pumpAndSettle();

      expect(_book(tester).asked, ['cancel b1']);
    });

    testWidgets('закрыли меню мимо — ничего не ушло', (tester) async {
      await _pumpAll(tester, [_booking(status: 'CONFIRMED', tableId: 't5')]);
      await _openChange(tester);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(_book(tester).asked, isEmpty);
    });

    testWidgets('отказ бокса написан на экране', (tester) async {
      await _pumpAll(tester, [_booking(status: 'CONFIRMED', tableId: 't5')]);
      _book(tester).failWith = 'Бронь уже закрыта';
      await _openChange(tester);
      await tester.tap(find.byKey(const ValueKey('booking-move-noShow')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      expect(find.text('Бронь уже закрыта'), findsOneWidget);
      expect(_book(tester).asked, isEmpty);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('«Подтвердить» и «Посадить» — кнопками строки', (tester) async {
      await _pumpAll(tester, [
        _booking(id: 'p', status: 'PENDING', tableId: 't5'),
        _booking(id: 'c', status: 'CONFIRMED', tableId: 't5'),
      ]);
      await tester.tap(find.byKey(const ValueKey('booking-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('booking-seat')));
      await tester.pumpAndSettle();

      expect(_book(tester).asked, ['confirm p', 'seat c']);
    });
  });

  group('вкладки дней в разделе броней', () {
    // Полдень: «завтра» и «вчера» не зависят от часа, в который идёт тест.
    DateTime day(int offset) {
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day + offset, 12);
    }

    List<Reservation> book() => [
      _booking(id: 'today', name: 'Сегодняшний', reservedFor: day(0)),
      _booking(id: 'tomorrow', name: 'Завтрашний', reservedFor: day(1)),
      _booking(id: 'past', name: 'Вчерашний', reservedFor: day(-1)),
      _booking(
        id: 'far',
        name: 'Дальний',
        status: 'PENDING',
        reservedFor: day(40),
      ),
    ];

    testWidgets('раздел открывается на «Сегодня» и показывает только его', (
      tester,
    ) async {
      await _pumpPanel(tester, book());

      expect(find.text('Сегодняшний'), findsOneWidget);
      expect(find.text('Завтрашний'), findsNothing);
      expect(find.text('Вчерашний'), findsNothing);
      expect(find.text('Дальний'), findsNothing);
      expect(_tab(tester, 'Сегодня').count, '1');
      expect(_tab(tester, 'Завтра').count, '1');
    });

    testWidgets('«Завтра», «Прошедшие» и «Все» выбирают свои дни', (
      tester,
    ) async {
      await _pumpPanel(tester, book());

      await tester.tap(find.text('Завтра'));
      await tester.pumpAndSettle();
      expect(find.text('Завтрашний'), findsOneWidget);
      expect(find.text('Сегодняшний'), findsNothing);

      await tester.tap(find.text('Прошедшие'));
      await tester.pumpAndSettle();
      expect(find.text('Вчерашний'), findsOneWidget);
      expect(find.text('Сегодняшний'), findsNothing);
      expect(find.text('Завтрашний'), findsNothing);

      await tester.tap(find.text('Все'));
      await tester.pumpAndSettle();
      for (final name in [
        'Сегодняшний',
        'Завтрашний',
        'Вчерашний',
        'Дальний',
      ]) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
    });

    testWidgets('«Эта неделя» — от сегодня до воскресенья, без прошедших', (
      tester,
    ) async {
      await _pumpPanel(tester, book());
      await tester.tap(find.text('Эта неделя'));
      await tester.pumpAndSettle();

      expect(find.text('Сегодняшний'), findsOneWidget);
      expect(find.text('Вчерашний'), findsNothing);
      expect(find.text('Дальний'), findsNothing);
      // Завтра входит в неделю, пока сегодня не воскресенье.
      expect(
        find.text('Завтрашний'),
        DateTime.now().weekday == DateTime.sunday
            ? findsNothing
            : findsOneWidget,
      );
    });

    testWidgets('красный кружок — про неотвеченную бронь, которой не видно', (
      tester,
    ) async {
      await _pumpPanel(tester, book());

      // Неотвеченная — через сорок дней: её нет на «Сегодня», и «Все»
      // зовёт кружком.
      expect(_tab(tester, 'Все').alert, '1');
      expect(_tab(tester, 'Сегодня').alert, isNull);

      await tester.tap(find.text('Все'));
      await tester.pumpAndSettle();
      // Теперь она на экране — звать не к чему.
      expect(_tab(tester, 'Все').alert, isNull);
      expect(find.text('Подтвердить'), findsOneWidget);
    });

    testWidgets('в пустой день сказано, что броней здесь нет', (tester) async {
      await _pumpPanel(tester, [
        _booking(id: 'far', name: 'Дальний', reservedFor: day(40)),
      ]);

      expect(find.text('Здесь броней нет'), findsOneWidget);
    });

    testWidgets('шторка показывает книгу целиком, без вкладок', (tester) async {
      await _pumpAll(tester, book());

      expect(find.byWidgetPredicate((w) => w is GlassTabs), findsNothing);
      expect(find.text('Дальний'), findsOneWidget);
      expect(find.text('Вчерашний'), findsOneWidget);
    });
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
