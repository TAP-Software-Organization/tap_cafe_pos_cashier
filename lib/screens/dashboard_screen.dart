import 'dart:async';

import 'package:baytown_admin/blocs/cart/cart_bloc.dart';
import 'package:baytown_admin/blocs/cart/cart_event.dart';
import 'package:baytown_admin/blocs/cart/cart_state.dart';
import 'package:baytown_admin/blocs/menu/menu_bloc.dart';
import 'package:baytown_admin/blocs/menu/menu_event.dart';
import 'package:baytown_admin/blocs/menu_control/menu_control_bloc.dart';
import 'package:baytown_admin/blocs/menu_control/menu_control_event.dart';
import 'package:baytown_admin/blocs/order/order_bloc.dart';
import 'package:baytown_admin/blocs/order/order_event.dart';
import 'package:baytown_admin/models/models.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/menu_cart_sidebar.dart';
import 'package:baytown_admin/widgets/product_detail_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../providers/providers.dart';
import '../widgets/admin_password_dialog.dart';
import '../widgets/order_edit_drawer.dart';
import '../widgets/top_bar.dart';
import 'menu_tab_screen.dart';
import 'orders_control_tab_screen.dart';
import 'menu_control_tab_screen.dart';
import 'printers_control_tab_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedTab =
      0; // 0 = Menu, 1 = Orders, 2 = Settings (Menu Control), 3 = Printers
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  Product? _selectedProduct;
  Order? _orderBeingEdited;
  Timer? _ordersRefreshTimer;
  bool _hasSetInitialTab = false;

  @override
  void initState() {
    super.initState();
    _refreshDataForLanguage();
    _startOrdersPolling();
  }

  @override
  void dispose() {
    _ordersRefreshTimer?.cancel();
    super.dispose();
  }

  void _startOrdersPolling() {
    _ordersRefreshTimer?.cancel();
    if (context.read<AppModeProvider>().isCashierMode) {
    _ordersRefreshTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      context.read<OrderBloc>().add(OrderFetchOrders());
      context.read<OrderProvider>().softRefresh();
    });
    }
  }

  void _refreshDataForLanguage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Only the new menu API (categories + dishes) is loaded eagerly.
      // Everything else in this method goes through ApiService and is only
      // needed once cashier mode (orders/menu-control tabs) is unlocked.
      context.read<MenuBloc>().add(MenuLoadCategories());
      if (context.read<AppModeProvider>().isCashierMode) {
        _refreshCashierData();
      }
    });
  }

  /// Fetches data used by the cashier-only tabs (Orders, Menu Control).
  /// These all go through [ApiService] and should only run once cashier
  /// mode is active/unlocked, not on the client-mode menu screen.
  void _refreshCashierData() {
    context.read<OrderBloc>().add(OrderFetchOrders());
    context.read<OrderProvider>().ensureInitialized();
    context.read<MenuControlBloc>().add(MenuControlFetchCategories());
  }

  void _showProductDetails(Product product) {
    setState(() {
      _selectedProduct = product;
      _orderBeingEdited = null;
    });
    _scaffoldKey.currentState?.openDrawer();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppModeProvider>(
      builder: (context, appModeProvider, _) {
        // Set initial tab to Menu (0) when switching to client mode
        if (appModeProvider.isClientMode && !_hasSetInitialTab) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            setState(() {
              _selectedTab = 0;
              _hasSetInitialTab = true;
            });
          });
        } else if (appModeProvider.isCashierMode) {
          _hasSetInitialTab = false;
        }

        return BlocBuilder<CartBloc, CartState>(
          builder: (context, cartState) {
            return Scaffold(
              key: _scaffoldKey,
              backgroundColor: AppColors.lightBackground,
              drawer: _orderBeingEdited != null
                  ? OrderEditDrawer(
                      order: _orderBeingEdited!,
                      onClose: (_) {
                        _scaffoldKey.currentState?.closeDrawer();
                        setState(() => _orderBeingEdited = null);
                      },
                    )
                  : _selectedProduct != null
                  ? ProductDetailDrawer(
                      product: _selectedProduct!,
                      onAddToCart: (quantity, modificatorIds) {
                        for (int i = 0; i < quantity; i++) {
                          context.read<CartBloc>().add(
                            CartAddProduct(
                              product: _selectedProduct!,
                              quantity: 1,
                              modificatorIds: modificatorIds,
                            ),
                          );
                        }
                        _scaffoldKey.currentState?.closeDrawer();
                      },
                    )
                  : null,
              body: Stack(
                children: [
                  Positioned.fill(
                    right: 103,
                    child: Column(
                      children: [
                        // Tab Navigation - only show in cashier mode
                        if (appModeProvider.isCashierMode)
                          TopBar(
                            selectedTab: _selectedTab,
                            onTabSelected: (index) {
                              setState(() => _selectedTab = index);
                              if (index == 0) {
                                context.read<MenuBloc>().add(
                                  MenuLoadCategories(),
                                );
                              }
                            },
                            onLanguageChanged: _refreshDataForLanguage,
                            onLogoTapResult: (result) {
                              if (result == LogoTapResult.requestAdminAccess) {
                                showAdminPasswordDialog(context);
                              }
                            },
                          )
                        else
                          // Show logo with tap counter in client mode
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                            child: Row(
                              children: [
                                GestureDetector(
                                  onTap: () async {
                                    final result = context
                                        .read<AppModeProvider>()
                                        .handleLogoTap();
                                    if (result ==
                                        LogoTapResult.requestAdminAccess) {
                                      final unlocked =
                                          await showAdminPasswordDialog(
                                        context,
                                      );
                                      if (unlocked && mounted) {
                                        _refreshCashierData();
                                        _startOrdersPolling();
                                      }
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(40),
                                    ),
                                    child: Image.asset(
                                      'assets/logo.png',
                                      width: 69,
                                      height: 20,
                                    ),
                                  ),
                                ),
                                Spacer(),
                                Consumer<LanguageProvider>(
                                  builder: (context, langProvider, _) {
                                    return GestureDetector(
                                      onTap: () {
                                        langProvider.cycleLanguage();
                                        _refreshDataForLanguage();
                                      },
                                      child: Container(
                                        width: 81,
                                        padding: const EdgeInsets.fromLTRB(
                                          16,
                                          12,
                                          0,
                                          12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            40,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            SvgPicture.asset(
                                              'assets/icons/Globe.svg',
                                              width: 24,
                                              height: 24,
                                              color: AppColors.grayscale500,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              langProvider.displayLabel,
                                              style: AppStyle.b2Semibold,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        // Tab Content
                        Expanded(child: _buildTabContent(appModeProvider)),
                      ],
                    ),
                  ),
                  if (cartState.isExpanded ?? false)
                    Positioned.fill(
                      child: GestureDetector(
                        onTap: () => context.read<CartBloc>().add(
                          CartUpdateIsExpanded(false),
                        ),
                        child: Container(color: AppColors.black.withAlpha(50)),
                      ),
                    ),
                  Positioned(
                    right: 0,
                    child: MenuCartSidebar(
                      onTrackOrderPressed: () =>
                          setState(() => _selectedTab = 1),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTabContent(AppModeProvider appModeProvider) {
    // In client mode, always show MenuTabScreen
    if (appModeProvider.isClientMode) {
      return MenuTabScreen(onShowProductDetails: _showProductDetails);
    }

    // In cashier mode, show based on selected tab
    switch (_selectedTab) {
      case 0:
        return MenuTabScreen(onShowProductDetails: _showProductDetails);
      case 1:
        return OrdersControlTabScreen(
          onEditOrder: (order) {
            setState(() {
              _orderBeingEdited = order;
              _selectedProduct = null;
            });
            _scaffoldKey.currentState?.openDrawer();
          },
        );
      case 2:
        return const MenuControlTabScreen();
      case 3:
        return const PrintersControlTabScreen();
      default:
        return MenuTabScreen(onShowProductDetails: _showProductDetails);
    }
  }
}
