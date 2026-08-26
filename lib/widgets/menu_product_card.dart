import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../providers/language_provider.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// One dish in the counter menu grid.
///
/// The whole thumbnail is the "open details" target; the button below is the
/// quick add. Dishes with modifiers have no meaningful quick add, so their
/// button opens the same drawer under a different label rather than silently
/// adding a half-configured line.
class MenuProductCard extends StatelessWidget {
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

  final Product product;

  /// How many of this dish are already in the basket.
  final int quantity;

  final VoidCallback onAdd;
  final VoidCallback? onRemove;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final void Function(Product)? onCardTap;

  bool get _needsOptions => product.modificators.isNotEmpty;
  bool get _hasDiscount => product.promoPrice != null;

  void _open() {
    final tap = onCardTap;
    if (tap != null) {
      tap(product);
    } else {
      onAdd();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final available = product.isAvailable;

    return Opacity(
      opacity: available ? 1 : 0.55,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.backgroundTertiary,
          borderRadius: BorderRadius.circular(AppRadius.r12),
          border: Border.all(color: AppColors.borderDefault),
          boxShadow: AppShadow.xs,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Thumbnail(
              product: product,
              quantity: quantity,
              hasDiscount: _hasDiscount,
              comboLabel: l10n.comboLabel,
              onTap: available ? _open : null,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        product.getNameForLang(LanguageProvider.instance.lang),
                        style: AppStyle.labelSm.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    _PriceRow(product: product),
                    const SizedBox(height: AppSpace.s2),
                    DsButton.primary(
                      label: _needsOptions
                          ? l10n.chooseOptions
                          : l10n.addToBasket,
                      expand: true,
                      onPressed: available
                          ? (_needsOptions ? _open : onAdd)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.product,
    required this.quantity,
    required this.hasDiscount,
    required this.comboLabel,
    this.onTap,
  });

  final Product product;
  final int quantity;
  final bool hasDiscount;
  final String comboLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final url = product.imageUrl;
    final discount = product.promoDiscountPercent;

    return SizedBox(
      height: 104,
      child: Material(
        color: AppColors.backgroundSecondary,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (url != null && url.isNotEmpty)
                CachedNetworkImage(
                  imageUrl: '${ApiConfig.baseUrl}$url',
                  fit: BoxFit.cover,
                  placeholder: (_, _) => const _ThumbFallback(),
                  errorWidget: (_, _, _) => const _ThumbFallback(),
                )
              else
                const _ThumbFallback(),
              if (hasDiscount && discount != null)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.error700,
                      borderRadius: BorderRadius.circular(AppRadius.r6),
                    ),
                    child: Text(
                      '−$discount%',
                      style: AppStyle.b4Semibold.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ),
              if (product.modificators.isNotEmpty)
                Positioned(
                  top: 8,
                  right: 8,
                  child: DsPill(label: comboLabel, tone: DsTone.brand),
                ),
              if (quantity > 0)
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 28),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.backgroundBrand,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      '$quantity×',
                      style: AppStyle.b4Semibold.copyWith(
                        color: AppColors.textOnBrand,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThumbFallback extends StatelessWidget {
  const _ThumbFallback();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.backgroundSecondary,
    child: Center(
      child: Icon(
        Icons.restaurant_outlined,
        size: 26,
        color: AppColors.textDisabled,
      ),
    ),
  );
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final promo = product.promoPrice;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 6,
      runSpacing: 2,
      children: [
        Text(
          Money.format(promo ?? product.price),
          style: AppStyle.labelSm.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (promo != null)
          Text(
            Money.amount(product.price),
            style: AppStyle.paraXs.copyWith(
              color: AppColors.textTertiary,
              decoration: TextDecoration.lineThrough,
              decorationColor: AppColors.textTertiary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );
  }
}
