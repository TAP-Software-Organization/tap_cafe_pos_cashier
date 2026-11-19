import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';

/// Две строки одного комбо с разными слотами — две разные строки.
///
/// «+» и «−» на строке корзины называют её целиком: блюдо, порцию, добавки
/// и выбор по слотам. Корзина же искала строку по блюду и порции, а у двух
/// комбо одного набора различаются только слоты — нажатие на второй строке
/// попадало в первую, и кассир прибавлял гостю не то комбо, которое выбрал.
const _comboUuid = '22222222-2222-4222-8222-222222222222';
const _slotId = '33333333-3333-4333-8333-333333333333';
const _burger = '44444444-4444-4444-8444-444444444444';
const _wrap = '55555555-5555-4555-8555-555555555555';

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

void main() {
  CartBloc makeBloc() => CartBloc(
    ordersApiService: _FakeOrdersApi(),
    quoteDebounce: Duration.zero,
  );

  Future<CartBloc> twoCombos() async {
    final bloc = makeBloc();
    addTearDown(bloc.close);
    final combo = _combo();

    bloc.add(
      CartAddProduct(product: combo, comboSlotSelections: _with(_burger)),
    );
    bloc.add(CartAddProduct(product: combo, comboSlotSelections: _with(_wrap)));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.items.length, 2, reason: 'слились в одну строку');
    return bloc;
  }

  int quantityOf(CartBloc bloc, String dishId) => bloc.state.items
      .firstWhere((i) => i.comboSlotSelections.first.dishId == dishId)
      .quantity;

  test('«+» прибавляет тому комбо, на котором нажали', () async {
    final bloc = await twoCombos();

    bloc.add(
      CartIncrementProduct(
        bloc.state.items.first.product.id,
        comboSlotSelections: _with(_wrap),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(quantityOf(bloc, _wrap), 2);
    expect(quantityOf(bloc, _burger), 1, reason: 'прибавилось не тому комбо');
  });

  test('«−» убавляет то комбо, на котором нажали', () async {
    final bloc = await twoCombos();
    final id = bloc.state.items.first.product.id;

    bloc.add(CartIncrementProduct(id, comboSlotSelections: _with(_wrap)));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    bloc.add(CartDecrementProduct(id, comboSlotSelections: _with(_wrap)));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(quantityOf(bloc, _wrap), 1);
    expect(quantityOf(bloc, _burger), 1, reason: 'убавилось не у того комбо');
  });

  test('а последняя «−» убирает именно свою строку', () async {
    final bloc = await twoCombos();

    bloc.add(
      CartDecrementProduct(
        bloc.state.items.first.product.id,
        comboSlotSelections: _with(_wrap),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.items, hasLength(1));
    expect(bloc.state.items.single.comboSlotSelections.first.dishId, _burger);
  });
}
