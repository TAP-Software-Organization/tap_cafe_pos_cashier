import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/cart_item.dart';
import 'package:tap_console/models/product.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/config/api_config.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/models/modificator.dart';
import 'package:tap_console/widgets/buttons.dart';
import 'package:tap_console/widgets/placeholder_image.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';
import '../utils/money.dart';
import '../utils/photo_decode.dart';

class OrderEditItemCard extends StatelessWidget {
  final CartItem item;
  const OrderEditItemCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final List<Modificator> modificators = item.product.getSelectedModificators(
      item.modificatorIds,
    );
    modificators.sort(
      (a, b) => a
          .getNameForLang(LanguageProvider.instance.lang)
          .length
          .compareTo(b.getNameForLang(LanguageProvider.instance.lang).length),
    );

    return SizedBox(
      width: 374,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundDefault,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    // A line with no photo used to ask the box for
                    // «…:3000null» and wait for it to fail before drawing the
                    // mark. Now it does not ask.
                    child: Center(
                      child: (item.product.imageUrl?.isNotEmpty ?? false)
                          ? CachedNetworkImage(
                              imageUrl:
                                  '${ApiConfig.baseUrl}${item.product.imageUrl}',
                              memCacheWidth: photoDecodeWidth(context, 80),
                              fit: BoxFit.contain,
                              placeholder: (context, url) =>
                                  const PlaceholderImage(),
                              errorWidget: (context, error, stackTrace) =>
                                  const PlaceholderImage(),
                            )
                          : const PlaceholderImage(),
                    ),
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.product.getNameForLang(
                                LanguageProvider.instance.lang,
                              ),
                              style: AppStyle.b1Semibold,
                            ),
                            GestureDetector(
                              onTap: () {
                                context.read<CartBloc>().add(
                                  CartRemoveProduct(
                                    item.product.id,
                                    modificatorIds: item.modificatorIds,
                                    variantId: item.variantId,
                                  ),
                                );
                              },
                              child: Container(
                                color: Colors.transparent,
                                child: SvgPicture.asset(
                                  'assets/icons/X.svg',
                                  width: 16,
                                  height: 16,
                                  color: AppColors.grayscale500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          Money.format(
                            item.product.unitPriceWithModificators(
                              item.modificatorIds,
                            ),
                          ),
                          style: AppStyle.b1Semibold.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                        Spacer(),
                        Row(
                          children: [
                            AppButton(
                              height: 28,
                              width: 48,
                              onPressed: () {
                                context.read<CartBloc>().add(
                                  CartDecrementProduct(
                                    item.product.id,
                                    modificatorIds: item.modificatorIds,
                                    variantId: item.variantId,
                                  ),
                                );
                              },
                              color: AppColors.backgroundDefault,
                              textColor: AppColors.textBlack,
                              fontWeight: FontWeight.w600,
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              child: SvgPicture.asset(
                                'assets/icons/Minus.svg',
                                width: 16,
                                height: 16,
                              ),
                            ),

                            Expanded(
                              child: Container(
                                height: 28,
                                margin: EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.backgroundDefault,
                                  borderRadius: BorderRadius.circular(40),
                                ),
                                child: Center(
                                  child: Text(
                                    '${item.quantity}',
                                    style: AppStyle.b2Semibold,
                                  ),
                                ),
                              ),
                            ),
                            AppButton(
                              height: 28,
                              width: 48,
                              onPressed: () {
                                context.read<CartBloc>().add(
                                  CartIncrementProduct(
                                    item.product.id,
                                    modificatorIds: item.modificatorIds,
                                    variantId: item.variantId,
                                  ),
                                );
                              },
                              color: AppColors.backgroundDefault,
                              textColor: AppColors.textBlack,
                              fontWeight: FontWeight.w600,
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              child: SvgPicture.asset(
                                'assets/icons/Plus.svg',
                                width: 16,
                                height: 16,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (item.modificatorIds.isNotEmpty) ...[
            SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: List.generate(item.modificatorIds.length, (index) {
                  final modId = item.modificatorIds[index];
                  final mod = modificators[index];
                  return Container(
                    padding: EdgeInsets.fromLTRB(10, 4, 6, 4),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundDefault,
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          mod.getNameForLang(LanguageProvider.instance.lang),
                          style: AppStyle.b3Medium,
                        ),
                        SizedBox(width: 6),
                        Container(
                          width: 1,
                          height: 12,
                          color: AppColors.borderStrong,
                        ),
                        SizedBox(width: 6),
                        Text(
                          Money.format(mod.price),
                          style: AppStyle.b3Medium.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                        SizedBox(width: 10),
                        GestureDetector(
                          onTap: () {
                            context.read<CartBloc>().add(
                              CartRemoveModificator(
                                productId: item.product.id,
                                modificatorIds: item.modificatorIds,
                                modificatorIdToRemove: modId,
                                variantId: item.variantId,
                              ),
                            );
                          },
                          child: SvgPicture.asset(
                            'assets/icons/MinusCircle.svg',
                            width: 16,
                            height: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ],
          SizedBox(height: 12),
          Container(
            height: 0.5,
            width: double.infinity,
            color: AppColors.borderDefault,
          ),
        ],
      ),
    );
  }
}
