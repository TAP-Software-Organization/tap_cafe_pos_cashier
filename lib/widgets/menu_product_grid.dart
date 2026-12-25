import 'package:tap_console/blocs/menu/menu_bloc.dart';
import 'package:tap_console/blocs/menu/menu_event.dart';
import 'package:tap_console/blocs/menu/menu_state.dart';
import 'package:tap_console/l10n/app_l10n.dart';
import 'package:tap_console/models/modificator.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/widgets/buttons.dart';
import 'package:flutter/material.dart';
import '../utils/text_lines.dart';
import '../utils/menu_grid.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/menu_promotion.dart';
import '../models/models.dart';
import '../utils/menu_id_registry.dart';
import 'menu_product_card.dart';
import '../utils/money.dart';
import '../utils/glass_layout.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Callback: (product, optional selected modificator IDs when product has add-ons).
typedef OnProductAdded =
    void Function(Product product, [List<int>? modificatorIds]);

class MenuProductGrid extends StatefulWidget {
  final int? selectedCategoryId;
  final Map<int, int> cartQuantities;
  final OnProductAdded onProductAdded;
  final void Function(Product)? onProductRemoved;
  final void Function(Product)? onProductIncremented;
  final void Function(Product)? onProductDecremented;
  final ValueChanged<int?> onActiveCategoryChanged;
  final Function(Product)? onShowProductDetails;

  /// Размер карточек: витрина или плотная сетка быстрого заказа.
  final MenuGrid metrics;

  /// Сетка «Стекла» для экрана заказа: плитки с маленьким снимком, один
  /// раздел за раз, страницами — столбцов `GlassLayout.dishColumns`, рядов
  /// `MenuProductCard.glassRows`; страница занимает всю высоту без прокрутки.
  final bool glass;

  /// Страница выбранного раздела в сетке «Стекла», с нуля.
  final int page;

  /// Что нашёл поиск: эти блюда сетка «Стекла» показывает вместо раздела,
  /// теми же плитками и страницами. Null — поиска нет, показан раздел.
  final List<Product>? found;

  /// Сколько страниц занимает найденное.
  static int foundPages(List<Product> found, int perPage) {
    final pages = (found.length / perPage).ceil();
    return pages < 1 ? 1 : pages;
  }

  /// Сколько страниц у раздела: блюда по [perPage] и ещё одна — под акции
  /// раздела, если они есть.
  static int glassPages(Category category, int perPage) {
    final dishes = (category.products.length / perPage).ceil();
    final total = dishes + (category.promotions.isEmpty ? 0 : 1);
    return total < 1 ? 1 : total;
  }

  const MenuProductGrid({
    super.key,
    this.selectedCategoryId,
    this.cartQuantities = const {},
    required this.onProductAdded,
    this.onProductRemoved,
    this.onProductIncremented,
    this.onProductDecremented,
    required this.onActiveCategoryChanged,
    this.onShowProductDetails,
    this.metrics = MenuGrid.regular,
    this.glass = false,
    this.page = 0,
    this.found,
  });

  @override
  State<MenuProductGrid> createState() => _MenuProductGridState();
}

