import 'dart:async';
import 'dart:math' as math;

import 'package:tap_console/l10n/app_l10n.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/cart_item.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/models/guest_hit.dart';
import 'package:tap_console/models/order_type.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/services/customers_api_service.dart';
import 'package:tap_console/services/delivery_regions_service.dart';
import 'package:tap_console/services/licence_api_service.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/delivery_price_input.dart';
import 'package:tap_console/utils/phone_input_formatter.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/widgets/buttons.dart';
import 'package:tap_console/widgets/cart_item_card.dart';
import 'package:tap_console/widgets/delivery_region_field.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_order_parts.dart';
import 'package:tap_console/utils/glass_layout.dart';
import 'package:tap_console/widgets/order_sent_dialog.dart';
import 'package:tap_console/widgets/table_bill_choice.dart';
import 'package:tap_console/widgets/table_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import '../blocs/blocs.dart';
import '../blocs/cart/cart_state.dart';
import '../providers/order_provider.dart';
import '../screens/quick_order_screen.dart'
    show ScheduledForField, scheduledTime;
import '../screens/table_time/table_time_billing.dart' show tableTimeError;
import '../services/table_time_api_service.dart';
import '../utils/money.dart';
import '../utils/tokens.dart';
import '../blocs/tables_control/tables_control_bloc.dart';

class MenuCartSidebar extends StatefulWidget {
  final Function() onTrackOrderPressed;

  /// Ширина раскрытой панели. Уже обычного на экране быстрого заказа: там
  /// она стоит не поверх меню, а рядом с ним, и каждый её пиксель — пиксель,
  /// отнятый у блюд.
  final double expandedWidth;

  final TableTimeApiService? tableTime;

  const MenuCartSidebar({
    super.key,
    required this.onTrackOrderPressed,
    this.expandedWidth = 374,
    this.tableTime,
    this.glass = false,
    this.onBack,
    this.backLabel,
    this.menu,
    this.detailsOpenInitially = false,
  });

  /// Меню экрана заказа (только в режиме [glass]). С ним панель занимает
  /// всю ширину: меню слева, чек и колонка действий справа, а «Детали»
  /// открываются на месте меню, как на макете `GlassNewDelivery`.
  final Widget? menu;

  /// Открыть экран сразу с панелью «Детали» — доставке: сначала гость и
  /// адрес, потом блюда.
  final bool detailsOpenInitially;

  /// Чек экрана заказа в облике «Стекло»: стеклянная карточка шириной
  /// [expandedWidth] и справа от неё колонка действий с возвратом внизу.
  /// Чек в этом режиме всегда раскрыт — экран ради него и открыт.
  final bool glass;

  /// Плитка возврата внизу колонки действий (только в режиме [glass]).
  final VoidCallback? onBack;
  final String? backLabel;

  @override
  State<MenuCartSidebar> createState() => _MenuCartSidebarState();
}

/// Высоту клавиатуры панель больше не хранит сама.
///
/// Хранила — полем `keyboardHeight`, и оно же прибавлялось к настоящему
/// `viewInsets.bottom` при отрисовке. Величина одна и та же, так что после
/// возврата в приложение с поднятой клавиатурой панель поджималась вдвое.
/// Вторая половина была ещё хуже: при фокусе в поле комментария высота
/// бралась числом 310, выбранным под один планшет, — и это число никогда не
/// срабатывало, потому что фокус-нода, которая его включала, ни к одному
/// полю не была привязана. Осталось одно место, откуда берётся отступ:
/// `MediaQuery.viewInsets.bottom`.
class _MenuCartSidebarState extends State<MenuCartSidebar> {
  bool isExpanded = false;

  /// «Бильярд» вместе с заказом. Время само не начинается никогда, поэтому
  /// у каждой новой корзины переключатель выключен.
  bool _withGame = false;

  /// Заказ уже уходит: второе нажатие не делает ни второго заказа, ни
  /// второго старта. `isCreatingOrder` для этого поздно — он встаёт, когда
  /// корзина разберёт событие, и не знает про старт.
  bool _sending = false;

  TextEditingController textController = TextEditingController();

  @override
  void dispose() {
    textController.dispose();
    _noteFieldFocus.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _nameController.dispose();
    _nameFieldFocus.dispose();
    _priceController.dispose();
    _phoneFieldFocus.dispose();
    _addressFieldFocus.dispose();
    _priceFieldFocus.dispose();
    super.dispose();
  }

  /// Что в панели стоит выше низа: отступ сверху (20) и шапка корзины (44
  /// раскрытая, ~56 свёрнутая). Низу достаётся остальное, и на тесном экране
  /// он прокручивается, а не уезжает за край жёлто-чёрной лентой. Цифра с
  /// запасом: ошибиться лучше в сторону прокрутки, чем срезанной кнопки.
  static const double _aboveFooter = 84;

  toggleCartSize() {
    context.read<CartBloc>().add(CartUpdateIsExpanded(!isExpanded));
  }

  final TextEditingController _addressController = TextEditingController();

  /// Телефон и адрес правят с двух сторон: в деталях заказа и в шапке экрана
  /// быстрого заказа. Поля держат контроллеры здесь и подхватывают чужую
  /// правку — пока адрес жил в контроллере, который корзину не читал,
  /// набранное в шапке до этого поля не доезжало вовсе.
  final TextEditingController _phoneController = TextEditingController();

  /// Цена поездки — тоже с двух сторон: её ставят и в шапке быстрого
  /// заказа, и здесь.
  final TextEditingController _priceController = TextEditingController();

  /// «Персонал»: кому этот заказ — сотруднику или знакомому.
  final TextEditingController _nameController = TextEditingController();
  final FocusNode _nameFieldFocus = FocusNode();
  final FocusNode _noteFieldFocus = FocusNode();
  final FocusNode _phoneFieldFocus = FocusNode();
  final FocusNode _addressFieldFocus = FocusNode();
  final FocusNode _priceFieldFocus = FocusNode();

  /// Правят ли поле прямо сейчас. Настоящая клавиатура ставит в поле фокус;
  /// своя клавиатура кассы фокуса не даёт — про неё знает её контроллер.
  bool _editing(FocusNode focus, TextEditingController controller) =>
      focus.hasFocus || GlassKeyboardController.instance.isEditing(controller);

  /// Подхватить чужую правку — но не под курсором: иначе обновление увело бы
  /// каретку посреди набора.
  void _syncDetailFields(CartState cart) {
    // Комментарий пишут в двух местах — в шапке быстрого заказа и здесь, —
    // и до сих пор он синхронизировался только в одну сторону: поле в
    // дравере не знало о том, что набрали наверху.
    final note = cart.orderNote ?? '';
    if (!_editing(_noteFieldFocus, textController) &&
        textController.text != note) {
      textController.text = note;
    }
    final phone = turkmenPhoneDisplay(cart.customerPhone ?? '');
    if (!_editing(_phoneFieldFocus, _phoneController) &&
        _phoneController.text != phone) {
      _phoneController.text = phone;
    }
    final name = cart.customerName ?? '';
    if (!_editing(_nameFieldFocus, _nameController) &&
        _nameController.text != name) {
      _nameController.text = name;
    }
    final address = cart.deliveryAddress ?? '';
    if (!_editing(_addressFieldFocus, _addressController) &&
        _addressController.text != address) {
      _addressController.text = address;
    }
    final price = deliveryPriceText(cart.deliveryPrice);
    if (!_editing(_priceFieldFocus, _priceController) &&
        _priceController.text != price) {
      _priceController.text = price;
    }
  }

