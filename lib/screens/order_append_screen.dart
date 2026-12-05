import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../l10n/app_l10n.dart';
import '../models/cart_item.dart';
import '../models/models.dart';
import '../models/pos_order.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/order_line_payload.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
import '../widgets/menu_cart_sidebar.dart' show orderTypeLabel;
import '../widgets/menu_picker.dart';
import '../widgets/product_detail_drawer.dart';

/// Дописать блюда в уже открытый заказ.
///
/// Гость передумал на полпути, курьер ещё не уехал, за столом попросили ещё
/// чаю — заказ уже есть, и его надо дополнить, а не заводить второй. Касса
/// этого не умела вовсе: строку заказа можно было уменьшить или снять, а
/// добавить — нет, хотя бокс принимает добавку в любой живой заказ, вплоть
/// до уже отданного.
///
/// Набранное живёт здесь, а не в корзине кассы: корзина одна и держит новый
/// заказ. Блюда, положенные сюда, уехали бы вместе со следующим заказом или
/// затёрли бы набранное кассиром.
class OrderAppendScreen extends StatefulWidget {
  const OrderAppendScreen({super.key, required this.order});

  final PosOrder order;

  @override
  State<OrderAppendScreen> createState() => _OrderAppendScreenState();
}

class _OrderAppendScreenState extends State<OrderAppendScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final List<CartItem> _lines = [];
  Product? _selectedProduct;
  bool _sending = false;

  Map<int, int> get _quantities {
    final counts = <int, int>{};
    for (final line in _lines) {
      counts[line.product.id] = (counts[line.product.id] ?? 0) + line.quantity;
    }
    return counts;
  }

  double get _total =>
      _lines.fold(0, (sum, line) => sum + line.product.price * line.quantity);

  /// Та же строка — это то же блюдо с теми же добавками, порцией и набором
  /// комбо: иначе «ещё один такой» завёл бы вторую строку вместо двойки в
  /// первой.
  bool _sameLine(CartItem a, CartItem b) =>
      a.product.id == b.product.id &&
      a.variantId == b.variantId &&
      a.modificatorIds.join(',') == b.modificatorIds.join(',') &&
      a.comboSlotSelections.length == b.comboSlotSelections.length;

  void _add(CartItem line) {
    setState(() {
      final at = _lines.indexWhere((existing) => _sameLine(existing, line));
      if (at < 0) {
        _lines.add(line);
      } else {
        _lines[at] = _lines[at].copyWith(
          quantity: _lines[at].quantity + line.quantity,
        );
      }
    });
  }

  void _addProduct(Product product, [List<int>? modificatorIds]) => _add(
    CartItem(
      product: product,
      quantity: 1,
      modificatorIds: modificatorIds ?? const [],
    ),
  );

  void _changeBy(Product product, int delta) {
    final at = _lines.lastIndexWhere((line) => line.product.id == product.id);
    if (at < 0) return;
    setState(() {
      final next = _lines[at].quantity + delta;
      if (next <= 0) {
        _lines.removeAt(at);
      } else {
        _lines[at] = _lines[at].copyWith(quantity: next);
      }
    });
  }

  void _showProduct(Product product) {
    setState(() => _selectedProduct = product);
    _scaffoldKey.currentState?.openDrawer();
  }

  Future<void> _send() async {
    final orderId = widget.order.id;
    final l10n = l10nOfRead(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final items = _lines.map(orderLineToJson).whereType<Map<String, dynamic>>();
    if (items.length != _lines.length) {
      // Блюдо, которого каталог больше не знает, кухня не приготовит, а
      // сервер не оценит. Лучше сказать, чем дописать заказ наполовину.
      messenger.showSnackBar(SnackBar(content: Text(l10n.menuDishGoneHint)));
      return;
    }

    setState(() => _sending = true);
    try {
      await context.read<OrderProvider>().addItems(
        orderId: orderId,
        items: items.toList(),
      );
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.dishesAddedToOrder(_lines.length))),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n.errorLabel(error.toString().replaceFirst('Exception: ', '')),
          ),
        ),
      );
    }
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
      // Ни одного поля на экране — ужиматься под клавиатуру незачем, а
      // пересчитывать раскладку на каждом кадре её выезда тем более.
      resizeToAvoidBottomInset: false,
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
                    _add(
                      CartItem(
                        product: _selectedProduct!,
                        quantity: quantity,
                        modificatorIds: modificatorIds,
                        comboSlotSelections: comboSlotSelections,
                        variantId: variantId,
                      ),
                    );
                    _scaffoldKey.currentState?.closeDrawer();
                    setState(() => _selectedProduct = null);
                  },
            ),
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              title: l10n.addDishesToOrderTitle(widget.order.publicNumber),
              subtitle: [
                orderTypeLabel(
                  l10n,
                  OrderType.fromString(widget.order.orderType),
                ),
                ?widget.order.tableName,
              ].join(' · '),
              onClose: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: MenuPicker(
                      compact: true,
                      onShowProductDetails: _showProduct,
                      quantities: _quantities,
                      onAdded: _addProduct,
                      onRemoved: (product) => _changeBy(product, -1),
                      onIncremented: (product) => _changeBy(product, 1),
                      onDecremented: (product) => _changeBy(product, -1),
                    ),
                  ),
                  _Picked(
                    lines: _lines,
                    total: _total,
                    busy: _sending,
                    onIncrement: (index) => setState(
                      () => _lines[index] = _lines[index].copyWith(
                        quantity: _lines[index].quantity + 1,
                      ),
                    ),
                    onDecrement: (index) => setState(() {
                      final next = _lines[index].quantity - 1;
                      if (next <= 0) {
                        _lines.removeAt(index);
                      } else {
                        _lines[index] = _lines[index].copyWith(quantity: next);
                      }
                    }),
                    onSend: _lines.isEmpty || _sending ? null : _send,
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
          const SizedBox(width: AppSpace.s3),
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

/// Что сейчас допишут: только набранное, без итогов самого заказа.
///
/// Это не корзина: здесь нет ни типа заказа, ни адреса, ни оплаты — всё это
/// у заказа уже есть. Сумма показана за то, что добавляют, чтобы кассир мог
/// назвать её вслух, не считая в уме.
class _Picked extends StatelessWidget {
  const _Picked({
    required this.lines,
    required this.total,
    required this.busy,
    required this.onIncrement,
    required this.onDecrement,
    required this.onSend,
  });

  final List<CartItem> lines;
  final double total;
  final bool busy;
  final ValueChanged<int> onIncrement;
  final ValueChanged<int> onDecrement;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return Container(
      width: 300,
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(left: BorderSide(color: AppColors.borderDefault)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s4,
              AppSpace.s4,
              AppSpace.s4,
              AppSpace.s2,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.playlist_add,
                  size: 22,
                  color: AppColors.grayscale500,
                ),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: Text(
                    l10n.addDishes,
                    style: AppStyle.h5Semibold.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: lines.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.s5),
                      child: Text(
                        l10n.addDishesHint,
                        textAlign: TextAlign.center,
                        style: AppStyle.b3Medium.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s4,
                      vertical: AppSpace.s2,
                    ),
                    itemCount: lines.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpace.s2),
                    itemBuilder: (context, index) {
                      final line = lines[index];
                      return Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  line.product.name,
                                  style: AppStyle.b2Semibold.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  Money.format(
                                    line.product.price * line.quantity,
                                  ),
                                  style: AppStyle.b3Medium.copyWith(
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpace.s2),
                          _Stepper(
                            quantity: line.quantity,
                            onDecrement: () => onDecrement(index),
                            onIncrement: () => onIncrement(index),
                          ),
                        ],
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.total,
                        style: AppStyle.b2Medium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      Money.format(total),
                      style: AppStyle.h5Semibold.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s3),
                DsButton.primary(
                  label: l10n.addToOrder,
                  icon: Icons.playlist_add,
                  expand: true,
                  busy: busy,
                  onPressed: onSend,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepButton(icon: Icons.remove, onTap: onDecrement),
        SizedBox(
          width: 30,
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: AppStyle.b2Semibold.copyWith(color: AppColors.textPrimary),
          ),
        ),
        _StepButton(icon: Icons.add, onTap: onIncrement),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppRadius.r10),
    child: Container(
      height: 32,
      width: 32,
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: BorderRadius.circular(AppRadius.r10),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Icon(icon, size: 16, color: AppColors.textSecondary),
    ),
  );
}
