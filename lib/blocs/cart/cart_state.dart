import 'package:tap_console/models/cart_item.dart';
import 'package:equatable/equatable.dart';
import '../../models/models.dart';
import '../../utils/phone_input_formatter.dart';

class CartState extends Equatable {
  final List<CartItem> items;
  final OrderType orderType;
  final String? orderNote;

  /// Display label for the chosen table.
  final String? tableNumber;

  /// The table's UUID, which is what POST /orders wants. The label alone was
  /// never enough to open a dine-in order from the counter.
  final String? tableId;

  /// Отдельный счёт за занятым столом: сели другие гости, а прошлые ещё не
  /// заплатили.
  final bool newBill;

  /// Счёт стола, в который дописать, когда их несколько и выбран не
  /// основной. Null — как всегда: бокс кладёт в основной счёт стола.
  final String? billOrderId;
  final int? billOrderNumber;
  final String? customerName;
  final String? customerPhone;
  final String? deliveryAddress;

  /// Цена поездки, поставленная кассиром руками, или null — «как у
  /// филиала». Своей цифры по умолчанию здесь нет и быть не может: касса
  /// придумывала десятку, показывала 40 m там, где заказ стоил 30, и ровно
  /// из-за этого цену когда-то у неё забрали.
  final double? deliveryPrice;

  /// Район курьерской службы. С ним цена поездки — её тариф, и своей цены
  /// ([deliveryPrice]) у заказа нет.
  final DeliveryRegion? deliveryRegion;

  /// Приготовить к 18:30 — стол, с собой, доставка. null — «как можно
  /// скорее». Кухня получает такой заказ за 30 минут до времени (бокс 1.1.9).
  final DateTime? scheduledFor;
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
    this.newBill = false,
    this.billOrderId,
    this.billOrderNumber,
    this.customerName,
    this.customerPhone,
    this.deliveryAddress,
    this.deliveryPrice,
    this.deliveryRegion,
    this.scheduledFor,
    this.isExpanded,
    this.isCreatingOrder = false,
    this.lastOrderNumber,
    this.lastOrderId,
    this.orderError,
    this.quote,
  });

  /// What the basket comes to on this screen.
  ///
  /// Цену поездки, которую кассир не ставил, назначает филиал: она приходит
  /// с ответом бокса и прибавляется, когда известна. Своей цифры касса не
  /// придумывает — так она показывала 40 m там, где заказ стоил 30.
  double get totalAmount {
    final itemsTotal = items.fold(0.0, (sum, item) => sum + item.lineTotal);
    if (orderType == OrderType.delivery) {
      return itemsTotal +
          (deliveryPrice ?? quote?.deliveryFee ?? deliveryRegion?.fee ?? 0);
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
    ({bool newBill, String? orderId, int? orderNumber})? bill,
    String? customerName,
    String? customerPhone,
    String? deliveryAddress,
    double? deliveryPrice,
    bool clearDeliveryPrice = false,
    DeliveryRegion? deliveryRegion,
    bool clearDeliveryRegion = false,
    DateTime? scheduledFor,
    bool clearScheduledFor = false,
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
      newBill: bill == null ? newBill : bill.newBill,
      billOrderId: bill == null ? billOrderId : bill.orderId,
      billOrderNumber: bill == null ? billOrderNumber : bill.orderNumber,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      deliveryPrice: clearDeliveryPrice
          ? null
          : (deliveryPrice ?? this.deliveryPrice),
      deliveryRegion: clearDeliveryRegion
          ? null
          : (deliveryRegion ?? this.deliveryRegion),
      scheduledFor: clearScheduledFor
          ? null
          : (scheduledFor ?? this.scheduledFor),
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

  /// Курьерская служба звонит гостю сама и без полного номера заказ не берёт.
  bool get regionNeedsPhone =>
      orderType == OrderType.delivery &&
      deliveryRegion != null &&
      !isFullTurkmenPhone(customerPhone);

  /// Check if cart is valid for order creation
  bool get isValid {
    if (isEmpty) return false;
    if (orderType == OrderType.dineIn && tableId == null) return false;
    if (orderType == OrderType.delivery &&
        (deliveryAddress == null || deliveryAddress!.isEmpty)) {
      return false;
    }
    if (regionNeedsPhone) return false;
    return true;
  }

  @override
  List<Object?> get props => [
    items,
    orderType,
    orderNote,
    tableNumber,
    tableId,
    newBill,
    billOrderId,
    customerName,
    customerPhone,
    deliveryAddress,
    deliveryPrice,
    deliveryRegion,
    scheduledFor,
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
