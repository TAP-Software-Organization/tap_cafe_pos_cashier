// A dish nobody has described is marked in the list where it is edited.
//
// A dish may not be created without a tech card, so the mark is for the two
// ways one gets here anyway: a menu that predates the rule, and a dish an
// older box wrote straight through replication — the one door the rule
// leaves open on purpose, rather than dropping a cafe's menu. Either way the
// dish sells and deducts nothing, and the shelf drifts from the day it
// appeared. A cafe that cannot see which dishes those are finds out at the
// next stocktake.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/menu_control/menu_control_bloc.dart';
import 'package:tap_console/blocs/menu_control/menu_control_state.dart';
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
  nameRu: 'Горячие напитки',
  products: const [
    Product(id: 1, name: 'Plov', nameRu: 'Плов', price: 50),
    Product(id: 2, name: 'Tea', nameRu: 'Чай', price: 5, hasTechCard: false),
  ],
);

class _StubMenuControlBloc extends MenuControlBloc {
  _StubMenuControlBloc() {
    emit(MenuControlState(categories: [_category()]));
  }
}

final AppLocalizations _ru = lookupAppLocalizations(const Locale('ru'));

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
        create: (_) => _StubMenuControlBloc(),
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
              child: CategorySection(
                category: _category(),
                index: 0,
                isExpanded: true,
                onToggleExpanded: () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('блюдо без техкарты помечено, с техкартой — нет', (tester) async {
    await _pump(tester);

    expect(find.text(_ru.dishNoTechCard), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(DishRow, 'Плов'),
        matching: find.text(_ru.dishNoTechCard),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.widgetWithText(DishRow, 'Чай'),
        matching: find.text(_ru.dishNoTechCard),
      ),
      findsOneWidget,
    );
  });

  testWidgets('старый бокс ничего не присылает — и список молчит', (
    tester,
  ) async {
    // Отсутствие поля — это не «у всех блюд нет техкарты». Касса, обновлённая
    // раньше бокса, иначе покрасила бы красным всё меню кафе.
    expect(const Product(id: 3, name: 'Shurpa', price: 30).hasTechCard, isTrue);
  });
}
