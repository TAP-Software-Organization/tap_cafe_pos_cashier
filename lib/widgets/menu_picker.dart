import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../models/models.dart';
import '../utils/glass_layout.dart';
import '../utils/menu_grid.dart';
import '../l10n/app_l10n.dart';
import '../utils/tokens.dart';
import 'category_nav_bar.dart';
import 'ds/ds.dart';
import 'glass_order_parts.dart';
import 'menu_product_card.dart';
import 'menu_product_grid.dart';

/// Меню, из которого набирают заказ: полоса категорий и сетка блюд.
///
/// Живёт отдельным виджетом, потому что набирают заказ из двух мест — со
/// вкладки «Меню» и с экрана быстрого заказа. Пока это было телом вкладки,
/// второй экран пришлось бы собирать второй копией той же проводки к корзине,
/// и дальше они расходились бы по одной правке за раз.
class MenuPicker extends StatefulWidget {
  const MenuPicker({
    super.key,
    this.onShowProductDetails,
    this.compact = false,
    this.glass = false,
    this.quantities,
    this.onAdded,
    this.onRemoved,
    this.onIncremented,
    this.onDecremented,
  });

  final Function(Product)? onShowProductDetails;

  /// Плотная раскладка: карточки и категории мельче. На экране быстрого
  /// заказа меню делит планшет с открытой корзиной, и витрина во всю ширину
  /// туда просто не влезает — её пришлось бы прокручивать под разговор.
  final bool compact;

  /// Меню экрана заказа в облике «Стекло»: ряд вкладок-таблеток и сетка
  /// плиток с маленьким снимком. Проводка к корзине та же.
  final bool glass;

  /// Куда складывать выбранное, если не в корзину кассы.
  ///
  /// Корзина на кассе одна и держит новый заказ. Блюда, которые дописывают в
  /// уже открытый заказ, в неё класть нельзя: они уехали бы вместе со
  /// следующим заказом или затёрли бы набранное. Поэтому экран добавления
  /// держит свой список и отдаёт его сюда.
  ///
  /// Null — обычное поведение: меню кладёт в корзину само.
  final Map<int, int>? quantities;
  final void Function(Product product, [List<int>? modificatorIds])? onAdded;
  final void Function(Product product)? onRemoved;
  final void Function(Product product)? onIncremented;
  final void Function(Product product)? onDecremented;

  @override
  State<MenuPicker> createState() => _MenuPickerState();
}

class _MenuPickerState extends State<MenuPicker> {
  int? _selectedCategoryId;

  /// Страница сетки «Стекла» в выбранном разделе, с нуля.
  int _page = 0;
  List<Category> _categories = [];
  bool _isLoadingCategories = true;

  /// Поиск блюда в сетке «Стекла»: строка набора стоит на месте разделов.
  /// Ищут по уже загруженному меню — к боксу за этим не ходят.
  bool _searching = false;
  final TextEditingController _query = TextEditingController();
  final FocusNode _queryFocus = FocusNode();

  @override
  void dispose() {
    _query.dispose();
    _queryFocus.dispose();
    super.dispose();
  }

  void _openSearch() {
    setState(() {
      _searching = true;
      _page = 0;
    });
    _queryFocus.requestFocus();
  }

  void _closeSearch() {
    setState(() {
      _searching = false;
      _query.clear();
      _page = 0;
    });
  }

  /// Блюда всех разделов, в названии которых есть набранное — на любом из
  /// языков меню. Блюдо, стоящее в двух разделах, — один раз. Пустой набор —
  /// null: показан раздел, как без поиска.
  List<Product>? _found() {
    final query = _query.text.trim().toLowerCase();
    if (!_searching || query.isEmpty) return null;
    final seen = <int>{};
    return [
      for (final category in _categories)
        for (final product in category.products)
          if ([
                product.name,
                product.nameRu,
                product.nameTm,
                product.nameEn,
                product.nameTr,
              ].any((name) => name?.toLowerCase().contains(query) ?? false) &&
              seen.add(product.id))
            product,
    ];
  }

  Widget _searchRow(BuildContext context, int? pages) {
    final l10n = l10nOf(context);
    return Row(
      key: const ValueKey('order-glass-search-row'),
      children: [
        Expanded(
          child: GlassField(
            key: const ValueKey('order-glass-search-field'),
            controller: _query,
            focusNode: _queryFocus,
            hint: l10n.orderTilesSearch,
            icon: Icons.search,
            height: AppLayout.control,
            keyboardMark: true,
            onChanged: (_) => setState(() => _page = 0),
          ),
        ),
        const SizedBox(width: AppSpace.g2),
        GlassIconButton(
          key: const ValueKey('order-glass-search-close'),
          icon: Icons.close,
          tooltip: l10n.orderTilesSearchClose,
          blur: false,
          onPressed: _closeSearch,
        ),
        if (pages != null) ...[
          const SizedBox(width: AppSpace.g2),
          GlassPager(
            page: _page.clamp(0, pages - 1),
            pages: pages,
            onPage: (page) => setState(() => _page = page),
            prevLabel: l10n.orderGlassPagePrev,
            nextLabel: l10n.orderGlassPageNext,
          ),
        ],
      ],
    );
  }

