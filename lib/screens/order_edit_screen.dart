import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/cart_item.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../providers/order_provider.dart';
import '../services/orders_api_service.dart';
import '../utils/api_error_message.dart';
import '../utils/cancel_reasons.dart';
import '../utils/colors.dart';
import '../utils/delivery_price_input.dart';
import '../utils/money.dart';
import '../utils/order_line_payload.dart';
import '../utils/phone_input_formatter.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/delivery_region_field.dart';
import '../widgets/ds/ds.dart';
import '../widgets/menu_cart_sidebar.dart' show orderTypeLabel;
import '../widgets/menu_picker.dart';
import '../widgets/move_order_drawer.dart';
import '../widgets/order_service_picker.dart';
import '../widgets/product_detail_drawer.dart';

/// Решение кассира о строке, которую снимают с заказа после кухни.
///
/// Причина обязательна: кухне уходит бумага об отмене, и повар, уже
/// поставивший блюдо на огонь, читает с неё, почему остановиться. Она же
/// остаётся в заказе — через неделю это единственный след того, что
/// произошло, и «OTHER» без пояснения не след, а пустая строка.
class LineCancel {
  const LineCancel({
    required this.reason,
    required this.chargeGuest,
    this.note,
  });

  /// Одна из [cancelReasonCodes] — других коробка не принимает.
  final String reason;

  /// Что именно случилось, словами кассира. Печатается на бумаге об отмене
  /// под причиной.
  final String? note;

  /// Платит ли гость за снятое. Блюдо приготовлено и продукты списаны, так
  /// что это решение, а не следствие.
  final bool chargeGuest;
}

/// Заказ целиком, как его набирали: меню слева, сам заказ справа.
///
/// На карточке заказа копилась кнопка на каждое изменение — «дописать
/// блюда», «поменять тип», «пересадить», «услуга», — и всё равно половины
/// не было: снять блюдо с заказа, ушедшего на кухню, было нечем, а адрес
/// доставки и номер телефона после создания не правились вовсе. Гость,
/// передумавший, куда везти, стоил отмены заказа и набора его заново.
///
/// Поэтому вместо десяти кнопок одна — «Изменить», — и за ней тот же экран,
/// на котором заказ набирали, только уже с его содержимым: блюда, адрес,
/// телефон, комментарий, тип. Всё правится здесь и уезжает одним
/// «Сохранить».
///
/// Снятое и дописанное не уходит по нажатию: пока не сохранили, на коробке
/// ничего не менялось. Кухне бумага об отмене уйдёт с сохранением, а не с
/// нажатием крестика, которое кассир ещё может отменить.
class OrderEditScreen extends StatefulWidget {
  const OrderEditScreen({super.key, required this.order, this.api});

  final PosOrder order;

  /// Чем говорить с коробкой. Своё — только в тестах.
  final OrdersApiService? api;

  @override
  State<OrderEditScreen> createState() => _OrderEditScreenState();
}

