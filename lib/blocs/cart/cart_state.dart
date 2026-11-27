import 'package:tap_console/models/cart_item.dart';
import 'package:equatable/equatable.dart';
import '../../models/models.dart';

class CartState extends Equatable {
  final List<CartItem> items;
  final OrderType orderType;
  final String? orderNote;

  /// Display label for the chosen table.
  final String? tableNumber;

  /// The table's UUID, which is what POST /orders wants. The label alone was
  /// never enough to open a dine-in order from the counter.
  final String? tableId;
  final String? customerName;
  final String? customerPhone;
  final String? deliveryAddress;
  final bool? isExpanded;
  final bool isCreatingOrder;
  final String? orderError;

  /// The per-shift number of the order just sent, for the receipt on screen.
  /// It is what the guest and the kitchen call the order by, and the basket is
  /// cleared by then and cannot be asked.
  final int? lastOrderNumber;

  /// What the server says this basket comes to, or null when it has not been
  /// priced yet — an empty basket, a quote still in flight, or a server that
  /// could not be reached. The local sum stands in until it arrives; it is
  /// the same figure minus any promotion.
  final CartQuote? quote;

  /// Id of the order this till just opened. Handed to OrderProvider so the
  /// socket event that follows does not announce, to the cashier who made it,
  /// an order they are looking at.
  final String? lastOrderId;
  const CartState({
    this.items = const [],
    this.orderType = OrderType.dineIn,
    this.orderNote,
    this.tableNumber,
    this.tableId,
    this.customerName,
    this.customerPhone,
    this.deliveryAddress,
    this.isExpanded,
    this.isCreatingOrder = false,
    this.lastOrderNumber,
    this.lastOrderId,
    this.orderError,
    this.quote,
  });

  /// What the basket comes to on this screen.
  ///
  /// The trip itself is the branch's price, not a figure this till knows: it
  /// is read from the branch on the box, and arrives here with the quote. So
  /// it is added once it is known and not guessed before — a till that
  /// invented ten manats showed one number and charged another.
  double get totalAmount {
    final itemsTotal = items.fold(0.0, (sum, item) => sum + item.lineTotal);
    if (orderType == OrderType.delivery) {
      return itemsTotal + (quote?.deliveryFee ?? 0);
    }
    return itemsTotal;
  }

  int get itemCount => items.length;

  CartState copyWith({
    List<CartItem>? items,
    OrderType? orderType,
    String? orderNote,
    String? tableNumber,
    String? tableId,
    bool clearTable = false,
    String? customerName,
    String? customerPhone,
    String? deliveryAddress,
    bool? isExpanded,
    bool? isCreatingOrder,
    int? lastOrderNumber,
    String? lastOrderId,
    String? orderError,
    CartQuote? quote,
    bool clearQuote = false,
  }) {
    final newItems = items ?? this.items;
    return CartState(
      items: newItems,
      orderType: orderType ?? this.orderType,
      orderNote: orderNote ?? this.orderNote,
      tableNumber: clearTable ? null : (tableNumber ?? this.tableNumber),
      tableId: clearTable ? null : (tableId ?? this.tableId),
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      isExpanded: isExpanded ?? this.isExpanded,
      isCreatingOrder: isCreatingOrder ?? this.isCreatingOrder,
      lastOrderNumber: lastOrderNumber ?? this.lastOrderNumber,
      lastOrderId: lastOrderId ?? this.lastOrderId,
      orderError: orderError,
      quote: clearQuote ? null : (quote ?? this.quote),
    );
  }

  /// Total quantity per product (across all lines)
  Map<int, int> get quantities {
    final Map<int, int> q = {};
    for (final item in items) {
      q[item.product.id] = (q[item.product.id] ?? 0) + item.quantity;
    }
    return q;
  }

  /// Find first cart line for a product (for product card +/-)
  CartItem? firstLineForProduct(int productId) {
    try {
      return items.firstWhere((i) => i.product.id == productId);
    } catch (_) {
      return null;
    }
  }

  /// Check if cart is empty
  bool get isEmpty => items.isEmpty;

  /// Check if cart is valid for order creation
  bool get isValid {
    if (isEmpty) return false;
    if (orderType == OrderType.dineIn && tableId == null) return false;
    if (orderType == OrderType.delivery &&
        (deliveryAddress == null || deliveryAddress!.isEmpty)) {
      return false;
    }
    return true;
  }

  @override
  List<Object?> get props => [
    items,
    orderType,
    orderNote,
    tableNumber,
    tableId,
    customerName,
    customerPhone,
    deliveryAddress,
    totalAmount,
    itemCount,
    isExpanded,
    isCreatingOrder,
    lastOrderNumber,
    lastOrderId,
    orderError,
    // Without this the till would not repaint when the server's figure
    // arrives: the basket itself has not changed, only what it costs.
    quote,
  ];
}
