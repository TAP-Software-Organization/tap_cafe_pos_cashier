import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/menu_cart_sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Choosing a table for a dine-in order used to be a list of names: a cashier
/// could seat a guest at a table with someone else's bill open on it and only
/// find out from the server, or after the fact. The picker says what each
/// table is — and on a taken one, what is sitting there.
const _latteUuid = '11111111-1111-4111-8111-111111111111';

Product _latte() {
  final registry = MenuIdRegistry.instance;
  registry.registerDishes([
    const MenuDish(
      id: _latteUuid,
      branchId: 'b1',
      categoryIds: [],
      name: 'Латте',
      nameRu: 'Латте',
      price: 28,
    ),
  ]);
  return Product(
    id: registry.productIds.idFor(_latteUuid),
    name: 'Латте',
    nameRu: 'Латте',
    price: 28,
  );
}

class _FakeOrdersApi implements OrdersApiService {
  @override
  Future<Map<String, dynamic>> createOrder(Map<String, dynamic> body) async => {
    'orderNumber': 1,
    'orderStatus': 'OPEN',
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Cashier extends AuthProvider {
  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000000',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: const [AppPermissions.ordersCreate, AppPermissions.ordersView],
  );
}

class _OpenShift extends ShiftBloc {
  @override
  bool get isClosed => false;

  @override
  ShiftState get state => _open;

  static final _open = ShiftState(
    currentShift: Shift(
      id: 's1',
      branchId: 'b1',
      openedBy: 'u1',
      openedAt: DateTime(2026, 8, 28, 9),
      openingCash: 0,
      status: 'OPEN',
    ),
  );
}

/// A floor held still, so the picker is asked about tables in known states
/// rather than about whatever the server last said.
class _Floor extends TablesControlBloc {
  _Floor(this._state);

  final TablesControlState _state;

