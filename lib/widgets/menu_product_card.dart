import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/providers/language_provider.dart';
import 'package:baytown_admin/services/services.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/buttons.dart';
import 'package:baytown_admin/widgets/placeholder_image.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import '../models/models.dart';

class MenuProductCard extends StatelessWidget {
  final Product product;
  final int quantity; // Quantity in cart
  final VoidCallback onAdd;
  final VoidCallback? onRemove;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final void Function(Product)? onCardTap;

  const MenuProductCard({
    super.key,
    required this.product,
    this.quantity = 0,
    required this.onAdd,
    this.onRemove,
    this.onDecrement,
    this.onIncrement,
    this.onCardTap,
  });

  Widget _buildProductImage() {
    final url = product.imageUrl;
    if (url == null || url.isEmpty) {
      return PlaceholderImage();
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (quantity > 0)
          Positioned(
            top: -10,
            left: -10,
            child: Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: AppColors.backgroundDefault,
                borderRadius: BorderRadius.circular(100),
              ),
              alignment: Alignment.center,
              child: Text('${quantity}x', style: AppStyle.b2Semibold),
            ),
          ),
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: CachedNetworkImage(
              width: double.infinity,
              height: double.infinity,
              imageUrl: '${ApiService.baseUrl}${url}',
              fit: BoxFit.contain,
              placeholder: (context, url) => PlaceholderImage(),
              errorWidget: (context, error, stackTrace) => PlaceholderImage(),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasItemInCart = quantity > 0;

    return Column(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: onCardTap != null ? () => onCardTap!(product) : null,
            child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Product Image
                Expanded(child: _buildProductImage()),
                // Product Info
                SizedBox(
                  height: 78,
                  child: Column(
                    children: [
                      Spacer(),
                      // Product Name
                      Text(
                        product.getNameForLang(LanguageProvider.instance.lang),
                        style: AppStyle.h4Semibold,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      // Price
                      Text(
                        '${product.price.toStringAsFixed(2)} man',
                        style: AppStyle.h4Semibold.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ),
        ),
        SizedBox(height: 8),
        // Add to Cart Button or Quantity Selector
        // if (!hasItemInCart)
        SizedBox(
          width: double.infinity,
          height: 44,
          child: BistroButton.primary(
            onPressed: onAdd,
            text: l10nOf(context).addToCart,
            style: AppStyle.b1Semibold,
          ),
        ),
        // else
        //   Row(
        //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
        //     children: [
        //       // Decrement Button
        //       BistroButton.secondary(
        //         height: 60,
        //         padding: EdgeInsets.symmetric(horizontal: 38),
        //         onPressed: onDecrement ?? onRemove ?? () {},
        //         child: SvgPicture.asset('assets/icons/minus.svg'),
        //       ),
        //       SizedBox(width: 4),

        //       // Quantity Display
        //       Expanded(
        //         child: Container(
        //           height: 60,
        //           decoration: BoxDecoration(
        //             color: Colors.white,
        //             borderRadius: BorderRadius.circular(50),
        //           ),
        //           child: Center(
        //             child: Text(
        //               '$quantity',
        //               style: AppStyle.h2Semibold.copyWith(
        //                 color: AppColors.primary,
        //               ),
        //             ),
        //           ),
        //         ),
        //       ),
        //       SizedBox(width: 4),
        //       // Increment Button
        //       BistroButton.secondary(
        //         height: 60,
        //         padding: EdgeInsets.symmetric(horizontal: 38),
        //         onPressed: onIncrement ?? onAdd,
        //         child: SvgPicture.asset('assets/icons/plus.svg'),
        //       ),
        //     ],
        //   ),
      ],
    );
  }
}
