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
        if (_isLoadingCategories) {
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
                          child: MenuProductGrid(
                            selectedCategoryId: _selectedCategoryId,
                            cartQuantities: cartState.quantities,
                            onActiveCategoryChanged: (categoryId) {
                              setState(() => _selectedCategoryId = categoryId);
                            },
                            onShowProductDetails: widget.onShowProductDetails,
                            onProductAdded: (Product product, [List<int>? modificatorIds]) {
                              context.read<CartBloc>().add(
                                CartAddProduct(
                                  product: product,
                                  modificatorIds: modificatorIds ?? const <int>[],
                                ),
                              );
                            },
                            onProductRemoved: (product) {
                              final line = cartState
                                  .firstLineForProduct(product.id);
                              if (line != null) {
                                context.read<CartBloc>().add(
                                  CartRemoveProduct(
                                    product.id,
                                    modificatorIds: line.modificatorIds,
                                    comboSlotSelections:
                                        line.comboSlotSelections,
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
                              final line = cartState
                                  .firstLineForProduct(product.id);
                              if (line != null) {
                                context.read<CartBloc>().add(
                                  CartDecrementProduct(
                                    product.id,
                                    modificatorIds: line.modificatorIds,
                                  ),
                                );
                              }
                            },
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
