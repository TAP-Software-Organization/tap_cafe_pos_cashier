import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/menu_cart_sidebar.dart';
import '../widgets/menu_picker.dart';
import '../widgets/product_detail_drawer.dart';

/// Быстрый заказ: меню слева, открытая корзина справа, на весь экран.
///
/// Доставку принимают по телефону, и до этого экрана дорога была такая: уйти
/// с заказов в меню, положить блюдо, найти в правом верхнем углу иконку
/// корзины, открыть её, переключить тип заказа — и только потом спрашивать
/// адрес. Пять шагов, из которых четыре не про заказ, и все они под разговор
/// с человеком на другом конце.
///
/// Здесь всё сразу на виду: тип уже выставлен, корзина уже раскрыта, и между
/// блюдом и адресом нет ни одного перехода.
class QuickOrderScreen extends StatefulWidget {
  const QuickOrderScreen({
    super.key,
    required this.orderType,
    this.onTrackOrder,
  });

  /// Какой заказ набирают. Выставлен до открытия экрана, здесь не меняется —
  /// сменить его можно в деталях заказа, в самой корзине.
  final OrderType orderType;

  /// Кассир попросил показать отправленный заказ в списке. Экран закрывается
  /// сам, а вкладку переключает тот, кто его открыл.
  final VoidCallback? onTrackOrder;

  @override
  State<QuickOrderScreen> createState() => _QuickOrderScreenState();
}

class _QuickOrderScreenState extends State<QuickOrderScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  Product? _selectedProduct;

  @override
  void initState() {
    super.initState();
    // Корзина на этом экране не выдвигается, а стоит раскрытой: ради неё он и
    // открыт. Панель читает это из состояния корзины, общего на всю кассу.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CartBloc>().add(CartUpdateIsExpanded(true));
      }
    });
  }

  /// Уходя, корзину складываем обратно.
  ///
  /// Иначе на дашборде, куда кассир возвращается, поверх списка заказов
  /// висела бы раскрытая панель, которую он не открывал.
  void _close() {
    context.read<CartBloc>().add(CartUpdateIsExpanded(false));
    Navigator.of(context).pop();
  }

  void _showProduct(Product product) {
    setState(() => _selectedProduct = product);
    _scaffoldKey.currentState?.openDrawer();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final canCreate =
        context.watch<AuthProvider>().user?.canCreateOrders ?? false;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.lightBackground,
      drawerEnableOpenDragGesture: false,
      // Ящик закрывают и шторкой, и кнопкой «назад», и ни то ни другое не
      // зовёт обработчик закрытия: без этого блюдо осталось бы выбранным за
      // закрытым ящиком.
      onDrawerChanged: (isOpen) {
        if (isOpen || !mounted || _selectedProduct == null) return;
        setState(() => _selectedProduct = null);
      },
      drawer: _selectedProduct == null
          ? null
          : ProductDetailDrawer(
              product: _selectedProduct!,
              onClose: () {
                _scaffoldKey.currentState?.closeDrawer();
                setState(() => _selectedProduct = null);
              },
              onAddToCart:
                  (quantity, modificatorIds, comboSlotSelections, variantId) {
                    if (!canCreate) return;
                    final product = _selectedProduct!;
                    for (int i = 0; i < quantity; i++) {
                      context.read<CartBloc>().add(
                        CartAddProduct(
                          product: product,
                          quantity: 1,
                          modificatorIds: modificatorIds,
                          comboSlotSelections: comboSlotSelections,
                          variantId: variantId,
                        ),
                      );
                    }
                    _scaffoldKey.currentState?.closeDrawer();
                    setState(() => _selectedProduct = null);
                  },
            ),
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              title: l10n.newOrder,
              subtitle: orderTypeLabel(l10n, widget.orderType),
              onClose: _close,
            ),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: MenuPicker(
                      compact: true,
                      onShowProductDetails: _showProduct,
                    ),
                  ),
                  MenuCartSidebar(
                    expandedWidth: 300,
                    onTrackOrderPressed: () {
                      _close();
                      widget.onTrackOrder?.call();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  final String title;
  final String subtitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s5,
        AppSpace.s3,
        AppSpace.s4,
        AppSpace.s3,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.borderDefault)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppStyle.h4Semibold.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s4),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close),
            color: AppColors.textSecondary,
            iconSize: 26,
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          ),
        ],
      ),
    );
  }
}