class _OrderEditScreenState extends State<OrderEditScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final OrdersApiService _api = widget.api ?? OrdersApiService();

  /// Блюда, которых в заказе ещё нет.
  final List<CartItem> _added = [];

  /// Сколько порций оставить в строке заказа. Только вниз: больше порций —
  /// это новая строка, и кухне уходит бумага на разницу, а не вместо.
  final Map<String, int> _quantities = {};

  /// Что снимают. Значение — решение кассира: причина, пояснение и платит
  /// ли гость. Null у строки, которой кухня не видела: спрашивать нечего —
  /// ничего не готовили, никому не говорили, спросить не у кого.
  final Map<String, LineCancel?> _removals = {};

  late final TextEditingController _phone = TextEditingController(
    text: turkmenPhoneDisplay(widget.order.customerPhone ?? ''),
  );
  late final TextEditingController _address = TextEditingController(
    text: widget.order.deliveryAddress ?? '',
  );
  late final TextEditingController _price = TextEditingController(
    text: _priceWas,
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.order.note ?? '',
  );

  late OrderType _type = OrderType.fromString(widget.order.orderType);

  /// Тип, какой он на коробке. Не `widget.order`: пересадка из этого экрана
  /// («Без стола» в панели пересадки) меняет его сразу, мимо «Сохранить».
  late OrderType _typeWas = _type;

  Product? _selectedProduct;
  bool _saving = false;

  /// Кому идёт доставка этого заказа. Null — бокс этого не знает, и
  /// переключателя нет.
  late bool? _feeToCafe = widget.order.deliveryFeeToCafe;

  /// Район курьерской службы. С ним и цена поездки, и кому она идёт, решены
  /// службой, и полей для них нет.
  late DeliveryRegion? _region = widget.order.deliveryRegionId == null
      ? null
      : DeliveryRegion(
          id: widget.order.deliveryRegionId!,
          name: widget.order.deliveryRegion ?? '',
          fee: widget.order.deliveryFee,
        );
  bool get _wasByService => widget.order.deliveryRegionId != null;
  bool get _regionChanged => _region?.id != widget.order.deliveryRegionId;

  bool get _feeToCafeChanged =>
      _region == null &&
      !_wasByService &&
      _feeToCafe != null &&
      _feeToCafe != widget.order.deliveryFeeToCafe;

  /// Тариф службы своей ценой не был: снимут район — поездка снова по цене
  /// ресторана, и поле должно быть пустым.
  String get _priceWas => deliveryPriceText(
    widget.order.deliveryFee > 0 && !_wasByService
        ? widget.order.deliveryFee
        : null,
  );

  /// Заказ, какой он сейчас на коробке: услуга и пересадка уезжают своими
  /// панелями сразу, и экран должен показывать их, а не снимок, с которым
  /// его открыли.
  PosOrder get _order =>
      context.watch<OrderProvider>().orderById(widget.order.id) ?? widget.order;

  @override
  void dispose() {
    _phone.dispose();
    _address.dispose();
    _price.dispose();
    _note.dispose();
    super.dispose();
  }

  // ─── что набрали из меню ────────────────────────────────────────────────

  Map<int, int> get _addedQuantities {
    final counts = <int, int>{};
    for (final line in _added) {
      counts[line.product.id] = (counts[line.product.id] ?? 0) + line.quantity;
    }
    return counts;
  }

  /// С надбавкой порции и добавками — как в корзине нового заказа: иначе
  /// «Большой» показывался по цене обычного до сохранения.
  double get _addedTotal => _added.fold(0, (sum, line) => sum + line.lineTotal);

  /// Та же строка — это то же блюдо с теми же добавками, порцией и набором
  /// комбо: иначе «ещё один такой» завёл бы вторую строку вместо двойки.
  bool _sameLine(CartItem a, CartItem b) =>
      a.product.id == b.product.id &&
      a.variantId == b.variantId &&
      a.modificatorIds.join(',') == b.modificatorIds.join(',') &&
      a.comboSlotSelections.length == b.comboSlotSelections.length;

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

  void _addProduct(Product product, [List<int>? modificatorIds]) => _add(
    CartItem(
      product: product,
      quantity: 1,
      modificatorIds: modificatorIds ?? const [],
    ),
  );

  void _changeAddedBy(Product product, int delta) => _changeAddedAt(
    _added.lastIndexWhere((line) => line.product.id == product.id),
    delta,
  );

  /// Строку меняют по месту: одно блюдо двумя порциями — две строки, и «+»
  /// у «Большого» не должен прибавлять «Обычный».
  void _changeAddedAt(int at, int delta) {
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

  /// Порция и добавки под именем дописанного блюда — то же, что чипы в
  /// корзине нового заказа. Null — блюдо как в меню.
  String? _addedDetail(CartItem line, String lang) {
    final parts = [
      ?line.variantNameForLang(lang),
      for (final mod in line.product.getSelectedModificators(
        line.modificatorIds,
      ))
        mod.getNameForLang(lang),
    ];
    return parts.isEmpty ? null : parts.join(', ');
  }

  void _showProduct(Product product) {
    setState(() => _selectedProduct = product);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scaffoldKey.currentState?.openDrawer();
    });
  }

  // ─── строки заказа ──────────────────────────────────────────────────────

  int _quantityOf(PosOrderItem item) => _quantities[item.id] ?? item.quantity;

  void _changeLineBy(PosOrderItem item, int delta) {
    final next = _quantityOf(item) + delta;
    // Вниз — до одной порции; снимают всю строку крестиком, и это другой
    // разговор: кухне уходит отмена, а гость, может быть, всё равно платит.
    if (next < 1 || next > item.quantity) return;
    setState(() {
      if (next == item.quantity) {
        _quantities.remove(item.id);
      } else {
        _quantities[item.id] = next;
      }
    });
  }

  Future<void> _toggleRemoval(PosOrderItem item) async {
    if (_removals.containsKey(item.id)) {
      setState(() => _removals.remove(item.id));
      return;
    }
    // Кухня эту строку уже видела: снять её — это отмена. Спрашиваем
    // причину — её прочитает повар на бумаге об отмене, и она останется в
    // заказе, — и платит ли гость: блюдо приготовлено, продукты списаны.
    if (item.kitchenHasIt) {
      final decision = await _askWhyAndWhoPays(item);
      if (decision == null || !mounted) return;
      setState(() => _removals[item.id] = decision);
      return;
    }
    setState(() => _removals[item.id] = null);
  }

  Future<LineCancel?> _askWhyAndWhoPays(PosOrderItem item) {
    // Read, а не watch: мы отвечаем на нажатие, а не строим дерево.
    final lang = LanguageProvider.instance.lang;
    return showDialog<LineCancel>(
      context: context,
      builder: (context) => _CancelLineDialog(name: item.nameForLang(lang)),
    );
  }

  // ─── сохранение ─────────────────────────────────────────────────────────

  bool get _typeChanged => _type != _typeWas;

  String? get _phoneDiff {
    final now = turkmenPhoneOrPartial(_phone.text);
    final was = widget.order.customerPhone ?? '';
    return now == was ? null : now;
  }

  String? get _addressDiff {
    final now = _address.text.trim();
    final was = widget.order.deliveryAddress ?? '';
    return now == was ? null : now;
  }

  String? get _noteDiff {
    final now = _note.text.trim();
    final was = (widget.order.note ?? '').trim();
    return now == was ? null : now;
  }

  bool get _priceChanged => _region == null && _price.text.trim() != _priceWas;

  /// Пересадка уезжает сразу. Перевели без стола — экран теперь про заказ
  /// этого вида; сели за стол — про заказ в зале.
  Future<void> _openMove(PosOrder order) async {
    final kind = await showMoveOrderDrawer(context, order: order);
    if (!mounted) return;
    final now = OrderType.fromString(
      context.read<OrderProvider>().orderById(order.id)?.orderType ??
          (kind?.apiValue ?? order.orderType),
    );
    setState(() {
      _type = kind ?? now;
      _typeWas = _type;
    });
  }

  bool get _changed =>
      _added.isNotEmpty ||
      _quantities.isNotEmpty ||
      _removals.isNotEmpty ||
      _typeChanged ||
      _phoneDiff != null ||
      _addressDiff != null ||
      _noteDiff != null ||
      _priceChanged ||
      _regionChanged ||
      _feeToCafeChanged;

  /// Доставке нужен адрес: без него коробка откажет, а кнопка, которая
  /// отвечает отказом, хуже кнопки, которая ждёт. Так же это было у панели
  /// смены типа, которую этот экран заменил.
  bool get _canSave =>
      _changed &&
      !(_type == OrderType.delivery && _address.text.trim().isEmpty);

  /// Сколько блюд останется в заказе. Пустой заказ — это не заказ, и бокс
  /// такой не заводит; значит, и доводить до него нельзя.
  int _linesLeft(PosOrder order) {
    var left = _added.length;
    for (final item in order.items) {
      if (item.isCancelled) continue;
      if (_removals.containsKey(item.id)) continue;
      left++;
    }
    return left;
  }

  Future<void> _save() async {
    final l10n = l10nOfRead(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final provider = context.read<OrderProvider>();
    final orderId = widget.order.id;

    // Не через `_order`: тот слушает провайдера, а здесь мы уже не строим
    // дерево, а отвечаем на нажатие.
    final order = provider.orderById(orderId) ?? widget.order;
    if (_linesLeft(order) == 0) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.orderMustKeepADish)));
      return;
    }

    final items = _added.map(orderLineToJson).whereType<Map<String, dynamic>>();
    if (items.length != _added.length) {
      // Блюдо, которого каталог больше не знает, кухня не приготовит, а
      // бокс не оценит. Лучше сказать, чем сохранить заказ наполовину.
      messenger.showSnackBar(SnackBar(content: Text(l10n.menuDishGoneHint)));
      return;
    }

    if (_type == OrderType.delivery &&
        _region != null &&
        !isFullTurkmenPhone(_phone.text)) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.deliveryRegionNeedsPhone)),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      // Тип — первым: он решает, есть ли у заказа адрес и цена поездки,
      // а остальное правится уже у заказа нового вида.
      if (_typeChanged) {
        await _api.changeOrderType(
          orderId: orderId,
          orderType: _type.apiValue,
          deliveryAddress: _address.text.trim(),
        );
      }

      final isDelivery = _type == OrderType.delivery;
      final phone = _phoneDiff;
      final address = _addressDiff;
      final note = _noteDiff;
      // Адрес уехал вместе с типом, если тип менялся: второй раз его шлёт
      // только тот, кто его и правил.
      final sendAddress = isDelivery && address != null && !_typeChanged;
      final sendFeeTo = _feeToCafeChanged && isDelivery;
      final sendRegion = _regionChanged && isDelivery;
      if (phone != null ||
          sendAddress ||
          note != null ||
          (_priceChanged && isDelivery) ||
          sendRegion ||
          sendFeeTo) {
        await _api.updateOrderDetails(
          orderId: orderId,
          customerPhone: phone,
          deliveryAddress: sendAddress ? address : null,
          note: note,
          setDeliveryFee: _priceChanged && isDelivery,
          deliveryFee: priceOrNull(_price.text),
          deliveryFeeToCafe: sendFeeTo ? _feeToCafe : null,
          setDeliveryRegion: sendRegion,
          deliveryRegionId: _region?.id,
        );
      }

      // Сделанное вычёркивается по ходу: если коробка откажет на третьем
      // блюде, повтор не пошлёт первые два заново.
      for (final entry in _quantities.entries.toList()) {
        await _api.updateItem(
          orderId: orderId,
          itemId: entry.key,
          quantity: entry.value,
        );
        _quantities.remove(entry.key);
      }

      // Дописать — раньше, чем снять: иначе заказ, в котором поменяли всё,
      // на миг остался бы пустым.
      if (items.isNotEmpty) {
        await _api.addItems(orderId: orderId, items: items.toList());
        _added.clear();
      }

      for (final entry in _removals.entries.toList()) {
        final cancel = entry.value;
        if (cancel == null) {
          await _api.removeItem(orderId: orderId, itemId: entry.key);
        } else {
          // Кухне уходит бумага об отмене — с причиной и пояснением, —
          // и строка остаётся в заказе снятой: так видно, что готовили,
          // почему сняли и кто за это заплатил.
          await _api.settleItemCancel(
            orderId: orderId,
            itemId: entry.key,
            chargeGuest: cancel.chargeGuest,
            reason: cancel.reason,
            note: cancel.note,
          );
        }
        _removals.remove(entry.key);
      }

      await provider.fetchOrders();
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.orderSaved)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      // Словами коробки: кассир читает отказ, а не имя класса. И подольше
      // обычного: за четыре секунды отказ читают не всегда, а набранное
      // на экране ждёт решения.
      messenger.showSnackBar(
        SnackBar(
          content: Text(apiErrorMessage(error)),
          duration: const Duration(seconds: 8),
        ),
      );
      // Часть изменений могла уехать до отказа — список надо перечитать,
      // чтобы экран не спорил с коробкой. Несделанное остаётся на экране:
      // кассир поправит и нажмёт «Сохранить» ещё раз.
      await provider.fetchOrders();
      if (!mounted) return;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final order = _order;
    final canCreate =
        context.watch<AuthProvider>().user?.canCreateOrders ?? false;

    return GlassBackground(
      child: Scaffold(
        key: _scaffoldKey,
        // Фон-сияние рисует GlassBackground вокруг экрана.
        backgroundColor: Colors.transparent,
        drawerEnableOpenDragGesture: false,
        // Поля стоят в шапке, и прятать под клавиатурой на этом экране нечего;
        // а пересчёт раскладки на каждом кадре её выезда делал её рывками.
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
              _EditHeader(
                title: l10n.editOrderTitle(order.publicNumber),
                subtitle: [
                  orderTypeLabel(l10n, _type),
                  ?order.tableName,
                ].join(' · '),
                isDelivery: _type == OrderType.delivery,
                phone: _phone,
                address: _address,
                price: _price,
                note: _note,
                region: _region,
                // Точку гость поставил сам — службе её и хватит.
                onRegion: order.hasMapPoint
                    ? null
                    : (r) => setState(() => _region = r),
                feeToCafe: _region == null && !_wasByService
                    ? _feeToCafe
                    : null,
                onFeeToCafe: (v) => setState(() => _feeToCafe = v),
                onChanged: () => setState(() {}),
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
                        quantities: _addedQuantities,
                        onAdded: _addProduct,
                        onRemoved: (product) => _changeAddedBy(product, -1),
                        onIncremented: (product) => _changeAddedBy(product, 1),
                        onDecremented: (product) => _changeAddedBy(product, -1),
                      ),
                    ),
                    _sidebar(context, order),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sidebar(BuildContext context, PosOrder order) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final canCancel =
        context.watch<AuthProvider>().user?.canCancelOrders ?? false;

    return Container(
      width: 320,
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(left: BorderSide(color: AppColors.borderDefault)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s4,
                AppSpace.s4,
                AppSpace.s4,
                AppSpace.s2,
              ),
              children: [
                _SectionTitle(
                  icon: Icons.receipt_long,
                  label: l10n.orderLinesTitle,
                ),
                const SizedBox(height: AppSpace.s2),
                for (final item in order.items)
                  if (!item.isCancelled)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s2),
                      child: _LineRow(
                        name: item.nameForLang(lang),
                        price: item.unitPrice * _quantityOf(item),
                        quantity: _quantityOf(item),
                        maxQuantity: item.quantity,
                        removing: _removals.containsKey(item.id),
                        cancel: _removals[item.id],
                        locked: _saving || !item.isEditable,
                        onDecrement: () => _changeLineBy(item, -1),
                        onIncrement: () => _changeLineBy(item, 1),
                        // Строку с кухни снимает тот, кому позволено
                        // отменять: для коробки это отмена, и она спросит
                        // то же право. Кнопка, отвечающая отказом, хуже
                        // кнопки, которой нет.
                        onToggleRemoval:
                            _saving || (item.kitchenHasIt && !canCancel)
                            ? null
                            : () => _toggleRemoval(item),
                      ),
                    ),
                if (_added.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s3),
                  _SectionTitle(
                    icon: Icons.playlist_add,
                    label: l10n.addDishes,
                  ),
                  const SizedBox(height: AppSpace.s2),
                  for (var index = 0; index < _added.length; index++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s2),
                      child: _LineRow(
                        name: _added[index].product.name,
                        detail: _addedDetail(_added[index], lang),
                        price: _added[index].lineTotal,
                        quantity: _added[index].quantity,
                        maxQuantity: 99,
                        removing: false,
                        cancel: null,
                        locked: _saving,
                        isNew: true,
                        onDecrement: () => _changeAddedAt(index, -1),
                        onIncrement: () => _changeAddedAt(index, 1),
                        onToggleRemoval: _saving
                            ? null
                            : () => setState(() => _added.removeAt(index)),
                      ),
                    ),
                ],
                // Тип заказа правится здесь же: это то же самое изменение,
                // что адрес, и ради него не стоит отдельной кнопки на
                // карточке. Зал держит стол — заказ из зала переносят на
                // другой стол, а не превращают в доставку.
                if (_type != OrderType.dineIn) ...[
                  const SizedBox(height: AppSpace.s4),
                  _SectionTitle(icon: Icons.swap_horiz, label: l10n.orderKind),
                  const SizedBox(height: AppSpace.s2),
                  DsSegment<OrderType>(
                    compact: true,
                    value: _type,
                    onChanged: _saving
                        ? (_) {}
                        : (next) => setState(() => _type = next),
                    items: [
                      DsSegmentItem(
                        value: OrderType.takeaway,
                        label: orderTypeLabel(l10n, OrderType.takeaway),
                      ),
                      DsSegmentItem(
                        value: OrderType.delivery,
                        label: orderTypeLabel(l10n, OrderType.delivery),
                      ),
                      DsSegmentItem(
                        value: OrderType.staff,
                        label: orderTypeLabel(l10n, OrderType.staff),
                      ),
                    ],
                  ),
                  // Что будет с деньгами — до «Сохранить», а не после.
                  // Доставка либо уходит из счёта, либо приходит в него, и
                  // напечатанный счёт от этого аннулируется. Бесплатную
                  // поездку не объявляем: «уходит из счёта 0.00» — шум.
                  if (_typeChanged &&
                      (_type == OrderType.delivery ||
                          order.deliveryFee > 0)) ...[
                    const SizedBox(height: AppSpace.s2),
                    _Notice(
                      text: _type == OrderType.delivery
                          ? l10n.deliveryFeeWillBeAdded
                          : l10n.deliveryFeeComesOff(
                              Money.format(order.deliveryFee),
                            ),
                      hint: l10n.billReprintHint,
                    ),
                  ],
                  // Курьеру звонить по этому номеру. Для коробки телефон не
                  // обязателен, но доставка без него — это адрес и ни одной
                  // возможности переспросить.
                  if (_type == OrderType.delivery &&
                      _phone.text.trim().isEmpty) ...[
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      l10n.deliveryHasNoPhoneHint,
                      style: AppStyle.b3Medium.copyWith(
                        color: AppColors.textError,
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: AppSpace.s4),
                // Услуга и пересадка остаются своими панелями: у каждой свой
                // разговор — за что берут деньги и какой стол свободен, — и
                // уезжают они сразу, а не этим «Сохранить».
                DsRow(
                  minHeight: 52,
                  onTap: _saving ? null : () => _openServices(context, order),
                  children: [
                    const Icon(
                      Icons.local_offer_outlined,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: AppSpace.s3),
                    Expanded(
                      child: Text(
                        l10n.orderServiceAdd,
                        style: AppStyle.labelSm.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: AppColors.textTertiary,
                    ),
                  ],
                ),
                // Пересаживает тот, кому позволено распоряжаться заказом:
                // это была кнопка под тем же правом, и правом она и
                // осталась, просто живёт теперь здесь.
                // 8 дек 2026: и заказ без стола — за стол, и со стола — в
                // «С собой», доставку или «Персонал».
                if (canCancel) ...[
                  const SizedBox(height: AppSpace.s2),
                  DsRow(
                    minHeight: 52,
                    onTap: _saving ? null : () => _openMove(order),
                    children: [
                      const Icon(
                        Icons.table_restaurant_outlined,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpace.s3),
                      Expanded(
                        child: Text(
                          l10n.moveOrder,
                          style: AppStyle.labelSm.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        size: 20,
                        color: AppColors.textTertiary,
                      ),
                    ],
                  ),
                ],
              ],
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
                      Money.format(order.total),
                      style: AppStyle.h5Semibold.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                if (_added.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.addDishes,
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                      Text(
                        Money.addition(_addedTotal),
                        style: AppStyle.b3Medium.copyWith(
                          color: AppColors.textBrand,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpace.s3),
                DsButton.primary(
                  label: l10n.save,
                  expand: true,
                  busy: _saving,
                  onPressed: _canSave && !_saving ? _save : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openServices(BuildContext context, PosOrder order) async {
    final provider = context.read<OrderProvider>();
    final changed = await showOrderServicePicker(
      context,
      orderId: order.id,
      applied: {
        for (final row in order.serviceCharges)
          if (row.serviceChargeId.isNotEmpty) row.serviceChargeId,
      },
      note: order.serviceNote,
      tableId: order.tableId,
    );
    if (!changed) return;
    await provider.fetchOrders();
  }
}

/// Шапка: чей заказ правят — и что в нём поправили.
///
/// Поля те же, что на экране нового заказа, и стоят там же: кассир,
/// принявший этот заказ по телефону, второй раз ищет их на том же месте.
class _EditHeader extends StatelessWidget {
  const _EditHeader({
    required this.title,
    required this.subtitle,
    required this.isDelivery,
    required this.phone,
    required this.address,
    required this.price,
    required this.note,
    required this.onChanged,
    required this.onClose,
    this.region,
    this.onRegion,
    this.feeToCafe,
    this.onFeeToCafe,
  });

  final String title;
  final String subtitle;
  final bool isDelivery;
  final TextEditingController phone;
  final TextEditingController address;
  final TextEditingController price;
  final TextEditingController note;
  final VoidCallback onChanged;
  final VoidCallback onClose;

  /// Кому идёт доставка; null — переключателя нет (бокс старше 1.1.39).
  final DeliveryRegion? region;

  /// Null — район этому заказу не выбирают.
  final ValueChanged<DeliveryRegion?>? onRegion;
  final bool? feeToCafe;
  final ValueChanged<bool>? onFeeToCafe;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            // Шире, чем на экране нового заказа: там «Новый заказ», здесь
            // «Изменить заказ №49», и в 180 точках он обрывался.
            width: 240,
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
          SizedBox(
            width: 190,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _HeaderField(
                  key: const ValueKey('edit-phone'),
                  controller: phone,
                  hint: '## ######',
                  prefixText: '+993 ',
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    TurkmenLocalPhoneFormatter(),
                  ],
                  onChanged: (_) => onChanged(),
                ),
                if (isDelivery && onRegion != null)
                  DeliveryRegionField(selected: region, onChanged: onRegion!),
                if (isDelivery && region == null) ...[
                  const SizedBox(height: AppSpace.s2),
                  _HeaderField(
                    key: const ValueKey('edit-delivery-price'),
                    controller: price,
                    hint: l10n.deliveryPrice,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    onChanged: (_) => onChanged(),
                  ),
                  if (feeToCafe != null) ...[
                    const SizedBox(height: AppSpace.s2),
                    _FeeToToggle(
                      toCafe: feeToCafe!,
                      onChanged: (v) => onFeeToCafe?.call(v),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isDelivery) ...[
                  _HeaderField(
                    key: const ValueKey('edit-address'),
                    controller: address,
                    hint: l10n.deliveryAddressLabel,
                    onChanged: (_) => onChanged(),
                  ),
                  const SizedBox(height: AppSpace.s2),
                ],
                _HeaderField(
                  key: const ValueKey('edit-note'),
                  controller: note,
                  hint: l10n.notesPlaceholder,
                  onChanged: (_) => onChanged(),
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

/// Кому идёт плата за доставку этого заказа: два варианта, выбранный залит.
/// По умолчанию — как в настройках ресторана; кассир меняет для одного заказа.
class _FeeToToggle extends StatelessWidget {
  const _FeeToToggle({required this.toCafe, required this.onChanged});

  final bool toCafe;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    Widget option(String label, bool value) {
      final on = toCafe == value;
      return Expanded(
        child: InkWell(
          key: ValueKey('fee-to-${value ? 'cafe' : 'courier'}'),
          borderRadius: BorderRadius.circular(8),
          onTap: on ? null : () => onChanged(value),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? AppColors.textPrimary : AppColors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.borderDefault),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.paraXs.copyWith(
                color: on ? AppColors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      );
    }

    return Tooltip(
      message: l10n.deliveryFeeGoesTo,
      child: Row(
        children: [
          option(l10n.feeToCafeShort, true),
          const SizedBox(width: 4),
          option(l10n.feeToCourierShort, false),
        ],
      ),
    );
  }
}

class _HeaderField extends StatelessWidget {
  const _HeaderField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.prefixText,
    this.keyboardType,
    this.inputFormatters,
  });

  final TextEditingController controller;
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

/// Что случится со счётом, сказанное до сохранения.
class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.hint});

  final String text;
  final String hint;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpace.s3),
    decoration: BoxDecoration(
      color: AppColors.backgroundWarningSoft,
      borderRadius: BorderRadius.circular(AppRadius.r12),
      border: Border.all(color: AppColors.warning200),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: AppStyle.b3Semibold.copyWith(color: AppColors.textPrimary),
        ),
        const SizedBox(height: 2),
        Text(
          hint,
          style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 20, color: AppColors.grayscale500),
      const SizedBox(width: AppSpace.s2),
      Expanded(
        child: Text(
          label,
          style: AppStyle.h5Semibold.copyWith(color: AppColors.textPrimary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}

/// Строка в правой колонке: что это, сколько порций и чем это кончится.
/// «Снять блюдо с заказа?» — причина, пояснение и кто за него платит.
///
/// Причина нажимается, а не печатается: за кассой в час пик всплывшая
/// клавиатура поверх диалога — это то, как «потом впишу» становится пустой
/// причиной. Шесть готовых ответов те же, что у отмены заказа, чтобы одни
/// и те же слова значили одно и то же везде, где их читают.
class _CancelLineDialog extends StatefulWidget {
  const _CancelLineDialog({required this.name});

  /// Блюдо, о котором спрашиваем, — на языке кассы.
  final String name;

  @override
  State<_CancelLineDialog> createState() => _CancelLineDialogState();
}

class _CancelLineDialogState extends State<_CancelLineDialog> {
  final TextEditingController _note = TextEditingController();
  String? _reason;

  /// «Другое» — это приглашение написать: без слов оно не называет ничего,
  /// и повар на бумаге прочитает «Другое» и останется с вопросом.
  bool get _ready =>
      _reason != null && (_reason != 'OTHER' || _note.text.trim().isNotEmpty);

  LineCancel _decision(bool chargeGuest) {
    final note = _note.text.trim();
    return LineCancel(
      reason: _reason!,
      note: note.isEmpty ? null : note,
      chargeGuest: chargeGuest,
    );
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return AlertDialog(
      backgroundColor: AppColors.backgroundTertiary,
      title: Text(
        l10n.removeDishQuestion(widget.name),
        style: AppStyle.h5Semibold,
      ),
      content: SizedBox(
        // Шире диалога из двух кнопок: «Закончились продукты» в строку из
        // чипов иначе не встаёт.
        width: 420,
        // Касса под Windows открывается на 710 точках в высоту — чипы в
        // шесть строк и клавиатура поверх оставляют от диалога полоску.
        // Скроллится, чтобы кнопки оставались достижимы.
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.kitchenAlreadyHasDish,
                style: AppStyle.b2Regular.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpace.s3),
              Text(l10n.reasonLabel, style: AppStyle.b3Semibold),
              const SizedBox(height: AppSpace.s2),
              Wrap(
                spacing: AppSpace.s2,
                runSpacing: AppSpace.s2,
                children: [
                  for (final code in cancelReasonCodes)
                    DsChoiceChip(
                      key: ValueKey('cancel-reason-$code'),
                      label: cancelReasonLabel(l10n, code),
                      selected: _reason == code,
                      onTap: () => setState(() => _reason = code),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.s3),
              TextField(
                key: const ValueKey('cancel-note'),
                controller: _note,
                maxLines: 2,
                maxLength: 250,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: l10n.comment,
                  hintStyle: AppStyle.b2Medium.copyWith(
                    color: AppColors.textDisabled,
                  ),
                  filled: true,
                  fillColor: AppColors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.borderSubtle),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.borderStrong),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s3),
              Text(l10n.whoPaysForDish, style: AppStyle.b3Semibold),
            ],
          ),
        ),
      ),
      actions: [
        DsButton(
          label: l10n.cancel,
          size: DsButtonSize.sm,
          onPressed: () => Navigator.of(context).pop(),
        ),
        DsButton(
          key: const ValueKey('cancel-keep-charge'),
          label: l10n.keepCharge,
          size: DsButtonSize.sm,
          // Без причины снимать нечем: коробка её примет и без неё, но
          // записать «OTHER» за кассира значит потерять ответ навсегда.
          onPressed: _ready
              ? () => Navigator.of(context).pop(_decision(true))
              : null,
        ),
        DsButton(
          key: const ValueKey('cancel-write-off'),
          label: l10n.writeOff,
          variant: DsButtonVariant.danger,
          size: DsButtonSize.sm,
          onPressed: _ready
              ? () => Navigator.of(context).pop(_decision(false))
              : null,
        ),
      ],
    );
  }
}

class _LineRow extends StatelessWidget {
  const _LineRow({
    required this.name,
    required this.price,
    required this.quantity,
    required this.maxQuantity,
    required this.removing,
    required this.cancel,
    required this.locked,
    required this.onDecrement,
    required this.onIncrement,
    required this.onToggleRemoval,
    this.detail,
    this.isNew = false,
  });

  final String name;

  /// Порция и добавки дописанного блюда, строкой под именем.
  final String? detail;
  final double price;
  final int quantity;
  final int maxQuantity;

  /// Строку снимут с заказа, когда сохранят.
  final bool removing;

  /// Решение кассира о снятой строке: причина и платит ли гость. Null —
  /// спрашивать было нечего: кухня эту строку не видела.
  final LineCancel? cancel;

  /// Порции не меняются: блюдо уже у гостя, или идёт сохранение.
  final bool locked;

  final bool isNew;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback? onToggleRemoval;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final dim = removing ? AppColors.textTertiary : AppColors.textPrimary;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                style: AppStyle.b2Semibold.copyWith(
                  color: dim,
                  decoration: removing ? TextDecoration.lineThrough : null,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (detail != null)
                Text(
                  detail!,
                  style: AppStyle.b3Medium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              Text(
                Money.format(price),
                style: AppStyle.b3Medium.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
              if (removing) ...[
                const SizedBox(height: 2),
                DsPill(
                  label: cancel?.chargeGuest == true
                      ? '${l10n.dishComingOff} · ${l10n.keepCharge}'
                      : l10n.dishComingOff,
                  tone: DsTone.error,
                ),
                // Причина — рядом со строкой: кассир, снявший три блюда по
                // разным причинам, перед «Сохранить» видит, что уедет.
                if (cancel != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    [
                      cancelReasonLabel(l10n, cancel!.reason),
                      ?cancel!.note,
                    ].join(' · '),
                    style: AppStyle.b3Medium.copyWith(
                      color: AppColors.textTertiary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(width: AppSpace.s2),
        if (!removing)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StepButton(
                icon: Icons.remove,
                onTap: locked || quantity <= 1 ? null : onDecrement,
              ),
              SizedBox(
                width: 28,
                child: Text(
                  '$quantity',
                  textAlign: TextAlign.center,
                  style: AppStyle.b2Semibold.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _StepButton(
                icon: Icons.add,
                onTap: locked || quantity >= maxQuantity ? null : onIncrement,
              ),
            ],
          ),
        const SizedBox(width: AppSpace.s2),
        DsIconButton(
          icon: removing ? Icons.undo : Icons.close,
          tooltip: removing ? l10n.cancel : l10n.removeFromOrder,
          size: 32,
          iconSize: 16,
          onPressed: onToggleRemoval,
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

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
      child: Icon(
        icon,
        size: 16,
        color: onTap == null ? AppColors.textDisabled : AppColors.textSecondary,
      ),
    ),
  );
}
