import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/dish_composition.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/widgets/item_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// «Состав» в листе блюда: названия продуктов из техкарты, без граммовки.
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

const _pizzaUuid = '77777777-7777-4777-8777-777777777777';

Product _pizza() {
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
    variants: const [
      DishVariant(id: 'v-s', nameEn: 'Small', nameRu: 'Маленькая'),
      DishVariant(id: 'v-l', nameEn: 'Large', nameRu: 'Большая', sortOrder: 1),
    ],
  );
}

Future<void> _pump(
  WidgetTester tester,
  Future<List<DishCompositionItem>> Function(String, String?) load,
) async {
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
            product: _pizza(),
            onAddToCart: (_, _, _, _) {},
            onClose: () {},
            loadComposition: load,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  test('название по языку, с запасным на другие', () {
    final items = DishCompositionItem.listFromResponse({
      'items': [
        {'nameEn': 'Cheese', 'nameRu': 'Сыр', 'nameTm': 'Peýnir'},
        {'nameEn': 'Basil', 'nameRu': null, 'nameTm': ''},
        'мусор',
        {'nameEn': ' '},
      ],
    });
    expect(items, hasLength(2));
    expect(items[0].nameForLang('tm'), 'Peýnir');
    expect(items[1].nameForLang('ru'), 'Basil');
    expect(items[1].nameForLang('tm'), 'Basil');
    expect(DishCompositionItem.listFromResponse(null), isEmpty);
  });

  testWidgets('показывает состав и перезапрашивает при смене порции', (
    tester,
  ) async {
    final asked = <String?>[];
    await _pump(tester, (dishId, variantId) async {
      expect(dishId, _pizzaUuid);
      asked.add(variantId);
      return variantId == 'v-l'
          ? const [
              DishCompositionItem(nameRu: 'Сыр'),
              DishCompositionItem(nameRu: 'Салями'),
            ]
          : const [DishCompositionItem(nameRu: 'Сыр')];
    });

    expect(find.text('Состав'), findsOneWidget);
    expect(find.text('Сыр'), findsOneWidget);

    await tester.tap(find.text('Большая'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Сыр, Салями'), findsOneWidget);

    // Обратно на маленькую — из кэша, без второго запроса.
    await tester.tap(find.text('Маленькая'));
    await tester.pump();
    expect(find.text('Сыр'), findsOneWidget);
    expect(asked, ['v-s', 'v-l']);
  });

  testWidgets('старый бокс или ошибка — блока нет', (tester) async {
    await _pump(tester, (_, _) async => throw Exception('404'));
    expect(find.text('Состав'), findsNothing);
  });

  testWidgets('пустой состав — блока нет', (tester) async {
    await _pump(tester, (_, _) async => const []);
    expect(find.text('Состав'), findsNothing);
  });
}