  /// Перечитать каталог у бокса.
  ///
  /// Касса держит меню, которое ей выдали на входе, поэтому выключенное
  /// блюдо — или изменённая цена — висит здесь старым до перезапуска
  /// приложения. Потянуть вниз — самый короткий способ спросить заново, и
  /// рука уже там.
  ///
  /// Ждёт конца загрузки, а не возвращается сразу: крутилка под пальцем —
  /// это и есть ответ «я спросила».
  Future<void> _reload() async {
    final bloc = context.read<MenuBloc>();
    bloc.add(const MenuLoadCategories());
    await bloc.stream.firstWhere((state) => !state.isLoading);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MenuBloc, MenuState>(
      builder: (context, menuState) {
        _categories = menuState.categories
            .where(
              (c) =>
                  c.products.isNotEmpty ||
                  // Сетка «Стекла» показывает один раздел за раз, и раздел
                  // из одних акций должен быть вкладкой — иначе до него не
                  // дойти.
                  (widget.glass && c.promotions.isNotEmpty),
            )
            .toList();
        _isLoadingCategories = menuState.isLoading;
        // Выбранная категория исчезла из каталога — снять выбор.
        if (_selectedCategoryId != null &&
            !_categories.any((c) => c.id == _selectedCategoryId)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _selectedCategoryId = null);
          });
        }
        // Только когда показывать ещё нечего. Обновление поднимает тот же
        // флаг загрузки, а гасить меню, из которого в этот момент набирают
        // заказ, ради крутилки на месте блюд — хуже старых цен, которые это
        // обновление и пришло починить. Потяг рисует свой ход сам, каталог
        // остаётся под ним.
        if (_isLoadingCategories && _categories.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        final own = widget.quantities;
        if (own != null) {
          return _body(
            context,
            quantities: own,
            onAdded: (product, [mods]) => widget.onAdded?.call(product, mods),
            onRemoved: (product) => widget.onRemoved?.call(product),
            onIncremented: (product) => widget.onIncremented?.call(product),
            onDecremented: (product) => widget.onDecremented?.call(product),
          );
        }

        return BlocBuilder<CartBloc, CartState>(
          // Только состав корзины. Телефон, адрес и пересчёт от сервера
          // меняют то же состояние, а сетка — полторы сотни карточек с
          // фотографиями: перерисовывать её на каждую набранную цифру
          // телефона значит ронять ввод там, где кассир печатает под
          // диктовку.
          buildWhen: (a, b) => !listEquals(a.items, b.items),
          builder: (context, cartState) {
            return _body(
              context,
              quantities: cartState.quantities,
              onAdded: (product, [mods]) => context.read<CartBloc>().add(
                CartAddProduct(
                  product: product,
                  modificatorIds: mods ?? const <int>[],
                ),
              ),
              onRemoved: (product) {
                final line = cartState.firstLineForProduct(product.id);
                if (line != null) {
                  context.read<CartBloc>().add(
                    CartRemoveProduct(
                      product.id,
                      modificatorIds: line.modificatorIds,
                      comboSlotSelections: line.comboSlotSelections,
                      variantId: line.variantId,
                    ),
                  );
                }
              },
              onIncremented: (product) => context.read<CartBloc>().add(
                CartIncrementProduct(product.id),
              ),
              onDecremented: (product) {
                final line = cartState.firstLineForProduct(product.id);
                if (line != null) {
                  context.read<CartBloc>().add(
                    CartDecrementProduct(
                      product.id,
                      modificatorIds: line.modificatorIds,
                      variantId: line.variantId,
                    ),
                  );
                }
              },
            );
          },
        );
      },
    );
  }

  Widget _body(
    BuildContext context, {
    required Map<int, int> quantities,
    required void Function(Product, [List<int>?]) onAdded,
    required void Function(Product) onRemoved,
    required void Function(Product) onIncremented,
    required void Function(Product) onDecremented,
  }) {
    final glass = widget.glass;
    int? pages;
    final found = glass ? _found() : null;
    if (glass && _categories.isNotEmpty) {
      final shown = _categories.firstWhere(
        (c) => c.id == _selectedCategoryId,
        orElse: () => _categories.first,
      );
      final perPage =
          GlassLayout.of(context).dishColumns *
          MenuProductCard.glassRowsFor(context);
      pages = found != null
          ? MenuProductGrid.foundPages(found, perPage)
          : MenuProductGrid.glassPages(shown, perPage);
      if (_page >= pages) _page = pages - 1;
    }
    return Column(
      children: [
        if (glass && _searching && _categories.isNotEmpty)
          _searchRow(context, pages)
        else if (!_isLoadingCategories && _categories.isNotEmpty)
          CategoryNavBar(
            onSearch: glass ? _openSearch : null,
            compact: widget.compact,
            glass: glass,
            selectedCategoryId: _selectedCategoryId,
            categories: _categories,
            page: _page,
            pages: pages,
            onPage: (page) => setState(() => _page = page),
            onCategorySelected: (categoryId) {
              setState(() {
                _selectedCategoryId = categoryId;
                _page = 0;
              });
            },
          ),
        if (glass) const SizedBox(height: AppSpace.g4),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _reload,
            child: MenuProductGrid(
              metrics: widget.compact ? MenuGrid.compact : MenuGrid.regular,
              glass: widget.glass,
              page: _page,
              found: found,
              selectedCategoryId: _selectedCategoryId,
              cartQuantities: quantities,
              onActiveCategoryChanged: (categoryId) {
                setState(() => _selectedCategoryId = categoryId);
              },
              onShowProductDetails: widget.onShowProductDetails,
              onProductAdded: onAdded,
              onProductRemoved: onRemoved,
              onProductIncremented: onIncremented,
              onProductDecremented: onDecremented,
            ),
          ),
        ),
      ],
    );
  }
}
