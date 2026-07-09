import 'package:baytown_admin/models/cart_item.dart';
import 'package:baytown_admin/models/cart_order.dart';
import 'package:baytown_admin/services/api_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/models.dart';
import 'cart_event.dart';
import 'cart_state.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  ApiService apiService = ApiService();

  CartBloc() : super(const CartState()) {
    on<CartAddProduct>(_onAddProduct);
    on<CartRemoveProduct>(_onRemoveProduct);
    on<CartUpdateQuantity>(_onUpdateQuantity);
    on<CartIncrementProduct>(_onIncrementProduct);
    on<CartDecrementProduct>(_onDecrementProduct);
    on<CartRemoveModificator>(_onRemoveModificator);
    on<CartClear>(_onClear);
    on<CartUpdateOrderType>(_onUpdateOrderType);
    on<CartUpdateNote>(_onUpdateNote);
    on<CartUpdateDeliveryPrice>(_onUpdateDeliveryPrice);
    on<CartUpdateIsExpanded>(_onUpdateIsExpanded);
    on<CartCreateOrder>(_onCreateOrder);
    on<CartLoadOrderForEdit>(_onLoadOrderForEdit);
    on<CartRestore>(_onRestore);
  }

  void _onAddProduct(CartAddProduct event, Emitter<CartState> emit) {
    final modIds = event.modificatorIds;
    final existingIndex = state.items.indexWhere(
      (item) =>
          item.product.id == event.product.id &&
          listEquals(item.modificatorIds, modIds),
    );

    List<CartItem> newItems;
    if (existingIndex >= 0) {
      newItems = List.from(state.items);
      newItems[existingIndex] = newItems[existingIndex].copyWith(
        quantity: newItems[existingIndex].quantity + event.quantity,
      );
    } else {
      newItems = [
        ...state.items,
        CartItem(
          product: event.product,
          quantity: event.quantity,
          modificatorIds: modIds,
        ),
      ];
    }

    emit(state.copyWith(items: newItems));
  }

  void _onRemoveProduct(CartRemoveProduct event, Emitter<CartState> emit) {
    final newItems = state.items.where((item) {
      if (item.product.id != event.productId) return true;
      return !listEquals(item.modificatorIds, event.modificatorIds);
    }).toList();
    emit(state.copyWith(items: newItems));
  }

  void _onUpdateQuantity(CartUpdateQuantity event, Emitter<CartState> emit) {
    if (event.quantity <= 0) {
      add(CartRemoveProduct(event.productId,
          modificatorIds: event.modificatorIds));
      return;
    }

    final newItems = state.items.map((item) {
      if (item.product.id == event.productId &&
          listEquals(item.modificatorIds, event.modificatorIds)) {
        return item.copyWith(quantity: event.quantity);
      }
      return item;
    }).toList();

    emit(state.copyWith(items: newItems));
  }

  void _onIncrementProduct(
    CartIncrementProduct event,
    Emitter<CartState> emit,
  ) {
    final line = state.firstLineForProduct(event.productId);
    if (line == null) return;
    final modIds = event.modificatorIds ?? line.modificatorIds;
    add(
      CartAddProduct(
        product: line.product,
        quantity: 1,
        modificatorIds: modIds,
      ),
    );
  }

  void _onDecrementProduct(
    CartDecrementProduct event,
    Emitter<CartState> emit,
  ) {
    final line = state.firstLineForProduct(event.productId);
    if (line == null) return;
    final modIds = event.modificatorIds ?? line.modificatorIds;
    final currentQuantity = line.quantity;
    if (currentQuantity > 1) {
      add(
        CartUpdateQuantity(
          productId: event.productId,
          quantity: currentQuantity - 1,
          modificatorIds: modIds,
        ),
      );
    } else {
      add(CartRemoveProduct(event.productId, modificatorIds: modIds));
    }
  }

  void _onRemoveModificator(
    CartRemoveModificator event,
    Emitter<CartState> emit,
  ) {
    final newModIds = event.modificatorIds
        .where((id) => id != event.modificatorIdToRemove)
        .toList();

    // Find the line we're modifying and compute updated line
    final lineIndex = state.items.indexWhere((item) =>
        item.product.id == event.productId &&
        listEquals(item.modificatorIds, event.modificatorIds));
    if (lineIndex < 0) return;

    final line = state.items[lineIndex];
    final updatedQuantity = line.quantity;
    final updatedModIds = newModIds;

    // Check if another line already exists with same product + newModIds (merge)
    final mergeIndex = state.items.indexWhere((item) =>
        item.product.id == event.productId &&
        listEquals(item.modificatorIds, updatedModIds) &&
        state.items.indexOf(item) != lineIndex);

    List<CartItem> newItems;
    if (mergeIndex >= 0) {
      // Merge: remove current line and add its quantity to the existing line
      final existingLine = state.items[mergeIndex];
      newItems = [];
      for (int i = 0; i < state.items.length; i++) {
        if (i == lineIndex) continue;
        if (i == mergeIndex) {
          newItems.add(existingLine.copyWith(
            quantity: existingLine.quantity + updatedQuantity,
          ));
        } else {
          newItems.add(state.items[i]);
        }
      }
    } else {
      // No merge: update the line in place
      newItems = state.items.map((item) {
        if (item.product.id == event.productId &&
            listEquals(item.modificatorIds, event.modificatorIds)) {
          return item.copyWith(modificatorIds: updatedModIds);
        }
        return item;
      }).toList();
    }

    emit(state.copyWith(items: newItems));
  }

  void _onClear(CartClear event, Emitter<CartState> emit) {
    emit(const CartState());
  }

  void _onUpdateOrderType(CartUpdateOrderType event, Emitter<CartState> emit) {
    // When switching to delivery, set default delivery price if not set
    final deliveryPrice = event.orderType == OrderType.delivery
        ? (state.deliveryPrice ?? CartState.defaultDeliveryPrice)
        : state.deliveryPrice;
    emit(
      state.copyWith(
        orderType: event.orderType,
        tableNumber: event.orderType == OrderType.dineIn
            ? state.tableNumber
            : null,
        deliveryAddress: event.orderType == OrderType.delivery
            ? state.deliveryAddress
            : null,
        customerName: event.orderType == OrderType.delivery
            ? state.customerName
            : null,
        customerPhone: event.orderType == OrderType.delivery
            ? state.customerPhone
            : null,
        deliveryPrice: event.orderType == OrderType.delivery
            ? deliveryPrice
            : null,
      ),
    );
  }

  void _onUpdateDeliveryPrice(
    CartUpdateDeliveryPrice event,
    Emitter<CartState> emit,
  ) {
    emit(state.copyWith(deliveryPrice: event.deliveryPrice));
  }

  void _onUpdateIsExpanded(
    CartUpdateIsExpanded event,
    Emitter<CartState> emit,
  ) {
    emit(state.copyWith(isExpanded: event.isExpanded));
  }

  void _onUpdateNote(CartUpdateNote event, Emitter<CartState> emit) {
    emit(state.copyWith(orderNote: event.note));
  }

  void _onLoadOrderForEdit(
    CartLoadOrderForEdit event,
    Emitter<CartState> emit,
  ) {
    final order = event.order;
    final cartItems = <CartItem>[];
    for (final oi in order.items) {
      final product = oi.product;
      if (product == null) continue;
      final modIds = <int>[];
      for (final snap in oi.modificators) {
        Modificator? found;
        for (final m in product.modificators) {
          if (m.nameTm == snap.nameTm ||
              m.nameRu == snap.nameRu ||
              m.nameEn == snap.nameEn) {
            found = m;
            break;
          }
        }
        if (found != null) modIds.add(found.id);
      }
      modIds.sort();
      cartItems.add(CartItem(
        product: product,
        quantity: oi.quantity,
        modificatorIds: modIds,
      ));
    }
    emit(CartState(
      items: cartItems,
      orderType: order.type,
      orderNote: order.notes,
      deliveryPrice: order.deliveryPrice,
      isExpanded: true,
    ));
  }

  void _onRestore(CartRestore event, Emitter<CartState> emit) {
    emit(event.state);
  }

  void _onCreateOrder(CartCreateOrder event, Emitter<CartState> emit) async {
    emit(state.copyWith(isCreatingOrder: true, orderError: null));
    
    try {
      if (state.items.isEmpty) {
        emit(state.copyWith(
          isCreatingOrder: false,
          orderError: 'Cart is empty. Please add items before creating an order.',
        ));
        return;
      }

      List<CartOrderItem> items = state.items
          .map(
            (item) => CartOrderItem(
              productId: item.product.id,
              quantity: item.quantity,
              modificatorIds: item.modificatorIds,
            ),
          )
          .toList();
      
      final deliveryPrice = state.orderType == OrderType.delivery
          ? (state.deliveryPrice ?? CartState.defaultDeliveryPrice)
          : null;
      CartOrder cartOrder = CartOrder(
        items: items,
        paymentMethod: 'Cash',
        source: event.source ?? 'Admin',
        device: 'POS',
        type: state.orderType.value,
        notes: state.orderNote?.trim().isEmpty == true
            ? null
            : state.orderNote?.trim(),
        deliveryPrice: deliveryPrice,
      );
      
      print('🛒 Creating order: ${cartOrder.toJson()}');
      
      final response = await apiService.createOrder(cartOrder);
      
      if (response) {
        print('✅ Order created successfully');
        emit(state.copyWith(isCreatingOrder: false, orderError: null));
        add(CartClear());
      } else {
        emit(state.copyWith(
          isCreatingOrder: false,
          orderError: 'Failed to create order. Please try again.',
        ));
      }
    } on ApiException catch (e) {
      print('❌ API Error creating order: ${e.message}');
      String userMessage = e.message;
      
      // Provide more helpful messages for common errors
      if (e.message.contains('duplicate') || e.message.contains('unique')) {
        userMessage = 'Order number already exists. Please try again.';
      } else if (e.message.contains('500') || e.message.contains('Server error')) {
        userMessage = 'Server error occurred. Please check:\n'
            '• Backend server is running\n'
            '• Product IDs are valid\n'
            '• Database connection is working\n\n'
            'Error: ${e.message}';
      } else if (e.message.contains('404')) {
        userMessage = 'One or more products not found. Please refresh the menu.';
      } else if (e.message.contains('400')) {
        userMessage = 'Invalid order data: ${e.message}';
      }
      
      emit(state.copyWith(
        isCreatingOrder: false,
        orderError: userMessage,
      ));
    } catch (e) {
      print('❌ Unexpected error creating order: $e');
      print('❌ Error type: ${e.runtimeType}');
      emit(state.copyWith(
        isCreatingOrder: false,
        orderError: 'An unexpected error occurred:\n${e.toString()}',
      ));
    }
  }
}
