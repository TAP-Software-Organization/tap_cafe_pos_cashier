import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/widgets/cart_item_card.dart';
import 'package:baytown_admin/widgets/item_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/models.dart';
import '../providers/language_provider.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import 'buttons.dart';
import 'placeholder_image.dart';

class ProductDetailDrawer extends StatefulWidget {
  final Product product;
  final Function(int quantity, List<int> modificatorIds) onAddToCart;

  const ProductDetailDrawer({
    super.key,
    required this.product,
    required this.onAddToCart,
  });

  @override
  State<ProductDetailDrawer> createState() => _ProductDetailDrawerState();
}

class _ProductDetailDrawerState extends State<ProductDetailDrawer> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.instance.lang;

    return Drawer(
      width: 420,
      child: Container(
        color: AppColors.white,
        child: Column(
          children: [
            // Header with close button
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
                      child: Text(l10nOf(context).dishView, style: AppStyle.b1Semibold),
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
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: ItemDetails(
                product: widget.product,
                onAddToCart: widget.onAddToCart,
              ),
            ),

            // Footer with total and add button
          ],
        ),
      ),
    );
  }
}
