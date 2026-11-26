import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../models/models.dart';
import '../utils/menu_grid.dart';
import 'category_nav_bar.dart';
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
  });

  final Function(Product)? onShowProductDetails;

  /// Плотная раскладка: карточки и категории мельче. На экране быстрого
  /// заказа меню делит планшет с открытой корзиной, и витрина во всю ширину
  /// туда просто не влезает — её пришлось бы прокручивать под разговор.
  final bool compact;

  @override
  State<MenuPicker> createState() => _MenuPickerState();
}

class _MenuPickerState extends State<MenuPicker> {
  int? _selectedCategoryId;
  List<Category> _categories = [];
  bool _isLoadingCategories = true;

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
            .where((c) => c.products.isNotEmpty)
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
        return BlocBuilder<CartBloc, CartState>(
          builder: (context, cartState) {
            return Column(
              children: [
                if (!_isLoadingCategories && _categories.isNotEmpty)
                  CategoryNavBar(
                    compact: widget.compact,
                    selectedCategoryId: _selectedCategoryId,
                    categories: _categories,
                    onCategorySelected: (categoryId) {
                      setState(() => _selectedCategoryId = categoryId);
                    },
                  ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _reload,
                    child: MenuProductGrid(
                      metrics: widget.compact
                          ? MenuGrid.compact
                          : MenuGrid.regular,
                      selectedCategoryId: _selectedCategoryId,
                      cartQuantities: cartState.quantities,
                      onActiveCategoryChanged: (categoryId) {
                        setState(() => _selectedCategoryId = categoryId);
                      },
                      onShowProductDetails: widget.onShowProductDetails,
                      onProductAdded:
                          (Product product, [List<int>? modificatorIds]) {
                            context.read<CartBloc>().add(
                              CartAddProduct(
                                product: product,
                                modificatorIds: modificatorIds ?? const <int>[],
                              ),
                            );
                          },
                      onProductRemoved: (product) {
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
                      onProductIncremented: (product) {
                        context.read<CartBloc>().add(
                          CartIncrementProduct(product.id),
                        );
                      },
                      onProductDecremented: (product) {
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
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