class _MenuProductGridState extends State<MenuProductGrid> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _categoryKeys = {};
  int? _lastReportedCategoryId;
  bool _isScrollingFromTap = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _detectAndReportActiveCategory();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isScrollingFromTap) return;
    _detectAndReportActiveCategory();
  }

  void _detectAndReportActiveCategory() {
    final state = context.read<MenuBloc>().state;
    if (state.categories.isEmpty) return;

    RenderViewport? viewport;
    for (final key in _categoryKeys.values) {
      viewport = key.currentContext
          ?.findAncestorRenderObjectOfType<RenderViewport>();
      if (viewport != null) break;
    }
    if (viewport == null) return;

    final viewportTop = viewport.localToGlobal(Offset.zero).dy;
    const threshold = 100.0;

    int? activeId;
    double furthestAbove = -double.infinity;

    for (var i = 0; i < state.categories.length; i++) {
      final cat = state.categories[i];
      final key = _categoryKeys[cat.id];
      final box = key?.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) continue;

      final headerTop = box.localToGlobal(Offset.zero).dy;

      if (i == 0 && headerTop >= viewportTop - 20) {
        activeId = null;
        break;
      }

      if (headerTop <= viewportTop + threshold) {
        if (headerTop > furthestAbove) {
          furthestAbove = headerTop;
          activeId = cat.id;
        }
      } else {
        activeId ??= cat.id;
      }
    }

    activeId ??= state.categories.isNotEmpty ? state.categories.first.id : null;

    if (activeId != _lastReportedCategoryId) {
      _lastReportedCategoryId = activeId;
      widget.onActiveCategoryChanged(activeId);
    }
  }

  void _scrollToCategory(int? categoryId) {
    if (categoryId == null) {
      _isScrollingFromTap = true;
      _lastReportedCategoryId = null;
      _scrollController
          .animateTo(
            0,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
          )
          .then((_) {
            if (mounted) {
              Future.delayed(const Duration(milliseconds: 100), () {
                if (mounted) _isScrollingFromTap = false;
              });
            }
          });
      return;
    }

    final key = _categoryKeys[categoryId];
    if (key?.currentContext != null) {
      _isScrollingFromTap = true;
      _lastReportedCategoryId = categoryId;
      Scrollable.ensureVisible(
        key!.currentContext!,
        alignment: 0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      ).then((_) {
        if (mounted) {
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) _isScrollingFromTap = false;
          });
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant MenuProductGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Сетка «Стекла» не листается: подводить к разделу нечего.
    if (widget.glass) return;
    if (oldWidget.selectedCategoryId != widget.selectedCategoryId &&
        widget.selectedCategoryId != _lastReportedCategoryId) {
      _scrollToCategory(widget.selectedCategoryId);
    }
  }

  /// Whether the cashier has something they *must* decide before this can
  /// go on the bill.
  ///
  /// A size, or a combo whose slots have to be filled. Both are required: a
  /// dish sold in sizes has no price until one is picked, and the backend
  /// refuses the line without it.
  ///
  /// Extras are not on this list. They default to none, so the plus can
  /// mean "one of those, as it comes"; a cashier who needs something on it
  /// taps the card. The till used to open the drawer for every dish alike,
  /// which is a second tap on every single line of every order.
  bool _needsChoosing(Product product) =>
      product.variants.isNotEmpty ||
      MenuIdRegistry.instance.isComboProduct(product.id);

  void _onAddProduct(BuildContext context, Product product) {
    if (!_needsChoosing(product)) {
      widget.onProductAdded(product);
      return;
    }

    // If onShowProductDetails callback is provided, use it (for drawer)
    if (widget.onShowProductDetails != null) {
      widget.onShowProductDetails!(product);
      return;
    }

    // Otherwise use the old bottom sheet method
    if (product.modificators.isEmpty) {
      widget.onProductAdded(product);
      return;
    }
    showModalBottomSheet<List<int>>(
      context: context,
      builder: (ctx) => _ModificatorPickerSheet(
        product: product,
        onConfirm: (selectedIds) => Navigator.pop(ctx, selectedIds),
        onCancel: () => Navigator.pop(ctx),
      ),
    ).then((selectedIds) {
      if (selectedIds != null) widget.onProductAdded(product, selectedIds);
    });
  }

  /// Высота карточек этого раздела.
  ///
  /// Ростом с то, что в них лежит: сколько строк и правда занимают самое
  /// длинное имя и самый длинный состав раздела. Худший случай на всех —
  /// две строки имени и две состава — держал пустоту под карточкой блюда,
  /// которое зовётся «Латте» и состава не имеет.
  ///
  /// Меряется один раз на раздел и на ширину, поэтому ряд остаётся ровным:
  /// у всех карточек раздела высота одна.
  double _cardExtent(
    BuildContext context,
    double crossAxisExtent,
    List<Product> products,
  ) {
    final scaler = MediaQuery.textScalerOf(context);
    final lang = LanguageProvider.instance.lang;
    final metrics = widget.metrics;
    final width = metrics.textWidth(metrics.cellWidth(crossAxisExtent));
    final ids = MenuIdRegistry.instance;

    String? partsOf(Product p) {
      final uuid = ids.productUuidFor(p.id);
      if (uuid == null) return null;
      return ids.dishesById[uuid]?.ingredientsForLang(lang);
    }

    return metrics.cardExtent(
      crossAxisExtent,
      scaler,
      nameLines: maxLinesOf(
        products.map((p) => p.getNameForLang(lang)),
        AppStyle.b1Semibold.copyWith(
          fontSize: metrics.nameFontSize,
          height: metrics.nameLineHeight / metrics.nameFontSize,
        ),
        width,
        maxLines: metrics.nameMaxLines,
        scaler: scaler,
      ),
      partsLines: maxLinesOf(
        products.map(partsOf),
        AppStyle.b3Medium.copyWith(fontSize: metrics.partsFontSize),
        width,
        maxLines: metrics.partsMaxLines,
        scaler: scaler,
      ),
    );
  }

  /// Одна страница одного раздела: ряды делят высоту поровну, прокрутки нет.
  /// Потянуть вниз по-прежнему можно — так перечитывают каталог.
  Widget _glassPage(BuildContext context, List<Category> categories) {
    final category = categories.firstWhere(
      (c) => c.id == widget.selectedCategoryId,
      orElse: () => categories.first,
    );
    final columns = GlassLayout.of(context).dishColumns;
    final rows = MenuProductCard.glassRowsFor(context);
    final perPage = columns * rows;
    final found = widget.found;
    final shown = found ?? category.products;
    final pages = found != null
        ? MenuProductGrid.foundPages(found, perPage)
        : MenuProductGrid.glassPages(category, perPage);
    final page = widget.page.clamp(0, pages - 1);
    // У найденного страницы акций нет: ищут блюдо.
    final dishPages = found != null ? pages : (shown.length / perPage).ceil();
    if (found != null && found.isEmpty) {
      return Center(
        key: const ValueKey('order-glass-search-none'),
        child: Text(
          l10nOf(context).orderTilesSearchNone,
          style: AppStyle.body.copyWith(
            color: AppColors.ink3,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final Widget body;
        if (page >= dishPages) {
          // Акции листаются сами — той же прокруткой, за которую тянут,
          // чтобы перечитать каталог.
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Align(
                alignment: Alignment.topCenter,
                child: _CategoryPromotions(promotions: category.promotions),
              ),
            ),
          );
        } else {
          final dishes = shown
              .skip(page * perPage)
              .take(perPage)
              .toList();
          body = Column(
            children: [
              for (var r = 0; r < rows; r++) ...[
                if (r > 0) const SizedBox(height: AppSpace.g4),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var c = 0; c < columns; c++) ...[
                        if (c > 0) const SizedBox(width: AppSpace.g4),
                        Expanded(
                          child: r * columns + c < dishes.length
                              ? _card(context, dishes[r * columns + c])
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          );
        }
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(height: box.maxHeight, child: body),
        );
      },
    );
  }

  Widget _card(BuildContext context, Product product) {
    final quantity = widget.cartQuantities[product.id] ?? 0;
    return MenuProductCard(
      product: product,
      quantity: quantity,
      onAdd: () => _onAddProduct(context, product),
      onRemove: quantity == 1
          ? () => widget.onProductRemoved?.call(product)
          : null,
      onDecrement: quantity > 1
          ? () => widget.onProductDecremented?.call(product)
          : null,
      onIncrement: quantity > 0
          ? () {
              if (widget.onProductIncremented != null) {
                widget.onProductIncremented!(product);
              } else {
                _onAddProduct(context, product);
              }
            }
          : null,
      onCardTap: widget.onShowProductDetails,
      metrics: widget.metrics,
      glass: widget.glass,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MenuBloc, MenuState>(
      builder: (context, state) {
        if (state.categories.isEmpty) {
          final l10n = l10nOf(context);
          // Three different situations that used to share one spinner: still
          // loading, the load failed, and the server answered with an empty
          // catalog. Only the first is a wait.
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.error != null) {
            return DsEmptyState(
              icon: Icons.cloud_off_outlined,
              title: l10n.errorLabel(state.error!),
              action: DsButton(
                label: l10n.retry,
                onPressed: () =>
                    context.read<MenuBloc>().add(const MenuLoadCategories()),
              ),
            );
          }
          return DsEmptyState(
            icon: Icons.restaurant_menu_outlined,
            title: l10n.noDishes,
            message: l10n.menuEmptyHint,
            action: DsButton(
              label: l10n.retry,
              onPressed: () =>
                  context.read<MenuBloc>().add(const MenuLoadCategories()),
            ),
          );
        }

        final categoriesWithProducts = state.categories
            .where((c) => c.products.isNotEmpty || c.promotions.isNotEmpty)
            .toList();

        for (final cat in categoriesWithProducts) {
          _categoryKeys.putIfAbsent(cat.id, () => GlobalKey());
        }

        if (widget.glass) return _glassPage(context, categoriesWithProducts);

        return CustomScrollView(
          controller: _scrollController,

          physics: const AlwaysScrollableScrollPhysics(),
          cacheExtent: 500,
          slivers: [
            for (final category in categoriesWithProducts) ...[
              SliverToBoxAdapter(
                child: _CategorySectionHeader(
                  key: _categoryKeys[category.id],
                  name: category.getNameForLang(LanguageProvider.instance.lang),
                  count: category.products.length,
                ),
              ),
              if (category.products.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                  // Ширина ячейки известна только здесь, а высота карточки
                  // нужна в пикселях: подвал — это имя, состав и строка
                  // кнопки, а не доля снимка. Пропорция вместо высоты
                  // ужимала подвал на узкой сетке, и текст упирался в низ
                  // карточки.
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) => SliverGrid(
                      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: widget.metrics.maxCrossAxisExtent,
                        mainAxisExtent: _cardExtent(
                          context,
                          constraints.crossAxisExtent,
                          category.products,
                        ),
                        crossAxisSpacing: widget.metrics.spacing,
                        mainAxisSpacing: widget.metrics.spacing,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        return _card(context, category.products[index]);
                      }, childCount: category.products.length),
                    ),
                  ),
                ),
              if (category.promotions.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                  sliver: SliverToBoxAdapter(
                    child: _CategoryPromotions(promotions: category.promotions),
                  ),
                ),
            ],
            // Хвост: без него короткий последний раздел не доезжает до
            // верха, и подсветка вкладки перескакивает.
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        );
      },
    );
  }
}

