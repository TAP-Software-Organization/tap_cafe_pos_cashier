import 'dart:async';

import 'package:tap_console/models/cart_item.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/models.dart';
import '../../utils/order_line_payload.dart';
import 'cart_event.dart';
import 'cart_state.dart';
import '../../services/orders_api_service.dart';
import '../../models/cart_combo_slot_selection.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  final MenuIdRegistry _ids;
  final OrdersApiService _ordersApiService;

  /// How long the basket has to stand still before the server is asked what
  /// it costs. A cashier adding a round taps six times in two seconds, and
  /// each tap would otherwise be a request whose answer is already stale.
  final Duration _quoteDebounce;
  Timer? _quoteTimer;

  /// Which basket a quote was asked for. An answer that comes back after the
  /// basket has moved on is dropped rather than shown — a figure for dishes
  /// that are no longer in front of the cashier is worse than none.
  int _quoteGeneration = 0;

  CartBloc({
    MenuIdRegistry? idRegistry,
    OrdersApiService? ordersApiService,
    Duration quoteDebounce = const Duration(milliseconds: 400),
  }) : _ids = idRegistry ?? MenuIdRegistry.instance,
       _ordersApiService = ordersApiService ?? OrdersApiService(),
       _quoteDebounce = quoteDebounce,
       super(const CartState()) {
    on<CartAddProduct>(_onAddProduct);
    on<CartRemoveProduct>(_onRemoveProduct);
    on<CartUpdateQuantity>(_onUpdateQuantity);
    on<CartIncrementProduct>(_onIncrementProduct);
    on<CartDecrementProduct>(_onDecrementProduct);
    on<CartRemoveModificator>(_onRemoveModificator);
    on<CartClear>(_onClear);
    on<CartUpdateScheduledFor>(_onUpdateScheduledFor);
    on<CartUpdateOrderType>(_onUpdateOrderType);
    on<CartUpdateTableNumber>(_onUpdateTableNumber);
    on<CartPickBill>(_onPickBill);
    on<CartUpdateDeliveryAddress>(_onUpdateDeliveryAddress);
    on<CartUpdateCustomerName>(_onUpdateCustomerName);
    on<CartUpdateCustomerPhone>(_onUpdateCustomerPhone);
    on<CartUpdateNote>(_onUpdateNote);
    on<CartUpdateDeliveryPrice>(_onUpdateDeliveryPrice);
    on<CartUpdateDeliveryRegion>(_onUpdateDeliveryRegion);
    on<CartUpdateIsExpanded>(_onUpdateIsExpanded);
    on<CartCreateOrder>(_onCreateOrder);
    on<CartLoadOrderForEdit>(_onLoadOrderForEdit);
    on<CartRestore>(_onRestore);
    on<CartQuoteRequested>(_onQuoteRequested);
  }

  /// Re-prices the basket whenever what it would be charged for changes.
  ///
  /// Watched here rather than called from each handler, because there are ten
  /// of them and the eleventh would be written without it. The note, the
  /// table and the customer's name move no money and are deliberately not in
  /// the comparison — nor is [CartState.quote] itself, or arriving at one
  /// would ask for the next.
  @override
  void onChange(Change<CartState> change) {
    super.onChange(change);
    final before = change.currentState;
    final after = change.nextState;
    if (!listEquals(before.items, after.items) ||
        before.orderType != after.orderType ||
        before.deliveryPrice != after.deliveryPrice ||
        before.deliveryRegion != after.deliveryRegion) {
      // `after`, not `state`: onChange runs before the bloc swaps its state
      // in, so reading `state` here sees the basket as it was a moment ago —
      // empty, on the first dish of an order.
      _repriceSoon(after);
    }
  }

  void _repriceSoon(CartState after) {
    _quoteTimer?.cancel();
    _quoteGeneration++;
    if (after.items.isEmpty) return;
    _quoteTimer = Timer(_quoteDebounce, () => add(const CartQuoteRequested()));
  }

  Future<void> _onQuoteRequested(
    CartQuoteRequested event,
    Emitter<CartState> emit,
  ) async {
    final generation = _quoteGeneration;
    final lines = state.items
        .map(orderLineToJson)
        .whereType<Map<String, dynamic>>();
    if (lines.length != state.items.length || lines.isEmpty) {
      // A dish the catalog no longer knows cannot be priced by the server
      // either. Say nothing rather than a figure missing a line.
      emit(state.copyWith(clearQuote: true));
      return;
    }

    try {
      final quoted = await _ordersApiService.quote({
        'items': lines.toList(),
        'orderType': state.orderType.apiValue,
        // Только когда кассир её поставил: иначе цену назначает филиал, и
        // бокс считает её сам.
        if (state.orderType == OrderType.delivery &&
            state.deliveryPrice != null)
          'deliveryFee': state.deliveryPrice,
        if (state.orderType == OrderType.delivery &&
            state.deliveryRegion != null)
          'deliveryRegionId': state.deliveryRegion!.id,
      });
      if (generation != _quoteGeneration) return;
      emit(state.copyWith(quote: CartQuote.fromJson(quoted)));
    } catch (_) {
      // No server, no promotion on screen — the basket's own sum stands, and
      // the order is priced on arrival regardless. A cashier mid-order has
      // nothing to do about it, so there is nothing to tell them.
      if (generation != _quoteGeneration) return;
      emit(state.copyWith(clearQuote: true));
    }
  }

  @override
  Future<void> close() {
    _quoteTimer?.cancel();
    return super.close();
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
    required String? variantId,
  }) {
    return item.product.id == productId &&
        item.variantId == variantId &&
        listEquals(item.modificatorIds, modificatorIds) &&
        listEquals(
          _sortedComboSelections(item.comboSlotSelections),
          _sortedComboSelections(comboSlotSelections),
        );
  }

  /// The line a +/- was meant for. A size names it exactly; without one,
  /// "the first line of this dish" is what a tap on the menu grid means, and
  /// that is the behaviour the grid has always had.
  CartItem? _lineFor(
    int productId,
    String? variantId, {
    List<int>? modificatorIds,
    List<CartComboSlotSelection>? comboSlotSelections,
  }) {
    // Нажатие, которое называет строку целиком — с добавками и слотами
    // комбо, — попадает именно в неё. Без этого «первая строка этого
    // блюда» прибавляла ко второму комбо набора первое: у двух комбо
    // одного набора различаются только слоты.
    if (modificatorIds != null || comboSlotSelections != null) {
      for (final item in state.items) {
        if (_sameLine(
          item,
          productId: productId,
          modificatorIds: modificatorIds ?? const <int>[],
          comboSlotSelections:
              comboSlotSelections ?? const <CartComboSlotSelection>[],
          variantId: variantId,
        )) {
          return item;
        }
      }
      return null;
    }
    if (variantId == null) return state.firstLineForProduct(productId);
    for (final item in state.items) {
      if (item.product.id == productId && item.variantId == variantId) {
        return item;
      }
    }
    return null;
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
        variantId: event.variantId,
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
          variantId: event.variantId,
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
            variantId: event.variantId,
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
          variantId: event.variantId,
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
        variantId: event.variantId,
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
    final line = _lineFor(
      event.productId,
      event.variantId,
      modificatorIds: event.modificatorIds,
      comboSlotSelections: event.comboSlotSelections,
    );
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
        variantId: line.variantId,
      ),
    );
  }

  void _onDecrementProduct(
    CartDecrementProduct event,
    Emitter<CartState> emit,
  ) {
    final line = _lineFor(
      event.productId,
      event.variantId,
      modificatorIds: event.modificatorIds,
      comboSlotSelections: event.comboSlotSelections,
    );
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
          variantId: line.variantId,
        ),
      );
    } else {
      add(
        CartRemoveProduct(
          event.productId,
          modificatorIds: modIds,
          comboSlotSelections: comboSelections,
          variantId: line.variantId,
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
        variantId: event.variantId,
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
            variantId: event.variantId,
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
          variantId: event.variantId,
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

  void _onUpdateScheduledFor(
    CartUpdateScheduledFor event,
    Emitter<CartState> emit,
  ) {
    emit(
      state.copyWith(
        scheduledFor: event.scheduledFor,
        clearScheduledFor: event.scheduledFor == null,
      ),
    );
  }

  void _onUpdateOrderType(CartUpdateOrderType event, Emitter<CartState> emit) {
    emit(
      state.copyWith(
        orderType: event.orderType,
        tableNumber: event.orderType == OrderType.dineIn
            ? state.tableNumber
            : null,
        deliveryAddress: event.orderType == OrderType.delivery
            ? state.deliveryAddress
            : null,
        // Гость один и тот же, как бы он ни ел: смена способа подачи не
        // повод забывать, кто он. Раньше набранный телефон стирался при
        // переключении на «в зале», и тот же человек каждый раз приходил в
        // отчёты безымянным.
        customerName: state.customerName,
        customerPhone: state.customerPhone,
        // Заказ «с собой» за поездку не платит, и цена, набранная для
        // доставки, не должна поджидать её возвращения молча.
        clearDeliveryPrice: event.orderType != OrderType.delivery,
        clearDeliveryRegion: event.orderType != OrderType.delivery,
      ),
    );
  }

  void _onUpdateDeliveryPrice(
    CartUpdateDeliveryPrice event,
    Emitter<CartState> emit,
  ) {
    emit(
      state.copyWith(
        deliveryPrice: event.deliveryPrice,
        clearDeliveryPrice: event.deliveryPrice == null,
      ),
    );
  }

  /// Район и цена, поставленная руками, вместе не живут: с районом поездка
  /// стоит столько, сколько берёт служба. Ответ бокса про прежнюю цену тоже
  /// снимаем: до нового итог считается по цене района.
  void _onUpdateDeliveryRegion(
    CartUpdateDeliveryRegion event,
    Emitter<CartState> emit,
  ) {
    if (event.region == state.deliveryRegion) return;
    emit(
      state.copyWith(
        deliveryRegion: event.region,
        clearDeliveryRegion: event.region == null,
        clearDeliveryPrice: event.region != null,
        clearQuote: true,
      ),
    );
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
        isExpanded: true,
      ),
    );
  }

  void _onRestore(CartRestore event, Emitter<CartState> emit) {
    emit(event.state);
  }

  /// Turns a cart line into the shape POST /orders expects.
  ///
  /// The UI carries int product ids (see [MenuIdRegistry]); the server speaks
  /// UUIDs, so every line is resolved back before it is sent.
  void _onUpdateTableNumber(
    CartUpdateTableNumber event,
    Emitter<CartState> emit,
  ) {
    emit(
      state.copyWith(
        tableNumber: event.tableNumber,
        tableId: event.tableId,
        // Clearing the table has to clear both halves, and copyWith's
        // null-coalescing would keep the old ones.
        clearTable: event.tableId == null,
        // Выбор счёта был про прошлый стол.
        bill: event.tableId == state.tableId
            ? null
            : (newBill: false, orderId: null, orderNumber: null),
      ),
    );
  }

  void _onPickBill(CartPickBill event, Emitter<CartState> emit) {
    emit(
      state.copyWith(
        bill: (
          newBill: event.newBill,
          orderId: event.orderId,
          orderNumber: event.orderNumber,
        ),
      ),
    );
  }

  /// Дописать в названный счёт, а не в основной счёт стола.
  ///
  /// Комментарий кассира дописывается к тому, что на счёте уже есть: так же
  /// поступает и бокс, когда блюда приходят просто «на стол».
  Future<void> _addToBill(
    String orderId,
    List<Map<String, dynamic>> lines,
  ) async {
    await _ordersApiService.addItems(orderId: orderId, items: lines);
    final note = state.orderNote?.trim() ?? '';
    if (note.isEmpty) return;
    try {
      final was = (await _ordersApiService.fetchOrder(orderId)).note?.trim();
      if (was != null && was.contains(note)) return;
      await _ordersApiService.updateOrderDetails(
        orderId: orderId,
        note: was == null || was.isEmpty ? note : '$was\n$note',
      );
    } catch (_) {
      // Блюда уже на счёте. Ошибка здесь заставила бы отправить их дважды.
    }
  }

  void _onUpdateDeliveryAddress(
    CartUpdateDeliveryAddress event,
    Emitter<CartState> emit,
  ) {
    emit(state.copyWith(deliveryAddress: event.deliveryAddress));
  }

  /// Кого и по какому номеру искать курьеру.
  ///
  /// Эти два события были объявлены и отправлялись из листа заказа, но
  /// подписки на них здесь не было вовсе — ни одной строки. Кассир набирал
  /// телефон, поле его показывало, блок не слышал, и `customerPhone`
  /// оставался пустым. Корзина честно писала «укажите телефон» прямо над
  /// полем, в которое телефон только что ввели, кнопка не оживала, и
  /// доставку с кассы нельзя было создать ни разу.
  void _onUpdateCustomerName(
    CartUpdateCustomerName event,
    Emitter<CartState> emit,
  ) {
    emit(state.copyWith(customerName: event.customerName));
  }

  void _onUpdateCustomerPhone(
    CartUpdateCustomerPhone event,
    Emitter<CartState> emit,
  ) {
    emit(state.copyWith(customerPhone: event.customerPhone));
  }

  void _onCreateOrder(CartCreateOrder event, Emitter<CartState> emit) async {
    // Прошлый отказ снимаем первым: тот же отказ второй раз подряд — то же
    // состояние, блок его не шлёт, и касса ждала бы ответа вечно.
    if (state.orderError != null) emit(state.copyWith());
    if (state.items.isEmpty) {
      emit(state.copyWith(orderError: 'The basket is empty'));
      return;
    }

    final type = state.orderType;
    if (type == OrderType.dineIn && state.tableId == null) {
      emit(state.copyWith(orderError: 'Pick a table first'));
      return;
    }
    if (type == OrderType.delivery &&
        (state.deliveryAddress?.trim().isEmpty ?? true)) {
      emit(state.copyWith(orderError: 'Enter a delivery address'));
      return;
    }
    if (state.regionNeedsPhone) {
      emit(state.copyWith(orderError: 'Enter the guest’s full phone number'));
      return;
    }

    final lines = state.items
        .map(orderLineToJson)
        .whereType<Map<String, dynamic>>();
    if (lines.length != state.items.length) {
      // A line whose dish is no longer in the catalog cannot be priced by the
      // server either; better to say so than to send a short order.
      emit(
        state.copyWith(
          isCreatingOrder: false,
          orderError: 'Some dishes are no longer on the menu — clear and retry',
        ),
      );
      return;
    }

    emit(state.copyWith(isCreatingOrder: true, orderError: null));

    try {
      final billId = state.billOrderId;
      if (type == OrderType.dineIn && !state.newBill && billId != null) {
        await _addToBill(billId, lines.toList());
        emit(
          state.copyWith(
            isCreatingOrder: false,
            orderError: null,
            lastOrderNumber: state.billOrderNumber,
            lastOrderId: billId,
          ),
        );
        add(const CartClear());
        return;
      }
      final created = await _ordersApiService.createOrder({
        'items': lines.toList(),
        'orderType': type.apiValue,
        if (type == OrderType.dineIn) 'tableId': state.tableId,
        // Только когда кассир это выбрал: старый бокс поля не знает.
        if (type == OrderType.dineIn && state.newBill) 'newBill': true,
        if (type == OrderType.delivery)
          'deliveryAddress': state.deliveryAddress!.trim(),
        if (type == OrderType.delivery && state.deliveryPrice != null)
          'deliveryFee': state.deliveryPrice,
        if (type == OrderType.delivery && state.deliveryRegion != null)
          'deliveryRegionId': state.deliveryRegion!.id,
        // Приготовить к 18:30 — у любого заказа: стол, с собой, доставка.
        if (state.scheduledFor != null)
          'scheduledFor': state.scheduledFor!.toUtc().toIso8601String(),
        if (state.customerName?.trim().isNotEmpty ?? false)
          'customerName': state.customerName!.trim(),
        if (state.customerPhone?.trim().isNotEmpty ?? false)
          'customerPhone': state.customerPhone!.trim(),
        if (state.orderNote?.trim().isNotEmpty ?? false)
          'note': state.orderNote!.trim(),
      });
      emit(
        state.copyWith(
          isCreatingOrder: false,
          orderError: null,
          // Kept for the receipt: the basket is about to be cleared.
          lastOrderNumber: (created['orderNumber'] as num?)?.toInt(),
          lastOrderId: created['id'] as String?,
        ),
      );
      add(const CartClear());
    } catch (e) {
      emit(
        state.copyWith(
          isCreatingOrder: false,
          orderError: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }
}
