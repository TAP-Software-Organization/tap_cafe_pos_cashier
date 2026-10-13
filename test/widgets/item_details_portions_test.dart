import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/menu_dish.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/widgets/buttons.dart';
import 'package:tap_console/widgets/item_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Portions at the till (card #107).
///
/// A dish sold in sizes cannot go on an order without one — the backend
/// refuses the line. The sheet has to meet that rule before the cashier does,
/// and it must not pick a size on their behalf: a silently-chosen Small sold
/// against a Large is a remade dish, which costs more than one tap.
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

const _pizzaUuid = '66666666-6666-4666-8666-666666666666';

const _sizes = [
  DishVariant(id: 'v-s', nameEn: 'Small', nameRu: 'Маленькая'),
  DishVariant(
    id: 'v-l',
    nameEn: 'Large',
    nameRu: 'Большая',
    priceDelta: 40,
    sortOrder: 1,
  ),
];

Product _pizza({List<DishVariant> variants = _sizes}) {
  final registry = MenuIdRegistry.instance;
  registry.registerDishes(const []);
  registry.registerCombos(const []);
  registry.registerDishes([
    MenuDish(
      id: _pizzaUuid,
      branchId: 'b1',
      categoryIds: const [],
      name: 'Пицца',
      nameRu: 'Пицца',
      price: 80,
    ),
  ]);
  return Product(
    id: registry.productIds.idFor(_pizzaUuid),
    name: 'Пицца',
    nameRu: 'Пицца',
    price: 80,
    variants: variants,
  );
}

Future<void> _pump(
  WidgetTester tester,
  Product product, {
  void Function(int, List<int>, List<CartComboSlotSelection>, String?)? onAdd,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(520, 896);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>.value(value: _CashierAuth()),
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
            onClose: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('lists every size the dish is sold in', (tester) async {
    await _pump(tester, _pizza());

    expect(find.text('Маленькая'), findsOneWidget);
    expect(find.text('Большая'), findsOneWidget);
  });

  testWidgets('will not add the dish until a size is chosen', (tester) async {
    String? sent;
    var added = false;
    await _pump(
      tester,
      _pizza(),
      onAdd: (_, _, _, variantId) {
        added = true;
        sent = variantId;
      },
    );

    expect(find.text('Выберите порцию'), findsOneWidget);

    // Dead, not merely ignored: a button that depresses and does nothing
    // reads as a broken till, and the cashier presses it again.
    final button = tester.widget<AppPressable>(
      find.ancestor(
        of: find.text('Выберите порцию'),
        matching: find.byType(AppPressable),
      ),
    );
    expect(button.onPressed, isNull);

    await tester.tap(find.text('Выберите порцию'));
    await tester.pump();

    expect(added, isFalse, reason: 'the sheet must not send a sizeless line');
    expect(sent, isNull);
  });

  testWidgets('sends the chosen size and charges what it adds', (tester) async {
    String? sent;
    await _pump(
      tester,
      _pizza(),
      onAdd: (_, _, _, variantId) => sent = variantId,
    );

    await tester.tap(find.text('Большая'));
    await tester.pump();

    // 80 for the pizza, 40 for the size.
    expect(find.textContaining('120'), findsWidgets);

    await tester.tap(find.text('В корзину'));
    await tester.pump();

    expect(sent, 'v-l');
  });

  testWidgets('the smallest size adds nothing to the price', (tester) async {
    await _pump(tester, _pizza());

    await tester.tap(find.text('Маленькая'));
    await tester.pump();

    expect(find.textContaining('80'), findsWidgets);
  });

  testWidgets('names the size in the console language, not the one typed', (
    tester,
  ) async {
    await _pump(tester, _pizza());

    // The console is in Russian; the base name on the row is English.
    expect(find.text('Большая'), findsOneWidget);
    expect(find.text('Large'), findsNothing);
  });

  testWidgets('falls back to the base name where a language is blank', (
    tester,
  ) async {
    await _pump(
      tester,
      _pizza(variants: const [DishVariant(id: 'v1', nameEn: '30 cm')]),
    );

    expect(find.text('30 cm'), findsOneWidget);
  });

  testWidgets('treats an empty translation as no translation', (tester) async {
    // Null is what this app writes, but a row arriving over sync from the
    // website can carry an empty string, and a blank chip is unpickable.
    await _pump(
      tester,
      _pizza(
        variants: const [DishVariant(id: 'v1', nameEn: '30 cm', nameRu: '  ')],
      ),
    );

    expect(find.text('30 cm'), findsOneWidget);
  });

  testWidgets('a dish with no sizes adds as it always did', (tester) async {
    var added = false;
    String? sent = 'untouched';
    await _pump(
      tester,
      _pizza(variants: const []),
      onAdd: (_, _, _, variantId) {
        added = true;
        sent = variantId;
      },
    );

    expect(find.text('Выберите порцию'), findsNothing);
    await tester.tap(find.text('В корзину'));
    await tester.pump();

    expect(added, isTrue);
    expect(sent, isNull);
  });
}