class _CategorySectionHeader extends StatelessWidget {
  final String name;
  final int count;

  const _CategorySectionHeader({
    super.key,
    required this.name,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
      child: Row(
        // Left-aligned with its count, no rules either side — the same header
        // the guest tablet uses, so a cashier and a guest are reading one menu.
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Flexible(
            child: Text(
              name,
              style: AppStyle.h4Semibold.copyWith(
                fontSize: 22,
                height: 30 / 22,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            l10nOf(context).dishesCount(count),
            style: AppStyle.b2Medium.copyWith(color: AppColors.textFaint),
          ),
        ],
      ),
    );
  }
}

/// buy_x_get_y offer cards for the virtual "Promotions" category, showing what
/// to buy and what you get.
class _CategoryPromotions extends StatelessWidget {
  const _CategoryPromotions({required this.promotions});

  final List<MenuPromotion> promotions;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;

    String buyText(MenuPromotion p) =>
        p.buy.map((l) => '${l.quantity} × ${l.nameForLang(lang)}').join(', ');

    String getText(MenuPromotion p) => p.get
        .map((l) {
          final tag = (l.discountPercent ?? 100) >= 100
              ? l10n.promoFree
              : '−${l.discountPercent}%';
          return '${l.quantity} × ${l.nameForLang(lang)} — $tag';
        })
        .join(', ');

