import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/menu_combo.dart';
import 'package:tap_console/models/menu_combo_option.dart';
import 'package:tap_console/models/menu_combo_slot.dart';
import 'package:tap_console/models/menu_dish.dart';
import 'package:tap_console/models/menu_extra.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/widgets/item_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// A cashier: the sheet's footer is gated on being able to put a dish on an
/// order, and a manager who can only read the menu never sees it.
class _CashierAuth extends AuthProvider {
  @override
  AuthUser? get user => const AuthUser(
    id: 'u1',
    phone: '+99312000000',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [AppPermissions.ordersCreate],
  );
}

const _dishUuid = '11111111-1111-4111-8111-111111111111';
const _comboUuid = '22222222-2222-4222-8222-222222222222';
const _chickenUuid = '33333333-3333-4333-8333-333333333333';
const _coffeeUuid = '44444444-4444-4444-8444-444444444444';
const _teaUuid = '55555555-5555-4555-8555-555555555555';

/// Wipes the shared registry between cases — it is a singleton, and a combo
/// left behind by one test turns a plain dish in the next one into a combo.
void _resetRegistry() {
  final registry = MenuIdRegistry.instance;
  registry.registerDishes(const []);
  registry.registerCombos(const []);
}

MenuExtra _extra(String id, String name, double price) => MenuExtra(
  id: id,
  branchId: 'b1',
  name: name,
  nameRu: name,
  priceDelta: price,
);

/// A plain dish with its own extras.
Product _plain({
  String? ingredients = 'куриное филе, чеснок, лимон',
  double price = 52,
  double? promoPrice,
  int? promoPercent,
  List<Modificator> extras = const [
    Modificator(
      id: 1,
      nameRu: 'Овощи гриль',
      nameTm: '',
      nameEn: '',
      price: 10,
    ),
    Modificator(
      id: 2,
      nameRu: 'Двойная порция',
      nameTm: '',
      nameEn: '',
      price: 6,
    ),
  ],
}) {
  _resetRegistry();
  final registry = MenuIdRegistry.instance;
  registry.registerDishes([
    MenuDish(
      id: _dishUuid,
      branchId: 'b1',
      categoryIds: const [],
      name: 'Курица гриль',
      nameRu: 'Курица гриль',
      price: price,
      ingredientsRu: ingredients,
    ),
  ]);

  return Product(
    id: registry.productIds.idFor(_dishUuid),
    name: 'Курица гриль',
    nameRu: 'Курица гриль',
    price: price,
    promoPrice: promoPrice,
    promoDiscountPercent: promoPercent,
    modificators: extras,
  );
}

/// A two-slot combo: one dish that comes with it, one drink to choose.
Product _combo() {
  _resetRegistry();
  final registry = MenuIdRegistry.instance;

  final chicken = MenuDish(
    id: _chickenUuid,
    branchId: 'b1',
    categoryIds: const [],
    name: 'Курица гриль',
    nameRu: 'Курица гриль',
    price: 52,
    extras: [_extra('x1', 'Овощи гриль', 10)],
  );
  final coffee = MenuDish(
    id: _coffeeUuid,
    branchId: 'b1',
    categoryIds: const [],
    name: 'Капучино',
    nameRu: 'Капучино',
    price: 25,
    extras: [_extra('x2', 'Сироп', 4)],
  );
  final tea = MenuDish(
    id: _teaUuid,
    branchId: 'b1',
    categoryIds: const [],
    name: 'Чёрный чай',
    nameRu: 'Чёрный чай',
    price: 12,
  );

  registry.registerDishes([chicken, coffee, tea]);
  registry.registerCombos([
    MenuCombo(
      id: _comboUuid,
      branchId: 'b1',
      categoryIds: const [],
      name: 'Комбо «Гриль»',
      nameRu: 'Комбо «Гриль»',
      basePrice: 105,
      slots: [
        MenuComboSlot(
          id: 's1',
          comboId: _comboUuid,
          name: 'Блюдо',
          nameRu: 'Блюдо',
          options: [
            MenuComboOption(
              id: 'o1',
              comboSlotId: 's1',
              dishId: _chickenUuid,
              isDefault: true,
              dish: chicken,
            ),
          ],
        ),
        MenuComboSlot(
          id: 's2',
          comboId: _comboUuid,
          name: 'Напиток',
          nameRu: 'Напиток',
          sortOrder: 1,
          options: [
            MenuComboOption(
              id: 'o2',
              comboSlotId: 's2',
              dishId: _coffeeUuid,
              isDefault: true,
              dish: coffee,
            ),
            MenuComboOption(
              id: 'o3',
              comboSlotId: 's2',
              dishId: _teaUuid,
              priceDelta: -5,
              sortOrder: 1,
              dish: tea,
            ),
          ],
        ),
      ],
    ),
  ]);

  return Product(
    id: registry.productIds.idFor(_comboUuid),
    name: 'Комбо «Гриль»',
    nameRu: 'Комбо «Гриль»',
    price: 125,
    promoPrice: 105,
    promoDiscountPercent: 16,
  );
}

