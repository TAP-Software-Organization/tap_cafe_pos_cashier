import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/guest_hit.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../services/customers_api_service.dart';
import '../services/delivery_regions_service.dart';
import '../services/sync_api_service.dart';
import '../widgets/console_header.dart';
import '../utils/colors.dart';
import '../utils/delivery_price_input.dart';
import '../utils/phone_input_formatter.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/buttons.dart';
import '../widgets/delivery_region_field.dart';
import '../widgets/menu_cart_sidebar.dart';
import '../widgets/menu_picker.dart';
import '../utils/glass_layout.dart';
import '../widgets/ds/ds.dart';
import '../widgets/glass_order_parts.dart';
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
    this.syncApi,
  });

  /// Чем спрашивать связь бокса с сервером. Своё — только в тестах.
  final SyncApiService? syncApi;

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
      if (!mounted) return;
      final cart = context.read<CartBloc>();
      // Экран открыт под заказ определённого вида, и корзина должна знать
      // об этом от него, а не от того, кто его позвал: дальше тип живёт в
      // корзине, и шапка читает его оттуда.
      cart.add(CartUpdateOrderType(widget.orderType));
      cart.add(CartUpdateIsExpanded(true));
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
    // Следующим кадром, а не сейчас: ящика у Scaffold пока нет — он
    // появляется вместе с выбранным блюдом, вот этим самым setState.
    // Открывать было нечего, и нажатие по снимку не делало ничего.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scaffoldKey.currentState?.openDrawer();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final canCreate =
        context.watch<AuthProvider>().user?.canCreateOrders ?? false;
    final g = GlassLayout.of(context);

    return GlassBackground(
      child: Scaffold(
        key: _scaffoldKey,
        // Фон-сияние рисует GlassBackground вокруг экрана.
        backgroundColor: Colors.transparent,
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
                // Тип заказа — из корзины: его меняют в деталях заказа, и
                // полоса должна называть тот, что сейчас.
                BlocBuilder<CartBloc, CartState>(
                  buildWhen: (a, b) => a.orderType != b.orderType,
                  builder: (context, cart) => GlassTopBar(
                    title: l10n.newOrder,
                    subtitle: orderTypeLabel(l10n, cart.orderType),
                    backLabel: l10n.back,
                    onBack: _close,
                    // Касса, смена, связь, часы; язык — только на широком
                    // экране, на 1024 он вытеснил бы подзаголовок.
                    actions: [
                      ConsoleStatusActions(
                        showLanguage: !g.narrow,
                        syncApi: widget.syncApi,
                      ),
                    ],
                  ),
                ),
                const _Header(),
                const SizedBox(height: AppSpace.g4),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: MenuPicker(
                          compact: true,
                          glass: true,
                          onShowProductDetails: _showProduct,
                        ),
                      ),
                      SizedBox(width: g.screenPad),
                      MenuCartSidebar(
                        expandedWidth: g.checkWidth,
                        glass: true,
                        onBack: _close,
                        backLabel: l10n.back,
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
  const _Header();

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _price;
  late final TextEditingController _note;

  /// «Персонал»: кому заказ. Стоит на месте телефона.
  late final TextEditingController _name;
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _addressFocus = FocusNode();

  final _guests = CustomersApiService.instance;

  /// Кого филиал знает под набранным номером.
  List<GuestHit> _hits = const [];
  Timer? _ask;
  String _asked = '';
  final FocusNode _priceFocus = FocusNode();
  final FocusNode _noteFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final cart = context.read<CartBloc>().state;
    _phone = TextEditingController(
      text: turkmenPhoneDisplay(cart.customerPhone ?? ''),
    );
    _address = TextEditingController(text: cart.deliveryAddress ?? '');
    _price = TextEditingController(text: deliveryPriceText(cart.deliveryPrice));
    _note = TextEditingController(text: cart.orderNote ?? '');
    _name = TextEditingController(text: cart.customerName ?? '');
  }

  @override
  void dispose() {
    _phone.dispose();
    _address.dispose();
    _price.dispose();
    _note.dispose();
    _name.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    _addressFocus.dispose();
    _ask?.cancel();
    _priceFocus.dispose();
    _noteFocus.dispose();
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
    final price = deliveryPriceText(cart.deliveryPrice);
    if (!_priceFocus.hasFocus && _price.text != price) {
      _price.text = price;
    }
    final note = cart.orderNote ?? '';
    if (!_noteFocus.hasFocus && _note.text != note) {
      _note.text = note;
    }
    final name = cart.customerName ?? '';
    if (!_nameFocus.hasFocus && _name.text != name) {
      _name.text = name;
    }
  }

  /// Спрашиваем бокс, когда кассир на мгновение замер: номер набирают
  /// быстро, и восемь ответов подряд приходят уже не в том порядке.
  void _lookUpGuest(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    _ask?.cancel();
    if (digits.length < 3) {
      if (_hits.isNotEmpty) setState(() => _hits = const []);
      _asked = '';
      return;
    }
    if (digits == _asked) return;
    _ask = Timer(const Duration(milliseconds: 220), () async {
      _asked = digits;
      final found = await _guests.lookup(digits);
      if (!mounted) return;
      setState(() => _hits = found);
    });
  }

  /// Гость выбран: ставим в поля всё, что про него знаем. Адрес — только
  /// доставке: заказу в зале он не нужен и только путал бы курьера, если
  /// заказ потом переведут.
  void _pickGuest(GuestHit hit, bool isDelivery) {
    final bloc = context.read<CartBloc>();
    final digits = hit.phone.replaceAll(RegExp(r'\D'), '');
    final local = digits.startsWith('993') ? digits.substring(3) : digits;
    _phone.text = TurkmenLocalPhoneFormatter.format(local);
    bloc.add(CartUpdateCustomerPhone(turkmenPhoneOrPartial(local)));
    if (hit.name != null) {
      _name.text = hit.name!;
      bloc.add(CartUpdateCustomerName(hit.name!));
    }
    if (hit.address != null && isDelivery) {
      _address.text = hit.address!;
      bloc.add(CartUpdateDeliveryAddress(hit.address!));
      // Район — от того же адреса. Нет его у прошлого заказа — нет и здесь:
      // оставшийся от другого гостя увёз бы еду не туда.
      bloc.add(
        CartUpdateDeliveryRegion(
          DeliveryRegionsService.instance.byId(hit.deliveryRegionId),
        ),
      );
    }
    _asked = digits;
    setState(() => _hits = const []);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return BlocListener<CartBloc, CartState>(
      listenWhen: (a, b) =>
          a.customerPhone != b.customerPhone ||
          a.customerName != b.customerName ||
          a.deliveryAddress != b.deliveryAddress ||
          a.deliveryPrice != b.deliveryPrice ||
          a.orderNote != b.orderNote,
      listener: (_, cart) => _syncFromCart(cart),
      // Тип заказа — из корзины, а не из того, с чем экран открыли.
      //
      // Его меняют здесь же, в деталях заказа: «доставка» на «с собой» и
      // обратно. Шапка держала тот тип, с которым её позвали, и у заказа,
      // переведённого на «с собой», так и стояли поля адреса и цены
      // поездки — а заказ уже был не про поездку.
      child: BlocBuilder<CartBloc, CartState>(
        buildWhen: (a, b) =>
            a.orderType != b.orderType || a.deliveryRegion != b.deliveryRegion,
        builder: (context, cart) =>
            _bar(context, l10n, cart.orderType, cart.deliveryRegion),
      ),
    );
  }

  /// Полоса данных заказа под верхней полосой: телефон (или имя у
  /// «Персонала»), адрес, район и цена поездки у доставки, заметка и время
  /// «приготовить к». Заголовок и возврат переехали в верхнюю полосу.
  Widget _bar(
    BuildContext context,
    AppLocalizations l10n,
    OrderType type,
    DeliveryRegion? region,
  ) {
    final isDelivery = type == OrderType.delivery;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fields(context, l10n, type, isDelivery, region),
        // Кого филиал знает под набранным номером — полосой под полями,
        // во всю ширину.
        if (_hits.isNotEmpty) ...[
          const SizedBox(height: AppSpace.g3),
          SizedBox(
            // Две строки — имя и номер с адресом — плюс поля фишки.
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _hits.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpace.g3),
              itemBuilder: (_, i) => _GuestChip(
                hit: _hits[i],
                onTap: () => _pickGuest(_hits[i], isDelivery),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _fields(
    BuildContext context,
    AppLocalizations l10n,
    OrderType type,
    bool isDelivery,
    DeliveryRegion? region,
  ) {
    const gap = SizedBox(width: AppSpace.g3);

    final who = SizedBox(
      width: 190,
      child: type == OrderType.staff
          ? _HeaderField(
              key: const ValueKey('header-staff-name'),
              controller: _name,
              focusNode: _nameFocus,
              hint: l10n.staffForWhom,
              onChanged: (v) =>
                  context.read<CartBloc>().add(CartUpdateCustomerName(v)),
            )
          : _HeaderField(
              key: const ValueKey('header-phone'),
              controller: _phone,
              focusNode: _phoneFocus,
              hint: '## ######',
              prefixText: '+993 ',
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                TurkmenLocalPhoneFormatter(),
              ],
              onChanged: (v) {
                context.read<CartBloc>().add(
                  CartUpdateCustomerPhone(turkmenPhoneOrPartial(v)),
                );
                _lookUpGuest(v);
              },
            ),
    );

    // Заметка нужна любому заказу, не только доставке: «без лука»,
    // «позвонить за десять минут».
    final note = Expanded(
      child: _HeaderField(
        key: const ValueKey('header-note'),
        controller: _note,
        focusNode: _noteFocus,
        hint: l10n.notesPlaceholder,
        onChanged: (v) => context.read<CartBloc>().add(CartUpdateNote(v)),
      ),
    );

    // Приготовить к 18:30 — за столом, с собой или в доставку. Кухня
    // получит заказ за полчаса до этого.
    const scheduled = SizedBox(
      width: 250,
      child: ScheduledForField(key: ValueKey('header-scheduled')),
    );

    if (!isDelivery) {
      return Row(children: [who, gap, note, gap, scheduled]);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            who,
            gap,
            Expanded(
              child: _HeaderField(
                key: const ValueKey('header-address'),
                controller: _address,
                focusNode: _addressFocus,
                hint: l10n.deliveryAddressLabel,
                onChanged: (v) =>
                    context.read<CartBloc>().add(CartUpdateDeliveryAddress(v)),
              ),
            ),
            gap,
            scheduled,
          ],
        ),
        const SizedBox(height: AppSpace.g3),
        Row(
          children: [
            // Район курьерской службы: выбрали — цену назначает она, и
            // своего поля у цены больше нет. Службы нет — поля нет вовсе,
            // и места оно не занимает.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 190 + AppSpace.g3),
              child: DeliveryRegionField(
                selected: region,
                padding: const EdgeInsets.only(right: AppSpace.g3),
                onChanged: (r) =>
                    context.read<CartBloc>().add(CartUpdateDeliveryRegion(r)),
              ),
            ),
            // Цена поездки: её узнают в том же разговоре, что и адрес —
            // «это за городом, довезёте?». Пусто — цену назначает филиал.
            if (region == null) ...[
              SizedBox(
                width: 190,
                child: _HeaderField(
                  key: const ValueKey('header-delivery-price'),
                  controller: _price,
                  focusNode: _priceFocus,
                  hint: l10n.deliveryPrice,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  onChanged: (v) => context.read<CartBloc>().add(
                    CartUpdateDeliveryPrice(priceOrNull(v)),
                  ),
                ),
              ),
              gap,
            ],
            note,
          ],
        ),
      ],
    );
  }
}

