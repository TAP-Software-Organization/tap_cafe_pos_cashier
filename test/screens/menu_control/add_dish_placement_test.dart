// Where the "add a dish" form turns up.
//
// It used to be built after the whole list of dishes. In a seeded category of
// three that is invisible; in a real cafe menu the admin pressed a button in
// the category header and the fields appeared a screenful below, out of sight,
// so the button looked broken.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/menu_control/menu_control_bloc.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/category.dart';
import 'package:tap_console/models/product.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/menu_control/categories/category_section.dart';
import 'package:tap_console/screens/menu_control/categories/dish_row.dart';

class _MenuManagerAuth extends AuthProvider {
  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000001',
    username: 'admin',
    roleId: 'r1',
    roleName: 'BRANCH_ADMIN',
    branchId: 'b1',
    mustChangePin: false,
    permissions: const [AppPermissions.menuManage],
  );
}

Category _category() => Category(
  id: 1,
  name: 'Hot Drinks',
  products: [
    for (var i = 1; i <= 6; i++)
      Product(id: i, name: 'Dish $i', nameRu: 'Блюдо $i', price: (10 + i).toDouble()),
  ],
);

Future<void> _pump(WidgetTester tester) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1600, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => _MenuManagerAuth()),
      ],
      child: BlocProvider<MenuControlBloc>(
        create: (_) => MenuControlBloc(),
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
            body: SingleChildScrollView(
              child: CategorySection(category: _category(), index: 0),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The row being created, as opposed to the six that already exist.
Finder _creatingRow() => find.byKey(const ValueKey('new_product'));

Future<void> _pressAddDish(WidgetTester tester) async {
  final button = find.text(
    AppLocalizations.of(tester.element(find.byType(CategorySection)))!.addDish,
  );
  expect(button, findsOneWidget, reason: 'кнопки «Добавить блюдо» нет');
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the form opens under the header, above the dishes', (
    tester,
  ) async {
    await _pump(tester);
    expect(_creatingRow(), findsNothing);

    await _pressAddDish(tester);

    expect(_creatingRow(), findsOneWidget);

    final formTop = tester.getTopLeft(_creatingRow()).dy;
    final rows = tester.widgetList<DishRow>(find.byType(DishRow));
    expect(rows.length, 7, reason: 'шесть блюд и форма');

    // Every existing dish sits below the form, so pressing the button in the
    // header puts the fields where the eye already is.
    for (final existing in rows.where((r) => !r.isCreating)) {
      final top = tester.getTopLeft(find.byWidget(existing)).dy;
      expect(
        top,
        greaterThan(formTop),
        reason: 'блюдо «${existing.product?.name}» оказалось выше формы',
      );
    }
  });

  testWidgets('a collapsed category opens itself rather than doing nothing', (
    tester,
  ) async {
    await _pump(tester);

    // Collapse it the way an admin would: by tapping the header.
    await tester.tap(find.text('Hot Drinks'));
    await tester.pumpAndSettle();
    expect(find.byType(DishRow), findsNothing, reason: 'категория не свернулась');

    await _pressAddDish(tester);

    // The button lives in the header and stays visible while collapsed, so it
    // has to open the category too — otherwise the press is swallowed.
    expect(_creatingRow(), findsOneWidget);
  });
}
