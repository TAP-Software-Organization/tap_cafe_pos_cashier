import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../utils/colors.dart';
import '../utils/phone_input_formatter.dart';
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
      // Не ужиматься под клавиатуру.
      //
      // Поля стоят в шапке, и прятать под клавиатурой на этом экране нечего.
      // А пока экран ужимался, каждый кадр её выезда менял размеры окна и
      // заставлял пересчитать раскладку целиком — сетку блюд, корзину и
      // дашборд под ними. Клавиатура от этого выползала рывками: она ждала
      // не себя, а нас.
      resizeToAvoidBottomInset: false,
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
              orderType: widget.orderType,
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

/// Шапка экрана: чей заказ набирают — и кому его везти.
///
/// Телефон и адрес стоят здесь, а не только в деталях заказа внутри
/// корзины. Кассир записывает их первым делом, ещё до блюд: человек на том
/// конце диктует «запишите адрес» раньше, чем выбирает еду. Место в шапке
/// всё равно пустовало.
///
/// Поля те же, что в деталях заказа: пишут в ту же корзину и подхватывают
/// набранное там. Поэтому и правятся они с любой стороны — тот, кто открыл
/// детали и исправил адрес, видит исправление и в шапке.
class _Header extends StatefulWidget {
  const _Header({
    required this.title,
    required this.subtitle,
    required this.orderType,
    required this.onClose,
  });

  final String title;
  final String subtitle;
  final OrderType orderType;
  final VoidCallback onClose;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  late final TextEditingController _phone;
  late final TextEditingController _address;
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _addressFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final cart = context.read<CartBloc>().state;
    _phone = TextEditingController(
      text: turkmenPhoneDisplay(cart.customerPhone ?? ''),
    );
    _address = TextEditingController(text: cart.deliveryAddress ?? '');
  }

  @override
  void dispose() {
    _phone.dispose();
    _address.dispose();
    _phoneFocus.dispose();
    _addressFocus.dispose();
    super.dispose();
  }

  /// Подхватить то, что набрали в деталях заказа.
  ///
  /// Только пока поле не под курсором: иначе чужое обновление увело бы
  /// каретку посреди набора.
  void _syncFromCart(CartState cart) {
    final phone = turkmenPhoneDisplay(cart.customerPhone ?? '');
    if (!_phoneFocus.hasFocus && _phone.text != phone) {
      _phone.text = phone;
    }
    final address = cart.deliveryAddress ?? '';
    if (!_addressFocus.hasFocus && _address.text != address) {
      _address.text = address;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final isDelivery = widget.orderType == OrderType.delivery;

    return BlocListener<CartBloc, CartState>(
      listenWhen: (a, b) =>
          a.customerPhone != b.customerPhone ||
          a.deliveryAddress != b.deliveryAddress,
      listener: (_, cart) => _syncFromCart(cart),
      child: _bar(context, l10n, isDelivery),
    );
  }

  Widget _bar(BuildContext context, AppLocalizations l10n, bool isDelivery) {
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
          SizedBox(
            width: 180,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title,
                  style: AppStyle.h4Semibold.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  widget.subtitle,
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
          SizedBox(
            width: 190,
            child: _HeaderField(
              controller: _phone,
              focusNode: _phoneFocus,
              hint: '## ######',
              prefixText: '+993 ',
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                TurkmenLocalPhoneFormatter(),
              ],
              onChanged: (v) => context.read<CartBloc>().add(
                CartUpdateCustomerPhone(turkmenPhoneOrPartial(v)),
              ),
            ),
          ),
          if (isDelivery) ...[
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: _HeaderField(
                controller: _address,
                focusNode: _addressFocus,
                hint: l10n.deliveryAddressLabel,
                onChanged: (v) =>
                    context.read<CartBloc>().add(CartUpdateDeliveryAddress(v)),
              ),
            ),
          ] else
            const Spacer(),
          const SizedBox(width: AppSpace.s3),
          IconButton(
            onPressed: widget.onClose,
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

/// Поле в шапке: то же, что в деталях заказа, ростом под строку шапки.
class _HeaderField extends StatelessWidget {
  const _HeaderField({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.onChanged,
    this.prefixText,
    this.keyboardType,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final ValueChanged<String> onChanged;
  final String? prefixText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        style: AppStyle.b2Medium.copyWith(color: AppColors.textPrimary),
        decoration: InputDecoration(
          prefixText: prefixText,
          prefixStyle: AppStyle.b2Medium.copyWith(
            color: AppColors.textTertiary,
          ),
          hintText: hint,
          hintStyle: AppStyle.b2Medium.copyWith(color: AppColors.textTertiary),
          filled: true,
          fillColor: AppColors.backgroundSecondary,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.r12),
            borderSide: const BorderSide(color: AppColors.borderDefault),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.r12),
            borderSide: const BorderSide(color: AppColors.borderDefault),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.r12),
            borderSide: const BorderSide(color: AppColors.accentBrand),
          ),
        ),
      ),
    );
  }
}
