import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/cart_item.dart';
import '../models/models.dart';
import '../providers/language_provider.dart';
import '../providers/reservation_provider.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/order_line_payload.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
import '../widgets/menu_picker.dart';
import '../widgets/product_detail_drawer.dart';

/// Предзаказ к брони, набранный на кассе (Расул, 10 Dec 2026).
///
/// То же меню, что у «дописать к заказу». Набранное уходит на бокс как
/// предзаказ: кухня получит его, когда гостей посадят за стол. Уже
/// заказанные строки можно снять крестиком.
class BookingPreorderScreen extends StatefulWidget {
  const BookingPreorderScreen({super.key, required this.booking});

  final Reservation booking;

  @override
  State<BookingPreorderScreen> createState() => _BookingPreorderScreenState();
}

class _BookingPreorderScreenState extends State<BookingPreorderScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final List<CartItem> _added = [];
  final Set<String> _removed = {};
  Product? _selectedProduct;
  bool _saving = false;

  List<PreorderLine> get _existing =>
      widget.booking.preorder?.isCancelled == false
      ? widget.booking.preorder!.items
      : const [];

  Map<int, int> get _addedQuantities {
    final counts = <int, int>{};
    for (final line in _added) {
      counts[line.product.id] = (counts[line.product.id] ?? 0) + line.quantity;
    }
    return counts;
  }

  double get _total =>
      _existing
          .where((l) => !_removed.contains(l.id))
          .fold<double>(0, (sum, l) => sum + l.total) +
      _added.fold<double>(0, (sum, l) => sum + l.lineTotal);

  bool get _dirty => _added.isNotEmpty || _removed.isNotEmpty;

  bool _sameLine(CartItem a, CartItem b) =>
      a.product.id == b.product.id &&
      a.variantId == b.variantId &&
      a.modificatorIds.join(',') == b.modificatorIds.join(',') &&
      a.comboSlotSelections.isEmpty &&
      b.comboSlotSelections.isEmpty;

  void _add(CartItem line) {
    setState(() {
      final at = _added.indexWhere((existing) => _sameLine(existing, line));
      if (at < 0) {
        _added.add(line);
      } else {
        _added[at] = _added[at].copyWith(
          quantity: _added[at].quantity + line.quantity,
        );
      }
    });
  }

  void _changeAt(int at, int delta) {
    if (at < 0 || at >= _added.length) return;
    setState(() {
      final next = _added[at].quantity + delta;
      if (next <= 0) {
        _added.removeAt(at);
      } else {
        _added[at] = _added[at].copyWith(quantity: next);
      }
    });
  }

  void _changeBy(Product product, int delta) => _changeAt(
    _added.lastIndexWhere((line) => line.product.id == product.id),
    delta,
  );

  void _showProduct(Product product) {
    setState(() => _selectedProduct = product);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scaffoldKey.currentState?.openDrawer();
    });
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final provider = context.read<ReservationProvider>();
    setState(() => _saving = true);
    try {
      await provider.changePreorder(
        widget.booking.id,
        add: _added
            .map(orderLineToJson)
            .whereType<Map<String, dynamic>>()
            .toList(),
        remove: _removed.toList(),
      );
      navigator.pop(true);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final booking = widget.booking;

    return GlassBackground(
      child: Scaffold(
        key: _scaffoldKey,
        // Фон-сияние рисует GlassBackground вокруг экрана.
        backgroundColor: Colors.transparent,
        drawerEnableOpenDragGesture: false,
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
              Container(
                color: AppColors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s4,
                  vertical: AppSpace.s3,
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const GlassGlyph.of(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: AppSpace.s2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.bookingPreorderTitle(booking.customerName),
                            style: AppStyle.labelSm.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            l10n.bookingPreorderHint,
                            style: AppStyle.paraXs.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: MenuPicker(
                        compact: true,
                        onShowProductDetails: _showProduct,
                        quantities: _addedQuantities,
                        onAdded: (product, [modificatorIds]) => _add(
                          CartItem(
                            product: product,
                            quantity: 1,
                            modificatorIds: modificatorIds ?? const [],
                          ),
                        ),
                        onRemoved: (product) => _changeBy(product, -1),
                        onIncremented: (product) => _changeBy(product, 1),
                        onDecremented: (product) => _changeBy(product, -1),
                      ),
                    ),
                    Container(
                      width: 320,
                      decoration: const BoxDecoration(
                        color: AppColors.white,
                        border: Border(
                          left: BorderSide(color: AppColors.borderDefault),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: ListView(
                              padding: const EdgeInsets.all(AppSpace.s4),
                              children: [
                                if (_existing.isEmpty && _added.isEmpty)
                                  Text(
                                    l10n.bookingPreorderEmpty,
                                    style: AppStyle.paraXs.copyWith(
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                for (final line in _existing)
                                  _Line(
                                    name: line.nameForLang(lang),
                                    quantity: line.quantity,
                                    price: line.total,
                                    struck: _removed.contains(line.id),
                                    onRemove: _saving || line.id.isEmpty
                                        ? null
                                        : () => setState(() {
                                            if (!_removed.remove(line.id)) {
                                              _removed.add(line.id);
                                            }
                                          }),
                                  ),
                                for (var i = 0; i < _added.length; i++)
                                  _Line(
                                    name: _added[i].product.name,
                                    detail: _added[i].variantNameForLang(lang),
                                    quantity: _added[i].quantity,
                                    price: _added[i].lineTotal,
                                    isNew: true,
                                    onDecrement: _saving
                                        ? null
                                        : () => _changeAt(i, -1),
                                    onIncrement: _saving
                                        ? null
                                        : () => _changeAt(i, 1),
                                    onRemove: _saving
                                        ? null
                                        : () => setState(
                                            () => _added.removeAt(i),
                                          ),
                                  ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(AppSpace.s4),
                            decoration: const BoxDecoration(
                              border: Border(
                                top: BorderSide(color: AppColors.borderDefault),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        l10n.bookingPreorder,
                                        style: AppStyle.paraXs.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      Money.format(_total),
                                      style: AppStyle.labelSm.copyWith(
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpace.s3),
                                DsButton.primary(
                                  label: l10n.save,
                                  expand: true,
                                  busy: _saving,
                                  onPressed: _dirty && !_saving ? _save : null,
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
            ],
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.name,
    required this.quantity,
    required this.price,
    this.detail,
    this.struck = false,
    this.isNew = false,
    this.onDecrement,
    this.onIncrement,
    this.onRemove,
  });

  final String name;
  final String? detail;
  final int quantity;
  final double price;
  final bool struck;
  final bool isNew;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.paraXs.copyWith(
      color: struck ? AppColors.textTertiary : AppColors.textPrimary,
      decoration: struck ? TextDecoration.lineThrough : null,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: Row(
        children: [
          if (isNew) ...[
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const GlassGlyph.of(Icons.remove, size: 18),
              onPressed: onDecrement,
            ),
            Text('$quantity', style: style),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const GlassGlyph.of(Icons.add, size: 18),
              onPressed: onIncrement,
            ),
          ] else
            SizedBox(width: 32, child: Text('$quantity×', style: style)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  style: style.copyWith(
                    color: isNew && !struck ? AppColors.textBrand : null,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (detail != null)
                  Text(
                    detail!,
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
              ],
            ),
          ),
          Text(Money.format(price), style: style),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(struck ? Icons.undo : Icons.close, size: 18),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
