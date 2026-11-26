import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/order_type.dart';
import 'package:tap_console/services/orders_api_service.dart';

/// Кому везти заказ.
///
/// `CartUpdateCustomerPhone` и `CartUpdateCustomerName` были объявлены и
/// отправлялись из листа заказа, а подписки на них в блоке не было ни одной
/// строки. Кассир набирал телефон, поле его показывало, состояние корзины
/// оставалось пустым — и она писала «укажите телефон» прямо над полем, в
/// которое телефон только что ввели. Кнопка не оживала, и доставку с кассы
/// нельзя было создать ни разу.
///
/// Эти проверки держат само соединение: событие — состояние. Их отсутствие и
/// позволило двум событиям уехать в никуда.
class _SilentOrdersApi implements OrdersApiService {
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
    ordersApiService: _SilentOrdersApi(),
    quoteDebounce: Duration.zero,
  );

  test('телефон клиента доходит до корзины', () async {
    final cart = makeBloc();

    cart.add(const CartUpdateCustomerPhone('63 310313'));
    await Future<void>.delayed(Duration.zero);

    expect(cart.state.customerPhone, '63 310313');
    await cart.close();
  });

  test('имя клиента доходит до корзины', () async {
    final cart = makeBloc();

    cart.add(const CartUpdateCustomerName('Расул'));
    await Future<void>.delayed(Duration.zero);

    expect(cart.state.customerName, 'Расул');
    await cart.close();
  });

  test(
    'смена типа заказа на доставку сохраняет уже введённые данные',
    () async {
      // Порядок, в котором это делает кассир: сначала выбирает доставку, потом
      // заполняет поля. Но лист переключает тип и после заполнения тоже, и
      // терять набранное на этом нельзя.
      final cart = makeBloc();
      cart.add(const CartUpdateCustomerPhone('63 310313'));
      await Future<void>.delayed(Duration.zero);

      cart.add(const CartUpdateOrderType(OrderType.delivery));
      await Future<void>.delayed(Duration.zero);

      expect(cart.state.customerPhone, '63 310313');
      await cart.close();
    },
  );
}
