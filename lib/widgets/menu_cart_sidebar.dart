import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/models/models.dart';
import 'package:baytown_admin/models/order_type.dart';
import 'package:baytown_admin/providers/auth_provider.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/buttons.dart';
import 'package:baytown_admin/widgets/cart_item_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';
import '../blocs/blocs.dart';
import '../blocs/cart/cart_state.dart';
import '../utils/money.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import '../blocs/tables_control/tables_control_bloc.dart';

class MenuCartSidebar extends StatefulWidget {
  final Function() onTrackOrderPressed;
  const MenuCartSidebar({super.key, required this.onTrackOrderPressed});

  @override
  State<MenuCartSidebar> createState() => _MenuCartSidebarState();
}

class _MenuCartSidebarState extends State<MenuCartSidebar>
    with WidgetsBindingObserver {
  bool isExpanded = false;
  TextEditingController textController = TextEditingController();
  late TextEditingController deliveryPriceController;

  double keyboardHeight = 0;
  FocusNode deliveryPriceFocusNode = FocusNode();
  FocusNode notesFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateKeyboardHeightFromContext();
    });
    deliveryPriceController = TextEditingController(
      text: CartState.defaultDeliveryPrice.toStringAsFixed(0),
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
    final v =
        (context.read<CartBloc>().state.deliveryPrice ??
                CartState.defaultDeliveryPrice)
            .toStringAsFixed(2);
    if (deliveryPriceController.text != v) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && deliveryPriceController.text != v) {
          deliveryPriceController.text = v;
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    textController.dispose();
    deliveryPriceController.dispose();
    _addressController.dispose();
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
      case AppLifecycleState.hidden:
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

  toggleCartSize() {
    context.read<CartBloc>().add(CartUpdateIsExpanded(!isExpanded));
  }

  final TextEditingController _addressController = TextEditingController();

  createOrder() {
    final user = context.read<AuthProvider>().user;
    if (!(user?.canCreateOrders ?? false)) return;

    final shiftState = context.read<ShiftBloc>().state;
    if (!shiftState.isOpen) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).shiftClosedBanner)),
      );
      return;
    }

    context.read<CartBloc>().add(CartUpdateNote(textController.text));

    final canTrackOrders = user?.canViewOrders ?? false;
    final totalAmount = context.read<CartBloc>().state.totalAmount;

    showDialog(
      context: context,
      builder: (context) => Center(
        child: Container(
          width: 423,
          padding: EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 8),
              Container(
                height: 88,
                width: 88,
                decoration: BoxDecoration(
                  color: AppColors.backgroundSuccess,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Icon(Icons.check, color: AppColors.white, size: 44),
              ),
              SizedBox(height: 32),
              Text(l10nOf(context).orderCreated, style: AppStyle.h3Semibold),
              SizedBox(height: 8),
              Text(
                Money.format(totalAmount),
                style: AppStyle.h2Semibold.copyWith(color: AppColors.textBrand),
              ),
              SizedBox(height: 8),
              Text(
                canTrackOrders
                    ? l10nOf(context).checkOrderInOrdersPage
                    : l10nOf(context).orderSubmitted,
                style: AppStyle.h5Regular.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
              SizedBox(height: 32),
              if (canTrackOrders) ...[
                BistroButton.primary(
                  padding: EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onTrackOrderPressed();
                  },
                  text: l10nOf(context).trackOrder,
                  style: AppStyle.b1Semibold,
                ),
                SizedBox(height: 12),
              ] else
                SizedBox(height: 16),
              BistroButton.secondary(
                padding: EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                color: AppColors.backgroundSecondary,
                onPressed: () => Navigator.of(context).pop(),
                text: l10nOf(context).close,
                style: AppStyle.b1Semibold,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.backgroundDefault,
                    blurRadius: 0,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    context.read<CartBloc>().add(const CartCreateOrder(source: 'Admin'));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, cartState) {
        isExpanded = cartState.isExpanded ?? false;
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;
        return GestureDetector(
          onTap: !isExpanded
              ? () => context.read<CartBloc>().add(CartUpdateIsExpanded(true))
              : () => FocusScope.of(context).unfocus(),
          child: FocusScope(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: isExpanded ? 374 : 103,
              padding: EdgeInsets.fromLTRB(
                0,
                20,
                0,
                0 + bottomInset + keyboardHeight,
              ),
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
                              child: !isExpanded
                                  ? Center(
                                      child: SvgPicture.asset(
                                        'assets/icons/Basket.svg',
                                        width: 24,
                                        height: 24,
                                        color: AppColors.grayscale500,
                                      ),
                                    )
                                  : Row(
                                      children: [
                                        SvgPicture.asset(
                                          'assets/icons/Basket.svg',
                                          width: 24,
                                          height: 24,
                                          color: AppColors.grayscale500,
                                        ),
                                        SizedBox(width: 10),
                                        Text(
                                          l10nOf(context).basket,
                                          style: AppStyle.b1Semibold,
                                        ),
                                        Spacer(),
                                        Text(
                                          l10nOf(
                                            context,
                                          ).items(cartState.items.length),
                                          style: AppStyle.b2Medium.copyWith(
                                            color: AppColors.textTertiary,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                          if (isExpanded && cartState.items.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                context.read<CartBloc>().add(CartClear());
                              },
                              child: Container(
                                width: 40,
                                height: 40,
                                margin: EdgeInsets.only(left: 10),
                                decoration: BoxDecoration(
                                  color: AppColors.backgroundErrorSoft,
                                  borderRadius: BorderRadius.circular(100),
                                ),
                                child: Center(
                                  child: SvgPicture.asset(
                                    'assets/icons/Trash.svg',
                                    width: 20,
                                    height: 20,
                                    color: AppColors.accentRed,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Cart thumbnails
                    Expanded(
                      child: cartState.items.isEmpty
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
                                children: List.generate(
                                  cartState.items.length,
                                  (index) {
                                    final item = cartState.items[index];
                                    return CartItemCard(
                                      item: item,
                                      isSmall: !isExpanded,
                                    );
                                  },
                                ),
                              ),
                            ),
                    ),
                    if (isExpanded)
                      Container(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          cartState.orderType == OrderType.delivery ? 0 : 6,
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
                            //here
                            if (cartState.items.isNotEmpty) ...[
                              SizedBox(height: 10),
                              if (cartState.orderType ==
                                  OrderType.delivery) ...[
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
                                      final p = double.tryParse(value) ?? 0;
                                      context.read<CartBloc>().add(
                                        CartUpdateDeliveryPrice(p),
                                      );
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
                                        child: Text(
                                          Money.currency,
                                          style: AppStyle.b2Medium,
                                        ),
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
                                  onChanged: (value) {
                                    context.read<CartBloc>().add(
                                      CartUpdateNote(value),
                                    );
                                  },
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
                              DsSegment<OrderType>(
                                value: cartState.orderType,
                                onChanged: (type) => context
                                    .read<CartBloc>()
                                    .add(CartUpdateOrderType(type)),
                                items: [
                                  DsSegmentItem(
                                    value: OrderType.dineIn,
                                    label: l10nOf(context).orderTypeDineIn,
                                  ),
                                  DsSegmentItem(
                                    value: OrderType.takeaway,
                                    label: l10nOf(context).orderTypeTakeaway,
                                  ),
                                  DsSegmentItem(
                                    value: OrderType.delivery,
                                    label: l10nOf(context).orderTypeDelivery,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpace.s2),
                              // Dine-in needs a table, delivery needs an
                              // address; the server refuses either without it,
                              // so ask here rather than after the tap.
                              if (cartState.orderType == OrderType.dineIn)
                                _TablePicker(selectedId: cartState.tableId),
                              if (cartState.orderType == OrderType.delivery)
                                DsField(
                                  label: l10nOf(context).deliveryAddressLabel,
                                  controller: _addressController,
                                  hintText: l10nOf(
                                    context,
                                  ).deliveryAddressLabel,
                                  onChanged: (v) => context
                                      .read<CartBloc>()
                                      .add(CartUpdateDeliveryAddress(v)),
                                ),
                              const SizedBox(height: AppSpace.s2),
                            ],
                            // Expand/Collapse button at bottom
                            SizedBox(
                              width: double.infinity,
                              height: cartState.items.isNotEmpty ? 40 : 50,
                              child: Row(
                                children: [
                                  Padding(
                                    padding: EdgeInsets.only(
                                      top: cartState.items.isNotEmpty ? 0 : 10,
                                    ),
                                    child: BistroButton(
                                      onPressed: toggleCartSize,
                                      boxShadow: [],
                                      height: 40,
                                      width: cartState.items.isEmpty
                                          ? 334
                                          : null,
                                      color: AppColors.backgroundDefault,
                                      textColor: AppColors.textBlack,
                                      fontWeight: FontWeight.w600,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 8,
                                      ),
                                      child: SvgPicture.asset(
                                        'assets/icons/CaretDoubleRight.svg',
                                        width: 16,
                                        height: 16,
                                      ),
                                    ),
                                  ),
                                  if (cartState.items.isNotEmpty)
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          left: 10,
                                        ),
                                        child: BistroButton.primary(
                                          onPressed: createOrder,
                                          boxShadow: [],
                                          padding: EdgeInsets.symmetric(
                                            vertical: 8,
                                            horizontal: 16,
                                          ),
                                          height: 60,
                                          child: Row(
                                            children: [
                                              Text(
                                                l10nOf(context).total,
                                                style: AppStyle.b1Medium,
                                              ),
                                              Spacer(),
                                              Text(
                                                Money.format(
                                                  cartState.totalAmount,
                                                ),
                                                style: AppStyle.b1Semibold,
                                              ),
                                              SizedBox(width: 10),
                                              SvgPicture.asset(
                                                'assets/icons/ArrowRight.svg',
                                                width: 16,
                                                height: 16,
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
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 20,
                        ),
                        child: BistroButton.primary(
                          onPressed: toggleCartSize,
                          boxShadow: [],
                          height: 40,
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Center(
                            child: SvgPicture.asset(
                              'assets/icons/CaretDoubleLeft.svg',
                              height: 20,
                              width: 20,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void onOrderTypeSelected(int index) {
    context.read<CartBloc>().add(CartUpdateOrderType(OrderType.values[index]));
  }
}

/// Picks the table a counter order belongs to.
class _TablePicker extends StatelessWidget {
  const _TablePicker({this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TablesControlBloc, TablesControlState>(
      builder: (context, state) {
        // Merged child tables are served through their parent, so they are
        // not somewhere an order can be opened.
        final tables = [
          for (final hall in state.halls)
            for (final table in state.tablesForHall(hall.id))
              if (table.parentTableId == null) (hall: hall, table: table),
        ];

        if (tables.isEmpty) {
          return Text(
            l10nOf(context).noTablesConfigured,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          );
        }

        return Container(
          height: AppLayout.touchTarget,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
          decoration: BoxDecoration(
            color: AppColors.backgroundTertiary,
            borderRadius: BorderRadius.circular(AppRadius.r10),
            border: Border.all(color: AppColors.borderDefault),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              value: tables.any((t) => t.table.id == selectedId)
                  ? selectedId
                  : null,
              isExpanded: true,
              hint: Text(
                l10nOf(context).chooseTable,
                style: AppStyle.paraSm.copyWith(color: AppColors.textFaint),
              ),
              style: AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
              borderRadius: BorderRadius.circular(AppRadius.r10),
              items: [
                for (final entry in tables)
                  DropdownMenuItem<String?>(
                    value: entry.table.id,
                    child: Text('${entry.hall.name} · ${entry.table.name}'),
                  ),
              ],
              onChanged: (id) {
                final picked = tables
                    .where((t) => t.table.id == id)
                    .firstOrNull;
                context.read<CartBloc>().add(
                  CartUpdateTableNumber(picked?.table.name, tableId: id),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
