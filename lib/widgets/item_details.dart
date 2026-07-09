import 'package:baytown_admin/blocs/blocs.dart';
import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/models/cart_item.dart';
import 'package:baytown_admin/models/product.dart';
import 'package:baytown_admin/providers/language_provider.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/models/modificator.dart';
import 'package:baytown_admin/widgets/buttons.dart';
import 'package:baytown_admin/services/api_service.dart';
import 'package:baytown_admin/widgets/placeholder_image.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';

class ItemDetails extends StatefulWidget {
  final Product product;
  final Function(int quantity, List<int> modificatorIds) onAddToCart;
  const ItemDetails({
    super.key,
    required this.product,
    required this.onAddToCart,
  });

  @override
  State<ItemDetails> createState() => _ItemDetailsState();
}

class _ItemDetailsState extends State<ItemDetails> {
  int _quantity = 1;
  final Set<int> _selectedModificatorIds = {};
  double get _totalPrice {
    final basePrice = widget.product.price;
    final modificatorsPrice = widget.product
        .getSelectedModificators(_selectedModificatorIds.toList())
        .fold(0.0, (sum, m) => sum + m.price);
    return (basePrice + modificatorsPrice) * _quantity;
  }

  void _incrementQuantity() {
    setState(() {
      _quantity++;
    });
  }

  void _decrementQuantity() {
    if (_quantity > 1) {
      setState(() {
        _quantity--;
      });
    }
  }

  void _toggleModificator(int id) {
    setState(() {
      if (_selectedModificatorIds.contains(id)) {
        _selectedModificatorIds.remove(id);
      } else {
        _selectedModificatorIds.add(id);
      }
    });
  }

  void _handleAddToCart() {
    widget.onAddToCart(_quantity, _selectedModificatorIds.toList()..sort());
    showToast();
  }

  bool _isToastVisible = false;

  showToast() {
    setState(() {
      _isToastVisible = true;
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isToastVisible = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 420,
      height: double.infinity,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 160,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                          child: Row(
                            children: [
                              Container(
                                width: 120,
                                height: 120,
                                padding: EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.backgroundDefault,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Center(
                                  child: CachedNetworkImage(
                                    imageUrl:
                                        widget.product.imageUrl != null &&
                                            widget.product.imageUrl!.isNotEmpty
                                        ? '${ApiService.baseUrl}${widget.product.imageUrl}'
                                        : '',
                                    fit: BoxFit.contain,
                                    placeholder: (context, url) =>
                                        PlaceholderImage(),
                                    errorWidget: (context, error, stackTrace) =>
                                        PlaceholderImage(),
                                  ),
                                ),
                              ),
                              SizedBox(width: 14),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.product.getNameForLang(
                                          LanguageProvider.instance.lang,
                                        ),
                                        style: AppStyle.b1Semibold,
                                      ),
                                      Text(
                                        '${widget.product.price.toStringAsFixed(2)} TMT',
                                        style: AppStyle.b1Semibold.copyWith(
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      Spacer(),
                                      Row(
                                        children: [
                                          BistroButton(
                                            width: 54,
                                            height: 36,
                                            onPressed: _decrementQuantity,
                                            color:
                                                AppColors.backgroundSecondary,
                                            textColor: AppColors.textBlack,
                                            fontWeight: FontWeight.w600,
                                            padding: EdgeInsets.zero,
                                            child: SvgPicture.asset(
                                              'assets/icons/Minus.svg',
                                              width: 16,
                                              height: 16,
                                            ),
                                          ),

                                          Expanded(
                                            child: Container(
                                              height: 36,
                                              margin: EdgeInsets.symmetric(
                                                horizontal: 6,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors
                                                    .backgroundSecondary,
                                                borderRadius:
                                                    BorderRadius.circular(40),
                                              ),
                                              child: Center(
                                                child: Text(
                                                  '$_quantity',
                                                  style: AppStyle.b2Semibold,
                                                ),
                                              ),
                                            ),
                                          ),
                                          BistroButton(
                                            height: 36,
                                            width: 54,
                                            onPressed: _incrementQuantity,

                                            color:
                                                AppColors.backgroundSecondary,
                                            textColor: AppColors.textBlack,
                                            fontWeight: FontWeight.w600,
                                            padding: EdgeInsets.zero,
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
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (widget.product.modificators.isNotEmpty) ...[
                    ...widget.product.modificators.map((mod) {
                      final isSelected = _selectedModificatorIds.contains(
                        mod.id,
                      );
                      return InkWell(
                        onTap: () => _toggleModificator(mod.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          height: 56,
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: AppColors.borderDefault,
                                width: 1,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  mod.getNameForLang(
                                    LanguageProvider.instance.lang,
                                  ),
                                  style: AppStyle.b2Medium,
                                ),
                              ),
                              Text(
                                '+${mod.price.toStringAsFixed(2)} TMT',
                                style: AppStyle.b2Medium.copyWith(
                                  color: AppColors.textTertiary,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.backgroundSuccess
                                      : AppColors.backgroundTertiary,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.borderDefault,
                                    width: 1,
                                  ),
                                ),
                                child: isSelected
                                    ? Icon(
                                        Icons.check,
                                        size: 16,
                                        color: AppColors.white,
                                      )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                  Container(
                    width: double.infinity,
                    height: 1,
                    color: AppColors.borderDefault,
                  ),
                ],
              ),
            ),
          ),
          Container(
            height: 141,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.white),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.backgroundDefault,
                          borderRadius: BorderRadius.circular(50),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              l10nOf(context).total,
                              style: AppStyle.b1Medium,
                            ),
                            Text(
                              '${_totalPrice.toStringAsFixed(2)} TMT',
                              style: AppStyle.b1Semibold,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 9),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: BistroButton.primary(
                          onPressed: _handleAddToCart,
                          text: l10nOf(context).addToCart,
                          style: AppStyle.b1Semibold,
                        ),
                      ),
                    ],
                  ),
                ),

                Positioned(
                  top: -58,
                  left: 100,
                  right: 100,
                  child: AnimatedOpacity(
                    opacity: _isToastVisible ? 1 : 0,
                    duration: const Duration(milliseconds: 100),
                    child: Container(
                      width: 200,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.backgroundSuccessSoft,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        l10nOf(context).addedToCart,
                        style: AppStyle.b2Medium.copyWith(
                          color: AppColors.textSuccess,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