  @override
  TablesControlState get state => _state;
}

RestaurantTable _table({
  required String id,
  required String name,
  int openOrders = 0,
  double due = 0,
  TableFloorStatus status = TableFloorStatus.free,
  TableBooking? booking,
}) => RestaurantTable(
  id: id,
  hallId: 'h1',
  name: name,
  openOrdersCount: openOrders,
  dueTotal: due,
  status: status,
  booking: booking,
);

/// The pill's fill and the colour of its word, to hold them to the floor's.
({Color? fill, Color? text}) _pillColors(WidgetTester tester, String word) {
  final text = tester.widget<Text>(find.text(word));
  final box = tester.widget<Container>(
    find.ancestor(of: find.text(word), matching: find.byType(Container)).first,
  );
  return (
    fill: (box.decoration as BoxDecoration?)?.color,
    text: text.style?.color,
  );
}

Future<CartBloc> _openTablePicker(
  WidgetTester tester,
  List<RestaurantTable> tables,
) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final cart = CartBloc(ordersApiService: _FakeOrdersApi());
  cart.add(CartAddProduct(product: _latte(), quantity: 1));
  cart.add(CartUpdateIsExpanded(true));

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>.value(value: _Cashier()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<CartBloc>.value(value: cart),
          BlocProvider<ShiftBloc>(create: (_) => _OpenShift()),
          BlocProvider<TablesControlBloc>(
            create: (_) => _Floor(
              TablesControlState(
                halls: const [
                  RestaurantHall(id: 'h1', branchId: 'b1', name: 'Главный зал'),
                ],
                tables: tables,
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
            body: Stack(
              children: [
                Positioned(
                  right: 0,
                  child: MenuCartSidebar(onTrackOrderPressed: () {}),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.text('Детали заказа'));
  await tester.pumpAndSettle();
  // The field itself, not the heading above it — "Выберите стол" is on screen
  // three times over (the heading, the picker's own label, and the empty
  // field's hint), and only one of them opens anything.
  await tester.tap(
    find.descendant(
      of: find.byType(DsPickerField<String>),
      matching: find.byType(InkWell),
    ),
  );
  await tester.pumpAndSettle();

  return cart;
}

void main() {
  testWidgets('a table with a live bill says so, and says what is on it', (
    tester,
  ) async {
    await _openTablePicker(tester, [
      _table(id: 't1', name: 'Стол 1', openOrders: 1, due: 44.88),
    ]);

    expect(find.text('Занят'), findsOneWidget);
    expect(find.text('Свободен'), findsNothing);
    // The cashier's next question after "is it taken" is "how much is there".
    expect(
      find.text('Главный зал · 1 открыт · 44.88 TMT к оплате'),
      findsOneWidget,
    );
  });

  testWidgets('a table with nothing on it is free, and says only where', (
    tester,
  ) async {
    await _openTablePicker(tester, [_table(id: 't2', name: 'Стол 2')]);

    expect(find.text('Свободен'), findsOneWidget);
    expect(find.text('Занят'), findsNothing);
    expect(find.text('Главный зал'), findsOneWidget);
  });

  testWidgets('a held table is named as held, which lives nowhere else', (
    tester,
  ) async {
    // RESERVED is set by hand and is the only record that a table is being
    // kept for someone; no count on the floor expresses it.
    await _openTablePicker(tester, [
      _table(id: 't3', name: 'Стол 3', status: TableFloorStatus.reserved),
    ]);

    expect(find.text('Забронирован'), findsOneWidget);
    expect(find.text('Свободен'), findsNothing);
  });

  testWidgets('money beats a booking when both are true of one table', (
    tester,
  ) async {
    // Guests were seated at a booked table and the status was never changed
    // back. Showing "Забронирован" there would hide an open bill, which is
    // the more expensive thing to miss.
    await _openTablePicker(tester, [
      _table(
        id: 't4',
        name: 'Стол 4',
        openOrders: 2,
        due: 61,
        status: TableFloorStatus.reserved,
      ),
    ]);

    expect(find.text('Занят'), findsOneWidget);
    expect(find.text('Забронирован'), findsNothing);
  });

  testWidgets('a seated booking is taken here too, as on the floor', (
    tester,
  ) async {
    // One rule for both places: the party has sat down, so the table is
    // theirs before any bill — the floor card already draws it busy.
    await _openTablePicker(tester, [
      _table(
        id: 't7',
        name: 'Стол 7',
        booking: TableBooking(
          id: 'b1',
          reservedFor: DateTime(2026, 10, 17, 20),
          durationMinutes: 90,
          guestName: 'Aýna',
          guestsCount: 4,
          seated: true,
        ),
      ),
    ]);

    expect(find.text('Занят'), findsOneWidget);
    expect(find.text('Забронирован'), findsNothing);
  });

  testWidgets('the pills wear the floor card\'s colours', (tester) async {
    await _openTablePicker(tester, [
      _table(id: 't1', name: 'Стол 1', openOrders: 1, due: 12),
      _table(id: 't2', name: 'Стол 2'),
      _table(id: 't3', name: 'Стол 3', status: TableFloorStatus.reserved),
    ]);

    expect(_pillColors(tester, 'Занят'), (
      fill: AppColors.tableBusyTint,
      text: AppColors.tableBusyLabel,
    ));
    expect(_pillColors(tester, 'Свободен'), (
      fill: AppColors.tableFreeTint,
      text: AppColors.tableFreeLabel,
    ));
    expect(_pillColors(tester, 'Забронирован'), (
      fill: AppColors.tableBookedTint,
      text: AppColors.tableBookedLabel,
    ));
  });

  testWidgets('a taken table can still be chosen', (tester) async {
    // Showing the state is not forbidding it: a second round on a table that
    // already has a bill is ordinary, and the till has always allowed it.
    final cart = await _openTablePicker(tester, [
      _table(id: 't5', name: 'Стол 5', openOrders: 1, due: 12),
    ]);

    await tester.tap(find.text('Стол 5'));
    await tester.pumpAndSettle();

    expect(cart.state.tableId, 't5');
  });

  testWidgets('the state stays in sight after the panel closes', (
    tester,
  ) async {
    await _openTablePicker(tester, [
      _table(id: 't6', name: 'Стол 6', openOrders: 1, due: 12),
    ]);

    await tester.tap(find.text('Стол 6'));
    await tester.pumpAndSettle();

    // The panel is shut; the field shows the chosen table and its state.
    expect(find.text('Стол 6'), findsOneWidget);
    expect(find.text('Занят'), findsOneWidget);
  });
}
