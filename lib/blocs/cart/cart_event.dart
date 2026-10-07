import 'package:equatable/equatable.dart';
import '../../models/models.dart';
import 'cart_state.dart';

abstract class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => [];
}

/// Add product to cart (optionally with selected modificator IDs / combo slots)
class CartAddProduct extends CartEvent {
  final Product product;
  final int quantity;
  final List<int> modificatorIds;
  final List<CartComboSlotSelection> comboSlotSelections;

  const CartAddProduct({
    required this.product,
    this.quantity = 1,
    this.modificatorIds = const [],
    this.comboSlotSelections = const [],
  });

  @override
  List<Object?> get props => [
    product,
    quantity,
    modificatorIds,
    comboSlotSelections,
  ];
}

/// Remove one cart line (product + modificator set + combo selections)
class CartRemoveProduct extends CartEvent {
  final int productId;
  final List<int> modificatorIds;
  final List<CartComboSlotSelection> comboSlotSelections;

  const CartRemoveProduct(
    this.productId, {
    this.modificatorIds = const [],
    this.comboSlotSelections = const [],
  });

  @override
  List<Object?> get props => [productId, modificatorIds, comboSlotSelections];
}

/// Update quantity for a cart line
class CartUpdateQuantity extends CartEvent {
  final int productId;
  final int quantity;
  final List<int> modificatorIds;
  final List<CartComboSlotSelection> comboSlotSelections;

  const CartUpdateQuantity({
    required this.productId,
    required this.quantity,
    this.modificatorIds = const [],
    this.comboSlotSelections = const [],
  });

  @override
  List<Object?> get props => [
    productId,
    quantity,
    modificatorIds,
    comboSlotSelections,
  ];
}

/// Increment quantity for line. If line keys null, use first line for product.
class CartIncrementProduct extends CartEvent {
  final int productId;
  final List<int>? modificatorIds;
  final List<CartComboSlotSelection>? comboSlotSelections;

  const CartIncrementProduct(
    this.productId, {
    this.modificatorIds,
    this.comboSlotSelections,
  });

  @override
  List<Object?> get props => [productId, modificatorIds, comboSlotSelections];
}

/// Decrement quantity for line. If line keys null, use first line for product.
class CartDecrementProduct extends CartEvent {
  final int productId;
  final List<int>? modificatorIds;
  final List<CartComboSlotSelection>? comboSlotSelections;

  const CartDecrementProduct(
    this.productId, {
    this.modificatorIds,
    this.comboSlotSelections,
  });

  @override
  List<Object?> get props => [productId, modificatorIds, comboSlotSelections];
}

/// Remove one modificator from a cart line
class CartRemoveModificator extends CartEvent {
  final int productId;
  final List<int> modificatorIds;
  final int modificatorIdToRemove;
  final List<CartComboSlotSelection> comboSlotSelections;

  const CartRemoveModificator({
    required this.productId,
    required this.modificatorIds,
    required this.modificatorIdToRemove,
    this.comboSlotSelections = const [],
  });

  @override
  List<Object?> get props => [
    productId,
    modificatorIds,
    modificatorIdToRemove,
    comboSlotSelections,
  ];
}

/// Clear all items from cart
class CartClear extends CartEvent {
  const CartClear();
}

/// Update order type
class CartUpdateOrderType extends CartEvent {
  final OrderType orderType;

  const CartUpdateOrderType(this.orderType);

  @override
  List<Object?> get props => [orderType];
}

/// Update order note
class CartUpdateNote extends CartEvent {
  final String? note;

  const CartUpdateNote(this.note);

  @override
  List<Object?> get props => [note];
}

/// Update table number (for dine-in orders)
class CartUpdateTableNumber extends CartEvent {
  final String? tableNumber;

  /// The table's UUID. Null clears the selection.
  final String? tableId;

  const CartUpdateTableNumber(this.tableNumber, {this.tableId});

  @override
  List<Object?> get props => [tableNumber, tableId];
}

/// Update customer name (for delivery orders)
class CartUpdateCustomerName extends CartEvent {
  final String? customerName;

  const CartUpdateCustomerName(this.customerName);

  @override
  List<Object?> get props => [customerName];
}

/// Update customer phone (for delivery orders)
class CartUpdateCustomerPhone extends CartEvent {
  final String? customerPhone;

  const CartUpdateCustomerPhone(this.customerPhone);

  @override
  List<Object?> get props => [customerPhone];
}

/// Update delivery address (for delivery orders)
class CartUpdateDeliveryAddress extends CartEvent {
  final String? deliveryAddress;

  const CartUpdateDeliveryAddress(this.deliveryAddress);

  @override
  List<Object?> get props => [deliveryAddress];
}

/// Update delivery price (for delivery orders)
class CartUpdateDeliveryPrice extends CartEvent {
  final double? deliveryPrice;

  const CartUpdateDeliveryPrice(this.deliveryPrice);

  @override
  List<Object?> get props => [deliveryPrice];
}

/// Update is expanded
class CartUpdateIsExpanded extends CartEvent {
  final bool isExpanded;

  const CartUpdateIsExpanded(this.isExpanded);

  @override
  List<Object?> get props => [isExpanded];
}

class CartCreateOrder extends CartEvent {
  final String? source;

  const CartCreateOrder({this.source});

  @override
  List<Object?> get props => [source];
}

/// Load an order into the cart for editing (replaces current cart content).
class CartLoadOrderForEdit extends CartEvent {
  final Order order;

  const CartLoadOrderForEdit(this.order);

  @override
  List<Object?> get props => [order];
}

/// Restore cart to a previous state (e.g. after closing order edit without saving).
class CartRestore extends CartEvent {
  final CartState state;

  const CartRestore(this.state);

  @override
  List<Object?> get props => [state];
}

/// Ask the server what the basket comes to. Raised by the bloc itself, a beat
/// after the basket last changed, rather than by a screen.
class CartQuoteRequested extends CartEvent {
  const CartQuoteRequested();

  @override
  List<Object?> get props => const [];
}
