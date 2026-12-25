import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/blocs/cart/cart_bloc.dart';
import 'package:tap_console/blocs/menu/menu_bloc.dart';
import 'package:tap_console/blocs/menu/menu_event.dart';
import 'package:tap_console/models/menu_catalog.dart';
import 'package:tap_console/models/menu_category.dart';
import 'package:tap_console/models/menu_dish.dart';
import 'package:tap_console/screens/menu_tab_screen.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/menu_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';

/// Counts how many times the till was asked for the catalog.
class _CountingMenuApi extends MenuApiService {
  int calls = 0;

  @override
  Future<MenuCatalog> getCatalog() async {
    calls++;
    return const MenuCatalog(
      categories: [
        MenuCategory(
          id: 'c1',
          branchId: 'b1',
          name: 'Drinks',
          sortOrder: 1,
          dishes: [
            MenuDish(
              id: 'd1',
              branchId: 'b1',
              categoryIds: ['c1'],
              name: 'Lemonade',
              price: 22,
            ),
          ],
        ),
      ],
      combos: [],
      promotions: [],
    );
  }
}

Future<void> _pump(WidgetTester tester, MenuBloc menu) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        BlocProvider<MenuBloc>.value(value: menu),
        BlocProvider<CartBloc>(create: (_) => CartBloc()),
      ],
      child: const MaterialApp(home: Scaffold(body: MenuTabScreen())),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a pull on the menu asks the till for the catalog again', (
    tester,
  ) async {
    // The console holds the menu it was handed at sign-in. A dish switched off
    // elsewhere stayed on this screen until the app was restarted.
    final api = _CountingMenuApi();
    final menu = MenuBloc(
      menuApiService: api,
      idRegistry: MenuIdRegistry.instance,
    );
    addTearDown(menu.close);

    menu.add(const MenuLoadCategories());
    await _pump(tester, menu);
    expect(api.calls, 1, reason: 'the first load is the sign-in one');

    await tester.fling(_menuScroll(), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(api.calls, 2);
  });

  testWidgets('the dishes stay on screen while the pull is loading', (
    tester,
  ) async {
    // The reload raises the same loading flag as the first load ever did, and
    // the screen used to answer it with a full-screen spinner: the menu a
    // cashier was ordering from went blank under their finger.
    final api = _CountingMenuApi();
    final menu = MenuBloc(
      menuApiService: api,
      idRegistry: MenuIdRegistry.instance,
    );
    addTearDown(menu.close);

    menu.add(const MenuLoadCategories());
    await _pump(tester, menu);
    expect(find.text('Lemonade'), findsOneWidget);

    menu.add(const MenuLoadCategories());
    await tester.pump();

    expect(find.text('Lemonade'), findsOneWidget);
  });
}

/// Прокрутка, за которую тянут меню: в «Стекле» сетка листается страницами,
/// и внутри `RefreshIndicator` уже не `CustomScrollView`.
Finder _menuScroll() => find
    .descendant(
      of: find.byType(RefreshIndicator),
      matching: find.byType(Scrollable),
    )
    .first;
