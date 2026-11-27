// Снимок блюда в списке «Управление» заполняет плитку, а не лежит в ней
// квадратиком.
//
// Внутри сорокавосьмиточечной плитки была ещё рамка в шесть точек, а снимок
// вписывался целиком: широкая фотография превращалась в полоску посреди
// пустого квадрата, и список блюд читался как список пустых плиток. Гость
// видит тот же снимок обрезанным по карточке — здесь он должен быть такой
// же.
import 'package:cached_network_image/cached_network_image.dart';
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

Category _category() => const Category(
  id: 1,
  name: 'Desserts',
  nameRu: 'Десерты',
  products: [
    Product(
      id: 1,
      name: 'Praga',
      nameRu: 'Прага',
      price: 25,
      imageUrl: '/uploads/praga.jpg',
    ),
  ],
);

class _StubMenuControlBloc extends MenuControlBloc {
  _StubMenuControlBloc() {
    emit(MenuControlState(categories: [_category()]));
  }
}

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
  await tester.pump();
}

void main() {
  testWidgets('снимок обрезается по плитке, а не вписывается в неё', (
    tester,
  ) async {
    await _pump(tester);

    final photo = tester.widget<CachedNetworkImage>(
      find.descendant(
        of: find.byType(DishRow),
        matching: find.byType(CachedNetworkImage),
      ),
    );

    expect(photo.fit, BoxFit.cover);
  });

  testWidgets('и занимает плитку целиком, без рамки внутри', (tester) async {
    await _pump(tester);

    final tile = tester.getSize(
      find.descendant(
        of: find.byType(DishRow),
        matching: find.byType(CachedNetworkImage),
      ),
    );

    expect(tile.width, 48);
    expect(tile.height, 48);
  });
}
