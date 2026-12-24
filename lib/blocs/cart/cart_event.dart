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

  /// Which portion of the dish. Part of what makes a line a line: a large
  /// pizza and a small one are two lines, not one with a quantity of two.
  final String? variantId;

  const CartAddProduct({
    required this.product,
    this.quantity = 1,
    this.modificatorIds = const [],
    this.comboSlotSelections = const [],
    this.variantId,
  });

  @override
  List<Object?> get props => [
    product,
    quantity,
    modificatorIds,
    comboSlotSelections,
    variantId,
  ];
}

/// Remove one cart line (product + modificator set + combo selections)
class CartRemoveProduct extends CartEvent {
  final int productId;
  final List<int> modificatorIds;
  final List<CartComboSlotSelection> comboSlotSelections;
  final String? variantId;

  const CartRemoveProduct(
    this.productId, {
    this.modificatorIds = const [],
    this.comboSlotSelections = const [],
    this.variantId,
  });

  @override
  List<Object?> get props => [
    productId,
    modificatorIds,
    comboSlotSelections,
    variantId,
  ];
}

/// Update quantity for a cart line
class CartUpdateQuantity extends CartEvent {
  final int productId;
  final int quantity;
  final List<int> modificatorIds;
  final List<CartComboSlotSelection> comboSlotSelections;
  final String? variantId;

  const CartUpdateQuantity({
    required this.productId,
    required this.quantity,
    this.modificatorIds = const [],
    this.comboSlotSelections = const [],
    this.variantId,
  });

  @override
  List<Object?> get props => [
    productId,
    quantity,
    modificatorIds,
    comboSlotSelections,
    variantId,
  ];
}

/// Increment quantity for line. If line keys null, use first line for product.
class CartIncrementProduct extends CartEvent {
  final int productId;
  final List<int>? modificatorIds;
  final List<CartComboSlotSelection>? comboSlotSelections;

  /// Null means "whichever line of this dish comes first", the same as the
  /// other keys here — that is what a tap on the menu grid means.
  final String? variantId;

  const CartIncrementProduct(
    this.productId, {
    this.modificatorIds,
    this.comboSlotSelections,
    this.variantId,
  });

  @override
  List<Object?> get props => [
    productId,
    modificatorIds,
    comboSlotSelections,
    variantId,
  ];
}

/// Decrement quantity for line. If line keys null, use first line for product.
class CartDecrementProduct extends CartEvent {
  final int productId;
  final List<int>? modificatorIds;
  final List<CartComboSlotSelection>? comboSlotSelections;
  final String? variantId;

  const CartDecrementProduct(
    this.productId, {
    this.modificatorIds,
    this.comboSlotSelections,
    this.variantId,
  });

  @override
  List<Object?> get props => [
    productId,
    modificatorIds,
    comboSlotSelections,
    variantId,
  ];
}

/// Remove one modificator from a cart line
class CartRemoveModificator extends CartEvent {
  final int productId;
  final List<int> modificatorIds;
  final int modificatorIdToRemove;
  final List<CartComboSlotSelection> comboSlotSelections;
  final String? variantId;

  const CartRemoveModificator({
    required this.productId,
    required this.modificatorIds,
    required this.modificatorIdToRemove,
    this.comboSlotSelections = const [],
    this.variantId,
  });

  @override
  List<Object?> get props => [
    productId,
    modificatorIds,
    modificatorIdToRemove,
    comboSlotSelections,
    variantId,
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

/// На какой счёт занятого стола пойдут блюда: новый ([newBill]), названный
/// ([orderId]) или — без того и другого — основной, как было всегда.
class CartPickBill extends CartEvent {
  const CartPickBill({this.newBill = false, this.orderId, this.orderNumber});

  final bool newBill;
  final String? orderId;
  final int? orderNumber;

  @override
  List<Object?> get props => [newBill, orderId, orderNumber];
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

/// Цена поездки, поставленная руками. null — «как у филиала».
class CartUpdateDeliveryPrice extends CartEvent {
  final double? deliveryPrice;

  const CartUpdateDeliveryPrice(this.deliveryPrice);

  @override
  List<Object?> get props => [deliveryPrice];
}

/// Район курьерской службы. null — везёт курьер ресторана.
class CartUpdateDeliveryRegion extends CartEvent {
  final DeliveryRegion? region;

  const CartUpdateDeliveryRegion(this.region);

  @override
  List<Object?> get props => [region];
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

/// Приготовить к: к какому часу заказ должен быть готов. null — «как можно скорее».
class CartUpdateScheduledFor extends CartEvent {
  final DateTime? scheduledFor;

  const CartUpdateScheduledFor(this.scheduledFor);

  @override
  List<Object?> get props => [scheduledFor];
}
