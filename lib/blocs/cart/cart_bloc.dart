import 'package:baytown_admin/models/cart_item.dart';
import 'package:baytown_admin/utils/menu_id_registry.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/models.dart';
import 'cart_event.dart';
import 'cart_state.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  final MenuIdRegistry _ids;

  CartBloc({MenuIdRegistry? idRegistry})
    : _ids = idRegistry ?? MenuIdRegistry.instance,
      super(const CartState()) {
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

  static List<CartComboSlotSelection> _sortedComboSelections(
    List<CartComboSlotSelection> selections,
  ) {
    return [...selections]
      ..sort((a, b) => a.comboSlotId.compareTo(b.comboSlotId));
  }

  List<CartComboSlotSelection> _defaultComboSelections(int productId) {
    final combo = _ids.comboForProductId(productId);
    if (combo == null) return const [];
    final selections = <CartComboSlotSelection>[];
    for (final slot in combo.slots) {
      if (slot.options.isEmpty) continue;
      final defaults = slot.options.where((o) => o.isDefault).toList();
      final option = defaults.isNotEmpty ? defaults.first : slot.options.first;
      selections.add(
        CartComboSlotSelection(
          comboSlotId: slot.id,
          dishId: option.dishId,
          priceDelta: option.priceDelta,
        ),
      );
    }
    return _sortedComboSelections(selections);
  }

  static bool _sameLine(
    CartItem item, {
    required int productId,
    required List<int> modificatorIds,
    required List<CartComboSlotSelection> comboSlotSelections,
  }) {
    return item.product.id == productId &&
        listEquals(item.modificatorIds, modificatorIds) &&
        listEquals(
          _sortedComboSelections(item.comboSlotSelections),
          _sortedComboSelections(comboSlotSelections),
        );
  }

  void _onAddProduct(CartAddProduct event, Emitter<CartState> emit) {
    final modIds = event.modificatorIds;
    var comboSelections = _sortedComboSelections(event.comboSlotSelections);
    if (comboSelections.isEmpty && _ids.isComboProduct(event.product.id)) {
      comboSelections = _defaultComboSelections(event.product.id);
    }
    final existingIndex = state.items.indexWhere(
      (item) => _sameLine(
        item,
        productId: event.product.id,
        modificatorIds: modIds,
        comboSlotSelections: comboSelections,
      ),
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
          comboSlotSelections: comboSelections,
        ),
      ];
    }

    emit(state.copyWith(items: newItems));
  }

  void _onRemoveProduct(CartRemoveProduct event, Emitter<CartState> emit) {
    final newItems = state.items
        .where(
          (item) => !_sameLine(
            item,
            productId: event.productId,
            modificatorIds: event.modificatorIds,
            comboSlotSelections: event.comboSlotSelections,
          ),
        )
        .toList();
    emit(state.copyWith(items: newItems));
  }

  void _onUpdateQuantity(CartUpdateQuantity event, Emitter<CartState> emit) {
    if (event.quantity <= 0) {
      add(
        CartRemoveProduct(
          event.productId,
          modificatorIds: event.modificatorIds,
          comboSlotSelections: event.comboSlotSelections,
        ),
      );
      return;
    }

    final newItems = state.items.map((item) {
      if (_sameLine(
        item,
        productId: event.productId,
        modificatorIds: event.modificatorIds,
        comboSlotSelections: event.comboSlotSelections,
      )) {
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
    final comboSelections =
        event.comboSlotSelections ?? line.comboSlotSelections;
    add(
      CartAddProduct(
        product: line.product,
        quantity: 1,
        modificatorIds: modIds,
        comboSlotSelections: comboSelections,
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
    final comboSelections =
        event.comboSlotSelections ?? line.comboSlotSelections;
    final currentQuantity = line.quantity;
    if (currentQuantity > 1) {
      add(
        CartUpdateQuantity(
          productId: event.productId,
          quantity: currentQuantity - 1,
          modificatorIds: modIds,
          comboSlotSelections: comboSelections,
        ),
      );
    } else {
      add(
        CartRemoveProduct(
          event.productId,
          modificatorIds: modIds,
          comboSlotSelections: comboSelections,
        ),
      );
    }
  }

  void _onRemoveModificator(
    CartRemoveModificator event,
    Emitter<CartState> emit,
  ) {
    final newModIds = event.modificatorIds
        .where((id) => id != event.modificatorIdToRemove)
        .toList();

    final lineIndex = state.items.indexWhere(
      (item) => _sameLine(
        item,
        productId: event.productId,
        modificatorIds: event.modificatorIds,
        comboSlotSelections: event.comboSlotSelections,
      ),
    );
    if (lineIndex < 0) return;

    final line = state.items[lineIndex];
    final updatedQuantity = line.quantity;
    final updatedModIds = newModIds;
    final comboSelections = line.comboSlotSelections;

    final mergeIndex = state.items.indexWhere(
      (item) =>
          _sameLine(
            item,
            productId: event.productId,
            modificatorIds: updatedModIds,
            comboSlotSelections: comboSelections,
          ) &&
          state.items.indexOf(item) != lineIndex,
    );

    List<CartItem> newItems;
    if (mergeIndex >= 0) {
      final existingLine = state.items[mergeIndex];
      newItems = [];
      for (int i = 0; i < state.items.length; i++) {
        if (i == lineIndex) continue;
        if (i == mergeIndex) {
          newItems.add(
            existingLine.copyWith(
              quantity: existingLine.quantity + updatedQuantity,
            ),
          );
        } else {
          newItems.add(state.items[i]);
        }
      }
    } else {
      newItems = state.items.map((item) {
        if (_sameLine(
          item,
          productId: event.productId,
          modificatorIds: event.modificatorIds,
          comboSlotSelections: event.comboSlotSelections,
        )) {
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
      cartItems.add(
        CartItem(
          product: product,
          quantity: oi.quantity,
          modificatorIds: modIds,
        ),
      );
    }
    emit(
      CartState(
        items: cartItems,
        orderType: order.type,
        orderNote: order.notes,
        deliveryPrice: order.deliveryPrice,
        isExpanded: true,
      ),
    );
  }

  void _onRestore(CartRestore event, Emitter<CartState> emit) {
    emit(event.state);
  }

  void _onCreateOrder(CartCreateOrder event, Emitter<CartState> emit) async {
    emit(
      state.copyWith(
        isCreatingOrder: false,
        orderError: 'Order API is not connected yet.',
      ),
    );
  }
}
