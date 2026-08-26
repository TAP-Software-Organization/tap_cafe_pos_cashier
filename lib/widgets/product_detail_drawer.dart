import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import 'item_details.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

class ProductDetailDrawer extends StatelessWidget {
  final Product product;
  final void Function(
    int quantity,
    List<int> modificatorIds,
    List<CartComboSlotSelection> comboSlotSelections,
  )
  onAddToCart;

  const ProductDetailDrawer({
    super.key,
    required this.product,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: AppLayout.drawerWideWidth,
      backgroundColor: AppColors.backgroundTertiary,
      shape: const RoundedRectangleBorder(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s5,
              AppSpace.s4,
              AppSpace.s3,
              AppSpace.s4,
            ),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.borderDefault),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10nOf(context).dishView,
                    style: AppStyle.labelMd.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                DsIconButton(
                  icon: Icons.close,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: ItemDetails(product: product, onAddToCart: onAddToCart),
          ),
        ],
      ),
    );
  }
}
