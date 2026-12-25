import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/staff_control/staff_control.dart';
import 'package:tap_console/blocs/tables_control/tables_control.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/providers/reservation_provider.dart';
import 'package:tap_console/screens/orders_table_grid.dart';
import 'package:tap_console/utils/colors.dart';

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
  TablesControlState? floor,
  DateTime Function()? now,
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
        BlocProvider<TablesControlBloc>(
          create: (_) => _SeededTables(floor ?? _floor()),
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
            now: now,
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
  testWidgets('над залом три инструмента, а зал открыт целиком', (
    tester,
  ) async {
    // Расул, 19 дек 2026, убрал панель с фильтрами «Все / Занятые /
    // Свободные» и строкой поиска: она прятала половину зала. В облике
    // «Стекло» (решение от 25 дек 2026) над залом снова стоят три
    // инструмента — поиск стола, «только занятые», «соединить», — но все
    // три выключены, пока их не нажали: зал открывается целиком.
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await pump(tester);

    expect(find.byKey(const ValueKey('floor-tool-search')), findsOneWidget);
    expect(find.byKey(const ValueKey('floor-tool-busy')), findsOneWidget);
    expect(find.byKey(const ValueKey('floor-tool-join')), findsOneWidget);
    expect(
      tester
          .widget<GlassPill>(find.byKey(const ValueKey('floor-tool-busy')))
          .selected,
      isFalse,
    );
    // Трёхпозиционного фильтра и раскрытой строки поиска по-прежнему нет.
    expect(find.text('Свободные'), findsNothing);
    expect(find.byType(DsSearchField), findsNothing);
    // Свободный, занятый и записанный столы — все на месте.
    expect(find.text('Свободен'), findsOneWidget);
    expect(find.text('Забронирован'), findsOneWidget);
    expect(find.text('0.00 m'), findsOneWidget);
  });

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

  testWidgets('a seated booking is a taken table, not a booked one', (
    tester,
  ) async {
    await pump(
      tester,
      floor: TablesControlState(
        halls: const [RestaurantHall(id: 'h1', branchId: 'b1', name: 'Зал')],
        tables: [
          RestaurantTable(
            id: 't5',
            hallId: 'h1',
            name: '5',
            booking: TableBooking(
              id: 'b1',
              reservedFor: DateTime(2026, 10, 17, 20),
              durationMinutes: 90,
              guestName: 'Aýna',
              guestsCount: 4,
              seated: true,
            ),
          ),
        ],
      ),
    );

    // No bill yet, so the word stands where the money will be — in brick.
    expect(find.text('Забронирован'), findsNothing);
    final word = tester.widget<Text>(find.text('Занят'));
    expect(word.style!.color, AppColors.tableBusyText);

    // The block and the number in the busy colours too.
    final number = tester.widget<Text>(find.text('5'));
    expect(number.style!.color, AppColors.tableBusy);
    expect(
      find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color == AppColors.tableBusyTint,
      ),
      findsOneWidget,
    );

    // Who sat down stays on the card, in the grey of the other metadata.
    final seated = tester.widget<Text>(find.text('Сидят Aýna'));
    expect(seated.style!.color, AppColors.textTertiary);

    // And the hall's count agrees with the card: the «Зал» tile of the
    // right column counts the table as taken.
    expect(
      tester
          .widget<GlassActionTile>(
            find.byKey(const ValueKey('orders-section-floor')),
          )
          .count,
      '1 / 1',
    );
    // И вкладка самого зала в ряду залов говорит то же.
    expect(
      tester
          .widget<GlassTabs<String>>(find.byType(GlassTabs<String>))
          .tabs
          .single
          .count,
      '1 / 1',
    );
  });

  /// The number is what a cashier looks for, so it is pulled out of a name
  /// typed as free text in the admin — and left alone when it is not there.
  group('splitTableName', () {
    test('takes the number off the end, and the word before it', () {
      expect(splitTableName('Table 12'), (label: 'Table', number: '12'));
      expect(splitTableName('Terrace 1'), (label: 'Terrace', number: '1'));
      expect(splitTableName('VIP-3'), (label: 'VIP', number: '3'));
      expect(splitTableName('Стол 5'), (label: 'Стол', number: '5'));
      expect(splitTableName('Stol №7'), (label: 'Stol', number: '7'));
      expect(splitTableName('VIP — 4'), (label: 'VIP', number: '4'));
      expect(splitTableName('Bar–2'), (label: 'Bar', number: '2'));
      expect(splitTableName('  Table 4 '), (label: 'Table', number: '4'));
    });

    test('a bare number has no word over it', () {
      expect(splitTableName('12'), (label: '', number: '12'));
    });

    test('a name with no number at the end is left whole', () {
      expect(splitTableName('Bar'), isNull);
      expect(splitTableName('Table 10A'), isNull);
      expect(splitTableName(''), isNull);
      expect(splitTableName('   '), isNull);
    });

    test('a number before the number is not taken apart', () {
      expect(splitTableName('Table 1/2'), isNull);
      expect(splitTableName('Стол 3.1'), isNull);
      expect(splitTableName('Table 1-2'), isNull);
      expect(splitTableName('Table 1 — 2'), isNull);
      expect(splitTableName('Table 1, 2'), isNull);
    });

    test('five digits or more are not cut in the middle', () {
      expect(splitTableName('Table12345'), isNull);
      expect(splitTableName('12345'), isNull);
    });
  });

  testWidgets('a busy table shows its money, not an instruction to tap it', (
    tester,
  ) async {
    await pump(tester);

    // "Открыть" was the line clipped at the edge of every busy card.
    expect(find.text('Открыть'), findsNothing);
    expect(find.text('0.00 m'), findsOneWidget);
  });

  testWidgets('a table with no name shows a dash, and reads cleanly', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(
      tester,
      floor: const TablesControlState(
        halls: [RestaurantHall(id: 'h1', branchId: 'b1', name: 'Зал')],
        tables: [RestaurantTable(id: 't1', hallId: 'h1', name: '  ')],
      ),
    );

    // In the number's place, in the status green on its tint — the waiter
    // line has a dash of its own in grey.
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Text && w.data == '—' && w.style?.color == AppColors.tableFree,
      ),
      findsOneWidget,
    );
    // One button for the card, named by its status alone — no ", Свободен".
    expect(
      find.bySemanticsLabel('Свободен'),
      findsOneWidget,
      reason: 'у стола без имени подпись для чтения с экрана с запятой',
    );
    semantics.dispose();
  });

  testWidgets('a name shrunk below large text takes the darker tone', (
    tester,
  ) async {
    await pump(
      tester,
      floor: const TablesControlState(
        halls: [RestaurantHall(id: 'h1', branchId: 'b1', name: 'Зал')],
        tables: [
          RestaurantTable(id: 't1', hallId: 'h1', name: 'Bar'),
          RestaurantTable(
            id: 't2',
            hallId: 'h1',
            name: 'Window corner',
            status: TableFloorStatus.reserved,
          ),
        ],
      ),
    );

    Text named(String name) => tester.widget<Text>(find.text(name));

    // Short enough to stay large: the status colour, 3:1 is enough.
    final bar = named('Bar').style!;
    expect(bar.fontSize, greaterThanOrEqualTo(18.66));
    expect(bar.color, AppColors.tableFree);

    // Shrunk to fit the block: small text, so the tone that clears 4.5:1 —
    // the same rule on every status, whatever the strong colour measures.
    final corner = named('Window corner').style!;
    expect(corner.fontSize, lessThan(18.66));
    expect(corner.color, AppColors.tableBookedLabel);
  });

  testWidgets('a card is one button to a screen reader, tap and hold on it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);

    final card = find.bySemanticsLabel('2, Занят');
    expect(card, findsOneWidget);
    expect(
      tester.getSemantics(card),
      containsSemantics(
        isButton: true,
        hasTapAction: true,
        hasLongPressAction: true,
      ),
    );
    // The InkWell under it no longer adds a button of its own.
    expect(find.bySemanticsLabel(RegExp('^2')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the cards hold their height with the system font turned up', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    // The worst card there is, on the narrowest floor: a long word over the
    // number, a banquet line under it, and the "N new" pill in the meta row.
    await pump(
      tester,
      size: const Size(700, 900),
      floor: const TablesControlState(
        halls: [RestaurantHall(id: 'h1', branchId: 'b1', name: 'Терраса')],
        tables: [
          RestaurantTable(
            id: 't12',
            hallId: 'h1',
            name: 'Терраса 12',
            seats: 12,
            openOrdersCount: 3,
            pendingOrdersCount: 2,
            dueTotal: 12840.5,
            assignedWaiterIds: ['w1', 'w2'],
            joinedTables: [
              JoinedTable(id: 't13', name: 'Терраса 13', maxPeople: 4),
              JoinedTable(id: 't14', name: 'Терраса 14', maxPeople: 4),
            ],
          ),
          RestaurantTable(id: 't1', hallId: 'h1', name: 'Window corner'),
        ],
      ),
    );

    expect(
      tester.takeException(),
      isNull,
      reason: 'карточка стола переполнилась при крупном шрифте',
    );
  });

  testWidgets('часы идут на карточке стола, а пауза стоит', (tester) async {
    // План зала открывают чаще всего, и именно здесь администратор должен
    // видеть, сколько натикало на бильярдном столе.
    var clock = DateTime(2026, 12, 13, 21);
    await pump(
      tester,
      now: () => clock,
      floor: TablesControlState(
        halls: const [RestaurantHall(id: 'h1', branchId: 'b1', name: 'VIP')],
        tables: [
          RestaurantTable(
            id: 't1',
            hallId: 'h1',
            name: '1',
            openOrdersCount: 1,
            dueTotal: 85,
            timer: const TableTimer(
              id: 's1',
              running: true,
              seconds: 6005,
              minutes: 100,
              amount: 100,
            ),
          ),
          RestaurantTable(
            id: 't2',
            hallId: 'h1',
            name: '2',
            openOrdersCount: 1,
            timer: const TableTimer(
              id: 's2',
              running: false,
              seconds: 1800,
              minutes: 30,
              amount: 30,
            ),
          ),
          const RestaurantTable(id: 't3', hallId: 'h1', name: '3'),
        ],
      ),
    );

    // Идущая игра: часы с секундами.
    expect(find.text('1:40:05'), findsOneWidget);
    // Пауза: часы на месте, и сказано, что это пауза.
    expect(find.text('30:00 · Пауза'), findsOneWidget);
    // Стол без игры карточку не меняет: «Свободен» как раньше.
    expect(find.text('Свободен'), findsOneWidget);

    // Секунда прошла — часы идущей игры сдвинулись, пауза нет.
    clock = clock.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1:40:06'), findsOneWidget);
    expect(find.text('30:00 · Пауза'), findsOneWidget);
  });

  testWidgets('кончившееся оплаченное время видно прямо на плане', (
    tester,
  ) async {
    await pump(
      tester,
      now: () => DateTime(2026, 12, 13, 21),
      floor: TablesControlState(
        halls: const [RestaurantHall(id: 'h1', branchId: 'b1', name: 'Зал')],
        tables: [
          RestaurantTable(
            id: 't1',
            hallId: 'h1',
            name: '1',
            openOrdersCount: 1,
            dueTotal: 40,
            timer: TableTimer(
              id: 's1',
              running: true,
              seconds: 3700,
              minutes: 61,
              amount: 61,
              prepaidEndsAt: DateTime.now().subtract(
                const Duration(minutes: 1),
              ),
              prepaidOver: true,
            ),
          ),
        ],
      ),
    );

    // Часы уступают строку предупреждению: на карточке она одна, и свет
    // гасит кассир, а не бокс.
    expect(find.text('Оплаченное время кончилось'), findsOneWidget);
    expect(find.text('1:01:40'), findsNothing);
  });

  testWidgets('бронь остаётся на карточке, пока на столе не играют', (
    tester,
  ) async {
    await pump(
      tester,
      floor: TablesControlState(
        halls: const [RestaurantHall(id: 'h1', branchId: 'b1', name: 'Зал')],
        tables: [
          RestaurantTable(
            id: 't1',
            hallId: 'h1',
            name: '1',
            status: TableFloorStatus.reserved,
            booking: TableBooking(
              id: 'r1',
              reservedFor: DateTime(2026, 12, 13, 19, 30),
              durationMinutes: 120,
              guestName: 'Байрам',
              guestsCount: 4,
              seated: false,
            ),
          ),
        ],
      ),
    );

    expect(find.textContaining('19:30'), findsOneWidget);
  });

  testWidgets('играющий стол на плане зала занят, а не свободен', (
    tester,
  ) async {
    // Бильярдный стол с идущей игрой заказов не держит: счёт за час
    // открывается, когда игру остановят. Пока она идёт, стол всё равно занят —
    // раньше план зала звал на него гостей, и рядом же тикал таймер.
    await pump(tester, floor: _billiards());

    // Зал показан целиком — и играющий стол, и свободный.
    expect(find.text('8'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    // Счёт зала считает играющий стол занятым.
    expect(
      tester
          .widget<GlassActionTile>(
            find.byKey(const ValueKey('orders-section-floor')),
          )
          .count,
      '1 / 3',
    );
    // И вкладка самого зала в ряду залов говорит то же.
    expect(
      tester
          .widget<GlassTabs<String>>(find.byType(GlassTabs<String>))
          .tabs
          .single
          .count,
      '1 / 3',
    );
  });

  testWidgets('столы, которые продаются часами, стоят своей группой', (
    tester,
  ) async {
    // Расул, 19 дек 2026. Бильярд и обычные столы — две разные работы: на
    // часовом столе еды не бывает, счёт за неё идёт на соседний столик.
    // Вперемешку кассир ищет глазами, какой из них какой.
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await pump(tester, floor: _billiards(timeOnly: true));

    expect(find.text('Время'), findsOneWidget);
    expect(find.text('Столы'), findsOneWidget);

    // Часовые идут выше обычных: в бильярдной они и есть зал.
    expect(
      tester.getTopLeft(find.text('Время')).dy,
      lessThan(tester.getTopLeft(find.text('Столы')).dy),
    );
    // И каждый стол стоит в своей группе, а не где попало.
    expect(
      tester.getTopLeft(find.text('7')).dy,
      lessThan(tester.getTopLeft(find.text('Столы')).dy),
    );
    expect(
      tester.getTopLeft(find.text('3')).dy,
      greaterThan(tester.getTopLeft(find.text('Столы')).dy),
    );
  });

  testWidgets('зал без часовых столов подписей групп не получает', (
    tester,
  ) async {
    // Делить нечего: подпись над единственной группой ничего не разделяет,
    // а строку занимает. То же и в зале из одних бильярдных столов.
    await pump(tester, floor: _billiards());

    expect(find.text('Время'), findsNothing);
    expect(find.text('Столы'), findsNothing);
  });
}

/// Зал бильярдной: стол с тарифом и стол с идущей игрой.
TablesControlState _billiards({bool timeOnly = false}) {
  const hall = RestaurantHall(id: 'h1', branchId: 'b1', name: 'Главный зал');
  return TablesControlState(
    halls: const [hall],
    tables: [
      RestaurantTable(
        id: 't1',
        hallId: 'h1',
        name: '7',
        sellsTime: true,
        timeOnly: timeOnly,
        pricePerHour: 60,
        tariffName: 'День',
      ),
      RestaurantTable(
        id: 't2',
        hallId: 'h1',
        name: '8',
        sellsTime: true,
        timeOnly: timeOnly,
        pricePerHour: 60,
        timer: const TableTimer(
          id: 's2',
          running: true,
          minutes: 20,
          seconds: 1200,
          amount: 20,
        ),
      ),
      const RestaurantTable(id: 't3', hallId: 'h1', name: '3'),
    ],
  );
}
