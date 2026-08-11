import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import '../models/models.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import 'item_details.dart';

class ProductDetailDrawer extends StatelessWidget {
  final Product product;
  final void Function(
    int quantity,
    List<int> modificatorIds,
    List<CartComboSlotSelection> comboSlotSelections,
  ) onAddToCart;

  const ProductDetailDrawer({
    super.key,
    required this.product,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: 420,
      child: Container(
        color: AppColors.white,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.backgroundDefault,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        l10nOf(context).dishView,
                        style: AppStyle.b1Semibold,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.backgroundDefault,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      alignment: Alignment.center,
                      child: SvgPicture.asset(
                        'assets/icons/X.svg',
                        width: 20,
                        height: 20,
                        colorFilter: const ColorFilter.mode(
                          AppColors.textSecondary,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ItemDetails(
                product: product,
                onAddToCart: onAddToCart,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
