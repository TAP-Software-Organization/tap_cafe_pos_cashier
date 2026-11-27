import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/cart/cart_state.dart';
import 'package:tap_console/models/cart_item.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/new_order_start.dart';

/// Что «Новый заказ» делает с корзиной.
///
/// Корзина на кассе одна. Кнопка стоит в списке доставок, где кассир
/// оказывается с трубкой у уха, и нажать её могут поверх набранного, но не
/// отправленного заказа для стола. Стереть такую корзину молча — потерять
/// чужую работу; спросить про пустую — заставить человека читать диалог ни
/// о чём.
void main() {
  CartItem line() =>
      CartItem(product: Product(id: 1, name: 'Чай', price: 10), quantity: 1);

  test('пустая корзина уходит в новый заказ без вопросов', () {
    expect(
      newOrderStart(const CartState(), OrderType.delivery),
      NewOrderStart.fresh,
    );
  });

  test('пустая корзина чистится, даже если в ней остался стол', () {
    // Кассир открыл стол, передумал и ничего не положил. Для доставки этот
    // стол — чужие данные, и начинать с ним нельзя.
    final leftovers = CartState(tableId: 't1', tableNumber: '4');

    expect(newOrderStart(leftovers, OrderType.delivery), NewOrderStart.fresh);
  });

  group('заказ для стола', () {
    test('корзина того же стола — это он и есть', () {
      // Кассир отошёл, вернулся к шестому столу и нажал плюс снова.
      final going = CartState(
        items: [line()],
        orderType: OrderType.dineIn,
        tableId: 't6',
        tableNumber: '6',
      );

      expect(
        newOrderStart(going, OrderType.dineIn, tableId: 't6'),
        NewOrderStart.resume,
      );
    });

    test('корзина другого стола — чужая работа, спрашиваем', () {
      // Набранное для шестого нельзя молча отдать четвёртому: это ровно та
      // же потеря, что и стёртая доставка.
      final going = CartState(
        items: [line()],
        orderType: OrderType.dineIn,
        tableId: 't6',
        tableNumber: '6',
      );

      expect(
        newOrderStart(going, OrderType.dineIn, tableId: 't4'),
        NewOrderStart.ask,
      );
    });

    test('набранная доставка у стола тоже спрашивает', () {
      final going = CartState(items: [line()], orderType: OrderType.delivery);

      expect(
        newOrderStart(going, OrderType.dineIn, tableId: 't4'),
        NewOrderStart.ask,
      );
    });

    test('пустая корзина уходит к столу без вопросов', () {
      final leftovers = CartState(tableId: 't6', tableNumber: '6');

      expect(
        newOrderStart(leftovers, OrderType.dineIn, tableId: 't4'),
        NewOrderStart.fresh,
      );
    });
  });

  test('набранная доставка — это она и есть, её не трогают', () {
    final going = CartState(
      items: [line()],
      orderType: OrderType.delivery,
      deliveryAddress: 'Ашхабад',
    );

    expect(newOrderStart(going, OrderType.delivery), NewOrderStart.resume);
  });

  test('набранный заказ для стола сначала показывают и спрашивают', () {
    final table = CartState(
      items: [line()],
      orderType: OrderType.dineIn,
      tableId: 't1',
    );

    expect(newOrderStart(table, OrderType.delivery), NewOrderStart.ask);
  });

  test('«с собой» поверх доставки — тоже чужой заказ', () {
    final delivery = CartState(items: [line()], orderType: OrderType.delivery);

    expect(newOrderStart(delivery, OrderType.takeaway), NewOrderStart.ask);
  });
}
