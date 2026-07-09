import 'package:baytown_admin/blocs/menu/menu_bloc.dart';
import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/models/cart_item.dart';
import 'package:baytown_admin/models/order.dart';
import 'package:baytown_admin/models/order_type.dart';
import 'package:baytown_admin/models/product.dart';
import 'package:baytown_admin/models/modificator.dart';
import 'package:baytown_admin/providers/app_mode_provider.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/buttons.dart';
import 'package:baytown_admin/widgets/cart_item_card.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';
import '../blocs/cart/cart_state.dart';
import '../services/api_service.dart';

class OrderEditDrawer extends StatefulWidget {
  final Order order;
  final void Function(bool restoreCart) onClose;

  const OrderEditDrawer({
    super.key,
    required this.order,
    required this.onClose,
  });

  @override
  State<OrderEditDrawer> createState() => _OrderEditDrawerState();
}

class _OrderEditDrawerState extends State<OrderEditDrawer>
    with WidgetsBindingObserver {
  late List<CartItem> _items;
  late OrderType _orderType;
  double? _deliveryPrice;
  TextEditingController textController = TextEditingController();
  late TextEditingController deliveryPriceController;

  double keyboardHeight = 0;
  FocusNode deliveryPriceFocusNode = FocusNode();
  FocusNode notesFocusNode = FocusNode();

  Product? _findProductById(int productId) {
    for (final cat in context.read<MenuBloc>().state.categories) {
      for (final p in cat.products) {
        if (p.id == productId) return p;
      }
    }
    return null;
  }

  List<CartItem> _orderToCartItems(Order order) {
    final cartItems = <CartItem>[];
    for (final oi in order.items) {
      final productId = oi.product?.id;
      if (productId == null) continue;
      final product = _findProductById(productId);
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
    return cartItems;
  }

  double get _totalAmount {
    final itemsTotal = _items.fold(
      0.0,
      (sum, item) =>
          sum +
          item.product.unitPriceWithModificators(item.modificatorIds) *
              item.quantity,
    );
    if (_orderType == OrderType.delivery) {
      return itemsTotal + (_deliveryPrice ?? CartState.defaultDeliveryPrice);
    }
    return itemsTotal;
  }

  void _removeItem(CartItem item) {
    setState(() {
      _items = _items
          .where(
            (i) =>
                !(i.product.id == item.product.id &&
                    listEquals(i.modificatorIds, item.modificatorIds)),
          )
          .toList();
    });
  }

  void _incrementItem(CartItem item) {
    setState(() {
      final idx = _items.indexWhere(
        (i) =>
            i.product.id == item.product.id &&
            listEquals(i.modificatorIds, item.modificatorIds),
      );
      if (idx >= 0) {
        final copy = List<CartItem>.from(_items);
        copy[idx] = copy[idx].copyWith(quantity: copy[idx].quantity + 1);
        _items = copy;
      }
    });
  }

  void _decrementItem(CartItem item) {
    setState(() {
      final idx = _items.indexWhere(
        (i) =>
            i.product.id == item.product.id &&
            listEquals(i.modificatorIds, item.modificatorIds),
      );
      if (idx < 0) return;
      final line = _items[idx];
      if (line.quantity <= 1) {
        _items = _items
            .where(
              (i) =>
                  !(i.product.id == item.product.id &&
                      listEquals(i.modificatorIds, item.modificatorIds)),
            )
            .toList();
      } else {
        final copy = List<CartItem>.from(_items);
        copy[idx] = copy[idx].copyWith(quantity: copy[idx].quantity - 1);
        _items = copy;
      }
    });
  }

  void _removeModificator(CartItem item, int modId) {
    setState(() {
      final newModIds = item.modificatorIds.where((id) => id != modId).toList();
      final lineIndex = _items.indexWhere(
        (i) =>
            i.product.id == item.product.id &&
            listEquals(i.modificatorIds, item.modificatorIds),
      );
      if (lineIndex < 0) return;
      final line = _items[lineIndex];
      final withoutLine = [
        ..._items.sublist(0, lineIndex),
        ..._items.sublist(lineIndex + 1),
      ];
      final mergeIdx = withoutLine.indexWhere(
        (i) =>
            i.product.id == item.product.id &&
            listEquals(i.modificatorIds, newModIds),
      );
      if (mergeIdx >= 0) {
        withoutLine[mergeIdx] = withoutLine[mergeIdx].copyWith(
          quantity: withoutLine[mergeIdx].quantity + line.quantity,
        );
        _items = withoutLine;
      } else {
        _items = [
          ...withoutLine.sublist(0, lineIndex),
          line.copyWith(modificatorIds: newModIds),
          ...withoutLine.sublist(lineIndex),
        ];
      }
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateKeyboardHeightFromContext();
    });
    _items = _orderToCartItems(widget.order);
    _orderType = widget.order.type;
    _deliveryPrice = widget.order.deliveryPrice;
    textController.text = widget.order.notes ?? '';
    deliveryPriceController = TextEditingController(
      text: (widget.order.deliveryPrice ?? CartState.defaultDeliveryPrice)
          .toStringAsFixed(0),
    );
    deliveryPriceFocusNode.addListener(() {
      setState(() {
        keyboardHeight = deliveryPriceFocusNode.hasFocus ? 310 : 0;
      });
    });
    notesFocusNode.addListener(() {
      setState(() {
        keyboardHeight = notesFocusNode.hasFocus ? 310 : 0;
      });
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    textController.dispose();
    deliveryPriceController.dispose();
    notesFocusNode.dispose();
    deliveryPriceFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (!mounted) return;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        setState(() => keyboardHeight = 0);
        break;
      case AppLifecycleState.resumed:
        _updateKeyboardHeightFromContext();
        break;
      case AppLifecycleState.hidden:
        setState(() => keyboardHeight = 0);
        break;
    }
  }

  void _updateKeyboardHeightFromContext() {
    if (!mounted) return;
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    if (viewInsets != keyboardHeight) {
      setState(() => keyboardHeight = viewInsets);
    }
  }

  Future<void> _saveOrderEdits() async {
    if (widget.order.id == null) return;
    final notes = textController.text.trim();
    final deliveryPriceVal = double.tryParse(deliveryPriceController.text);
    try {
      final body = <String, dynamic>{
        'items': _items
            .map(
              (item) => {
                'id': widget.order.items
                    .firstWhere(
                      (element) => element.product?.id == item.product.id,
                    )
                    .id,
                'quantity': item.quantity,
                'modificatorIds': item.modificatorIds,
              },
            )
            .toList(),
        'notes': notes.isEmpty ? null : notes,
        'type': _orderType.value,
        if (_orderType == OrderType.delivery && deliveryPriceVal != null)
          'deliveryPrice': deliveryPriceVal,
      };
      await ApiService().patchOrder(widget.order.id!, body);
      if (mounted) {
        widget.onClose(false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10nOf(context).orderUpdatedSuccess),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10nOf(context).errorLabel(e.toString())),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appModeProvider = context.read<AppModeProvider>();
    final isClientMode = appModeProvider.isClientMode;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: FocusScope(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 374,
          padding: EdgeInsets.fromLTRB(0, 20, 0, 0 + keyboardHeight),
          height: MediaQuery.of(context).size.height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              bottomLeft: Radius.circular(20),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              bottomLeft: Radius.circular(20),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          height: 40,
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: AppColors.backgroundDefault,
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: Row(
                            children: [
                              SvgPicture.asset(
                                'assets/icons/Basket.svg',
                                width: 24,
                                height: 24,
                                color: AppColors.grayscale500,
                              ),
                              SizedBox(width: 10),
                              Text(
                                l10nOf(context).editOrder,
                                style: AppStyle.b1Semibold,
                              ),
                              Spacer(),
                              Text(
                                l10nOf(context).items(_items.length),
                                style: AppStyle.b2Medium.copyWith(
                                  color: AppColors.textTertiary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Cart thumbnails
                Expanded(
                  child: _items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SvgPicture.asset(
                                'assets/icons/Hamburger.svg',
                                width: 24,
                                height: 24,
                                color: AppColors.grayscale500,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10nOf(context).noDishes,
                                style: AppStyle.b3Medium.copyWith(
                                  color: AppColors.textTertiary,
                                ),
                              ),
                            ],
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(0, 0, 0, 20),
                          child: Column(
                            children: List.generate(_items.length, (index) {
                              final item = _items[index];
                              return CartItemCard(
                                item: item,
                                isSmall: false,
                                onRemove: () => _removeItem(item),
                                onIncrement: () => _incrementItem(item),
                                onDecrement: () => _decrementItem(item),
                                onRemoveModificator: (modId) =>
                                    _removeModificator(item, modId),
                              );
                            }),
                          ),
                        ),
                ),
                Container(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    _orderType == OrderType.delivery ? 0 : 6,
                    20,
                    20,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                    border: Border(
                      top: BorderSide(
                        color: AppColors.borderDefault,
                        width: 0.5,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.grayscale200.withOpacity(0.4),
                        blurRadius: 10,
                        offset: Offset(0, -10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_items.isNotEmpty) ...[
                        SizedBox(height: 10),
                        if (_orderType == OrderType.delivery &&
                            !isClientMode) ...[
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              'Delivery price',
                              style: AppStyle.b3Medium.copyWith(
                                height: 20 / 12,
                              ),
                            ),
                          ),
                          SizedBox(height: 2),
                          SizedBox(
                            height: 42,
                            child: TextField(
                              controller: deliveryPriceController,
                              focusNode: deliveryPriceFocusNode,
                              keyboardType: TextInputType.number,
                              onChanged: (value) {
                                final p = double.tryParse(value);
                                setState(() => _deliveryPrice = p);
                              },
                              decoration: InputDecoration(
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                                hintText: l10nOf(context).deliveryPrice,
                                fillColor: AppColors.backgroundSecondary,
                                hintStyle: AppStyle.b2Medium.copyWith(
                                  color: AppColors.textTertiary,
                                ),
                                border: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: AppColors.borderSubtle,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: AppColors.borderSubtle,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                suffixIcon: Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Text('.man', style: AppStyle.b2Medium),
                                ),
                              ),
                              style: AppStyle.b2Medium,
                            ),
                          ),
                          SizedBox(height: 10),
                        ],

                        SizedBox(
                          height: 42,
                          child: TextField(
                            controller: textController,
                            focusNode: notesFocusNode,
                            onChanged: (_) {},
                            decoration: InputDecoration(
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              hintText: l10nOf(context).notesPlaceholder,
                              fillColor: AppColors.backgroundSecondary,
                              hintStyle: AppStyle.b2Medium.copyWith(
                                color: AppColors.textTertiary,
                              ),
                              border: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: AppColors.borderSubtle,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: AppColors.borderSubtle,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            style: AppStyle.b2Medium,
                          ),
                        ),
                        SizedBox(height: 10),
                        Container(
                          height: 44,
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(4, 5, 4, 7),
                          decoration: BoxDecoration(
                            color: AppColors.backgroundDefault,
                            borderRadius: BorderRadius.circular(40),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.max,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildOrderTypeButton(
                                context,
                                0,
                                l10nOf(context).orderTypeDineIn,
                              ),
                              Spacer(),
                              _buildOrderTypeButton(
                                context,
                                1,
                                l10nOf(context).orderTypeTakeaway,
                              ),
                              Spacer(),
                              _buildOrderTypeButton(
                                context,
                                2,
                                l10nOf(context).orderTypeDelivery,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 10),
                      ],
                      SizedBox(
                        width: double.infinity,
                        height: _items.isNotEmpty ? 40 : 50,
                        child: Row(
                          children: [
                            Padding(
                              padding: EdgeInsets.only(
                                top: _items.isNotEmpty ? 0 : 10,
                              ),
                              child: BistroButton(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                },
                                boxShadow: [],
                                height: 40,
                                width: _items.isEmpty ? 334 : null,
                                color: AppColors.backgroundDefault,
                                textColor: AppColors.textBlack,
                                fontWeight: FontWeight.w600,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 8,
                                ),
                                text: l10nOf(context).cancel,
                                style: AppStyle.b1Semibold,
                              ),
                            ),
                            if (_items.isNotEmpty)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 10),
                                  child: BistroButton.primary(
                                    onPressed: _saveOrderEdits,
                                    boxShadow: [],
                                    padding: EdgeInsets.symmetric(
                                      vertical: 8,
                                      horizontal: 16,
                                    ),
                                    height: 60,
                                    child: Row(
                                      children: [
                                        Text(
                                          l10nOf(context).save,
                                          style: AppStyle.b1Semibold,
                                        ),
                                        Spacer(),
                                        Text(
                                          '${_totalAmount.toStringAsFixed(2)} man',
                                          style: AppStyle.b1Semibold,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onOrderTypeSelected(int index) {
    setState(() => _orderType = OrderType.values[index]);
  }

  Widget _buildOrderTypeButton(BuildContext context, int index, String label) {
    final isSelected = _orderType == OrderType.values[index];
    return GestureDetector(
      onTap: () => _onOrderTypeSelected(index),
      child: AnimatedContainer(
        height: 34,
        duration: const Duration(milliseconds: 100),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(40),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryShadow,
                    blurRadius: 0,
                    offset: Offset(0, 3),
                  ),
                ]
              : null,
        ),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 26),
        child: Text(label, style: AppStyle.b2Semibold),
      ),
    );
  }
}
