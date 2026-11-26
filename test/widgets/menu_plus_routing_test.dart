import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/menu/menu_bloc.dart';
import 'package:tap_console/blocs/menu/menu_state.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/dish_variant.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/widgets/menu_product_card.dart';
import 'package:tap_console/widgets/menu_product_grid.dart';

/// What the plus on a dish does.
///
/// The till opened the details drawer for every dish alike — a second tap on
/// every line of every order. Only a size is genuinely required: the dish
/// has no price until one is picked, and the backend refuses the line
/// without it. Everything else has a sensible default, so the plus means
/// "one of those, as it comes".
class _LoadedMenu extends MenuBloc {
  _LoadedMenu(MenuState state) {
    emit(state);
  }
}

Product _plain() =>
    const Product(id: 1, name: 'Эспрессо', nameRu: 'Эспрессо', price: 12);

Product _withExtras() => const Product(
  id: 2,
  name: 'Латте',
  nameRu: 'Латте',
  price: 28,
  modificators: [
    Modificator(
      id: 1,
      name: 'Овсяное молоко',
      nameRu: 'Овсяное молоко',
      nameTm: 'Süle süýdi',
      nameEn: 'Oat milk',
      price: 3,
    ),
  ],
);

Product _withSizes() => const Product(
  id: 3,
  name: 'Капучино',
  nameRu: 'Капучино',
  price: 20,
  variants: [
    DishVariant(id: 'v-s', nameEn: 'S', nameRu: 'Маленький'),
    DishVariant(id: 'v-l', nameEn: 'L', nameRu: 'Большой', priceDelta: 8),
  ],
);

Future<({List<Product> added, List<Product> opened})> _pump(
  WidgetTester tester,
) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1344, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final added = <Product>[];
  final opened = <Product>[];

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
      ],
      child: BlocProvider<MenuBloc>(
        create: (_) => _LoadedMenu(
          MenuState(
            categories: [
              Category(
                id: 1,
                name: 'Кофе',
                nameRu: 'Кофе',
                products: [_plain(), _withExtras(), _withSizes()],
              ),
            ],
          ),
        ),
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
            body: MenuProductGrid(
              cartQuantities: const {},
              onActiveCategoryChanged: (_) {},
              onProductAdded: (product, [ids]) => added.add(product),
              onShowProductDetails: opened.add,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return (added: added, opened: opened);
}

/// The plus belonging to the card that names [dish] — by name rather than
/// by position, so the test says which dish it pressed.
Future<void> _plus(WidgetTester tester, String dish) async {
  final card = find.ancestor(
    of: find.text(dish),
    matching: find.byType(MenuProductCard),
  );
  final plus = find.descendant(of: card, matching: find.byIcon(Icons.add));
  await tester.tap(plus.first);
  await tester.pump();
}

void main() {
  testWidgets('a plain dish goes straight on the bill', (tester) async {
    final calls = await _pump(tester);

    await _plus(tester, 'Эспрессо');

    expect(calls.added.single.id, 1);
    expect(calls.opened, isEmpty);
  });

  testWidgets('a dish with extras goes on as it comes', (tester) async {
    // A cashier who needs oat milk on it taps the card instead.
    final calls = await _pump(tester);

    await _plus(tester, 'Латте');

    expect(calls.added.single.id, 2);
    expect(calls.opened, isEmpty);
  });

  testWidgets('a dish sold in sizes asks before it goes anywhere', (
    tester,
  ) async {
    final calls = await _pump(tester);

    await _plus(tester, 'Капучино');

    expect(calls.opened.single.id, 3);
    expect(calls.added, isEmpty);
  });
}
