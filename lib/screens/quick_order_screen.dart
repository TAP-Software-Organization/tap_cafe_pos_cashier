import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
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
    _fold();
    Navigator.of(context).pop();
  }

  bool _folded = false;

  /// Один раз, откуда бы ни уходили: плиткой возврата или системной «назад».
  void _fold() {
    if (_folded) return;
    _folded = true;
    context.read<CartBloc>().add(CartUpdateIsExpanded(false));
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

    return PopScope(
      // Системная «назад» тоже складывает корзину. Открытую панель «Детали»
      // она сначала закрывает — это решает чек (`MenuCartSidebar`).
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _fold();
      },
      // Своя клавиатура кассы: панель «Детали» уступает ей место так же,
      // как уступала системной.
      child: GlassKeyboardAvoider(child: _screen(context, l10n, canCreate, g)),
    );
  }

  Widget _screen(
    BuildContext context,
    AppLocalizations l10n,
    bool canCreate,
    GlassLayout g,
  ) {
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
                  buildWhen: (a, b) =>
                      a.orderType != b.orderType || a.items != b.items,
                  builder: (context, cart) {
                    final dishes = cart.items.fold(
                      0,
                      (sum, item) => sum + item.quantity,
                    );
                    return GlassTopBar(
                      title: l10n.newOrder,
                      subtitle: [
                        orderTypeLabel(l10n, cart.orderType),
                        dishes == 0
                            ? l10n.orderGlassNoDishesYet
                            : l10n.dishesCount(dishes),
                      ].join(' · '),
                      backLabel: l10n.orders,
                      onBack: _close,
                      // Только посмотреть: смена и часы. Ни кнопок, ни
                      // опроса сети.
                      actions: const [GlassShiftNote(), GlassClock()],
                    );
                  },
                ),
                Expanded(
                  // Меню, чек и колонка действий — одной раскладкой: панель
                  // «Детали» встаёт на место меню, чек остаётся виден.
                  child: MenuCartSidebar(
                    expandedWidth: g.checkWidth,
                    glass: true,
                    // Доставке — сначала гость и адрес, потом блюда: человек
                    // на том конце диктует «запишите адрес» раньше, чем
                    // выбирает еду.
                    detailsOpenInitially:
                        widget.orderType == OrderType.delivery,
                    onBack: _close,
                    backLabel: l10n.orderGlassToOrders,
                    onTrackOrderPressed: () {
                      _close();
                      widget.onTrackOrder?.call();
                    },
                    menu: MenuPicker(
                      compact: true,
                      glass: true,
                      onShowProductDetails: _showProduct,
                    ),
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

/// «Приготовить к»: как можно скорее или к часу, который назвал гость —
/// у любого заказа: стол, с собой, доставка.
///
/// Время выбирают часами: оно сегодня, а если этот час сегодня уже прошёл —
/// завтра. Крестик возвращает «как можно скорее».
///
/// Вид — поле панели «Детали» макета `GlassNewDelivery`: подпись сверху,
/// под ней плашка с часами.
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
        Future<void> pick() async {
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
          bloc.add(CartUpdateScheduledFor(nextAt(picked, DateTime.now())));
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassFieldLabel(l10n.scheduledForLabel),
            const SizedBox(height: 6),
            GlassSurface(
              level: GlassLevel.strong,
              radius: AppRadius.tile,
              height: 56,
              blur: false,
              onTap: pick,
              padding: const EdgeInsets.only(left: 16, right: 6),
              child: Row(
                children: [
                  const GlassGlyph.of(
                    Icons.schedule,
                    size: 20,
                    color: AppColors.ink3,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      when == null
                          ? l10n.scheduledForAsap
                          : scheduledTime(when),
                      style: AppStyle.body.copyWith(
                        fontSize: 16,
                        color: when == null ? AppColors.ink3 : AppColors.ink,
                        fontWeight: when == null
                            ? FontWeight.w600
                            : FontWeight.w700,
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
                      icon: const GlassGlyph.of(Icons.close, size: 18),
                      color: AppColors.ink2,
                      tooltip: l10n.scheduledForAsap,
                    )
                  else
                    const SizedBox(width: 10),
                ],
              ),
            ),
          ],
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
