// Меню в управлении открывается свёрнутым, поиск находит внутри свёрнутого, а
// «Удалить» — это удалить (Расул, 24 дек 2026).
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/menu_control/categories/categories_tab.dart';
import 'package:tap_console/screens/menu_control/shared/menu_control_section.dart';

class _Manager extends AuthProvider {
  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000001',
    username: 'admin',
    roleId: 'r1',
    roleName: 'BRANCH_ADMIN',
    branchId: 'b1',
    mustChangePin: false,
    permissions: const [
      AppPermissions.menuManage,
      AppPermissions.menuSetActive,
    ],
  );
}

class _MenuControl extends MenuControlBloc {
  _MenuControl() {
    emit(
      const MenuControlState(
        categories: [
          Category(id: 1, name: 'Drinks', nameRu: 'Напитки', products: []),
          Category(
            id: 2,
            name: 'Tea',
            nameRu: 'Чай',
            parentCategoryId: 1,
            products: [
              Product(id: 1, name: 'Green', nameRu: 'Зелёный', price: 5),
            ],
          ),
          Category(
            id: 3,
            name: 'Soups',
            nameRu: 'Супы',
            products: [
              Product(id: 2, name: 'Borsch', nameRu: 'Борщ', price: 9),
            ],
          ),
        ],
      ),
    );
  }

  final sent = <MenuControlEvent>[];

  @override
  void add(MenuControlEvent event) => sent.add(event);

  void show(MenuControlState s) => emit(s);
}

class _Menu extends MenuBloc {
  int reloads = 0;

  @override
  void add(MenuEvent event) {
    if (event is MenuLoadCategories) reloads++;
  }
}

void main() {
  late _MenuControl control;
  late _Menu menu;

  Future<void> pump(WidgetTester tester) async {
    LanguageProvider.instance.setLanguage('ru');
    tester.view.physicalSize = const Size(1600, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    control = _MenuControl();
    menu = _Menu();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<LanguageProvider>.value(
            value: LanguageProvider.instance,
          ),
          ChangeNotifierProvider<AuthProvider>(create: (_) => _Manager()),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<MenuControlBloc>(create: (_) => control),
            BlocProvider<MenuBloc>(create: (_) => menu),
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
              body: CategoriesTab(
                onSectionSelected: (_) {},
                visibleSections: MenuControlSection.values,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('открывается свёрнутым, раскрывается нажатием', (tester) async {
    await pump(tester);
    expect(find.text('Напитки'), findsOneWidget);
    expect(find.text('Супы'), findsOneWidget);
    expect(find.text('Чай'), findsNothing);
    expect(find.text('Борщ'), findsNothing);

    await tester.tap(find.text('Напитки'));
    await tester.pumpAndSettle();
    expect(find.text('Чай'), findsOneWidget);
    expect(find.text('Зелёный'), findsNothing);

    // Раскрытое помнится, пока экран жив: перечитали меню — папка открыта.
    control.show(control.state.copyWith(isLoading: true));
    control.show(control.state.copyWith(isLoading: false));
    await tester.pumpAndSettle();
    expect(find.text('Чай'), findsOneWidget);
  });

  testWidgets('поиск достаёт блюдо из свёрнутой папки', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), 'зелён');
    await tester.pumpAndSettle();
    expect(find.text('Зелёный'), findsOneWidget);
    expect(find.text('Супы'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('Зелёный'), findsNothing);
    expect(find.text('Супы'), findsOneWidget);
  });

  testWidgets('удаление папки называет, что внутри, и удаляет с содержимым', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.text('Удалить папку'), findsOneWidget);
    expect(find.textContaining('1 категория, 1 блюдо'), findsOneWidget);
    expect(control.sent.whereType<MenuControlDeleteCategory>(), isEmpty);

    await tester.tap(find.text('Удалить вместе с содержимым'));
    await tester.pumpAndSettle();
    expect(control.sent.whereType<MenuControlDeleteCategory>(), [
      const MenuControlDeleteCategory(1, withContents: true),
    ]);
  });

  testWidgets('после удаления экран продажи перечитывает меню', (tester) async {
    await pump(tester);
    control.show(control.state.copyWith(isDeleting: true));
    control.show(control.state.copyWith(isDeleting: false));
    await tester.pumpAndSettle();
    expect(menu.reloads, 1);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('старый бокс только скрыл — касса так и говорит', (tester) async {
    await pump(tester);
    control.show(control.state.copyWith(isDeleting: true));
    control.show(
      control.state.copyWith(isDeleting: false, error: kCategoryOnlyHidden),
    );
    await tester.pump();
    // Сообщение рисуется кадром позже, чем приходит состояние.
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('только скрыта'), findsOneWidget);
  });
}
