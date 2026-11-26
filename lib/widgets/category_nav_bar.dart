import 'package:flutter/material.dart';

import '../models/models.dart';
import '../providers/language_provider.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// The row of category pills above the menu grid.
class CategoryNavBar extends StatelessWidget {
  const CategoryNavBar({
    super.key,
    this.selectedCategoryId,
    required this.categories,
    required this.onCategorySelected,
    this.compact = false,
  });

  /// Плотная полоса: ниже ростом и теснее, для экрана быстрого заказа.
  final bool compact;

  final int? selectedCategoryId;
  final List<Category> categories;
  final ValueChanged<int?> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpace.s3 : AppSpace.s6,
        vertical: compact ? AppSpace.s2 : AppSpace.s4,
      ),
      child: Row(
        children: [
          for (var i = 0; i < categories.length; i++)
            Padding(
              padding: EdgeInsets.only(
                right: i < categories.length - 1
                    ? (compact ? AppSpace.s1 : AppSpace.s2)
                    : 0,
              ),
              child: DsChoiceChip(
                label: categories[i].getNameForLang(
                  LanguageProvider.instance.lang,
                ),
                // Nothing picked yet means the first category is showing.
                selected:
                    selectedCategoryId == categories[i].id ||
                    (selectedCategoryId == null && i == 0),
                count: categories[i].products.length,
                offer: categories[i].sectionOffers.isEmpty
                    ? null
                    : categories[i].sectionOffers.first.label(
                        LanguageProvider.instance.lang,
                      ),
                compact: compact,
                onTap: () => onCategorySelected(categories[i].id),
              ),
            ),
        ],
      ),
    );
  }
}
