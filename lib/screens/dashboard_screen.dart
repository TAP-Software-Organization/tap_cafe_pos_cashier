import 'dart:async';
import 'package:tap_console/blocs/cart/cart_bloc.dart';
import 'package:tap_console/blocs/cart/cart_event.dart';
import 'package:tap_console/blocs/cart/cart_state.dart';
import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/blocs/couriers/couriers_event.dart';
import 'package:tap_console/blocs/menu/menu_bloc.dart';
import 'package:tap_console/blocs/menu/menu_event.dart';
import 'package:tap_console/blocs/menu_control/menu_control_bloc.dart';
import 'package:tap_console/blocs/menu_control/menu_control_event.dart';
import 'package:tap_console/services/settings_api_service.dart';
import 'package:tap_console/blocs/shift/shift_bloc.dart';
import 'package:tap_console/blocs/shift/shift_event.dart';
import 'package:tap_console/blocs/shift/shift_state.dart';
import 'package:tap_console/blocs/staff_control/staff_control_bloc.dart';
import 'package:tap_console/blocs/staff_control/staff_control_event.dart';
import 'package:tap_console/blocs/tables_control/tables_control_bloc.dart';
import 'package:tap_console/blocs/tables_control/tables_control_event.dart';
import 'package:tap_console/l10n/app_l10n.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/utils/tokens.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/menu_cart_sidebar.dart';
import 'package:tap_console/widgets/product_detail_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import '../providers/providers.dart';
import '../widgets/console_header.dart';
import '../widgets/licence_banner.dart';
import '../widgets/logout_button.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/console_sidebar.dart';
import '../widgets/shift_status_chip.dart';
import 'menu_tab_screen.dart';
import 'quick_order_screen.dart';
import 'new_order_start.dart';
import 'orders_control_tab_screen.dart';
import 'summary_tab_screen.dart';
import 'accounting/accounting_tab_screen.dart';
import 'reports/reports_tab_screen.dart';
import 'menu_control/menu_control_tab_screen.dart';
import 'system_settings/system_settings_tab_screen.dart';
import 'staff_control/staff_control_tab_screen.dart';
import 'guests/guests_tab_screen.dart';
import 'stock/production_tab_screen.dart';
import 'promotions_control/promotions_control_tab_screen.dart';
import 'debts_tab_screen.dart';
import 'review_tab_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardTab? _selectedTab;

  /// Шторка разделов закрыта, пока её не раскроют: полоса со значками
  /// оставляет залу ещё колонку столов. Что выбрал кассир, помнит
  /// устройство — завтра касса откроется так же.
  bool _navExpanded = GlassPrefs.instance.navExpanded;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  Product? _selectedProduct;
  int _lastHandledStaffEventSeq = 0;

  /// Продаёт ли этот филиал время столов. Решает платформа, бокс отдаёт
  /// ответ в настройках филиала. Ложь, пока не ответил: в кафе без бильярда
  /// лишние вкладки не должны мелькать на секунду при входе.
  bool _sellsTableTime = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrapSession());
    _loadTableTimeFlag();
  }

  Future<void> _loadTableTimeFlag() async {
    try {
      final settings = await SettingsApiService().fetch();
      if (!mounted) return;
      setState(() => _sellsTableTime = settings.sellsTableTime);
    } catch (_) {
      // Не ответил — живём как кафе без бильярда. Бокс всё равно откажет
      // тому, кто попробует завести тариф или начать игру.
    }
  }

  @override
  void dispose() {
    // Keep socket alive across tab switches; disconnect happens on logout.
    super.dispose();
  }

  /// Single post-login / session-restore data load.
  void _bootstrapSession() {
    if (!mounted) return;
    final user = context.read<AuthProvider>().user;
    final orders = context.read<OrderProvider>();
    final bookings = context.read<ReservationProvider>();

    orders.connectRealtime();
    // Bookings arrive without anyone here doing anything — a guest books from
    // home and the remote server sends it over — so the card has to be live
    // from the moment the console is.
    bookings.connectRealtime();
    context.read<MenuBloc>().add(MenuLoadCategories());
    context.read<ShiftBloc>().add(const ShiftFetchCurrent());
    // The basket's table picker needs the floor plan, and the basket lives on
    // the Menu tab — waiting for Settings to be opened was too late.
    if (user?.canCreateOrders ?? false) {
      context.read<TablesControlBloc>().add(const TablesControlFetchAll());
    }
    if (user?.canViewOrders ?? false) {
      orders.ensureInitialized();
    }
    if (user?.canCreateOrders ?? false) {
      unawaited(bookings.loadCounts());
    }
  }

  void _refreshDataForLanguage() {
    if (!mounted) return;
    context.read<MenuBloc>().add(MenuLoadCategories());
  }

  void _showProductDetails(Product product) {
    setState(() => _selectedProduct = product);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scaffoldKey.currentState?.openDrawer();
    });
  }

  List<DashboardTab> _visibleTabs(AuthUser? user) {
    return [
      // The owner's screen, and only theirs: a cashier runs the floor.
      if (user?.canViewReports ?? false) DashboardTab.summary,
      // Every report of the cloud cabinet, from the box — there with the
      // internet down. Stock reports need a stock right, the rest reports.view.
      if (user?.canOpenReports ?? false) DashboardTab.reports,
      if (user?.canViewMenu ?? false) DashboardTab.menu,
      if (user?.canViewOrders ?? false) DashboardTab.orders,
      // Справочник гостей читает тот же, кто видит заказы: он нужен тому,
      // кто принимает заказ, а не только админу.
      if (user?.canViewOrders ?? false) DashboardTab.guests,
      // Whoever may look at the shelf at all. What they can do once they are
      // there — move goods, name new ingredients — the screen itself decides
      // (card #134).
      if (user?.canViewStock ?? false) DashboardTab.stock,
      if (user?.canOpenSettings ?? false) DashboardTab.settings,
      // Kitchen stations come from /kitchen/stations, which needs menu.view —
      // without it the printers section could only ever show a permission
      // error. The cafe's own settings came over from Manage and answer to
      // settings.manage, so either right opens the tab now.
      if ((user?.canViewMenu ?? false) || (user?.canManageSettings ?? false))
        DashboardTab.printers,
      if (user?.canManageStaff ?? false) DashboardTab.staff,
      if (user?.hasPermission('promotions.manage') ?? false)
        DashboardTab.promotions,
      // «Долги»: who owes for bills closed «В долг», and taking it back.
      if (user?.canSeeDebts ?? false) DashboardTab.debts,
      // «На проверке»: что админу посмотреть после — тем, кто видит отчёты.
      if (user?.canViewReports ?? false) DashboardTab.review,
      // «Бухгалтерия»: accounting.view или .manage — кассиру её нет.
      if (user?.canSeeAccounting ?? false) DashboardTab.accounting,
    ];
  }

  DashboardTab _resolveSelectedTab(List<DashboardTab> visible) {
    if (visible.isEmpty) return DashboardTab.printers;
    final current = _selectedTab;
    if (current != null && visible.contains(current)) return current;
    return visible.first;
  }

  void _onTabSelected(DashboardTab tab) {
    setState(() => _selectedTab = tab);
    final user = context.read<AuthProvider>().user;
    if (tab == DashboardTab.orders) {
      context.read<OrderProvider>().clearOrdersBadge();
    }
    switch (tab) {
      case DashboardTab.summary:
        context.read<ReportProvider>().load();
      case DashboardTab.reports:
        // Each report loads itself for the period on screen.
        break;
      case DashboardTab.stock:
        // The screen loads its own list: what the kitchen can make changes
        // with the recipes, not with anything this dashboard already holds.
        break;
      case DashboardTab.menu:
        // Keep existing catalog; pull-to-refresh / language switch reloads.
        break;
      case DashboardTab.settings:
        if ((user?.canManageMenu ?? false) || (user?.canSetActive ?? false)) {
          context.read<MenuControlBloc>().add(
            const MenuControlFetchCategories(),
          );
        }
        if (user?.canManageMenu ?? false) {
          context.read<MenuControlBloc>().add(const MenuControlFetchExtras());
        }
        if ((user?.canManageMenu ?? false) || (user?.canSetActive ?? false)) {
          context.read<MenuControlBloc>().add(const MenuControlFetchCombos());
        }
        if (user?.canManageTables ?? false) {
          context.read<TablesControlBloc>().add(const TablesControlFetchAll());
        }
      case DashboardTab.staff:
        context.read<StaffControlBloc>().add(const StaffControlFetchAll());
      case DashboardTab.orders:
        // The floor grid is the first level of this tab, and the table cards
        // name their waiters — both need loading before the tab is drawn.
        context.read<TablesControlBloc>().add(const TablesControlFetchAll());
        if (user?.canManageStaff ?? false) {
          context.read<StaffControlBloc>().add(const StaffControlFetchAll());
        }
        // The delivery cards say who is carrying the order, and offer to hand
        // it over — both read the couriers bloc.
        if (user?.canAssignDeliveries ?? false) {
          context.read<CouriersBloc>().add(const CouriersFetchAll());
        }
      case DashboardTab.guests:
      case DashboardTab.printers:
      case DashboardTab.promotions:
      case DashboardTab.debts:
      case DashboardTab.review:
      case DashboardTab.accounting:
        break;
    }
  }

  /// Кассир начинает доставку или «с собой» прямо из списка заказов.
  ///
  /// Корзина на кассе одна, и в ней может лежать чужая работа — набранный
  /// заказ для стола, отложенный на минуту. Поэтому «новый заказ» чистит её
  /// молча только тогда, когда чистить нечего; непустую чужую корзину он
  /// сначала показывает и спрашивает, а свою же, того же вида, не трогает
  /// вовсе — к ней кассир и возвращается.
  Future<void> _startTableLessOrder(String orderType) async {
    final wanted = switch (orderType) {
      'DELIVERY' => OrderType.delivery,
      'STAFF' => OrderType.staff,
      _ => OrderType.takeaway,
    };
    await _startOrder(wanted);
  }

  /// И со стола тоже: кассир стоит у шестого стола и открывает его заказ
  /// прямо отсюда, а не идёт в меню выбирать стол из списка.
  Future<void> _startTableOrder(RestaurantTable table) =>
      _startOrder(OrderType.dineIn, table: table);

  /// За занятый стол сели другие гости: их блюда — на свой счёт.
  Future<void> _startTableBill(RestaurantTable table) =>
      _startOrder(OrderType.dineIn, table: table, newBill: true);

  Future<void> _startOrder(
    OrderType wanted, {
    RestaurantTable? table,
    bool newBill = false,
  }) async {
    final cart = context.read<CartBloc>();

    switch (newOrderStart(cart.state, wanted, tableId: table?.id)) {
      case NewOrderStart.ask:
        // Read, а не watch: это обработчик нажатия, а не build.
        final l10n = l10nOfRead(context);
        final basket = cart.state;
        final agreed = await showConfirmDialog(
          context: context,
          title: l10n.newOrderClearsBasketTitle,
          message: l10n.newOrderClearsBasket(
            basket.items.length,
            orderTypeLabel(l10n, basket.orderType),
          ),
          confirmLabel: l10n.newOrderStart,
          cancelLabel: l10n.cancel,
        );
        if (agreed != true || !mounted) return;
        cart.add(const CartClear());
      case NewOrderStart.fresh:
        // Пустая корзина всё ещё помнит прошлый раз: выбранный стол, имя,
        // телефон. Для нового заказа это чужие данные.
        cart.add(const CartClear());
      case NewOrderStart.resume:
        break;
    }

    cart.add(CartUpdateOrderType(wanted));
    // После типа, а не до: смена типа на «в зале» стол сохраняет, а на
    // любой другой — снимает, и выставленный раньше просто исчез бы.
    if (table != null) {
      cart.add(CartUpdateTableNumber(table.name, tableId: table.id));
      cart.add(CartPickBill(newBill: newBill));
    }
    if (!mounted) return;
    // Отдельным экраном поверх всего, а не переключением вкладки: меню и
    // корзина должны стоять рядом, пока кассир держит трубку.
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => QuickOrderScreen(
          orderType: wanted,
          onTrackOrder: () {
            if (!mounted) return;
            setState(() => _selectedTab = DashboardTab.orders);
            context.read<OrderProvider>().clearOrdersBadge();
          },
        ),
      ),
    );
  }

  void _handleStaffRealtimeEvent(OrderProvider orders) {
    if (orders.staffEventSeq == _lastHandledStaffEventSeq) return;
    _lastHandledStaffEventSeq = orders.staffEventSeq;

    final message = orders.staffEventMessage;
    final type = orders.staffEventType;
    orders.consumeStaffEventUi();

    // The orders tab now opens on the floor grid, and the grid is drawn from
    // the tables bloc — which hears nothing about orders. Without this a new
    // order left every table looking free until someone refreshed by hand.
    context.read<TablesControlBloc>().add(const TablesControlFetchAll());

    // A courier accepted, declined or set off. That happened on the remote and
    // arrived by sync, so the cards on screen are stale until they re-ask.
    if (type == 'DELIVERY_UPDATED') {
      context.read<CouriersBloc>().add(const CouriersRefreshKnown());
    }

    final canViewOrders =
        context.read<AuthProvider>().user?.canViewOrders ?? false;
    final shouldOpenOrders =
        canViewOrders &&
        (type == 'NEW_ORDER_PENDING' ||
            type == 'TABLE_CALL_CREATED' ||
            type == 'TABLE_CALL_RESOLVED');

    if (shouldOpenOrders && _selectedTab != DashboardTab.orders) {
      setState(() => _selectedTab = DashboardTab.orders);
      orders.clearOrdersBadge();
    }

    // An order that has just turned up, whoever made it. Announced from the
    // id rather than the event type: an order created through the API — by an
    // outside system, or by a waiter — arrives as a plain ORDER_UPDATED.
    final newOrder = orders.newOrderNumber;
    if (newOrder != null && mounted) {
      final l10n = l10nOfRead(context);
      final where = orders.newOrderWhere;
      // Where to go if the banner is tapped, captured before it is consumed.
      final target = orders.newOrderTarget;
      orders.consumeNewOrder();
      DsAlertBanner.show(
        context,
        title: l10n.newOrderBannerTitle(newOrder),
        message: where == null ? null : l10n.newOrderBannerBody(where),
        icon: Icons.receipt_long_outlined,
        onTap: canViewOrders
            ? () {
                if (!mounted) return;
                setState(() => _selectedTab = DashboardTab.orders);
                orders.clearOrdersBadge();
                // Not just the tab: the order itself. The orders tab opens on
                // the floor, and a banner that lands you on a floor plan has
                // told you an order exists and then hidden it.
                orders.focusOrder(
                  orderId: target.id,
                  tableId: target.tableId,
                  orderType: target.orderType,
                );
              }
            : null,
      );
    }

    // Somebody took a table a booking was holding. Not a decision waiting on
    // this desk — it has already happened — but the desk owns the booking, so
    // it hears now rather than when the booked guests walk in.
    final override = orders.bookingOverride;
    if (override != null && mounted) {
      final l10n = l10nOfRead(context);
      orders.consumeBookingOverride();
      final clock =
          '${override.reservedFor.hour.toString().padLeft(2, '0')}:'
          '${override.reservedFor.minute.toString().padLeft(2, '0')}';
      DsAlertBanner.show(
        context,
        tone: DsTone.warning,
        title: l10n.bookingOverrideTitle,
        message: [
          l10n.bookingOverrideBody(
            override.tableName,
            override.customerName,
            clock,
          ),
          if (override.by != null) l10n.bookingOverrideBy(override.by!),
        ].join(' · '),
        icon: Icons.event_busy_outlined,
      );
    }

    // A refusal is a decision waiting on this desk, not a status change — it
    // gets a banner over the top of whatever is on screen rather than a
    // snackbar in the bottom corner of a wall-mounted 1280px panel.
    if (type == 'ORDER_ITEM_CANCEL_REQUESTED' && mounted) {
      final l10n = l10nOfRead(context);
      final dish = orders.staffEventDish;
      final table = orders.staffEventTable;

      DsAlertBanner.show(
        context,
        title: l10n.cancelRequestBannerTitle,
        message: dish == null
            ? null
            : (table == null
                  ? l10n.cancelRequestBannerBodyNoTable(dish)
                  : l10n.cancelRequestBannerBody(dish, table)),
        icon: Icons.remove_shopping_cart_outlined,
        tone: DsTone.error,
        onTap: canViewOrders
            ? () {
                if (!mounted) return;
                setState(() => _selectedTab = DashboardTab.orders);
              }
            : null,
      );
      return;
    }

    if (message != null && message.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      // Дашборду от корзины нужны двое: счётчик на значке и раскрыта ли
      // панель. Экран быстрого заказа лежит поверх дашборда, и тот остаётся
      // в дереве: без этого каждая цифра телефона перестраивала ещё и весь
      // дашборд под ним.
      buildWhen: (a, b) =>
          a.items.length != b.items.length || a.isExpanded != b.isExpanded,
      builder: (context, cartState) {
        final user = context.watch<AuthProvider>().user;
        final orderProvider = context.watch<OrderProvider>();
        final visibleTabs = _visibleTabs(user);
        final selectedTab = _resolveSelectedTab(visibleTabs);
        final showCart = user?.canCreateOrders ?? false;

        if (orderProvider.staffEventSeq != _lastHandledStaffEventSeq) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _handleStaffRealtimeEvent(context.read<OrderProvider>());
          });
        }

        if (_selectedTab != selectedTab) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _selectedTab = selectedTab);
          });
        }

        return BlocListener<ShiftBloc, ShiftState>(
          listenWhen: (previous, current) =>
              previous.error != current.error && current.error != null,
          listener: (context, state) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.error!)));
            context.read<ShiftBloc>().add(const ShiftClearError());
          },
          child: Scaffold(
            key: _scaffoldKey,
            // Фон рисует GlassBackground в теле: сияние одно на весь экран,
            // шторка и полоса лежат прямо на нём.
            backgroundColor: Colors.transparent,
            drawerEnableOpenDragGesture: false,
            // A drawer can also be shut by the scrim or the back button, and
            // neither runs the close handler. Without this the dish stayed
            // selected behind a closed drawer, so the Scaffold went on
            // holding a sheet nobody could see.
            onDrawerChanged: (isOpen) {
              if (isOpen || !mounted || _selectedProduct == null) return;
              setState(() => _selectedProduct = null);
            },
            drawer: _selectedProduct != null
                ? ProductDetailDrawer(
                    product: _selectedProduct!,
                    onClose: () {
                      _scaffoldKey.currentState?.closeDrawer();
                      setState(() => _selectedProduct = null);
                    },
                    onAddToCart:
                        (
                          quantity,
                          modificatorIds,
                          comboSlotSelections,
                          variantId,
                        ) {
                          if (!(user?.canCreateOrders ?? false)) return;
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
                  )
                : null,
            body: GlassBackground(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Row(
                      children: [
                        ConsoleSidebar(
                          expanded: _navExpanded,
                          onToggleExpanded: () {
                            setState(() => _navExpanded = !_navExpanded);
                            unawaited(
                              GlassPrefs.instance.setNavExpanded(_navExpanded),
                            );
                          },
                          selectedTab: selectedTab,
                          visibleTabs: visibleTabs,
                          onTabSelected: _onTabSelected,
                          ordersBadge: orderProvider.ordersBadge,
                          onLogout: () => confirmLogout(context),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              // На «Заказах» шапки нет (Расул, 19 дек 2026):
                              // там и так две строки над столами — своя панель
                              // и эта, — а зал кассир читает глазами и целиком.
                              // Корзина и смена остаются в любом другом
                              // разделе, в том числе в открытом счёте.
                              if (selectedTab != DashboardTab.orders)
                                ConsoleHeader(
                                  tab: selectedTab,
                                  onLanguageChanged: _refreshDataForLanguage,
                                  // The basket is a drawer now rather than a
                                  // permanent rail, so it only exists for people
                                  // who can actually place an order.
                                  basketCount: showCart
                                      ? cartState.items.length
                                      : null,
                                  onBasketPressed: showCart
                                      ? () => context.read<CartBloc>().add(
                                          CartUpdateIsExpanded(true),
                                        )
                                      : null,
                                ),
                              const LicenceBanner(),
                              const ShiftClosedBanner(),
                              Expanded(child: _buildTabContent(selectedTab)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (showCart && (cartState.isExpanded ?? false)) ...[
                    Positioned.fill(
                      child: GestureDetector(
                        onTap: () => context.read<CartBloc>().add(
                          CartUpdateIsExpanded(false),
                        ),
                        child: const ColoredBox(color: AppLayout.scrim),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      bottom: 0,
                      child: MenuCartSidebar(
                        onTrackOrderPressed: () {
                          if (user?.canViewOrders ?? false) {
                            setState(() => _selectedTab = DashboardTab.orders);
                            context.read<OrderProvider>().clearOrdersBadge();
                          }
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTabContent(DashboardTab tab) {
    switch (tab) {
      case DashboardTab.summary:
        return const SummaryTabScreen();
      case DashboardTab.reports:
        final user = context.read<AuthProvider>().user;
        return ReportsTabScreen(
          showSales: user?.canViewReports ?? false,
          showStock: user?.canViewStockReports ?? false,
          // Отчёт по времени столов читает тот же, кто продаёт это время,
          // и только там, где платформа это время включила: в кафе без
          // бильярда раздела нет вовсе.
          showTableTime: _sellsTableTime && (user?.canSellTableTime ?? false),
        );
      case DashboardTab.menu:
        return MenuTabScreen(onShowProductDetails: _showProductDetails);
      case DashboardTab.orders:
        return OrdersControlTabScreen(
          onNewOrder: _startTableLessOrder,
          onNewTableOrder: _startTableOrder,
          onNewTableBill: _startTableBill,
        );
      case DashboardTab.settings:
        return const MenuControlTabScreen();
      case DashboardTab.printers:
        return SystemSettingsTabScreen(sellsTableTime: _sellsTableTime);
      case DashboardTab.guests:
        return const GuestsTabScreen();
      case DashboardTab.stock:
        return const ProductionTabScreen();
      case DashboardTab.staff:
        return const StaffControlTabScreen();
      case DashboardTab.promotions:
        return const PromotionsControlTabScreen();
      case DashboardTab.debts:
        return const DebtsTabScreen();
      case DashboardTab.review:
        return const ReviewTabScreen();
      case DashboardTab.accounting:
        final user = context.read<AuthProvider>().user;
        return AccountingTabScreen(
          canManage: user?.canManageAccounting ?? false,
        );
    }
  }
}
