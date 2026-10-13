import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/blocs.dart';
import '../models/models.dart';
import '../widgets/widgets.dart';

class MenuTabScreen extends StatefulWidget {
  final Function(Product)? onShowProductDetails;

  const MenuTabScreen({super.key, this.onShowProductDetails});

  @override
  State<MenuTabScreen> createState() => _MenuTabScreenState();
}

class _MenuTabScreenState extends State<MenuTabScreen> {
  int? _selectedCategoryId;
  List<Category> _categories = [];
  bool _isLoadingCategories = true;

  @override
  void initState() {
    super.initState();
    // Catalog is loaded by DashboardScreen._bootstrapSession.
  }

  /// Re-read the catalog from the till.
  ///
  /// The console holds the menu it was given at sign-in, so a dish switched
  /// off — or a price changed — in the settings tab, on another till, or in
  /// the cloud console, sits there stale until the app is restarted. A pull is
  /// the shortest way to ask again, and it is where a hand already is.
  ///
  /// Waits for the load to finish rather than returning at once: the spinner
  /// staying under the finger is how a pull says it did something.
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
        // Clear selection if selected category was filtered out
        if (_selectedCategoryId != null &&
            !_categories.any((c) => c.id == _selectedCategoryId)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _selectedCategoryId = null);
          });
        }
        // Only when there is nothing to show yet. A refresh sets the same
        // loading flag, and blanking a menu somebody is ordering from — to
        // draw a spinner over the space where the dishes were — is worse than
        // the stale prices the pull was meant to fix. The pull draws its own
        // progress; the catalog stays put underneath it.
        if (_isLoadingCategories && _categories.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        return BlocBuilder<CartBloc, CartState>(
          builder: (context, cartState) {
            return Column(
              children: [
                // Category Navigation Bar
                if (!_isLoadingCategories && _categories.isNotEmpty)
                  CategoryNavBar(
                    selectedCategoryId: _selectedCategoryId,
                    categories: _categories,
                    onCategorySelected: (categoryId) {
                      setState(() {
                        _selectedCategoryId = categoryId;
                      });
                    },
                  ),
                // Main Content Area
                Expanded(
                  child: Row(
                    children: [
                      // Center - Products Grid
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: _reload,
                          child: MenuProductGrid(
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
                                      modificatorIds:
                                          modificatorIds ?? const <int>[],
                                    ),
                                  );
                                },
                            onProductRemoved: (product) {
                              final line = cartState.firstLineForProduct(
                                product.id,
                              );
                              if (line != null) {
                                context.read<CartBloc>().add(
                                  CartRemoveProduct(
                                    product.id,
                                    modificatorIds: line.modificatorIds,
                                    comboSlotSelections:
                                        line.comboSlotSelections,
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
                              final line = cartState.firstLineForProduct(
                                product.id,
                              );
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