/// Знакомый номер — фишкой под шапкой.
///
/// Имя, а под ним номер и последний адрес: это и есть то, ради чего кассир
/// сюда смотрит. «Здесь ещё не заказывал» — про гостя, которого мы знаем
/// только по сайту: подставить его стоит, выдавать за постоянного нельзя.
class _GuestChip extends StatelessWidget {
  const _GuestChip({required this.hit, required this.onTap});

  final GuestHit hit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final place = hit.address;
    return AppPressable(
      onPressed: onTap,
      borderRadius: BorderRadius.circular(AppRadius.inner),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s3,
          vertical: AppSpace.s2,
        ),
        decoration: BoxDecoration(
          color: AppColors.glassStrong,
          borderRadius: BorderRadius.circular(AppRadius.inner),
          border: Border.all(color: AppColors.glassStrongEdge),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    hit.name ?? l10n.guestNoName,
                    style: AppStyle.labelSm,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                Text(
                  hit.ordersHere > 0
                      ? l10n.guestOrdersHere(hit.ordersHere)
                      : l10n.guestNewHere,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
            Text(
              place == null ? hit.phone : '${hit.phone} · $place',
              style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// Поле в шапке: то же, что в деталях заказа, ростом под строку шапки.
class _HeaderField extends StatelessWidget {
  const _HeaderField({
    super.key,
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
      height: AppLayout.touchMin,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        style: AppStyle.label.copyWith(color: AppColors.ink),
        decoration: glassFieldDecoration(hint: hint, prefixText: prefixText),
      ),
    );
  }
}

/// «Приготовить к»: как можно скорее или к часу, который назвал гость —
/// у любого заказа: стол, с собой, доставка.
///
/// Время выбирают часами: оно сегодня, а если этот час сегодня уже прошёл —
/// завтра. Крестик возвращает «как можно скорее».
class ScheduledForField extends StatelessWidget {
  const ScheduledForField({super.key});

  /// Ближайший такой час: сегодня, или завтра, если сегодня он прошёл.
  static DateTime nextAt(TimeOfDay time, DateTime now) {
    final today = DateTime(
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    return today.isAfter(now) ? today : today.add(const Duration(days: 1));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return BlocBuilder<CartBloc, CartState>(
      buildWhen: (a, b) => a.scheduledFor != b.scheduledFor,
      builder: (context, cart) {
        final when = cart.scheduledFor;
        final text = when == null
            ? '${l10n.scheduledForLabel}: ${l10n.scheduledForAsap}'
            : '${l10n.scheduledForLabel} ${scheduledTime(when)}';
        return SizedBox(
          height: AppLayout.touchMin,
          child: Material(
            color: AppColors.glassStrong,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.inner),
              side: BorderSide(
                color: when == null ? AppColors.hair : AppColors.ink,
                width: when == null ? 1 : 1.5,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.inner),
              onTap: () async {
                final bloc = context.read<CartBloc>();
                final now = DateTime.now();
                final start = when ?? now.add(const Duration(hours: 1));
                final picked = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.fromDateTime(start),
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(alwaysUse24HourFormat: true),
                    child: child!,
                  ),
                );
                if (picked == null) return;
                bloc.add(
                  CartUpdateScheduledFor(nextAt(picked, DateTime.now())),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 18,
                      color: when == null ? AppColors.ink3 : AppColors.ink,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        text,
                        style: AppStyle.label.copyWith(
                          color: when == null ? AppColors.ink3 : AppColors.ink,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (when != null)
                      IconButton(
                        key: const ValueKey('scheduled-clear'),
                        onPressed: () => context.read<CartBloc>().add(
                          const CartUpdateScheduledFor(null),
                        ),
                        icon: const Icon(Icons.close, size: 18),
                        color: AppColors.textSecondary,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        tooltip: l10n.scheduledForAsap,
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
}

/// «18:30», а для другого дня — «18:30 07.12».
String scheduledTime(DateTime when, [DateTime? now]) {
  final local = when.toLocal();
  final today = now ?? DateTime.now();
  final sameDay =
      local.year == today.year &&
      local.month == today.month &&
      local.day == today.day;
  return sameDay
      ? DateFormat('HH:mm').format(local)
      : DateFormat('HH:mm dd.MM').format(local);
}

/// «к 18:30», а для другого дня — «к 18:30 07.12».
String scheduledLabel(AppLocalizations l10n, DateTime when, [DateTime? now]) =>
    l10n.scheduledForAt(scheduledTime(when, now));
