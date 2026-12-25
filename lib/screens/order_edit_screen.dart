import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/couriers/couriers_bloc.dart';
import '../blocs/couriers/couriers_event.dart';
import '../blocs/couriers/couriers_state.dart';
import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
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
import '../utils/glass_layout.dart';
import '../utils/money.dart';
import '../utils/order_line_payload.dart';
import '../utils/phone_input_formatter.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/courier_labels.dart';
import '../widgets/delivery_stage.dart';
import '../widgets/ds/ds.dart';
import '../widgets/glass_order_parts.dart';
import '../widgets/menu_cart_sidebar.dart' show orderTypeLabel;
import '../widgets/menu_picker.dart';
import '../widgets/order_actions.dart';
import '../widgets/order_delivery_panel.dart';
import '../widgets/orders_glass_dialog.dart';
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

  // Что из сведений сейчас лежит на коробке. Сначала — то, с чем экран
  // открыли; после «Сохранить и продолжить» — то, что только что уехало:
  // экран при этом остаётся открытым, и сравнивать правки надо уже с этим.
  late String _phoneWas = widget.order.customerPhone ?? '';
  late String _addressWas = widget.order.deliveryAddress ?? '';
  late String _noteWas = (widget.order.note ?? '').trim();
  late int? _regionWasId = widget.order.deliveryRegionId;
  late bool? _feeToCafeWas = widget.order.deliveryFeeToCafe;

  /// Тариф службы своей ценой не был: снимут район — поездка снова по цене
  /// ресторана, и поле должно быть пустым.
  late String _priceWas = deliveryPriceText(
    widget.order.deliveryFee > 0 && widget.order.deliveryRegionId == null
        ? widget.order.deliveryFee
        : null,
  );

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

  /// Заказ, каким бокс отдал его сразу после последнего «Сохранить и
  /// продолжить». Null — не читали или прочитать не удалось.
  PosOrder? _savedAs;

  /// Панель «Детали» открыта на месте меню.
  bool _detailsOpen = false;

  /// Строка заказа, под которой раскрыты её действия («− n +», «Снять»).
  String? _openLine;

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
  bool get _wasByService => _regionWasId != null;
  bool get _regionChanged => _region?.id != _regionWasId;

  bool get _feeToCafeChanged =>
      _region == null &&
      !_wasByService &&
      _feeToCafe != null &&
      _feeToCafe != _feeToCafeWas;

  /// Заказ, каким его видели последний раз — в списке или прямым чтением у
  /// бокса. Сначала — снимок, с которым экран открыли.
  late PosOrder _lastSeen = widget.order;

  /// [_lastSeen] прочитан у бокса напрямую и новее списка: пока в списке
  /// лежит тот же заказ, что лежал при чтении ([_readOver]), экран
  /// показывает прочитанное. Список может отставать: его обновление после
  /// сохранения молча отбрасывается, если его обогнал запрос по событию.
  bool _readIsNewer = false;
  PosOrder? _readOver;

  /// Заказ, какой он сейчас на коробке: услуга и пересадка уезжают своими
  /// панелями сразу, и экран должен показывать их, а не снимок, с которым
  /// его открыли.
  PosOrder get _order => _current(context.watch<OrderProvider>());

  /// То же из обработчика нажатия — без подписки.
  PosOrder get _orderNow => _current(context.read<OrderProvider>());

  PosOrder _current(OrderProvider provider) {
    final listed = provider.orderById(widget.order.id);
    if (listed == null) return _lastSeen;
    if (_readIsNewer && identical(listed, _readOver)) return _lastSeen;
    // Список обновился после прямого чтения — дальше верим ему.
    _readIsNewer = false;
    _readOver = null;
    return _lastSeen = listed;
  }

  /// Показывать заказ, только что прочитанный у бокса.
  void _showRead(PosOrder fresh) {
    _lastSeen = fresh;
    _readIsNewer = true;
    _readOver = _orders.orderById(widget.order.id);
    _unconfirmed = false;
    _missedDrop = false;
    // Вид заказа мог смениться не здесь (пересадили с другой кассы): полоса
    // и плитки — про заказ, какой он на боксе. Выбор кассира в «Деталях»,
    // если он есть, остаётся несохранённой правкой.
    final kind = OrderType.fromString(fresh.orderType);
    if (!_typeChanged) _type = kind;
    _typeWas = kind;
  }

  // ─── заказ выпал из списка ──────────────────────────────────────────────
  //
  // Список в провайдере — отфильтрованная страница живых заказов. Заказ,
  // оплаченный с другой кассы, отменённый или сменивший вид, из неё
  // пропадает, и экран без этого остался бы на последнем снимке с живыми
  // «Оплатить», «Счёт», «Отменить».

  late final OrderProvider _orders = context.read<OrderProvider>();

  /// Заказ хоть раз был в списке: только тогда его пропажа что-то значит.
  bool _wasListed = false;

  /// Заказ читается у бокса, потому что из списка он пропал. Пока так, экран
  /// занят.
  bool _reading = false;

  /// Пока читали, список обновился ещё раз — прочитать снова.
  bool _readAgain = false;

  /// Заказа в списке нет, а у бокса он после этого ещё не прочитан: на
  /// экране снимок, которому верить нельзя.
  bool _unconfirmed = false;

  /// Список обновился без заказа, пока экран сохранял или делал действие;
  /// разобраться с этим надо, когда он освободится.
  bool _missedDrop = false;

  /// Экран уже закрывается: второй раз не закрывать.
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _wasListed = _orders.orderById(widget.order.id) != null;
    _orders.addListener(_onOrders);
  }

  void _onOrders() {
    if (!mounted || _closed) return;
    // Идущее или неудавшееся обновление о заказе ничего не говорит.
    if (_orders.isLoading || _orders.error != null) return;
    if (_orders.orderById(widget.order.id) != null) {
      _wasListed = true;
      _unconfirmed = false;
      _missedDrop = false;
      return;
    }
    if (!_wasListed) return;
    _unconfirmed = true;
    // Сохранение и действие читают заказ сами и сами решают, закрыть ли
    // экран; вмешаться сейчас — закрыть его дважды.
    if (_saving || _acting) {
      _missedDrop = true;
      return;
    }
    _followBox();
  }

  /// Заказа в списке больше нет — узнать у бокса, что с ним. Закрыт или
  /// отменён — экран закрывается; жив (ушёл из фильтра) — показывается
  /// таким, каким его отдал бокс. Не прочитали — остаётся снимок, и любое
  /// действие сначала дочитает заказ само (см. [_actOnce]).
  Future<void> _followBox() async {
    if (_reading) {
      _readAgain = true;
      return;
    }
    setState(() => _reading = true);
    PosOrder? fresh;
    do {
      _readAgain = false;
      fresh = await _readOrder();
    } while (_readAgain && mounted);
    if (!mounted) return;
    setState(() => _reading = false);
    if (_closed || fresh == null) return;
    // Пока читали, заказ вернулся в список — верим списку.
    if (_orders.orderById(widget.order.id) != null) return;
    if (fresh.isSettled) {
      _close(l10nOfRead(context).orderTilesOrderClosed);
      return;
    }
    final read = fresh;
    setState(() => _showRead(read));
  }

  /// Закрыть экран туда, откуда открыт, — один раз. Окна, открытые поверх
  /// него, закрываются вместе с ним как отменённые.
  void _close([String? message]) {
    if (_closed) return;
    _closed = true;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    // Экран уже ушёл сам (кассир нажал «назад») — закрывать нечего, а pop
    // снял бы то, что под ним.
    if (route != null && !route.isActive) return;
    if (route != null && !route.isCurrent) {
      navigator.popUntil((other) => other == route);
    }
    navigator.pop();
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// Заказ у бокса напрямую, мимо списка. Null — прочитать не удалось.
  Future<PosOrder?> _readOrder() async {
    try {
      return await _api.fetchOrder(widget.order.id);
    } catch (_) {
      return null;
    }
  }

  /// Идёт ход доставки с деньгами (оплата курьера, «Доставлен»): пока бокс
  /// не ответил, второй ход не начинается.
  bool _moveBusy = false;

  /// Чем кончился последний ход с деньгами, если он не прошёл. Написано в
  /// чеке и само не исчезает: это деньги.
  String? _moveError;

  /// Идёт действие плитки — от касания до ответа бокса, вместе с его окном.
  /// У «Принять», «Принять дозаказ» окна нет, и второе касание без этого
  /// ушло бы в бокс вторым запросом.
  bool _acting = false;

  /// Экран занят: сохраняет, ведёт ход с деньгами, делает действие или
  /// дочитывает заказ, выпавший из списка.
  /// Пока так, не нажимается ничего, что ходит в бокс.
  bool get _busy => _saving || _moveBusy || _acting || _reading;

  /// У бокса уже спросили, кто везёт этот заказ.
  bool _askedCourier = false;

  @override
  void dispose() {
    _orders.removeListener(_onOrders);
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
    return now == _phoneWas ? null : now;
  }

  String? get _addressDiff {
    final now = _address.text.trim();
    return now == _addressWas ? null : now;
  }

  String? get _noteDiff {
    final now = _note.text.trim();
    return now == _noteWas ? null : now;
  }

  bool get _priceChanged => _region == null && _price.text.trim() != _priceWas;

  /// Пересадка уезжает сразу. Перевели без стола — экран теперь про заказ
  /// этого вида; сели за стол — про заказ в зале.
  Future<void> _openMove(OrderActions actions) async {
    final order = actions.order;
    final kind = await actions.move();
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

  ///
  /// Адрес, цена поездки, район и «кому идёт доставка» — правки только у
  /// доставки: у заказа другого вида они в бокс не уходят (см. [_persist]),
  /// и считать их несохранённым нельзя — сохранить их было бы нечем.
  bool get _changed =>
      _added.isNotEmpty ||
      _quantities.isNotEmpty ||
      _removals.isNotEmpty ||
      _typeChanged ||
      _phoneDiff != null ||
      _noteDiff != null ||
      (_type == OrderType.delivery &&
          (_addressDiff != null ||
              _priceChanged ||
              _regionChanged ||
              _feeToCafeChanged));

  /// «Было» — из заказа, каким его отдал бокс после сохранения, а не с
  /// экрана: на экране может стоять то, что в бокс не уходило. Район,
  /// выбранный у доставки, с типом «С собой» не отправляется; запомни экран
  /// его «сохранённым» — и после возврата к доставке он не уйдёт никогда.
  void _takeWas(PosOrder saved) {
    _typeWas = OrderType.fromString(saved.orderType);
    _phoneWas = saved.customerPhone ?? '';
    _addressWas = saved.deliveryAddress ?? '';
    _noteWas = (saved.note ?? '').trim();
    _regionWasId = saved.deliveryRegionId;
    _feeToCafeWas = saved.deliveryFeeToCafe;
    _priceWas = deliveryPriceText(
      saved.deliveryFee > 0 && saved.deliveryRegionId == null
          ? saved.deliveryFee
          : null,
    );
    // Своя цена поездки — в том виде, в каком её держит бокс («20,0» стало
    // «20»): иначе поле отличалось бы от «было» одной записью числа.
    if (_type == OrderType.delivery && _region == null) {
      _price.text = _priceWas;
    }
  }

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

  /// «Сохранить»: всё уезжает на коробку, и экран закрывается.
  Future<void> _save() async {
    final l10n = l10nOfRead(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (!await _persist() || !mounted || _closed) return;
    _closed = true;
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(l10n.orderSaved)));
  }

  /// Отправить правки на коробку. true — уехало всё, и экран с этой минуты
  /// сравнивает правки с тем, что уехало; false — отказ сказан кассиру,
  /// несделанное осталось на экране.
  ///
  /// [reread] — экран остаётся открытым, и дальше пойдёт действие: после
  /// записи заказ читается у бокса напрямую и кладётся в [_savedAs]. Списку
  /// здесь верить нельзя: `fetchOrders` молча выходит, если его обогнал
  /// запрос по событию сокета, и глотает сбой сети.
  Future<bool> _persist({bool reread = false}) async {
    _savedAs = null;
    final l10n = l10nOfRead(context);
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<OrderProvider>();
    final orderId = widget.order.id;

    // Не через `_order`: тот слушает провайдера, а здесь мы уже не строим
    // дерево, а отвечаем на нажатие.
    final order = _orderNow;
    if (_linesLeft(order) == 0) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.orderMustKeepADish)));
      return false;
    }

    final items = _added.map(orderLineToJson).whereType<Map<String, dynamic>>();
    if (items.length != _added.length) {
      // Блюдо, которого каталог больше не знает, кухня не приготовит, а
      // бокс не оценит. Лучше сказать, чем сохранить заказ наполовину.
      messenger.showSnackBar(SnackBar(content: Text(l10n.menuDishGoneHint)));
      return false;
    }

    if (_type == OrderType.delivery &&
        _region != null &&
        !isFullTurkmenPhone(_phone.text)) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.deliveryRegionNeedsPhone)),
      );
      return false;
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
      final fresh = reread ? await _readOrder() : null;
      if (!mounted) return true;
      setState(() {
        _saving = false;
        _savedAs = fresh;
        if (fresh != null) {
          _showRead(fresh);
          // Уехало всё: дальше правки считаются от того, что на боксе.
          _takeWas(fresh);
          return;
        }
        // Заказ не читали или не прочитали — от того, что на экране.
        _typeWas = _type;
        _phoneWas = turkmenPhoneOrPartial(_phone.text);
        _addressWas = _address.text.trim();
        _noteWas = _note.text.trim();
        _regionWasId = _region?.id;
        _feeToCafeWas = _feeToCafe;
        _priceWas = _region == null ? _price.text.trim() : '';
      });
      return true;
    } catch (error) {
      if (!mounted) return false;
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
      if (mounted) setState(() {});
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final order = _order;
    final canCreate =
        context.watch<AuthProvider>().user?.canCreateOrders ?? false;
    final g = GlassLayout.of(context);

    Widget screen(CouriersState? couriers) => PopScope(
      // Системная «назад» при открытой панели «Детали» закрывает панель.
      canPop: !_detailsOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _detailsOpen) setState(() => _detailsOpen = false);
      },
      // Своя клавиатура кассы: панель «Детали» уступает ей место так же,
      // как уступала системной.
      child: GlassKeyboardAvoider(
        child: Builder(
          builder: (context) => _screen(
            context,
            l10n,
            order,
            canCreate,
            g,
            _actionsOf(order, couriers, l10n, watch: true),
          ),
        ),
      ),
    );

    // Кто везёт доставку, знает блок курьеров: от него — стадия, плитка
    // «Курьер» и ход с деньгами. Остальным заказам он не нужен.
    if (!_isDelivery(order)) return screen(null);
    _askWhoCarries();
    return BlocBuilder<CouriersBloc, CouriersState>(
      builder: (_, couriers) => screen(couriers),
    );
  }

  static bool _isDelivery(PosOrder order) =>
      order.orderType.toUpperCase() == 'DELIVERY';

  void _askWhoCarries() {
    if (_askedCourier) return;
    _askedCourier = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CouriersBloc>().add(CouriersLoadForOrder(widget.order.id));
    });
  }

  // ─── действия над заказом ───────────────────────────────────────────────

  /// Действия и условия их доступности — те же, что у карточки заказа и
  /// строк списков ([OrderActions]). Стадия и курьеры — только у доставки,
  /// которую бокс ведёт с оплатой курьером.
  OrderActions _actionsOf(
    PosOrder order,
    CouriersState? couriers,
    AppLocalizations l10n, {
    required bool watch,
  }) {
    final staged = couriers != null && isCourierPrepayDelivery(order);
    final stage = staged
        ? deliveryStage(order, couriers.deliveryFor(order.id))
        : null;
    // Окна действий возвращают сюда, на экран заказа.
    final backLabel = l10n.payGlassToOrder;
    return watch
        ? OrderActions.watch(
            context,
            order,
            stage: stage,
            couriers: staged ? couriers : null,
            backLabel: backLabel,
          )
        : OrderActions(
            context,
            order,
            stage: stage,
            couriers: staged ? couriers : null,
            backLabel: backLabel,
          );
  }

  /// То же для обработчика нажатия: по заказу, с которым пойдёт действие.
  OrderActions _actionsFor(PosOrder order) {
    return _actionsOf(
      order,
      _isDelivery(order) ? context.read<CouriersBloc>().state : null,
      l10nOfRead(context),
      watch: false,
    );
  }

  /// Стадии, на которых панель доставки даёт сменить или снять курьера.
  static const _reassignStages = <DeliveryStage>{
    DeliveryStage.noCourier,
    DeliveryStage.cooking,
    DeliveryStage.courierToPay,
    DeliveryStage.paidOnline,
  };

  /// «Курьер» нажимается: назначить — там же, где это предлагает панель
  /// доставки ([OrderActions.canAssignCourier]); сменить или снять — пока
  /// курьер не уехал ([DeliveryMoves.offersReassign]). У доставки старого
  /// бокса — как в блоке курьера карточки: заказ принят и не закрыт.
  bool _canPickCourier(OrderActions actions) {
    final order = actions.order;
    if (!_isDelivery(order)) return false;
    final couriers = context.read<CouriersBloc>().state;
    final run = couriers.deliveryFor(order.id);
    if (!couriers.knows(order.id) || run == null || couriers.isSaving) {
      return false;
    }
    final mayReassign = DeliveryMoves.offersReassign(
      run,
      actions.mayAssignCourier,
    );
    if (actions.isStagedDelivery) {
      return actions.canAssignCourier ||
          (actions.hasLiveActions &&
              actions.showsDeliveryPanel &&
              _reassignStages.contains(actions.stage) &&
              mayReassign);
    }
    return actions.mayAssignCourier &&
        !actions.isSettled &&
        order.readyForCourier &&
        (!run.hasCourier || mayReassign);
  }

  /// Сколько живых порций в заказе — по этому видно, что его разделили.
  static int _units(PosOrder order) => order.items
      .where((item) => !item.isCancelled)
      .fold(0, (sum, item) => sum + item.quantity);

  /// Действие плитки. Действия работают с заказом, как он сохранён на
  /// коробке, поэтому при несохранённых правках сначала вопрос: сохранить и
  /// продолжить или остаться. Молча поверх несохранённого не делается
  /// ничего — ни счёт, ни оплата, ни отмена.
  ///
  /// [can] проверяется ещё раз после сохранения: сохранённое могло снять
  /// действие (счёт аннулирован — оплаты нет). После действия экран ведёт
  /// себя как карточка в списке: заказ закрыт, отменён, ушёл из списка или
  /// разделён — экран закрывается туда, откуда открыт; иначе показывает
  /// заказ, каким он стал.
  ///
  /// Одно действие за раз: пока оно идёт (`_acting`), второе не начинается —
  /// ни той же плиткой, ни соседней.
  Future<void> _act(
    bool Function(OrderActions actions) can,
    Future<void> Function(OrderActions actions) go,
  ) async {
    if (_busy || _closed) return;
    setState(() => _acting = true);
    try {
      await _actOnce(can, go);
    } finally {
      if (mounted) {
        setState(() => _acting = false);
        // Пока действие шло, заказ пропал из списка, а само действие его
        // у бокса не читало.
        if (_missedDrop) {
          _missedDrop = false;
          _onOrders();
        }
      }
    }
  }

  Future<void> _actOnce(
    bool Function(OrderActions actions) can,
    Future<void> Function(OrderActions actions) go,
  ) async {
    PosOrder? fresh;
    if (_changed) {
      final l10n = l10nOfRead(context);
      final save = await showDialog<bool>(
        context: context,
        builder: (dialog) => OrdersGlassDialog(
          title: l10n.orderTilesUnsavedTitle,
          width: 460,
          actions: [
            GlassPill(
              key: const ValueKey('order-unsaved-cancel'),
              label: l10n.cancel,
              expand: true,
              blur: false,
              onPressed: () => Navigator.of(dialog).pop(false),
            ),
            GlassPill(
              key: const ValueKey('order-unsaved-save'),
              label: l10n.orderTilesSaveAndGo,
              tone: GlassPillTone.selected,
              expand: true,
              blur: false,
              horizontalPadding: 10,
              onPressed: () => Navigator.of(dialog).pop(true),
            ),
          ],
          child: Text(
            l10n.orderTilesUnsavedBody,
            style: AppStyle.label.copyWith(
              color: AppColors.ink2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
      if (save != true || !mounted) return;
      if (!_canSave) {
        // Доставке без адреса сохраняться некуда — как и по «Сохранить».
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.orderGlassEnterAddress)));
        return;
      }
      if (!await _persist(reread: true) || !mounted) return;
      // Действие идёт по заказу, каким его только что отдал бокс, а не по
      // списку: тот мог остаться прежним, и деньги спросили бы со старой
      // суммы. Не прочитали — правки уже сохранены, а действие не делается.
      fresh = _savedAs;
      if (fresh == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.orderViewFailed)));
        return;
      }
    } else if (_orders.orderById(widget.order.id) == null) {
      // Заказа в списке нет: на экране снимок, и что с заказом сейчас,
      // знает только бокс. Не прочитали — действие не делается.
      final messenger = ScaffoldMessenger.of(context);
      final l10n = l10nOfRead(context);
      fresh = await _readOrder();
      if (!mounted || _closed) return;
      if (fresh == null) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.orderViewFailed)));
        return;
      }
      // Был в списке, пропал и у бокса закрыт или отменён — то же, что
      // узнал бы экран сам, успей он дочитать: закрыться и сказать почему.
      if (fresh.isSettled && _wasListed) {
        _close(l10n.orderTilesOrderClosed);
        return;
      }
      final read = fresh;
      setState(() => _showRead(read));
    }

    final provider = _orders;
    final id = widget.order.id;
    final before = fresh ?? _orderNow;
    final listedBefore = provider.orderById(id) != null;
    final actions = _actionsFor(before);
    if (!can(actions)) {
      // Молча не отказываем: кассир нажал плитку и ждёт её окна. Заказ за
      // это время закрыли, или сохранённые правки сняли само действие.
      final l10n = l10nOfRead(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            actions.order.isSettled
                ? l10n.orderTilesOrderClosed
                : l10n.orderTilesActionGone,
          ),
        ),
      );
      setState(() {});
      return;
    }
    await go(actions);
    if (!mounted || _closed) return;

    var now = provider.orderById(id);
    if (now == null) {
      // Был в списке и ушёл из него — как карточка в списке: экран
      // закрывается туда, откуда открыт.
      if (listedBefore) {
        _close();
        return;
      }
      // В списке его и не было: чем кончилось действие, знает только бокс.
      now = await _readOrder();
      if (!mounted || _closed) return;
      if (now == null) {
        setState(() => _unconfirmed = true);
        return;
      }
      _showRead(now);
    }
    if (_units(now) < _units(before) || now.isSettled) {
      _close();
      return;
    }
    setState(() {});
  }

  /// Ход доставки с деньгами: под «занято», отказ — словами в чеке, сразу,
  /// до перечитывания списка (см. [DeliveryMoves.attempt]).
  Future<bool> _runMove(Future<void> Function() action) async {
    if (!mounted) return false;
    setState(() {
      _moveBusy = true;
      _moveError = null;
    });
    final error = await DeliveryMoves.attempt(
      context,
      action,
      onRefused: (message) {
        if (mounted) setState(() => _moveError = message);
      },
    );
    if (mounted) setState(() => _moveBusy = false);
    return error == null;
  }

  Widget _screen(
    BuildContext context,
    AppLocalizations l10n,
    PosOrder order,
    bool canCreate,
    GlassLayout g,
    OrderActions actions,
  ) {
    final guest = order.customerName?.trim() ?? '';
    // Вид заказа — какой он на коробке: полоса называет заказ, а не выбор
    // в «Деталях».
    final isTable = _typeWas == OrderType.dineIn;
    final table = order.tableName?.trim() ?? '';
    final byNumber = l10n.orderTilesTitle(
      orderTypeLabel(l10n, _typeWas),
      '${order.publicNumber}',
    );
    final placed = order.createdAt?.toLocal();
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
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              g.screenPad,
              0,
              g.screenPad,
              g.screenPad,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GlassTopBar(
                  // Как на макетах: «Стол 7», «Доставка № 214», «С собой
                  // № 198». Рядом — номер заказа стола или время заказа.
                  title: isTable && table.isNotEmpty ? table : byNumber,
                  subtitle: isTable && table.isNotEmpty
                      ? l10n.ordersGlassOrderNo('${order.publicNumber}')
                      : (placed == null ? null : _clock(placed)),
                  backLabel: l10n.orders,
                  onBack: () => Navigator.of(context).pop(),
                  actions: [
                    // Имя гостя — таблеткой в полосе, как на макете стола.
                    // На закрытом счёте имя не правят, и таблетки нет.
                    if (actions.canEditGuestName)
                      // Длинное имя не выталкивает из полосы заголовок: на
                      // 1024 таблетке — не больше 200 px, имя с многоточием.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: g.narrow ? 200 : 260,
                        ),
                        child: GlassPill(
                          key: const ValueKey('order-tile-guest'),
                          label: guest.isEmpty ? l10n.orderAddGuestName : guest,
                          tooltip: guest.isEmpty ? null : guest,
                          icon: Icons.person_outline,
                          height: AppLayout.touchMin,
                          horizontalPadding: 14,
                          blur: false,
                          onPressed: _busy
                              ? null
                              : () => _act(
                                  (a) => a.canEditGuestName,
                                  (a) => a.editGuestName(),
                                ),
                        ),
                      ),
                    // Только посмотреть: смена и часы. Ни кнопок, ни опроса
                    // сети.
                    const GlassShiftNote(),
                    const GlassClock(),
                  ],
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // Меню остаётся в дереве под панелью «Детали»:
                            // раздел и страница не теряются.
                            Offstage(
                              offstage: _detailsOpen,
                              child: MenuPicker(
                                compact: true,
                                glass: true,
                                onShowProductDetails: _showProduct,
                                quantities: _addedQuantities,
                                onAdded: _addProduct,
                                onRemoved: (product) =>
                                    _changeAddedBy(product, -1),
                                onIncremented: (product) =>
                                    _changeAddedBy(product, 1),
                                onDecremented: (product) =>
                                    _changeAddedBy(product, -1),
                              ),
                            ),
                            if (_detailsOpen)
                              Padding(
                                // Панель поднимается над клавиатурой — своей
                                // или системной.
                                padding: EdgeInsets.only(
                                  bottom: MediaQuery.viewInsetsOf(
                                    context,
                                  ).bottom,
                                ),
                                child: _details(context, order),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(width: g.screenPad),
                      SizedBox(
                        width: g.checkWidth,
                        child: _check(context, order, actions),
                      ),
                      SizedBox(width: g.screenPad),
                      SizedBox(
                        width: g.actionTileWidth,
                        child: _tiles(context, order, actions),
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

  /// Правая колонка — действия над заказом плитками, как на макетах
  /// `GlassOrder`, `GlassOrderTakeaway`, `GlassOrderCourier`, и возврат внизу.
  ///
  /// Видна плитка, когда действие у такого заказа есть (`offers…`),
  /// нажимается — когда его можно сделать сейчас (`can…`); всё это и сами
  /// действия — в [OrderActions], общем с карточкой заказа.
  Widget _tiles(BuildContext context, PosOrder order, OrderActions actions) {
    final l10n = l10nOf(context);
    // Вид заказа — какой он на коробке, а не выбранный в «Деталях».
    final kind = _typeWas;
    final isTable = kind == OrderType.dineIn;
    final isDelivery = _isDelivery(order);
    final busy = _busy;

    Widget tile(
      String key,
      String label,
      IconData icon,
      bool Function(OrderActions actions) can,
      Future<void> Function(OrderActions actions) go, {
      GlassTileTone tone = GlassTileTone.glass,
    }) => GlassActionTile(
      key: ValueKey(key),
      label: label,
      icon: icon,
      tone: tone,
      // «Отменить оплату», «Курьер оплатил» в строку не входят: в две
      // строки кеглем 13, а не ужатыми до нечитаемого.
      labelLines: 2,
      onPressed: !busy && can(actions) ? () => _act(can, go) : null,
    );

    final split = tile(
      'order-tile-split',
      l10n.orderTilesSplit,
      Icons.call_split,
      (a) => a.canSplit,
      (a) => a.split(),
    );

    return GlassActionColumn(
      bottom: GlassActionTile(
        key: const ValueKey('order-glass-back'),
        label: l10n.orderGlassToOrders,
        icon: Icons.arrow_back,
        onPressed: () => Navigator.of(context).pop(),
      ),
      children: [
        // «Счёт»: первый раз, остаток или повторно — спрашивает окно.
        tile(
          'order-tile-bill',
          isTable ? l10n.ordersGlassBill : l10n.ordersGlassReceipt,
          Icons.print_outlined,
          (a) => a.canPrintBill,
          (a) => a.printBill(),
        ),
        // Главный ход доставки — тот же, что в панели доставки карточки:
        // на стадии он один.
        if (actions.offersCourierPaid)
          tile(
            'order-tile-courier-paid',
            l10n.ordersGlassCourierPaid,
            Icons.payments_outlined,
            (a) => a.canCourierPaid,
            (a) => a.courierPaid(_runMove),
          ),
        if (actions.offersCardReceived)
          tile(
            'order-tile-card-received',
            l10n.orderTilesCardReceived,
            Icons.credit_card,
            (a) => a.canCardReceived,
            (a) => a.cardReceived(_runMove),
          ),
        if (actions.offersMarkDelivered)
          tile(
            'order-tile-delivered',
            l10n.orderTilesDelivered,
            Icons.check,
            (a) => a.canMarkDelivered,
            (a) => a.markDelivered(_runMove),
          ),
        // Пакет через стойку — только «с собой». Выданный остаётся на виду
        // погашенным: видно, что уже отдали. Сначала вопрос, как в строке
        // списка: снять «выдан» в кассе нечем.
        if (actions.offersHandOver)
          tile(
            'order-tile-hand-over',
            order.handedOver ? l10n.orderHandedOver : l10n.handOverOrder,
            Icons.check,
            (a) => a.canHandOver,
            (a) => a.handOverAsked(),
          ),
        if (isDelivery)
          tile(
            'order-tile-courier',
            l10n.orderTilesCourier,
            Icons.local_shipping_outlined,
            _canPickCourier,
            (a) => a.assignCourier(),
          ),
        if (isTable) split,
        // Пересаживает тот, кому позволено распоряжаться заказом: это
        // была кнопка под тем же правом, и правом она и осталась.
        // 8 дек 2026: и заказ без стола — за стол, и со стола — в
        // «С собой», доставку или «Персонал».
        if (actions.mayCancel)
          tile(
            'order-glass-move',
            isTable ? l10n.moveOrder : l10n.orderKind,
            Icons.swap_horiz,
            (a) => a.canMove,
            _openMove,
          ),
        // Доставку не делят вовсе — плитки нет.
        if (!isTable && !isDelivery) split,
        tile(
          'order-glass-service',
          l10n.orderServiceAdd,
          Icons.add,
          (a) => a.canAddService,
          (a) => a.addService(),
        ),
        // «Заметка» открывает ту же панель, что строка комментария в чеке.
        // У заказов без стола её плитки на макете нет: там телефон, адрес
        // и комментарий стоят строками с карандашом.
        if (isTable)
          GlassActionTile(
            key: const ValueKey('order-glass-details'),
            label: l10n.orderTilesNote,
            icon: Icons.chat_bubble_outline,
            tone: _detailsOpen ? GlassTileTone.selected : GlassTileTone.glass,
            onPressed: () => setState(() => _detailsOpen = !_detailsOpen),
          ),
        // Деньги на заказе есть — их можно снять.
        if (actions.canVoidPayment)
          tile(
            'order-tile-void',
            l10n.voidPaymentTitle,
            Icons.undo,
            (a) => a.canVoidPayment,
            (a) => a.voidPayment(),
          ),
        // Отмена — красной подписью. Где обычной отмены у доставки уже нет
        // (деньги курьера в кассе или он уехал), на её месте «Не взял».
        if (actions.canMarkNotTaken)
          tile(
            'order-tile-not-taken',
            l10n.orderTilesNotTaken,
            Icons.close,
            (a) => a.canMarkNotTaken,
            (a) => a.markNotTaken(),
            tone: GlassTileTone.danger,
          )
        else
          tile(
            'order-tile-cancel',
            actions.canAccept ? l10n.orderTilesRefuse : l10n.orderTilesCancel,
            Icons.close,
            (a) => a.canCancel,
            (a) => a.cancel(),
            tone: GlassTileTone.danger,
          ),
      ],
    );
  }

  /// Цифра с панели под полем телефона — то же, что набор в самом поле.
  void _setPhone(String localDigits) {
    if (localDigits.length > TurkmenLocalPhoneFormatter.localDigitsLength) {
      return;
    }
    final text = TurkmenLocalPhoneFormatter.format(localDigits);
    setState(() {
      _phone.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    });
  }

  /// Панель «Детали» на месте меню: телефон, адрес, район, цена поездки,
  /// заметка и тип заказа. Ничего не уезжает до «Сохранить».
  Widget _details(BuildContext context, PosOrder order) {
    final l10n = l10nOf(context);
    final isDelivery = _type == OrderType.delivery;
    final narrow = GlassLayout.of(context).narrow;
    void changed(String _) => setState(() {});
    // Точку гость поставил сам — службе её и хватит.
    final canPickRegion = !order.hasMapPoint;
    final feeToCafe = _region == null && !_wasByService ? _feeToCafe : null;

    final address = GlassField(
      key: const ValueKey('edit-address'),
      label: l10n.deliveryAddressLabel,
      controller: _address,
      hint: l10n.deliveryAddressLabel,
      icon: Icons.location_on_outlined,
      keyboardMark: true,
      onChanged: changed,
    );
    final price = GlassField(
      key: const ValueKey('edit-delivery-price'),
      label: l10n.deliveryPrice,
      controller: _price,
      hint: l10n.deliveryPriceFromBranch,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      onChanged: changed,
    );

    return GlassDetailsPanel(
      title: l10n.orderDetails,
      subtitle: [orderTypeLabel(l10n, _type), ?order.tableName].join(' · '),
      doneLabel: l10n.done,
      onDone: () => setState(() => _detailsOpen = false),
      backspaceLabel: l10n.kbBackspace,
      onDigit: (d) => _setPhone(_phone.text.replaceAll(RegExp(r'\D'), '') + d),
      onBackspace: () {
        final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
        if (digits.isNotEmpty) {
          _setPhone(digits.substring(0, digits.length - 1));
        }
      },
      phone: GlassField(
        key: const ValueKey('edit-phone'),
        label: l10n.phone,
        controller: _phone,
        hint: '## ######',
        prefixText: '+993 ',
        height: 60,
        big: true,
        active: true,
        // Цифры — на панели под полем: свою клавиатуру не выдвигаем.
        inline: true,
        keyboardType: TextInputType.phone,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          TurkmenLocalPhoneFormatter(),
        ],
        onChanged: changed,
      ),
      fields: [
        // Тип заказа правится здесь же: это то же самое изменение, что
        // адрес. Зал держит стол — заказ из зала переносят на другой стол,
        // а не превращают в доставку.
        if (_type != OrderType.dineIn)
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassFieldLabel(l10n.orderKind),
              const SizedBox(height: 6),
              GlassSegments<OrderType>(
                value: _type,
                onChanged: _saving
                    ? null
                    : (next) => setState(() => _type = next),
                items: [
                  for (final type in const [
                    OrderType.takeaway,
                    OrderType.delivery,
                    OrderType.staff,
                  ])
                    (type, orderTypeLabel(l10n, type)),
                ],
              ),
              ..._typeNotes(context, order),
            ],
          ),
        if (isDelivery)
          _region != null
              ? address
              : narrow
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [address, const SizedBox(height: 12), price],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(flex: 3, child: address),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: price),
                  ],
                ),
        if (isDelivery && feeToCafe != null)
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassFieldLabel(l10n.deliveryFeeGoesTo),
              const SizedBox(height: 6),
              _FeeToToggle(
                toCafe: feeToCafe,
                onChanged: (v) => setState(() => _feeToCafe = v),
              ),
            ],
          ),
        // Службы нет — блока района нет вовсе.
        if (isDelivery && canPickRegion)
          GlassRegionGrid(
            selected: _region,
            onChanged: (r) => setState(() => _region = r),
          ),
        GlassField(
          key: const ValueKey('edit-note'),
          label: l10n.comment,
          controller: _note,
          hint: l10n.notesPlaceholder,
          icon: Icons.chat_bubble_outline,
          keyboardMark: true,
          onChanged: changed,
        ),
      ],
    );
  }

  /// Что будет с деньгами и кому звонить — до «Сохранить», а не после.
  /// Стоит и в панели «Детали» под типом заказа, и в чеке над кнопкой.
  List<Widget> _typeNotes(BuildContext context, PosOrder order) {
    final l10n = l10nOf(context);
    return [
      // Доставка либо уходит из счёта, либо приходит в него, и
      // напечатанный счёт от этого аннулируется. Бесплатную поездку не
      // объявляем: «уходит из счёта 0.00» — шум.
      if (_typeChanged &&
          (_type == OrderType.delivery || order.deliveryFee > 0)) ...[
        const SizedBox(height: AppSpace.s2),
        _Notice(
          text: _type == OrderType.delivery
              ? l10n.deliveryFeeWillBeAdded
              : l10n.deliveryFeeComesOff(Money.format(order.deliveryFee)),
          hint: l10n.billReprintHint,
        ),
      ],
      // Курьеру звонить по этому номеру. Для коробки телефон не обязателен,
      // но доставка без него — это адрес и ни одной возможности
      // переспросить.
      if (_type == OrderType.delivery && _phone.text.trim().isEmpty) ...[
        const SizedBox(height: AppSpace.s2),
        Text(
          l10n.deliveryHasNoPhoneHint,
          style: AppStyle.caption.copyWith(
            color: AppColors.tintInk,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ];
  }

  /// Что сейчас со строкой заказа — второй строкой под именем.
  (String, Color) _lineStatus(AppLocalizations l10n, PosOrderItem item) {
    if (item.awaitsCancelDecision) {
      return (l10n.orderGlassLineCancelAsked, AppColors.tintInk);
    }
    if (item.served) return (l10n.statusServed, AppColors.ink3);
    if (item.kitchenHasIt) {
      return item.status == 'READY'
          ? (l10n.orderStatusReady, AppColors.ok)
          : (l10n.orderStatusCooking, AppColors.ok);
    }
    return (l10n.orderGlassLineWaiting, AppColors.ink3);
  }

  /// Строка заказа: «2 × имя … сумма» и её состояние; по касанию под ней
  /// раскрываются «− n +» и «Снять».
  Widget _orderLine(
    BuildContext context,
    PosOrderItem item,
    String lang,
    bool canCancel,
  ) {
    final l10n = l10nOf(context);
    final quantity = _quantityOf(item);
    final removing = _removals.containsKey(item.id);
    final cancel = _removals[item.id];
    final locked = _saving || !item.isEditable;
    final open = _openLine == item.id;
    final (status, statusColor) = _lineStatus(l10n, item);
    // Строку с кухни снимает тот, кому позволено отменять: для коробки
    // это отмена, и она спросит то же право. Кнопка, отвечающая отказом,
    // хуже кнопки, которой нет.
    final onToggleRemoval = _saving || (item.kitchenHasIt && !canCancel)
        ? null
        : () => _toggleRemoval(item);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassSentLine(
          key: ValueKey('edit-line-${item.id}'),
          quantity: quantity,
          name: item.nameForLang(lang),
          price: Money.format(item.unitPrice * quantity),
          struck: removing,
          selected: open,
          status: removing
              ? (cancel?.chargeGuest == true
                    ? '${l10n.dishComingOff} · ${l10n.keepCharge}'
                    : l10n.dishComingOff)
              : status,
          statusColor: removing ? AppColors.tintInk : statusColor,
          // Причина — рядом со строкой: кассир, снявший три блюда по
          // разным причинам, перед «Сохранить» видит, что уедет.
          note: removing && cancel != null
              ? [
                  cancelReasonLabel(l10n, cancel.reason),
                  ?cancel.note,
                ].join(' · ')
              : null,
          onTap: () => setState(() => _openLine = open ? null : item.id),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(46, 2, 4, 8),
            child: Row(
              children: [
                if (!removing)
                  GlassQtyStepper(
                    quantity: quantity,
                    onDown: locked || quantity <= 1
                        ? null
                        : () => _changeLineBy(item, -1),
                    onUp: locked || quantity >= item.quantity
                        ? null
                        : () => _changeLineBy(item, 1),
                  ),
                const Spacer(),
                GlassPill(
                  label: removing ? l10n.cancel : l10n.removeFromOrder,
                  tooltip: removing ? l10n.cancel : l10n.removeFromOrder,
                  icon: removing ? null : Icons.close,
                  tone: removing ? GlassPillTone.strong : GlassPillTone.danger,
                  height: AppLayout.touchMin,
                  horizontalPadding: 14,
                  blur: false,
                  onPressed: onToggleRemoval,
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// Чек: сведения о заказе, его строки, дописанное — и итог с «Сохранить».
  Widget _check(BuildContext context, PosOrder order, OrderActions actions) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final canCancel =
        context.watch<AuthProvider>().user?.canCancelOrders ?? false;
    void openDetails() => setState(() => _detailsOpen = true);
    final isDelivery = _type == OrderType.delivery;
    final busy = _busy;
    // Кто везёт — только у заказа, который на коробке уже доставка.
    final run = _isDelivery(order)
        ? context.read<CouriersBloc>().state.deliveryFor(order.id)
        : null;
    final runStatus = run?.status;
    final stage = actions.stage;
    final phone = _phone.text.trim();
    final note = _note.text.trim();
    final address = _address.text.trim();
    final linesTotal = order.items
        .where((item) => !item.isCancelled)
        .fold(0.0, (sum, item) => sum + item.unitPrice * _quantityOf(item));

    final head = _checkHead(context, order, actions, run);

    return GlassSurface(
      radius: AppRadius.card,
      clip: true,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (head != null) ...[head, const SizedBox(height: AppSpace.g4)],
          Expanded(
            child: ListView(
              key: const ValueKey('order-glass-check-list'),
              padding: EdgeInsets.zero,
              children: [
                GlassInfoRow(
                  key: const ValueKey('order-glass-row-phone'),
                  icon: Icons.phone_outlined,
                  title: phone.isEmpty
                      ? l10n.orderGlassEnterPhone
                      : '+993 $phone',
                  onTap: openDetails,
                ),
                const SizedBox(height: AppSpace.g2),
                if (isDelivery) ...[
                  GlassInfoRow(
                    icon: Icons.location_on_outlined,
                    title: address.isEmpty
                        ? l10n.orderGlassEnterAddress
                        : address,
                    subtitle: [
                      _region?.name ?? l10n.deliveryRegionNone,
                      // Цена — только та, что сейчас на коробке: рядом с
                      // новым районом или типом старая цифра врала бы.
                      if (!_regionChanged &&
                          !_typeChanged &&
                          order.deliveryFee > 0)
                        Money.format(order.deliveryFee),
                    ].join(' · '),
                    onTap: openDetails,
                  ),
                  const SizedBox(height: AppSpace.g2),
                ],
                // Кто везёт — строкой, как на макете `GlassOrderCourier`;
                // касание — то же, что плитка «Курьер». Пока курьера нет,
                // строки нет: об этом сказано в шапке чека, а назначает
                // плитка.
                if (run != null && run.courier != null) ...[
                  GlassInfoRow(
                    key: const ValueKey('order-glass-row-courier'),
                    icon: Icons.local_shipping_outlined,
                    title: l10n.ordersGlassCourierIs(run.courier!.name),
                    subtitle: runStatus != null
                        ? deliveryStatusLabel(context, runStatus)
                        : null,
                    onTap: !busy && _canPickCourier(actions)
                        ? () => _act(_canPickCourier, (a) => a.assignCourier())
                        : null,
                  ),
                  const SizedBox(height: AppSpace.g2),
                ],
                // Сорванная доставка — выбор из двух («Еда вернулась» или
                // «Передать другому»), одной плиткой его не сказать: здесь
                // та же панель, что в карточке заказа. При несохранённых
                // правках она сначала просит сохранить; пока экран занят
                // (сохраняет, делает действие) — закрыта вовсе: её кнопки
                // ходят в бокс сами, мимо общего «занято». Заказ выпал из
                // списка и у бокса не прочитан — касание сначала дочитает.
                if (stage == DeliveryStage.failed &&
                    actions.couriers != null) ...[
                  Stack(
                    children: [
                      OrderDeliveryPanel(
                        order: order,
                        stage: stage!,
                        couriers: actions.couriers!,
                        backLabel: l10n.payGlassToOrder,
                      ),
                      if (_changed || busy || _unconfirmed)
                        Positioned.fill(
                          child: GestureDetector(
                            key: const ValueKey('order-failed-guard'),
                            behavior: HitTestBehavior.opaque,
                            // Действия за заслоном нет: только вопрос про
                            // несохранённое.
                            onTap: () => _act((_) => true, (_) async {}),
                          ),
                        ),
                    ],
                  ),
                ],
                GlassInfoRow(
                  key: const ValueKey('order-glass-row-note'),
                  icon: Icons.chat_bubble_outline,
                  title: note.isEmpty ? l10n.orderGlassNoComment : note,
                  onTap: openDetails,
                ),
                const SizedBox(height: AppSpace.g3),
                GlassCheckCaption(
                  label: l10n.orderLinesTitle,
                  value: Money.format(linesTotal),
                ),
                for (final item in order.items)
                  if (!item.isCancelled)
                    _orderLine(context, item, lang, canCancel),
                if (_added.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.only(top: 6, bottom: 2),
                    child: GlassHair(),
                  ),
                  GlassCheckCaption(
                    label: l10n.orderGlassNewLines,
                    value: Money.format(_addedTotal),
                    accent: true,
                  ),
                  for (var index = 0; index < _added.length; index++)
                    GlassNewLine(
                      name: _added[index].product.getNameForLang(lang),
                      sub: [
                        l10n.orderGlassPerUnit(
                          Money.format(
                            _added[index].lineTotal / _added[index].quantity,
                          ),
                        ),
                        if (_added[index].quantity > 1)
                          Money.format(_added[index].lineTotal),
                      ].join(' · '),
                      detail: _addedDetail(_added[index], lang),
                      quantity: _added[index].quantity,
                      // У последней порции «−» снимает строку.
                      onDown: _saving ? null : () => _changeAddedAt(index, -1),
                      onUp: _saving || _added[index].quantity >= 99
                          ? null
                          : () => _changeAddedAt(index, 1),
                    ),
                ],
              ],
            ),
          ),
          const GlassHair(),
          const SizedBox(height: AppSpace.g4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // «Блюда» отдельной строкой — там, где к ним прибавляется
                // поездка, как на макете доставки.
                if (_typeWas == OrderType.delivery &&
                    order.deliveryFee > 0 &&
                    order.subtotal > 0)
                  GlassSumRow(
                    label: l10n.orderGlassDishes,
                    value: Money.format(order.subtotal),
                  ),
                if (_typeWas == OrderType.delivery && order.deliveryFee > 0)
                  GlassSumRow(
                    label: [
                      l10n.orderTypeDelivery,
                      ?order.deliveryRegion,
                    ].join(' · '),
                    value: Money.format(order.deliveryFee),
                  ),
                if (_added.isNotEmpty)
                  GlassSumRow(
                    label: l10n.addDishes,
                    value: Money.addition(_addedTotal),
                    tone: AppColors.tintInk,
                  ),
                // Откуда на заказе деньги — окно с платежами, как по
                // касанию суммы в карточке заказа.
                InkWell(
                  key: const ValueKey('order-tile-money'),
                  borderRadius: BorderRadius.circular(AppRadius.inner),
                  onTap: actions.showMoney,
                  child: GlassTotalRow(
                    label: l10n.total,
                    value: Money.format(order.total),
                  ),
                ),
              ],
            ),
          ),
          ...?_guestPays(context, order, actions),
          if (_moveError != null) ...[
            const SizedBox(height: AppSpace.g3),
            Row(
              key: const ValueKey('order-tile-error'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: GlassGlyph(
                    GlassIcons.alert,
                    size: 14,
                    color: AppColors.tintInk,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _moveError!,
                    style: AppStyle.caption.copyWith(color: AppColors.tintInk),
                  ),
                ),
              ],
            ),
          ],
          // Пока открыта панель «Детали», красная кнопка на экране — её
          // «Готово»; главная кнопка чека возвращается вместе с меню.
          if (!_detailsOpen) ...[
            ..._typeNotes(context, order),
            const SizedBox(height: AppSpace.g4),
            _mainButton(context, order, actions),
          ],
        ],
      ),
    );
  }

  static String _clock(DateTime at) =>
      '${at.hour.toString().padLeft(2, '0')}:'
      '${at.minute.toString().padLeft(2, '0')}';

  /// Состояние заказа словом — тем же, что в списке заказов.
  static String _statusLabel(AppLocalizations l10n, PosOrder order) {
    final status = order.orderStatus.toUpperCase();
    if (status == 'PENDING') return l10n.orderStatusPending;
    if (order.awaitingAcceptance) return l10n.orderStatusAwaitingAcceptance;
    return switch (status) {
      'OPEN' || 'SENT_TO_KITCHEN' => l10n.orderStatusAccepted,
      'COOKING' => l10n.orderStatusCooking,
      'READY' => l10n.orderStatusReady,
      'SERVED' => l10n.orderStatusServed,
      'OUT_FOR_DELIVERY' => l10n.orderStatusOutForDelivery,
      'DELIVERED' => l10n.orderStatusDelivered,
      'CLOSED' => l10n.orderStatusClosed,
      'CANCELLED' => l10n.orderStatusCancelled,
      _ => order.orderStatus,
    };
  }

  /// Шапка чека заказа без стола, как на макетах `GlassOrderDelivery`,
  /// `GlassOrderCourier` и `GlassOrderTakeaway`: слева чип — на какой стадии
  /// заказ, справа — чего он ждёт: «Курьер не назначен» у доставки, к
  /// какому времени готовить у заказа ко времени. У стола на этом месте на
  /// макете вкладки счетов — шапки нет.
  Widget? _checkHead(
    BuildContext context,
    PosOrder order,
    OrderActions actions,
    CourierDelivery? run,
  ) {
    if (_typeWas == OrderType.dineIn) return null;
    final l10n = l10nOf(context);
    final status = order.orderStatus.toUpperCase();
    final waiting = status == 'PENDING' || order.awaitingAcceptance;
    final stage = actions.stage;
    // Стадия доставки говорит то, чего в слове «Готов» нет: чьи деньги и
    // где курьер. Заказ, который ещё не приняли, сначала говорит об этом.
    final badge = stage == null || waiting
        ? null
        : deliveryStageBadge(l10n, stage, run);
    final GlassChipKind kind;
    if (badge != null) {
      kind = glassChipOfTone(badge.tone);
    } else if (waiting) {
      kind = GlassChipKind.brand;
    } else if (status == 'CANCELLED') {
      kind = GlassChipKind.tint;
    } else if (status == 'COOKING' || status == 'READY') {
      kind = GlassChipKind.ok;
    } else {
      kind = GlassChipKind.soft;
    }

    final cookBy = order.scheduledFor?.toLocal();
    final String? aside;
    if (run != null && run.courier == null && !order.isSettled) {
      aside = l10n.orderTilesNoCourier;
    } else if (cookBy != null) {
      aside = l10n.orderGlassCookBy(_clock(cookBy));
    } else {
      aside = null;
    }

    return SizedBox(
      key: const ValueKey('order-glass-check-head'),
      height: 28,
      // Сначала место получает подпись справа (она короткая), чипу —
      // остальное: длинная стадия уходит в многоточие, а не под подпись.
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: GlassChip(
              key: const ValueKey('order-glass-stage'),
              label: badge?.label ?? _statusLabel(l10n, order),
              kind: kind,
            ),
          ),
          if (aside != null)
            Padding(
              padding: const EdgeInsets.only(left: AppSpace.g3),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(
                  aside,
                  key: const ValueKey('order-glass-head-aside'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: AppStyle.caption.copyWith(
                    color: AppColors.ink3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// «Гость платит курьеру …» под итогом доставки, как на макетах: кому и
  /// сколько отдаст гость. Только показывает — способ оплаты в кассе не
  /// меняют. Сумма — та же, что в окне курьера («С гостя возьмёт»,
  /// [DeliveryMoney.fromGuest]), и только пока курьер кафе ещё не заплатил:
  /// после его оплаты эта цифра — уже не весь счёт гостя.
  List<Widget>? _guestPays(
    BuildContext context,
    PosOrder order,
    OrderActions actions,
  ) {
    if (_typeWas != OrderType.delivery || !_isDelivery(order)) return null;
    if (order.isSettled || !(actions.stage?.isActive ?? true)) return null;
    final l10n = l10nOf(context);
    final money = DeliveryMoney.of(order);
    final showsSum =
        actions.isStagedDelivery && !order.isCardPayment && money.toPay > 0;
    return [
      const SizedBox(height: AppSpace.g3),
      GlassInfoRow(
        key: const ValueKey('order-glass-row-guest-pays'),
        icon: Icons.payments_outlined,
        title: order.isCardPayment
            ? l10n.ordersGlassGuestPaysCard
            : l10n.ordersGlassGuestPaysCourier,
        trailing: showsSum
            ? Text(
                Money.format(money.fromGuest),
                maxLines: 1,
                style: AppStyle.label.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              )
            : null,
      ),
    ];
  }

  /// Главная кнопка чека — единственная красная на экране, как на макетах
  /// `GlassOrder` («На кухню») и `GlassOrderPay` («Оплатить»).
  ///
  /// Есть несохранённые правки — «Сохранить». Иначе следующий шаг заказа:
  /// «Принять» у заказа, на который ещё не ответили; принять дозаказ гостя;
  /// «Оплатить» — там же, где эта кнопка есть у карточки заказа
  /// (`offersPay`), и нажимается при том же условии (`canPay`: у обычного
  /// заказа — после счёта). Нечего делать — погашенная «Сохранить».
  Widget _mainButton(
    BuildContext context,
    PosOrder order,
    OrderActions actions,
  ) {
    final l10n = l10nOf(context);
    final busy = _busy;

    Widget save() => GlassPrimaryButton(
      key: const ValueKey('order-glass-save'),
      label: l10n.save,
      icon: Icons.check,
      busy: _saving,
      onPressed: _canSave && !_busy ? _save : null,
    );

    if (_changed) return save();
    if (actions.canAccept) {
      return GlassPrimaryButton(
        key: const ValueKey('order-glass-accept'),
        label: l10n.accept,
        sub: Money.format(order.total),
        icon: Icons.check,
        onPressed: busy
            ? null
            : () => _act((a) => a.canAccept, (a) => a.accept()),
      );
    }
    if (actions.canAcceptNewItems) {
      return GlassPrimaryButton(
        key: const ValueKey('order-glass-accept-items'),
        label: l10n.acceptNewItems,
        icon: Icons.check,
        onPressed: busy
            ? null
            : () => _act((a) => a.canAcceptNewItems, (a) => a.acceptNewItems()),
      );
    }
    if (actions.offersPay) {
      final pay = GlassPrimaryButton(
        key: const ValueKey('order-glass-pay'),
        label: l10n.payOrder,
        sub: Money.format(order.amountDue),
        icon: Icons.credit_card,
        onPressed: !busy && actions.canPay
            ? () => _act((a) => a.canPay, (a) => a.pay())
            : null,
      );
      if (actions.canPay) return pay;
      // Сначала счёт, потом оплата — и сказано, чего кнопка ждёт.
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.orderTilesPayNeedsBill,
            key: const ValueKey('order-glass-pay-hint'),
            textAlign: TextAlign.center,
            style: AppStyle.caption.copyWith(
              color: AppColors.ink3,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpace.g2),
          pay,
        ],
      );
    }
    return save();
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
          borderRadius: BorderRadius.circular(AppRadius.inner),
          onTap: on ? null : () => onChanged(value),
          child: Container(
            height: AppLayout.control,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? AppColors.selected : AppColors.glassStrong,
              borderRadius: BorderRadius.circular(AppRadius.inner),
              border: Border.all(
                color: on ? AppColors.selected : AppColors.hair,
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.caption.copyWith(
                color: on ? AppColors.onSelected : AppColors.ink2,
                fontWeight: FontWeight.w700,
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