    return LayoutBuilder(
      builder: (context, constraints) {
        // Two across on the console, one on anything narrower.
        final columns = constraints.maxWidth >= 720 ? 2 : 1;
        const gap = 16.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final promo in promotions)
              SizedBox(
                width: width,
                child: _OfferCard(
                  title: promo.getNameForLang(lang),
                  buy: promo.buy.isEmpty
                      ? null
                      : '${l10n.promoBuy}: ${buyText(promo)}',
                  get: promo.get.isEmpty
                      ? null
                      : '${l10n.promoGet}: ${getText(promo)}',
                ),
              ),
          ],
        );
      },
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.title, this.buy, this.get});

  final String title;
  final String? buy;
  final String? get;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.backgroundTertiary,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        border: Border.all(color: AppColors.borderDefault),
        boxShadow: AppShadow.xs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DsIconTile(
            icon: Icons.card_giftcard,
            tone: DsTone.brand,
            size: 40,
          ),
          const SizedBox(width: AppSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppStyle.labelSm.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                if (buy != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    buy!,
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (get != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    get!,
                    style: AppStyle.labelXs.copyWith(
                      color: AppColors.textBrand,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModificatorPickerSheet extends StatefulWidget {
  final Product product;
  final void Function(List<int> selectedIds) onConfirm;
  final VoidCallback onCancel;

  const _ModificatorPickerSheet({
    required this.product,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  State<_ModificatorPickerSheet> createState() =>
      _ModificatorPickerSheetState();
}

class _ModificatorPickerSheetState extends State<_ModificatorPickerSheet> {
  final Set<int> _selectedIds = {};

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.instance.lang;
    final mods = widget.product.modificators;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.product.getNameForLang(lang),
            style: AppStyle.h3Semibold.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            l10nOf(context).addOnsOptional,
            style: AppStyle.b2Medium.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(height: 16),
          ...mods.map((m) {
            final isSelected = _selectedIds.contains(m.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedIds.remove(m.id);
                    } else {
                      _selectedIds.add(m.id);
                    }
                  });
                },
                borderRadius: BorderRadius.circular(12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: isSelected,
                        onChanged: (_) {
                          setState(() {
                            if (isSelected) {
                              _selectedIds.remove(m.id);
                            } else {
                              _selectedIds.add(m.id);
                            }
                          });
                        },
                        activeColor: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        m.getNameForLang(lang),
                        style: AppStyle.b1Medium,
                      ),
                    ),
                    Text(
                      Money.addition(m.price),
                      style: AppStyle.b1Semibold.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: widget.onCancel,
                  child: Text(
                    l10nOf(context).cancel,
                    style: AppStyle.b1Semibold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: AppButton.primary(
                  onPressed: () =>
                      widget.onConfirm(_selectedIds.toList()..sort()),
                  text: l10nOf(context).addToCart,
                  style: AppStyle.b1Semibold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