  /// Sends the basket, then says what happened.
  ///
  /// It used to open the "order created" dialog first and fire the event
  /// after, so a failed order still congratulated the cashier and the queue
  /// found out at the pass. Now it waits for the result: a receipt on success,
  /// the reason on failure.
  Future<void> createOrder() async {
    if (_sending) return;
    final user = context.read<AuthProvider>().user;
    if (!(user?.canCreateOrders ?? false)) return;

    final messenger = ScaffoldMessenger.of(context);
    final l10n = l10nOfRead(context);

    if (!context.read<ShiftBloc>().state.isOpen) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.shiftClosedBanner)));
      return;
    }

    final bloc = context.read<CartBloc>();
    if (!bloc.state.isValid) {
      // The button is live but the order is short of something — the details
      // row already names it, so point at that rather than failing silently.
      setState(() => _detailsOpen = true);
      return;
    }

    // Комментарий больше не переписывается отсюда перед отправкой.
    //
    // Раньше здесь стояло `CartUpdateNote(textController.text)` — и если
    // кассир написал комментарий в шапке, а дравер не открывал, поле в
    // дравере было пустым, и эта строка стирала написанное. Заказ уходил
    // без комментария, и на карточке его, разумеется, не было. Само поле
    // шлёт событие на каждое изменение, так что переписывать нечего.

    // Taken before the send: a successful order clears the basket, and the
    // receipt is the cashier's one chance to check what went.
    final sentLines = List.of(bloc.state.items);
    // Та же сумма, что на кнопке, которую кассир только что нажал: с
    // поездкой и платой за сервис. Чек показывал одни блюда и расходился с
    // ней на глазах.
    final totalAmount = bloc.state.quote?.total ?? bloc.state.totalAmount;
    final sentOrderType = bloc.state.orderType;
    final tableName = bloc.state.tableNumber;
    final canTrackOrders = user?.canViewOrders ?? false;

    // Переключатель читаем сейчас: отправка очистит корзину вместе с ним.
    final gameTable = _withGame ? _gameTable(bloc.state) : null;
    final orders = gameTable == null ? null : context.read<OrderProvider>();
    final floor = context.read<TablesControlBloc>();
    setState(() => _sending = true);

    // Either the send starts, or it is turned down before it starts — a line
    // whose dish left the catalog is refused without ever setting
    // `isCreatingOrder`, and waiting only for that left the button spinning
    // for good.
    final resultFuture = bloc.stream
        .firstWhere((s) => s.isCreatingOrder || s.orderError != null)
        .then(
          (s) => s.isCreatingOrder
              ? bloc.stream.firstWhere((s) => !s.isCreatingOrder)
              : Future.value(s),
        );
    bloc.add(const CartCreateOrder(source: 'Admin'));
    final result = await resultFuture;

    // Заказ ушёл — сразу время, и ровно на его счёт. Панель могли закрыть,
    // пока шёл ответ: игру гостям всё равно обещали.
    ({bool started, String text})? game;
    if (gameTable != null && result.orderError == null) {
      game = await _startGame(gameTable.id, result.lastOrderId, l10n);
      floor.add(const TablesControlFetchAll());
      orders?.refreshOrders();
    }
    if (!mounted) {
      if (game != null && !game.started) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(game.text),
            duration: const Duration(seconds: 8),
          ),
        );
      }
      return;
    }
    setState(() => _sending = false);

    if (result.orderError != null) {
      final refusedByLicence = result.orderError == licenceExpiredCode;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            refusedByLicence
                ? l10n.licenceOrderRefused
                // Бокс старше 1.1.43 «нового счёта» не знает.
                : result.orderError!.contains('newBill should not exist')
                ? l10n.ttBoxTooOld
                : result.orderError!,
          ),
          // Longer than a typo deserves: this one has a phone call in it.
          duration: Duration(seconds: refusedByLicence ? 8 : 4),
        ),
      );
      return;
    }

    // The order is on this screen already; the socket event about to arrive
    // must not announce it back to the person who just made it.
    final createdId = result.lastOrderId;
    if (createdId != null && context.mounted) {
      context.read<OrderProvider>().markSeen(createdId);
    }

    await showDialog<void>(
      context: context,
      barrierColor: AppColors.black.withValues(alpha: 0.32),
      builder: (dialogContext) => OrderSentDialog(
        lines: sentLines,
        total: totalAmount,
        orderNumber: result.lastOrderNumber,
        tableName: tableName,
        orderType: sentOrderType,
        game: game,
        footnote: canTrackOrders
            ? l10n.checkOrderInOrdersPage
            : l10n.orderSubmitted,
        onClose: () => Navigator.of(dialogContext).pop(),
        onSecondary: canTrackOrders
            ? () {
                Navigator.of(dialogContext).pop();
                widget.onTrackOrderPressed();
              }
            : null,
        secondaryLabel: canTrackOrders ? l10n.trackOrder : null,
      ),
    );
  }

  /// Стол корзины, если вместе с заказом можно включить время: стол продаётся
  /// часами и сейчас на нём не играют.
  RestaurantTable? _gameTable(CartState cart) {
    if (cart.orderType != OrderType.dineIn || cart.tableId == null) return null;
    final user = context.read<AuthProvider>().user;
    if (!(user?.canSellTableTime ?? false)) return null;
    final table = context
        .read<TablesControlBloc>()
        .state
        .tables
        .where((t) => t.id == cart.tableId)
        .firstOrNull;
    return table != null && table.sellsTime && table.timer == null
        ? table
        : null;
  }

  Future<({bool started, String text})> _startGame(
    String tableId,
    String? orderId,
    AppLocalizations l10n,
  ) async {
    // Без номера заказа бокс выбрал бы счёт сам — и, может быть, не тот.
    if (orderId == null) {
      return (started: false, text: l10n.ttGameNotStarted);
    }
    try {
      await (widget.tableTime ?? TableTimeApiService.instance).start(
        tableId: tableId,
        orderId: orderId,
      );
      return (started: true, text: l10n.ttGameStarted);
    } catch (error) {
      return (
        started: false,
        text: '${l10n.ttGameNotStarted}\n${tableTimeError(l10n, error)}',
      );
    }
  }

  late bool _detailsOpen = widget.glass && widget.detailsOpenInitially;

  @override
  Widget build(BuildContext context) {
    return BlocListener<CartBloc, CartState>(
      // Другой стол, другой тип, корзину очистили — это уже другой заказ.
      listenWhen: (a, b) =>
          a.tableId != b.tableId || a.orderType != b.orderType,
      listener: (_, _) {
        if (_withGame) setState(() => _withGame = false);
      },
      child: _detailsListener(context),
    );
  }

  Widget _detailsListener(BuildContext context) {
    return BlocListener<CartBloc, CartState>(
      listenWhen: (a, b) =>
          a.customerPhone != b.customerPhone ||
          a.customerName != b.customerName ||
          a.deliveryAddress != b.deliveryAddress ||
          a.deliveryPrice != b.deliveryPrice ||
          // Комментарий тоже приходит снаружи — из шапки быстрого заказа.
          a.orderNote != b.orderNote,
      listener: (_, cart) => _syncDetailFields(cart),
      child: _panel(context),
    );
  }

  Widget _panel(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, cartState) {
        if (widget.glass) return _glassPanel(context, cartState);
        isExpanded = cartState.isExpanded ?? false;
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;

        final rail = FocusScope(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: isExpanded ? widget.expandedWidth : 103,
            height: MediaQuery.of(context).size.height,
            padding: EdgeInsets.only(bottom: bottomInset),
            decoration: const BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                bottomLeft: Radius.circular(20),
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                bottomLeft: Radius.circular(20),
              ),
              child: Stack(
                children: [
                  // Высота панели — отсюда, а не из MediaQuery: клавиатура на
                  // планшете ужимает окно приложения целиком, и считать её по
                  // экрану значит считать по тому, чего уже нет.
                  LayoutBuilder(
                    builder: (context, panel) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 20),
                        _header(context, cartState),
                        Expanded(child: _list(context, cartState)),
                        // Низ панели прокручивается, когда его некуда
                        // положить. Клавиатура на планшете забирает полэкрана,
                        // и окно приложения правда становится вдвое ниже: счёт,
                        // строка заказа и кнопка отправки переставали влезать
                        // и уезжали за край жёлто-чёрной лентой.
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: math.max(
                              0,
                              panel.maxHeight - _aboveFooter,
                            ),
                          ),
                          // Снизу вверх: кнопка отправки нужнее разбивки
                          // счёта, и уходить за край первой должна не она.
                          child: SingleChildScrollView(
                            reverse: true,
                            child: isExpanded
                                ? _expandedFooter(context, cartState)
                                : _collapsedFooter(context, cartState),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_detailsOpen && isExpanded)
                    _OrderDetailsSheet(
                      cart: cartState,
                      noteController: textController,
                      noteFocus: _noteFieldFocus,
                      addressController: _addressController,
                      addressFocus: _addressFieldFocus,
                      priceController: _priceController,
                      priceFocus: _priceFieldFocus,
                      phoneController: _phoneController,
                      phoneFocus: _phoneFieldFocus,
                      nameController: _nameController,
                      nameFocus: _nameFieldFocus,
                      onClose: () => setState(() => _detailsOpen = false),
                    ),
                ],
              ),
            ),
          ),
        );

        if (!isExpanded) {
          return AppPressable(
            onPressed: () =>
                context.read<CartBloc>().add(CartUpdateIsExpanded(true)),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              bottomLeft: Radius.circular(20),
            ),
            child: rail,
          );
        }

        return GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: rail,
        );
      },
    );
  }

  // ─── «Стекло» ───────────────────────────────────────────────────────────

  /// Экран заказа целиком: меню (или панель «Детали» на его месте), чек и
  /// колонка действий — как на макетах `GlassOrder` и `GlassNewDelivery`.
  ///
  /// Логика та же, что у панели: те же события корзины, та же отправка,
  /// те же условия (право создавать заказы, пустая корзина, идёт отправка).
  /// Кнопки «свернуть» здесь нет — сворачивать чек на экране заказа некуда.
  Widget _glassPanel(BuildContext context, CartState cart) {
    isExpanded = true;
    final l10n = l10nOf(context);
    final g = GlassLayout.of(context);
    final hasItems = cart.items.isNotEmpty;
    final canCreate =
        context.watch<AuthProvider>().user?.canCreateOrders ?? false;
    final sending = cart.isCreatingOrder || _sending;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final menu = widget.menu;

    final details = _detailsOpen
        ? Padding(
            // Панель поднимается над системной клавиатурой.
            padding: EdgeInsets.only(bottom: bottomInset),
            child: _OrderDetailsSheet(
              glass: true,
              cart: cart,
              noteController: textController,
              noteFocus: _noteFieldFocus,
              addressController: _addressController,
              addressFocus: _addressFieldFocus,
              priceController: _priceController,
              priceFocus: _priceFieldFocus,
              phoneController: _phoneController,
              phoneFocus: _phoneFieldFocus,
              nameController: _nameController,
              nameFocus: _nameFieldFocus,
              onClose: () => setState(() => _detailsOpen = false),
            ),
          )
        : null;

    final check = GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: GlassSurface(
        radius: AppRadius.card,
        clip: true,
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, panel) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassCheckHead(
                title: l10n.basket,
                chip: orderTypeLabel(l10n, cart.orderType),
              ),
              const SizedBox(height: AppSpace.g4),
              Expanded(child: _glassList(context, cart)),
              // Низ чека прокручивается, когда его некуда положить, и
              // уходит за край не кнопка, а разбивка над ней.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: math.max(0, panel.maxHeight - _aboveFooter),
                ),
                child: SingleChildScrollView(
                  reverse: true,
                  child: _glassFooter(
                    context,
                    cart,
                    hasItems: hasItems,
                    canCreate: canCreate,
                    sending: sending,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final actions = GlassActionColumn(
      bottom: widget.onBack == null
          ? null
          : GlassActionTile(
              key: const ValueKey('order-glass-back'),
              label: widget.backLabel ?? l10n.back,
              icon: Icons.arrow_back,
              onPressed: widget.onBack,
            ),
      children: [
        GlassActionTile(
          key: const ValueKey('order-glass-details'),
          label: l10n.orderGlassDetails,
          icon: Icons.tune,
          tone: _detailsOpen ? GlassTileTone.selected : GlassTileTone.glass,
          onPressed: () => setState(() => _detailsOpen = !_detailsOpen),
        ),
        GlassActionTile(
          key: const ValueKey('order-glass-clear'),
          label: l10n.orderGlassClear,
          icon: Icons.delete_outline,
          tone: GlassTileTone.danger,
          onPressed: hasItems
              ? () => context.read<CartBloc>().add(CartClear())
              : null,
        ),
      ],
    );

    return PopScope(
      // Системная «назад» при открытой панели «Детали» закрывает панель, а
      // не экран.
      canPop: !_detailsOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _detailsOpen) setState(() => _detailsOpen = false);
      },
      child: _glassRow(g, menu, details, check, actions),
    );
  }

  Widget _glassRow(
    GlassLayout g,
    Widget? menu,
    Widget? details,
    Widget check,
    Widget actions,
  ) {
    return FocusScope(
      child: Row(
        mainAxisSize: menu == null ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (menu != null) ...[
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Меню остаётся в дереве: раздел и страница не теряются,
                  // пока открыта панель.
                  Offstage(offstage: details != null, child: menu),
                  ?details,
                ],
              ),
            ),
            SizedBox(width: g.screenPad),
          ],
          SizedBox(
            width: widget.expandedWidth,
            child: menu == null && details != null ? details : check,
          ),
          SizedBox(width: g.screenPad),
          SizedBox(width: g.actionTileWidth, child: actions),
        ],
      ),
    );
  }

  /// Сведения о заказе строками над блюдами — как в чеке макета
  /// `GlassOrderDelivery`. Любая строка открывает панель «Детали».
  List<Widget> _glassInfo(BuildContext context, CartState cart) {
    final l10n = l10nOf(context);
    void open() => setState(() => _detailsOpen = true);
    final phone = cart.customerPhone?.trim() ?? '';
    final name = cart.customerName?.trim() ?? '';
    final address = cart.deliveryAddress?.trim() ?? '';
    final note = cart.orderNote?.trim() ?? '';
    final when = cart.scheduledFor;
    final phoneRow = GlassInfoRow(
      icon: Icons.phone_outlined,
      title: phone.isEmpty
          ? l10n.orderGlassEnterPhone
          : '+993 ${turkmenPhoneDisplay(phone)}',
      subtitle: name.isEmpty ? null : name,
      onTap: open,
    );

    final rows = <Widget>[
      switch (cart.orderType) {
        OrderType.dineIn => GlassInfoRow(
          icon: Icons.table_restaurant_outlined,
          title: cart.tableNumber ?? l10n.chooseTable,
          subtitle: phone.isEmpty
              ? null
              : [
                  '+993 ${turkmenPhoneDisplay(phone)}',
                  if (name.isNotEmpty) name,
                ].join(' · '),
          onTap: open,
        ),
        OrderType.staff => GlassInfoRow(
          icon: Icons.person_outline,
          title: name.isEmpty ? l10n.staffForWhom : name,
          onTap: open,
        ),
        _ => phoneRow,
      },
      if (cart.orderType == OrderType.delivery)
        GlassInfoRow(
          icon: Icons.location_on_outlined,
          title: address.isEmpty ? l10n.orderGlassEnterAddress : address,
          subtitle: [
            cart.deliveryRegion?.name ?? l10n.deliveryRegionNone,
            if (cart.deliveryRegion == null && cart.deliveryPrice == null)
              l10n.orderGlassRegionOwnPrice,
          ].join(' · '),
          onTap: open,
        ),
      if (when != null)
        GlassInfoRow(
          icon: Icons.schedule,
          title: l10n.orderGlassCookBy(scheduledTime(when)),
          onTap: open,
        ),
      if (note.isNotEmpty)
        GlassInfoRow(icon: Icons.chat_bubble_outline, title: note, onTap: open),
    ];
    return [
      for (final row in rows) ...[row, const SizedBox(height: AppSpace.g2)],
    ];
  }

  Widget _glassList(BuildContext context, CartState cart) {
    final l10n = l10nOf(context);
    final info = _glassInfo(context, cart);
    if (cart.items.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            flex: 0,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: info,
              ),
            ),
          ),
          Expanded(child: GlassCheckEmpty(label: l10n.orderGlassBasketEmpty)),
        ],
      );
    }

    final dishes = cart.items.fold(0.0, (sum, item) => sum + item.lineTotal);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...info,
          GlassCheckCaption(
            label: l10n.orderGlassCartLines,
            value: Money.format(dishes),
            accent: true,
          ),
          for (final item in cart.items)
            CartItemCard(item: item, isSmall: false, glass: true),
        ],
      ),
    );
  }

  Widget _glassFooter(
    BuildContext context,
    CartState cart, {
    required bool hasItems,
    required bool canCreate,
    required bool sending,
  }) {
    final l10n = l10nOf(context);
    final missing = _missingDetails(l10n, cart);
    final isDelivery = cart.orderType == OrderType.delivery;
    final dishes = cart.items.fold(0.0, (sum, item) => sum + item.lineTotal);
    final fee = isDelivery
        ? (cart.deliveryPrice ??
              cart.quote?.deliveryFee ??
              cart.deliveryRegion?.fee)
        : null;
    final discounted = cart.quote?.hasDiscount ?? false;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const GlassHair(),
        const SizedBox(height: AppSpace.g4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // «Блюда» — когда итог от них отличается или чек пуст; при
              // скидке ту же сумму называет «Подытог» разбивки.
              if (!discounted && (isDelivery || !hasItems))
                GlassSumRow(
                  label: l10n.orderGlassDishes,
                  value: Money.format(dishes),
                ),
              if (hasItems) _QuoteBreakdown(quote: cart.quote, glass: true),
              if (isDelivery && fee != null && fee > 0)
                GlassSumRow(
                  label: [
                    l10n.orderTypeDelivery,
                    ?cart.deliveryRegion?.name,
                  ].join(' · '),
                  value: Money.format(fee),
                ),
              // Цену поездки касса не знает — её назначит филиал.
              if (isDelivery && fee == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    l10n.orderGlassFeeFromBranch,
                    style: AppStyle.caption.copyWith(
                      color: AppColors.ink3,
                      fontWeight: FontWeight.w600,
                      height: 17 / 13,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (hasItems) ...[
          TableBillChoice(cart: cart),
          // За столами следим: игру могли начать с другой кассы, пока
          // набирали заказ.
          BlocBuilder<TablesControlBloc, TablesControlState>(
            builder: (context, _) {
              final table = _gameTable(cart);
              if (table == null) return const SizedBox.shrink();
              return _GameSwitch(
                pricePerHour: table.pricePerHour,
                value: _withGame,
                onChanged: sending
                    ? null
                    : (on) => setState(() => _withGame = on),
              );
            },
          ),
        ],
        // Пустому чеку с известной ценой поездки итог не пишем, как и
        // раньше: он был бы ценой поездки без единого блюда. Без неё — ноль.
        if (hasItems || fee == null || fee <= 0)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: GlassTotalRow(
              label: l10n.total,
              // Цифра сервера, когда он ответил: он знает про акции.
              value: Money.format(
                hasItems ? (cart.quote?.total ?? cart.totalAmount) : 0,
              ),
            ),
          ),
        // Пока открыта панель «Детали», красная кнопка на экране — её
        // «Готово»; «На кухню» возвращается вместе с меню.
        if (hasItems && canCreate && !_detailsOpen) ...[
          const SizedBox(height: AppSpace.g4),
          GlassPrimaryButton(
            key: const ValueKey('order-glass-send'),
            label: l10n.orderGlassSend,
            sub: Money.format(cart.quote?.total ?? cart.totalAmount),
            icon: Icons.send_outlined,
            busy: sending,
            onPressed: sending ? null : createOrder,
          ),
          // Чего заказу не хватает — тут же, под кнопкой.
          if (missing.isNotEmpty)
            Padding(
              key: const ValueKey('order-glass-missing'),
              padding: const EdgeInsets.only(top: AppSpace.g2),
              child: Text(
                l10n.orderDetailsMissing(missing.join(' ${l10n.listJoinAnd} ')),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppStyle.caption.copyWith(
                  color: AppColors.tintInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ],
    );
  }

  int _dishCount(CartState cart) =>
      cart.items.fold(0, (sum, item) => sum + item.quantity);

  Widget _header(BuildContext context, CartState cart) {
    final l10n = l10nOf(context);
    final dishes = _dishCount(cart);

    if (!isExpanded) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
        child: Column(
          children: [
            GlassGlyph.of(
              Icons.shopping_basket_outlined,
              size: 24,
              color: cart.items.isEmpty
                  ? AppColors.borderStrong
                  : AppColors.grayscale500,
            ),
            if (cart.items.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                l10n.dishesCount(dishes),
                style: AppStyle.b3Semibold.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Row(
        children: [
          const GlassGlyph.of(
            Icons.shopping_basket_outlined,
            size: 22,
            color: AppColors.grayscale500,
          ),
          const SizedBox(width: 10),
          // Expanded, а не Spacer между двумя жёсткими подписями: на узкой
          // панели быстрого заказа «Корзина» и «3 блюда» вместе с кнопкой
          // очистки не помещались по-русски, и строка переполнялась. Теперь
          // уступает заголовок — счёт блюд короткий и сам себя объясняет.
          Expanded(
            child: Text(
              l10n.basket,
              style: AppStyle.h4Semibold.copyWith(color: AppColors.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            l10n.dishesCount(dishes),
            style: AppStyle.b2Medium.copyWith(color: AppColors.textTertiary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (cart.items.isNotEmpty) ...[
            const SizedBox(width: 10),
            AppPressable(
              onPressed: () => context.read<CartBloc>().add(CartClear()),
              borderRadius: BorderRadius.circular(AppRadius.r10),
              child: Container(
                height: 32,
                width: 32,
                decoration: BoxDecoration(
                  color: AppColors.backgroundErrorSoft,
                  borderRadius: BorderRadius.circular(AppRadius.r10),
                ),
                child: const GlassGlyph.of(
                  Icons.delete_outline,
                  size: 18,
                  color: AppColors.accentRed,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _list(BuildContext context, CartState cart) {
    final l10n = l10nOf(context);

    if (cart.items.isEmpty) {
      return Center(
        child: isExpanded
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const GlassGlyph.of(
                    Icons.lunch_dining_outlined,
                    size: 24,
                    color: AppColors.grayscale500,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.noDishes,
                    style: AppStyle.b3Medium.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              )
            // Sideways in the 103px rail: there is no width for a sentence,
            // and an empty basket has no reason to shout in orange.
            : RotatedBox(
                quarterTurns: 3,
                child: Text(
                  l10n.basketEmpty,
                  style: AppStyle.b3Medium.copyWith(color: AppColors.textFaint),
                ),
              ),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: 20, top: isExpanded ? 0 : 4),
      child: Column(
        children: [
          for (final item in cart.items)
            CartItemCard(item: item, isSmall: !isExpanded),
        ],
      ),
    );
  }

  /// Collapsed: the running total and the way in. Rounded on purpose — the
  /// exact figure is one tap away and 103px is not the place for decimals.
  Widget _collapsedFooter(BuildContext context, CartState cart) {
    final hasItems = cart.items.isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: hasItems ? AppColors.grayscale100 : Colors.transparent,
          ),
        ),
      ),
      child: Column(
        children: [
          if (hasItems) ...[
            Text(
              cart.totalAmount.round().toString(),
              style: AppStyle.b1Semibold.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                height: 22 / 16,
              ),
            ),
            Text(
              Money.currency,
              style: AppStyle.b4Regular.copyWith(color: AppColors.textFaint),
            ),
            const SizedBox(height: 10),
          ],
          AppPressable(
            onPressed: toggleCartSize,
            borderRadius: BorderRadius.circular(AppRadius.r14),
            child: Container(
              height: 52,
              width: 64,
              decoration: BoxDecoration(
                color: hasItems ? AppColors.accentBrand : AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.r14),
                border: hasItems
                    ? null
                    : Border.all(color: AppColors.borderDefault),
              ),
              child: GlassGlyph.of(
                Icons.keyboard_double_arrow_left,
                size: 20,
                color: hasItems ? AppColors.textOnBrand : AppColors.textFaint,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Expanded: everything the cashier sets about the order folds into one row.
  ///
  /// It used to be a stack of six — delivery price, note, three order-type
  /// buttons, a table dropdown and an address field — all of it on screen at
  /// once whether the order was a delivery or not, and the dish list got
  /// whatever was left.
  Widget _expandedFooter(BuildContext context, CartState cart) {
    final hasItems = cart.items.isNotEmpty;
    final canCreate =
        context.watch<AuthProvider>().user?.canCreateOrders ?? false;
    final sending = cart.isCreatingOrder || _sending;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.borderDefault)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasItems) ...[
            _QuoteBreakdown(quote: cart.quote),
            TableBillChoice(cart: cart),
            // За столами следим: игру могли начать с другой кассы, пока
            // набирали заказ.
            BlocBuilder<TablesControlBloc, TablesControlState>(
              builder: (context, _) {
                final table = _gameTable(cart);
                if (table == null) return const SizedBox.shrink();
                return _GameSwitch(
                  pricePerHour: table.pricePerHour,
                  value: _withGame,
                  onChanged: sending
                      ? null
                      : (on) => setState(() => _withGame = on),
                );
              },
            ),
            _DetailsRow(
              cart: cart,
              onOpen: () => setState(() => _detailsOpen = true),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              // Alone in the row when there is nothing to send, so it takes
              // the width rather than leaving a stub beside dead space.
              _flexIf(
                !(hasItems && canCreate),
                AppPressable(
                  onPressed: toggleCartSize,
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                  child: Container(
                    height: 56,
                    width: hasItems && canCreate ? 48 : null,
                    decoration: BoxDecoration(
                      color: AppColors.backgroundDefault,
                      borderRadius: BorderRadius.circular(AppRadius.r12),
                    ),
                    child: const GlassGlyph.of(
                      Icons.keyboard_double_arrow_right,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              if (hasItems && canCreate) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: AppPressable(
                    onPressed: sending ? null : createOrder,
                    borderRadius: BorderRadius.circular(AppRadius.r12),
                    child: Container(
                      height: 56,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: cart.isValid
                            ? AppColors.accentBrand
                            : AppColors.grayscale300,
                        borderRadius: BorderRadius.circular(AppRadius.r12),
                      ),
                      child: Row(
                        children: [
                          if (sending) ...[
                            const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Flexible(
                            child: Text(
                              l10nOf(context).total,
                              style: AppStyle.b1Medium.copyWith(
                                color: AppColors.textOnBrand,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            // The server's figure once it has answered: it
                            // knows about the promotions, and it is what the
                            // guest will be charged.
                            Money.format(cart.quote?.total ?? cart.totalAmount),
                            style: AppStyle.b1Semibold.copyWith(
                              color: AppColors.textOnBrand,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// [child], stretched across the row when [expand] — a Row child cannot ask
  /// for infinite width, only for a share of what is there.
  Widget _flexIf(bool expand, Widget child) =>
      expand ? Expanded(child: child) : child;
}

/// What the server took off this basket, named.
///
/// Shown only when something came off: on an ordinary basket there is nothing
/// to say, and a row of zeroes above the send button is noise in front of the
/// one figure that matters. Nothing is shown while a quote is in flight
/// either — the previous answer stands until the new one lands, so the panel
/// does not flicker between figures as a cashier taps through a round.
class _QuoteBreakdown extends StatelessWidget {
  const _QuoteBreakdown({required this.quote, this.glass = false});

  final CartQuote? quote;

  /// Строки в облике «Стекло» — те же, другим шрифтом.
  final bool glass;

  Widget _row({required String label, required String value, Color? tone}) =>
      glass
      ? GlassSumRow(label: label, value: value, tone: tone)
      : _QuoteRow(label: label, value: value, tone: tone);

  @override
  Widget build(BuildContext context) {
    final q = quote;
    if (q == null) return const SizedBox.shrink();
    final nudges = q.nearly.where((n) => n.isMoney || n.isUnits).toList();
    if (!q.hasDiscount && nudges.isEmpty) return const SizedBox.shrink();
    final l10n = l10nOf(context);

    return Padding(
      padding: EdgeInsets.only(bottom: glass ? 4 : 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // What the basket is one dish away from. A cashier reading it out
          // is how a cafe sells the offer it bothered to write.
          for (final nudge in nudges)
            _row(
              label: nudge.isUnits
                  ? l10n.promoAddMoreFree(nudge.shortfallUnits ?? 1)
                  : l10n.promoSpendMore(
                      Money.format(nudge.shortfallAmount ?? 0),
                      nudge.name.isEmpty ? l10n.discount : nudge.name,
                    ),
              value: '',
              tone: AppColors.accentBrand,
            ),
          if (q.hasDiscount)
            _row(label: l10n.subtotal, value: Money.format(q.subtotal)),
          // A line per promotion, under its own name. Falls back to the plain
          // word when the server sent a total it did not attribute — a
          // discount applied by hand, for one.
          if (q.hasDiscount && q.promotions.isEmpty)
            _row(
              label: l10n.discount,
              value: '-${Money.format(q.discountTotal)}',
              tone: AppColors.textSuccess,
            )
          else
            for (final promo in q.hasDiscount ? q.promotions : const [])
              _row(
                label: promo.name.isEmpty ? l10n.discount : promo.name,
                value: '-${Money.format(promo.amount)}',
                tone: AppColors.textSuccess,
              ),
          // Only with two or more: one line and the total already says it.
          if (q.saving != null)
            _row(
              label: l10n.youSave,
              value: Money.format(q.saving!),
              tone: AppColors.textSuccess,
            ),
          if (q.serviceCharge > 0)
            _row(
              label: l10n.serviceCharge,
              value: Money.format(q.serviceCharge),
            ),
        ],
      ),
    );
  }
}

class _QuoteRow extends StatelessWidget {
  const _QuoteRow({required this.label, required this.value, this.tone});

  final String label;
  final String value;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppStyle.paraSm.copyWith(color: AppColors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          Text(
            value,
            style: AppStyle.labelSm.copyWith(
              color: tone ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// «Бильярд · 50.00 в час»: гости заказали и сразу играют. Нажимается вся
/// строка — в переключатель пальцем на планшете ещё надо попасть.
class _GameSwitch extends StatelessWidget {
  const _GameSwitch({
    required this.pricePerHour,
    required this.value,
    required this.onChanged,
  });

  final double? pricePerHour;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final title = [
      l10n.ttBilliard,
      if (pricePerHour != null) l10n.ttPerHour(Money.amount(pricePerHour!)),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppPressable(
        key: const ValueKey('cart-game-switch'),
        onPressed: onChanged == null ? null : () => onChanged!(!value),
        borderRadius: BorderRadius.circular(AppRadius.r12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
          decoration: BoxDecoration(
            color: value
                ? AppColors.backgroundBrandSoft
                : AppColors.backgroundTertiary,
            borderRadius: BorderRadius.circular(AppRadius.r12),
            border: Border.all(
              color: value ? AppColors.accentBrand : AppColors.borderDefault,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: AppStyle.labelSm),
                    if (value)
                      Text(
                        l10n.ttBilliardHint,
                        style: AppStyle.paraXs.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              DsSwitch(
                value: value,
                onChanged: onChanged,
                semanticLabel: title,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The one row the order details collapse into, and what it says once the
/// cashier has set something.
class _DetailsRow extends StatelessWidget {
  const _DetailsRow({required this.cart, required this.onOpen});

  final CartState cart;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final note = cart.orderNote?.trim() ?? '';
    final phone = cart.customerPhone?.trim() ?? '';
    final address = cart.deliveryAddress?.trim() ?? '';
    final touched =
        cart.orderType != OrderType.dineIn ||
        cart.tableId != null ||
        note.isNotEmpty ||
        phone.isNotEmpty ||
        address.isNotEmpty;

    if (!touched) {
      return AppPressable(
        onPressed: onOpen,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.r12),
            border: Border.all(color: AppColors.borderDefault),
          ),
          child: Row(
            children: [
              Text(
                l10n.orderDetails,
                style: AppStyle.b2Semibold.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  l10n.orderDetailsUntouched,
                  style: AppStyle.b3Medium.copyWith(
                    color: AppColors.textTertiary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              const GlassGlyph.of(
                Icons.chevron_right,
                size: 18,
                color: AppColors.textFaint,
              ),
            ],
          ),
        ),
      );
    }

    // What the order cannot go without. `isValid` on the state decides the
    // same thing for the button; this names it, so the cashier is not left
    // pressing a dead button and guessing.
    final fee = cart.orderType == OrderType.delivery
        ? (cart.quote?.deliveryFee ?? cart.deliveryRegion?.fee ?? 0)
        : 0.0;
    final missing = _missingDetails(l10n, cart);

    return AppPressable(
      onPressed: onOpen,
      borderRadius: BorderRadius.circular(AppRadius.r12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primary50,
          borderRadius: BorderRadius.circular(AppRadius.r12),
          border: Border.all(color: AppColors.accentBrand),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    [
                      orderTypeLabel(l10n, cart.orderType),
                      if (cart.tableNumber != null) cart.tableNumber!,
                      // Под маской, как в поле: в корзине номер лежит
                      // целиком, с кодом страны, и строкой `+99362363231`
                      // читается хуже, чем `62 363231`.
                      if (phone.isNotEmpty) turkmenPhoneDisplay(phone),
                      // Сколько стоит поездка. Цену назначает филиал, касса
                      // её больше не вводит — и, не скажи мы её здесь, счёт
                      // оказывался бы больше блюд без единого слова почему.
                      if (fee > 0) Money.format(fee),
                    ].join(' · '),
                    style: AppStyle.b2Semibold.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (address.isNotEmpty || cart.deliveryRegion != null)
                    Text(
                      [
                        ?cart.deliveryRegion?.name,
                        if (address.isNotEmpty) address,
                      ].join(', '),
                      style: AppStyle.b3Medium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (note.isNotEmpty)
                    Text(
                      '«$note»',
                      style: AppStyle.b3Medium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (missing.isNotEmpty)
                    Text(
                      // Союз берётся из перевода: по-английски строка читалась
                      // «Please add address и Phone».
                      l10n.orderDetailsMissing(
                        missing.join(' ${l10n.listJoinAnd} '),
                      ),
                      style: AppStyle.b3Semibold.copyWith(
                        color: AppColors.textError,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              l10n.change,
              style: AppStyle.b3Semibold.copyWith(color: AppColors.accentBrand),
            ),
          ],
        ),
      ),
    );
  }
}

/// How the order is served, where it goes, and anything the guest said — as a
/// sheet over the basket rather than a permanent stack under it.
///
/// Only the fields the chosen serving method actually needs are on screen: a
/// dine-in order has no address, a delivery has no table.
class _OrderDetailsSheet extends StatefulWidget {
  const _OrderDetailsSheet({
    required this.cart,
    required this.noteController,
    required this.noteFocus,
    required this.addressController,
    required this.addressFocus,
    required this.priceController,
    required this.priceFocus,
    required this.phoneController,
    required this.phoneFocus,
    required this.nameController,
    required this.nameFocus,
    required this.onClose,
    this.glass = false,
  });

  /// Панель «Стекла» на месте меню вместо листа поверх корзины. Поля, их
  /// события и подсказки гостей — те же.
  final bool glass;

  final CartState cart;
  final TextEditingController noteController;

  /// Чтобы чужая правка не уводила каретку посреди набора.
  final FocusNode noteFocus;
  final TextEditingController addressController;
  final FocusNode addressFocus;
  final TextEditingController priceController;
  final FocusNode priceFocus;
  final TextEditingController phoneController;
  final FocusNode phoneFocus;
  final TextEditingController nameController;
  final FocusNode nameFocus;
  final VoidCallback onClose;

  @override
  State<_OrderDetailsSheet> createState() => _OrderDetailsSheetState();
}

class _OrderDetailsSheetState extends State<_OrderDetailsSheet> {
  final _guests = CustomersApiService.instance;

  /// Кого филиал знает под набранным номером. Пусто — подсказок нет: либо
  /// цифр мало, либо такого гостя здесь ещё не было.
  List<GuestHit> _hits = const [];
  Timer? _ask;

  /// Номер, на который уже ответили. Пока кассир набирает дальше, лишних
  /// запросов на тот же номер не уходит.
  String _asked = '';

  @override
  void dispose() {
    _ask?.cancel();
    super.dispose();
  }

  /// Спрашиваем бокс не на каждую цифру, а когда кассир на мгновение замер:
  /// номер набирают быстро, и восемь запросов подряд — это восемь списков,
  /// приходящих уже не в том порядке.
  void _lookUp(String raw) {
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

  /// Гость выбран: подставляем всё, что про него знаем, и подсказки убираем.
  ///
  /// В поле телефона кладём местные цифры — маска показывает номер без кода
  /// страны, — а в корзину уходит номер целиком.
  void _pick(GuestHit hit) {
    final bloc = context.read<CartBloc>();
    final digits = hit.phone.replaceAll(RegExp(r'\D'), '');
    final local = digits.startsWith('993') ? digits.substring(3) : digits;
    widget.phoneController.text = TurkmenLocalPhoneFormatter.format(local);
    bloc.add(CartUpdateCustomerPhone(turkmenPhoneOrPartial(local)));
    if (hit.name != null) {
      widget.nameController.text = hit.name!;
      bloc.add(CartUpdateCustomerName(hit.name!));
    }
    if (hit.address != null && widget.cart.orderType == OrderType.delivery) {
      widget.addressController.text = hit.address!;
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

  /// Цифра с панели под полем телефона: то же, что набор в самом поле —
  /// маска, событие корзины и поиск знакомого гостя.
  void _setPhone(String localDigits) {
    if (localDigits.length > TurkmenLocalPhoneFormatter.localDigitsLength) {
      return;
    }
    final text = TurkmenLocalPhoneFormatter.format(localDigits);
    widget.phoneController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    context.read<CartBloc>().add(
      CartUpdateCustomerPhone(turkmenPhoneOrPartial(text)),
    );
    _lookUp(text);
  }

  String get _phoneDigits =>
      widget.phoneController.text.replaceAll(RegExp(r'\D'), '');

  Widget _glass(BuildContext context, AppLocalizations l10n) {
    final cart = widget.cart;
    final bloc = context.read<CartBloc>();
    final type = cart.orderType;
    final isDelivery = type == OrderType.delivery;
    final isStaff = type == OrderType.staff;
    final narrow = GlassLayout.of(context).narrow;

    Widget pair(Widget a, Widget b, {int flexA = 5, int flexB = 4}) => narrow
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [a, const SizedBox(height: 12), b],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(flex: flexA, child: a),
              const SizedBox(width: 10),
              Expanded(flex: flexB, child: b),
            ],
          );

    final name = isStaff
        ? GlassField(
            key: const ValueKey('header-staff-name'),
            label: l10n.orderTypeStaff,
            controller: widget.nameController,
            focusNode: widget.nameFocus,
            hint: l10n.staffForWhom,
            icon: Icons.person_outline,
            keyboardMark: true,
            onChanged: (v) => bloc.add(CartUpdateCustomerName(v)),
          )
        : GlassField(
            key: const ValueKey('header-name'),
            label: l10n.guestNameLabel,
            controller: widget.nameController,
            focusNode: widget.nameFocus,
            hint: l10n.orderGlassGuestName,
            icon: Icons.person_outline,
            keyboardMark: true,
            onChanged: (v) => bloc.add(CartUpdateCustomerName(v)),
          );

    final address = GlassField(
      key: const ValueKey('header-address'),
      label: l10n.deliveryAddressLabel,
      controller: widget.addressController,
      focusNode: widget.addressFocus,
      hint: l10n.deliveryAddressLabel,
      icon: Icons.location_on_outlined,
      keyboardMark: true,
      onChanged: (v) => bloc.add(CartUpdateDeliveryAddress(v)),
    );

    return GlassDetailsPanel(
      title: l10n.orderDetails,
      subtitle: [
        orderTypeLabel(l10n, type),
        if (isDelivery) l10n.orderGlassDetailsDeliveryHint,
      ].join(' · '),
      doneLabel: l10n.done,
      onDone: widget.onClose,
      backspaceLabel: l10n.kbBackspace,
      onDigit: (d) => _setPhone(_phoneDigits + d),
      onBackspace: () {
        final digits = _phoneDigits;
        if (digits.isNotEmpty) {
          _setPhone(digits.substring(0, digits.length - 1));
        }
      },
      // Имя и телефон спрашиваем у любого заказа, кроме «Персонала».
      phone: isStaff
          ? null
          : GlassField(
              key: const ValueKey('header-phone'),
              label: l10n.phone,
              controller: widget.phoneController,
              focusNode: widget.phoneFocus,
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
              onChanged: (v) {
                bloc.add(CartUpdateCustomerPhone(turkmenPhoneOrPartial(v)));
                _lookUp(v);
              },
            ),
      hits: [
        for (final hit in _hits)
          GlassGuestHit(
            title: [
              hit.name ?? l10n.guestNoName,
              hit.ordersHere > 0
                  ? l10n.guestOrdersHere(hit.ordersHere)
                  : l10n.guestNewHere,
            ].join(' · '),
            subtitle: hit.address == null
                ? hit.phone
                : '${hit.phone} · ${hit.address}',
            onTap: () => _pick(hit),
          ),
      ],
      fields: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassFieldLabel(l10n.servingMethod),
            const SizedBox(height: 6),
            GlassSegments<OrderType>(
              value: type,
              items: [
                for (final t in OrderType.values) (t, orderTypeLabel(l10n, t)),
              ],
              onChanged: (t) => bloc.add(CartUpdateOrderType(t)),
            ),
          ],
        ),
        if (type == OrderType.dineIn)
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassFieldLabel(l10n.chooseTable),
              const SizedBox(height: 6),
              _TablePicker(selectedId: cart.tableId),
            ],
          ),
        // Приготовить к 18:30 — за столом, с собой или в доставку.
        pair(name, const ScheduledForField(key: ValueKey('header-scheduled'))),
        if (isDelivery)
          // Цена поездки: пусто — её назначает филиал. С районом цену
          // назначает служба, и своего поля у неё нет.
          cart.deliveryRegion == null
              ? pair(
                  address,
                  GlassField(
                    key: const ValueKey('header-delivery-price'),
                    label: l10n.deliveryPrice,
                    controller: widget.priceController,
                    focusNode: widget.priceFocus,
                    hint: l10n.deliveryPriceFromBranch,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    onChanged: (v) =>
                        bloc.add(CartUpdateDeliveryPrice(priceOrNull(v))),
                  ),
                  flexA: 3,
                  flexB: 2,
                )
              : address,
        if (isDelivery)
          GlassRegionGrid(
            selected: cart.deliveryRegion,
            onChanged: (r) => bloc.add(CartUpdateDeliveryRegion(r)),
          ),
        // Заметка нужна любому заказу: «без лука», «позвонить за десять
        // минут».
        GlassField(
          key: const ValueKey('header-note'),
          label: l10n.comment,
          controller: widget.noteController,
          focusNode: widget.noteFocus,
          hint: l10n.notesPlaceholder,
          icon: Icons.chat_bubble_outline,
          keyboardMark: true,
          onChanged: (v) => bloc.add(CartUpdateNote(v)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = widget.cart;
    final noteController = widget.noteController;
    final noteFocus = widget.noteFocus;
    final addressController = widget.addressController;
    final addressFocus = widget.addressFocus;
    final priceController = widget.priceController;
    final priceFocus = widget.priceFocus;
    final phoneController = widget.phoneController;
    final phoneFocus = widget.phoneFocus;
    final nameController = widget.nameController;
    final nameFocus = widget.nameFocus;
    final onClose = widget.onClose;
    final l10n = l10nOf(context);
    final isDelivery = cart.orderType == OrderType.delivery;
    final isDineIn = cart.orderType == OrderType.dineIn;

    if (widget.glass) return _glass(context, l10n);

    return Positioned.fill(
      child: Stack(
        children: [
          GestureDetector(
            onTap: onClose,
            child: ColoredBox(
              color: AppColors.black.withValues(alpha: 0.28),
              child: const SizedBox.expand(),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              decoration: const BoxDecoration(
                color: AppColors.solid,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.card),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x240E121B),
                    blurRadius: 32,
                    offset: Offset(0, -12),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.orderDetails,
                            style: AppStyle.b1Semibold.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        AppPressable(
                          onPressed: onClose,
                          borderRadius: BorderRadius.circular(AppRadius.r10),
                          child: Container(
                            height: 32,
                            width: 32,
                            decoration: BoxDecoration(
                              color: AppColors.backgroundDefault,
                              borderRadius: BorderRadius.circular(
                                AppRadius.r10,
                              ),
                            ),
                            child: const GlassGlyph.of(
                              Icons.close,
                              size: 16,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _FieldLabel(l10n.servingMethod),
                    const SizedBox(height: 6),
                    _OrderTypeSegments(selected: cart.orderType),
                    if (isDineIn) ...[
                      const SizedBox(height: 12),
                      _FieldLabel(l10n.chooseTable),
                      const SizedBox(height: 6),
                      _TablePicker(selectedId: cart.tableId),
                    ],
                    // «Персонал»: вместо телефона — кому заказ. Не
                    // обязательно, но в конце дня по нему и смотрят.
                    if (cart.orderType == OrderType.staff) ...[
                      const SizedBox(height: 12),
                      _FieldLabel(l10n.orderTypeStaff),
                      const SizedBox(height: 6),
                      _SheetField(
                        controller: nameController,
                        focusNode: nameFocus,
                        hint: l10n.staffForWhom,
                        onChanged: (v) => context.read<CartBloc>().add(
                          CartUpdateCustomerName(v),
                        ),
                      ),
                    ],
                    // Имя и телефон спрашиваем у любого заказа, не только у
                    // доставки: по телефону гостя узнаёт и зал, а без этого
                    // в CRM попадает одна доставка — девять гостей зала из
                    // десяти остаются безымянными.
                    if (cart.orderType != OrderType.staff) ...[
                      const SizedBox(height: 12),
                      _FieldLabel(l10n.guestNameLabel),
                      const SizedBox(height: 6),
                      _SheetField(
                        controller: nameController,
                        focusNode: nameFocus,
                        hint: l10n.guestNameLabel,
                        onChanged: (v) => context.read<CartBloc>().add(
                          CartUpdateCustomerName(v),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _FieldLabel(l10n.fieldPhone),
                      const SizedBox(height: 6),
                      // Маска та же, что на входе в кассу: код страны стоит
                      // отдельной неподвижной частью, а набранное само
                      // разбивается на `## ######`. Раньше тут было голое
                      // поле с подсказкой `+993 __ ______`, и набранное
                      // оставалось сплошной строкой цифр — ни на номер
                      // непохоже, ни с тем, что показывают остальные экраны,
                      // не сходится.
                      _SheetField(
                        // Под маской показываем местные цифры, а в корзину
                        // кладём номер целиком, с кодом страны.
                        controller: phoneController,
                        focusNode: phoneFocus,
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
                          _lookUp(v);
                        },
                      ),
                      // Кого филиал знает под этим номером. Строками прямо
                      // под полем, а не выпадающим списком поверх: на кассе
                      // такого нигде нет, и под пальцем он закрывает то
                      // самое поле, которое набирают.
                      for (final hit in _hits)
                        _GuestHitRow(hit: hit, onTap: () => _pick(hit)),
                    ],
                    if (isDelivery) ...[
                      const SizedBox(height: 12),
                      _FieldLabel(l10n.deliveryAddressLabel),
                      const SizedBox(height: 6),
                      _SheetField(
                        controller: addressController,
                        focusNode: addressFocus,
                        hint: l10n.deliveryAddressLabel,
                        onChanged: (v) => context.read<CartBloc>().add(
                          CartUpdateDeliveryAddress(v),
                        ),
                      ),
                      DeliveryRegionField(
                        selected: cart.deliveryRegion,
                        padding: const EdgeInsets.only(top: 12),
                        header: Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: _FieldLabel(l10n.deliveryRegion),
                        ),
                        onChanged: (r) => context.read<CartBloc>().add(
                          CartUpdateDeliveryRegion(r),
                        ),
                      ),
                    ],
                    if (isDelivery && cart.deliveryRegion == null) ...[
                      const SizedBox(height: 12),
                      _FieldLabel(l10n.deliveryPrice),
                      const SizedBox(height: 6),
                      // Пусто — цену поездки назначает филиал, как и было.
                      // Своей цифры касса здесь не предлагает: предложенная
                      // однажды десятка и была тем, из-за чего цену у неё
                      // забрали.
                      _SheetField(
                        controller: priceController,
                        focusNode: priceFocus,
                        hint: l10n.deliveryPriceFromBranch,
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
                    ],
                    const SizedBox(height: 12),
                    _FieldLabel(l10n.comment),
                    const SizedBox(height: 6),
                    _SheetField(
                      controller: noteController,
                      focusNode: noteFocus,
                      hint: l10n.notesPlaceholder,
                      height: 76,
                      maxLines: 3,
                      onChanged: (v) =>
                          context.read<CartBloc>().add(CartUpdateNote(v)),
                    ),
                    const SizedBox(height: 12),
                    AppPressable(
                      onPressed: onClose,
                      borderRadius: BorderRadius.circular(AppRadius.tile),
                      child: Container(
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.selected,
                          borderRadius: BorderRadius.circular(AppRadius.tile),
                        ),
                        child: Text(
                          l10n.done,
                          style: AppStyle.buttonPrimary.copyWith(
                            color: AppColors.onSelected,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderTypeSegments extends StatelessWidget {
  const _OrderTypeSegments({required this.selected});

  final OrderType selected;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        children: [
          for (final type in OrderType.values)
            Expanded(
              child: AppPressable(
                onPressed: () =>
                    context.read<CartBloc>().add(CartUpdateOrderType(type)),
                borderRadius: BorderRadius.circular(AppRadius.full),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: type == selected
                        ? AppColors.selected
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    orderTypeLabel(l10n, type),
                    style: AppStyle.label.copyWith(
                      color: type == selected
                          ? AppColors.onSelected
                          : AppColors.ink2,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Один знакомый номер под полем телефона.
///
/// Показывает ровно то, ради чего кассир сюда смотрит: кто это, какой у него
/// номер и куда ему возили в прошлый раз. «Здесь ещё не заказывал» — про
/// гостя, которого мы знаем только по сайту: подставить его имя и адрес всё
/// равно стоит, но выдавать его за постоянного нельзя.
class _GuestHitRow extends StatelessWidget {
  const _GuestHitRow({required this.hit, required this.onTap});

  final GuestHit hit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final place = hit.address;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: AppPressable(
        onPressed: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.soft,
            borderRadius: BorderRadius.circular(AppRadius.inner),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      hit.name ?? l10n.guestNoName,
                      style: AppStyle.labelSm.copyWith(
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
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
              const SizedBox(height: 2),
              Text(
                place == null ? hit.phone : '${hit.phone} · $place',
                style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: AppStyle.caption.copyWith(
      color: AppColors.ink3,
      fontWeight: FontWeight.w800,
      letterSpacing: 13 * 0.04,
    ),
  );
}

class _SheetField extends StatefulWidget {
  const _SheetField({
    this.controller,
    this.focusNode,
    required this.hint,
    required this.onChanged,
    this.keyboardType,
    this.height = 44,
    this.maxLines = 1,
    this.inputFormatters,
    this.prefixText,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String hint;
  final ValueChanged<String> onChanged;
  final TextInputType? keyboardType;
  final double height;
  final int maxLines;

  /// Чем поле правит набранное. Телефону нужна маска — та же, что на экране
  /// входа, чтобы номер выглядел одинаково всюду в приложении.
  final List<TextInputFormatter>? inputFormatters;

  /// Неизменяемое начало строки, которое нельзя стереть: код страны.
  final String? prefixText;

  @override
  State<_SheetField> createState() => _SheetFieldState();
}

class _SheetFieldState extends State<_SheetField> {
  TextEditingController? _own;

  TextEditingController get _controller =>
      widget.controller ?? (_own ??= TextEditingController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: TextField(
        controller: _controller,
        focusNode: widget.focusNode,
        onChanged: widget.onChanged,
        keyboardType: widget.keyboardType,
        maxLines: widget.maxLines,
        inputFormatters: widget.inputFormatters,
        style: AppStyle.label.copyWith(color: AppColors.ink),
        decoration: glassFieldDecoration(
          hint: widget.hint,
          prefixText: widget.prefixText,
        ).copyWith(fillColor: AppColors.soft),
      ),
    );
  }
}

/// Без чего заказ не уйдёт — словами. То же решает `CartState.isValid` для
/// кнопки; здесь это названо, чтобы кассир не гадал.
List<String> _missingDetails(AppLocalizations l10n, CartState cart) {
  final phone = cart.customerPhone?.trim() ?? '';
  final address = cart.deliveryAddress?.trim() ?? '';
  return [
    if (cart.orderType == OrderType.dineIn && cart.tableId == null)
      l10n.fieldTable,
    if (cart.orderType == OrderType.delivery && address.isEmpty)
      l10n.fieldAddress,
    if (cart.orderType == OrderType.delivery &&
        (phone.isEmpty || cart.regionNeedsPhone))
      l10n.fieldPhone,
  ];
}

/// How an order type is written on this screen.
String orderTypeLabel(AppLocalizations l10n, OrderType type) => switch (type) {
  OrderType.dineIn => l10n.orderTypeDineIn,
  OrderType.takeaway => l10n.orderTypeTakeaway,
  OrderType.delivery => l10n.orderTypeDelivery,
  OrderType.staff => l10n.orderTypeStaff,
};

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

        final l10n = l10nOf(context);

        return DsPickerField<String>(
          label: l10n.chooseTable,
          hint: l10n.chooseTable,
          selected: tables.any((t) => t.table.id == selectedId)
              ? selectedId
              : null,
          options: [
            for (final entry in tables)
              DsPickerOption(
                value: entry.table.id,
                label: entry.table.name,
                caption: _tableCaption(l10n, entry.hall.name, entry.table),
                badge: _TableStatusPill(entry.table),
              ),
          ],
          onSelected: (id) {
            final picked = tables.where((t) => t.table.id == id).firstOrNull;
            context.read<CartBloc>().add(
              CartUpdateTableNumber(picked?.table.name, tableId: id),
            );
          },
        );
      },
    );
  }
}

/// The hall, and on a taken table what is open on it — the cashier's next
/// question after "is it free" is "how much is sitting there".
String _tableCaption(
  AppLocalizations l10n,
  String hallName,
  RestaurantTable table,
) {
  if (!table.isBusy) return hallName;
  return '$hallName · '
      '${l10n.openOrdersDue(table.openOrdersCount, Money.format(table.dueTotal))}';
}

/// Free, taken or held, in the floor grid's colours and by the same rule
/// ([RestaurantTable.floorStatus]), so the same table reads the same way in
/// both places — a seated booking is taken in both.
class _TableStatusPill extends StatelessWidget {
  const _TableStatusPill(this.table);

  final RestaurantTable table;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final status = table.floorStatus;
    return TableStatusPill(
      status: status,
      label: switch (status) {
        TableFloorStatus.occupied => l10n.tableOccupied,
        TableFloorStatus.reserved => l10n.tableReserved,
        TableFloorStatus.free => l10n.tableFree,
      },
    );
  }
}
