// «+» на строке комбо прибавляет именно ей.
//
// Кнопка слала событие без добавок и слотов, а корзина без них берёт первую
// строку этого блюда. У двух комбо одного набора различаются только слоты —
// кассир нажимал «+» на второй строке и прибавлял первое комбо.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/widgets/cart_item_card.dart';

const _comboUuid = '22222222-2222-4222-8222-222222222222';
const _slotId = '33333333-3333-4333-8333-333333333333';
const _burger = '44444444-4444-4444-8444-444444444444';
const _wrap = '55555555-5555-4555-8555-555555555555';

class _FakeOrdersApi implements OrdersApiService {
  @override
  Future<Map<String, dynamic>> quote(Map<String, dynamic> body) async => {
    'subtotal': '0.00',
    'discountTotal': '0.00',
    'promotions': <dynamic>[],
    'serviceCharge': '0.00',
    'deliveryFee': '0.00',
    'total': '0.00',
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Product _combo() {
  final registry = MenuIdRegistry.instance;
  registry.registerDishes([
    MenuDish(
      id: _comboUuid,
      branchId: 'b1',
      categoryIds: const [],
      name: 'Комбо дня',
      nameRu: 'Комбо дня',
      price: 100,
    ),
    MenuDish(
      id: _burger,
      branchId: 'b1',
      categoryIds: const [],
      name: 'Бургер',
      nameRu: 'Бургер',
      price: 50,
    ),
    MenuDish(
      id: _wrap,
      branchId: 'b1',
      categoryIds: const [],
      name: 'Ролл',
      nameRu: 'Ролл',
      price: 50,
    ),
  ]);
  return Product(
    id: registry.productIds.idFor(_comboUuid),
    name: 'Комбо дня',
    nameRu: 'Комбо дня',
    price: 100,
  );
}

List<CartComboSlotSelection> _with(String dishId) => [
  CartComboSlotSelection(comboSlotId: _slotId, dishId: dishId),
];

void main() {
  testWidgets('«+» в карточке прибавляет своей строке', (tester) async {
    LanguageProvider.instance.setLanguage('ru');
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final cart = CartBloc(
      ordersApiService: _FakeOrdersApi(),
      quoteDebounce: Duration.zero,
    );
    addTearDown(cart.close);

    final combo = _combo();
    cart.add(
      CartAddProduct(product: combo, comboSlotSelections: _with(_burger)),
    );
    cart.add(CartAddProduct(product: combo, comboSlotSelections: _with(_wrap)));

    await tester.pumpWidget(
      ChangeNotifierProvider<LanguageProvider>.value(
        value: LanguageProvider.instance,
        child: BlocProvider<CartBloc>.value(
          value: cart,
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
              body: BlocBuilder<CartBloc, CartState>(
                bloc: cart,
                builder: (context, state) => SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final item in state.items)
                        CartItemCard(item: item, isSmall: false),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(cart.state.items, hasLength(2));

    // Вторая строка — та, где в комбо лежит ролл.
    final second = find.ancestor(
      of: find.textContaining('Ролл'),
      matching: find.byType(CartItemCard),
    );
    await tester.tap(
      find.descendant(of: second, matching: find.byIcon(Icons.add)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    int quantityOf(String dishId) => cart.state.items
        .firstWhere((i) => i.comboSlotSelections.first.dishId == dishId)
        .quantity;

    expect(quantityOf(_wrap), 2);
    expect(quantityOf(_burger), 1, reason: 'прибавилось не тому комбо');
    expect(tester.takeException(), isNull);
  });
}