Future<void> _pump(
  WidgetTester tester,
  Product product, {
  void Function(int, List<int>, List<CartComboSlotSelection>, String?)? onAdd,
  VoidCallback? onClose,
  Size screen = const Size(520, 896),
  AuthProvider? auth,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth ?? _CashierAuth(),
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
          body: ItemDetails(
            product: product,
            onAddToCart: onAdd ?? (_, _, _, _) {},
            onClose: onClose ?? () {},
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  /// The sheet is a `Scaffold.drawer` at the till, and a drawer is not a
  /// route: the close button popped the navigator, which popped nothing, so
  /// the X did nothing at all. Closing has to go back to whoever opened it.
  group('closing the sheet', () {
    testWidgets('the X asks its owner to close, it does not pop a route', (
      tester,
    ) async {
      var closed = 0;
      await _pump(tester, _plain(), onClose: () => closed++);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(closed, 1);
    });
  });

  /// The words and the figure are a pair, and the pair belongs in the middle
  /// of the button. Left-aligned they sat against the edge of a bar wide
  /// enough that it read as a mistake.
  group('the add button', () {
    testWidgets('sets its words in the middle, not against one edge', (
      tester,
    ) async {
      // Wide enough that the button has room to spare — at the narrow size
      // the words and the figure fill it and alignment cannot be told apart.
      await _pump(tester, _plain(), screen: const Size(1000, 896));

      final button = find
          .ancestor(
            of: find.text('В корзину'),
            matching: find.byType(Container),
          )
          .first;
      // Both taken from inside the button: the same price is printed on the
      // photo above it, and measuring that one says nothing about this.
      final content = tester
          .getRect(
            find.descendant(of: button, matching: find.text('В корзину')),
          )
          .expandToInclude(
            tester.getRect(
              find.descendant(of: button, matching: find.text('52.00 m')),
            ),
          );

      expect(
        content.center.dx,
        moreOrLessEquals(tester.getRect(button).center.dx, epsilon: 1),
      );
    });
  });

  group('a plain dish', () {
    testWidgets('opens on the food — name, what is in it and the price', (
      tester,
    ) async {
      await _pump(tester, _plain());

      expect(find.text('Курица гриль'), findsOneWidget);
      expect(find.text('куриное филе, чеснок, лимон'), findsOneWidget);
      // Twice: once on the hero, once on the button. There is deliberately
      // no third «Итого» row.
      expect(find.text('52.00 m'), findsNWidgets(2));
      expect(find.byIcon(Icons.close), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the extras are labelled and listed', (tester) async {
      await _pump(tester, _plain());

      expect(find.text('Добавки'), findsOneWidget);
      expect(find.text('Овощи гриль'), findsOneWidget);
      expect(find.text('+10.00 m'), findsOneWidget);
    });

    testWidgets('picking an extra moves the total on the button', (
      tester,
    ) async {
      // The total lives on the action, not in a row above it — there is no
      // separate «Итого» to check.
      await _pump(tester, _plain());
      expect(find.text('52.00 m'), findsNWidgets(2));

      await tester.tap(find.text('Овощи гриль'));
      await tester.pump();

      expect(find.text('62.00 m'), findsOneWidget);
    });

    testWidgets('the stepper multiplies the total', (tester) async {
      await _pump(tester, _plain());

      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      expect(find.text('104.00 m'), findsOneWidget);
    });

    testWidgets('quantity never goes below one', (tester) async {
      await _pump(tester, _plain());

      await tester.tap(find.byIcon(Icons.remove));
      await tester.pump();

      expect(find.text('1'), findsOneWidget);
      expect(find.text('52.00 m'), findsNWidgets(2));
    });

    testWidgets('adding hands over the quantity and the chosen extras', (
      tester,
    ) async {
      int? gotQty;
      List<int>? gotExtras;
      await _pump(
        tester,
        _plain(),
        onAdd: (qty, extras, _, _) {
          gotQty = qty;
          gotExtras = extras;
        },
      );

      await tester.tap(find.text('Двойная порция'));
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      await tester.tap(find.text('В корзину'));
      await tester.pump();

      expect(gotQty, 2);
      expect(gotExtras, [2]);
    });

    testWidgets('a discount strikes the old price on the hero', (tester) async {
      await _pump(tester, _plain(price: 65, promoPrice: 52, promoPercent: 20));

      final was = tester.widget<Text>(find.text('65.00'));
      expect(was.style?.decoration, TextDecoration.lineThrough);
      expect(find.text('52.00 m'), findsWidgets);
    });

    testWidgets('a dish with nothing to add shows no extras label', (
      tester,
    ) async {
      await _pump(tester, _plain(extras: const []));

      expect(find.text('Добавки'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a dish with no ingredients still lays out', (tester) async {
      await _pump(tester, _plain(ingredients: null));

      expect(find.text('Курица гриль'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('a combo', () {
    testWidgets('is badged and lists a group per dish', (tester) async {
      await _pump(tester, _combo());

      expect(find.text('Комбо · 2 блюда'), findsOneWidget);
      expect(find.text('1 из 2 · включено'), findsOneWidget);
      expect(find.text('2 из 2 · Напиток на выбор'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('only the slot with alternatives offers «Заменить»', (
      tester,
    ) async {
      // A slot with one option is not a choice, and a button saying so is a
      // dead end the guest has to try before finding out.
      await _pump(tester, _combo());

      expect(find.text('Заменить'), findsOneWidget);
    });

    testWidgets('«Заменить» reveals the alternatives and swaps the dish', (
      tester,
    ) async {
      await _pump(tester, _combo());
      expect(find.text('Чёрный чай'), findsNothing);

      await tester.tap(find.text('Заменить'));
      await tester.pump();
      expect(find.text('Чёрный чай'), findsOneWidget);

      await tester.tap(find.text('Чёрный чай'));
      await tester.pump();

      // The group now names the tea, and the list has folded away again.
      expect(find.text('Чёрный чай'), findsOneWidget);
      expect(find.text('Капучино'), findsNothing);
      // −5.00 off the combo.
      expect(find.text('100.00 m'), findsOneWidget);
    });

    testWidgets('each dish carries its own extras', (tester) async {
      await _pump(tester, _combo());

      expect(find.text('Овощи гриль'), findsOneWidget);
      expect(find.text('Сироп'), findsOneWidget);

      await tester.tap(find.text('Сироп'));
      await tester.pump();

      expect(find.text('109.00 m'), findsOneWidget);
    });

    testWidgets('the footer breaks the price down and names the saving', (
      tester,
    ) async {
      await _pump(tester, _combo());

      expect(find.text('Комбо 105.00'), findsOneWidget);
      expect(find.text('выгода 20.00 m'), findsOneWidget);

      await tester.tap(find.text('Овощи гриль'));
      await tester.pump();

      expect(find.text('Комбо 105.00 + добавки 10.00'), findsOneWidget);
    });

    testWidgets('adding hands over a selection per slot', (tester) async {
      List<CartComboSlotSelection>? got;
      await _pump(tester, _combo(), onAdd: (_, _, slots, _) => got = slots);

      await tester.tap(find.text('Сироп'));
      await tester.pump();
      await tester.tap(find.text('В корзину'));
      await tester.pump();

      expect(got, hasLength(2));
      expect(got!.map((s) => s.comboSlotId), containsAll(['s1', 's2']));
      final drink = got!.firstWhere((s) => s.comboSlotId == 's2');
      expect(drink.dishId, _coffeeUuid);
      expect(drink.extraIds, ['x2']);
    });
  });

  testWidgets('a long name and a long list still lay out', (tester) async {
    await _pump(
      tester,
      _plain(
        ingredients:
            'куриное филе, чеснок, лимон, оливковое масло, розмарин, тимьян, '
            'чёрный перец, морская соль, паприка',
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('lays out on a shorter screen', (tester) async {
    // The hero is a fixed 360; the extras below it have to give way, not the
    // footer the guest needs to reach.
    await _pump(tester, _plain(), screen: const Size(520, 700));

    expect(find.text('В корзину'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('someone who cannot take orders gets no add button', (
    tester,
  ) async {
    // A manager reading the menu should still see what is in a dish; the till
    // footer is the part they have no business with.
    await _pump(tester, _plain(), auth: AuthProvider());

    expect(find.text('Курица гриль'), findsOneWidget);
    expect(find.text('Добавки'), findsOneWidget);
    expect(find.text('В корзину'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
