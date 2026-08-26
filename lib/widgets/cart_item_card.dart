import 'package:baytown_admin/blocs/blocs.dart';
import 'package:baytown_admin/config/api_config.dart';
import 'package:baytown_admin/models/cart_item.dart';
import 'package:baytown_admin/models/menu_combo_slot.dart';
import 'package:baytown_admin/models/modificator.dart';
import 'package:baytown_admin/models/product.dart';
import 'package:baytown_admin/providers/language_provider.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/menu_id_registry.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/buttons.dart';
import 'package:baytown_admin/widgets/placeholder_image.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';
import '../utils/money.dart';
import '../utils/tokens.dart';

class CartItemCard extends StatelessWidget {
  final CartItem item;
  final bool isSmall;
  final VoidCallback? onRemove;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final void Function(int modificatorId)? onRemoveModificator;

  const CartItemCard({
    super.key,
    required this.item,
    required this.isSmall,
    this.onRemove,
    this.onDecrement,
    this.onIncrement,
    this.onRemoveModificator,
  });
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

    return isSmall
        ? Container(
            height: 63,
            width: 63,
            padding: EdgeInsets.all(6),
            margin: EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: AppColors.backgroundDefault,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: CachedNetworkImage(
                imageUrl: '${ApiConfig.baseUrl}${item.product.imageUrl}',
                fit: BoxFit.contain,
                placeholder: (context, url) => PlaceholderImage(),
                errorWidget: (context, error, stackTrace) => PlaceholderImage(),
              ),
            ),
          )
        : SizedBox(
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
                          child: Center(
                            child: CachedNetworkImage(
                              imageUrl:
                                  '${ApiConfig.baseUrl}${item.product.imageUrl}',
                              fit: BoxFit.contain,
                              placeholder: (context, url) => PlaceholderImage(),
                              errorWidget: (context, error, stackTrace) =>
                                  PlaceholderImage(),
                            ),
                          ),
                        ),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.product.getNameForLang(
                                      LanguageProvider.instance.lang,
                                    ),
                                    style: AppStyle.b1Semibold,
                                  ),
                                  GestureDetector(
                                    onTap: onRemove != null
                                        ? onRemove
                                        : () {
                                            context.read<CartBloc>().add(
                                              CartRemoveProduct(
                                                item.product.id,
                                                modificatorIds:
                                                    item.modificatorIds,
                                                comboSlotSelections:
                                                    item.comboSlotSelections,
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
                                Money.format(item.unitPrice),
                                style: AppStyle.b1Semibold.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                              Spacer(),
                              Row(
                                children: [
                                  BistroButton(
                                    height: 28,
                                    width: 48,
                                    onPressed: onDecrement != null
                                        ? onDecrement!
                                        : () {
                                            context.read<CartBloc>().add(
                                              CartDecrementProduct(
                                                item.product.id,
                                                modificatorIds:
                                                    item.modificatorIds,
                                                comboSlotSelections:
                                                    item.comboSlotSelections,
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
                                      margin: EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.backgroundDefault,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.r12,
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          '${item.quantity}',
                                          style: AppStyle.b2Semibold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  BistroButton(
                                    height: 28,
                                    width: 48,
                                    onPressed: onIncrement != null
                                        ? onIncrement!
                                        : () {
                                            context.read<CartBloc>().add(
                                              CartIncrementProduct(
                                                item.product.id,
                                                modificatorIds:
                                                    item.modificatorIds,
                                                comboSlotSelections:
                                                    item.comboSlotSelections,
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
                      children: List.generate(item.modificatorIds.length, (
                        index,
                      ) {
                        final modId = item.modificatorIds[index];
                        final mod = modificators.firstWhere(
                          (m) => m.id == modId,
                        );
                        return Container(
                          padding: EdgeInsets.fromLTRB(10, 4, 6, 4),
                          decoration: BoxDecoration(
                            color: AppColors.backgroundDefault,
                            borderRadius: BorderRadius.circular(AppRadius.r12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                mod.getNameForLang(
                                  LanguageProvider.instance.lang,
                                ),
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
                                onTap: onRemoveModificator != null
                                    ? () => onRemoveModificator!(modId)
                                    : () {
                                        context.read<CartBloc>().add(
                                          CartRemoveModificator(
                                            productId: item.product.id,
                                            modificatorIds: item.modificatorIds,
                                            modificatorIdToRemove: modId,
                                            comboSlotSelections:
                                                item.comboSlotSelections,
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
                if (item.comboSlotSelections.isNotEmpty) ...[
                  SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final selection in item.comboSlotSelections) ...[
                          _comboChip(
                            label: _comboSelectionLabel(
                              productId: item.product.id,
                              slotId: selection.comboSlotId,
                              dishId: selection.dishId,
                              lang: LanguageProvider.instance.lang,
                            ),
                            delta: selection.priceDelta,
                          ),
                          for (final extraId in selection.extraIds)
                            _comboChip(
                              label: MenuIdRegistry.instance.extraDisplayName(
                                extraId,
                                LanguageProvider.instance.lang,
                              ),
                              delta: MenuIdRegistry.instance.extraPriceDelta(
                                extraId,
                              ),
                            ),
                        ],
                      ],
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

  String _comboSelectionLabel({
    required int productId,
    required String slotId,
    required String dishId,
    required String lang,
  }) {
    final ids = MenuIdRegistry.instance;
    final dishName = ids.dishDisplayName(dishId, lang);
    final slot = _slotFor(productId, slotId);
    if (slot == null) return dishName;
    final slotName = _slotName(slot, lang);
    return '$slotName: $dishName';
  }

  MenuComboSlot? _slotFor(int productId, String slotId) {
    final combo = MenuIdRegistry.instance.comboForProductId(productId);
    if (combo == null) return null;
    for (final slot in combo.slots) {
      if (slot.id == slotId) return slot;
    }
    return null;
  }

  String _slotName(MenuComboSlot slot, String lang) {
    switch (lang) {
      case 'tm':
        return (slot.nameTm?.trim().isNotEmpty == true)
            ? slot.nameTm!
            : slot.name;
      case 'ru':
        return (slot.nameRu?.trim().isNotEmpty == true)
            ? slot.nameRu!
            : slot.name;
      case 'en':
        return (slot.nameEn?.trim().isNotEmpty == true)
            ? slot.nameEn!
            : slot.name;
      default:
        return slot.name;
    }
  }

  Widget _comboChip({required String label, required double delta}) {
    return Container(
      padding: EdgeInsets.fromLTRB(10, 4, 10, 4),
      decoration: BoxDecoration(
        color: AppColors.backgroundDefault,
        borderRadius: BorderRadius.circular(AppRadius.r12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: AppStyle.b3Medium),
          if (delta != 0) ...[
            SizedBox(width: 6),
            Container(width: 1, height: 12, color: AppColors.borderStrong),
            SizedBox(width: 6),
            Text(
              Money.addition(delta),
              style: AppStyle.b3Medium.copyWith(color: AppColors.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
}
