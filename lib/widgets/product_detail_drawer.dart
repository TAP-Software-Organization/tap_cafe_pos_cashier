import 'package:tap_console/widgets/item_details.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../utils/colors.dart';
import '../utils/tokens.dart';

/// The dish sheet at the till, on the left edge of the console.
///
/// No chrome of its own: the sheet opens on the food, so the photo runs to all
/// four edges of the top and carries the name, the price and the close button
/// on itself. A title bar above it only said "dish view" to someone who had
/// just tapped a dish.
class ProductDetailDrawer extends StatelessWidget {
  const ProductDetailDrawer({
    super.key,
    required this.product,
    required this.onAddToCart,
    required this.onClose,
  });

  final Product product;

  /// Closing is the Scaffold's to do — this sheet is its drawer, not a route.
  final VoidCallback onClose;
  final void Function(
    int quantity,
    List<int> modificatorIds,
    List<CartComboSlotSelection> comboSlotSelections,
    String? variantId,
  )
  onAddToCart;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: AppLayout.drawerWideWidth,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(),
      child: ItemDetails(
        product: product,
        onAddToCart: onAddToCart,
        onClose: onClose,
      ),
    );
  }
}
