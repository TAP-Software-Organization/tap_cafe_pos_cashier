import 'package:baytown_admin/providers/language_provider.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/buttons.dart';
import 'package:flutter/material.dart';
import '../models/models.dart';

class CategoryNavBar extends StatelessWidget {
  final int? selectedCategoryId;
  final List<Category> categories;
  final Function(int?) onCategorySelected;

  const CategoryNavBar({
    super.key,
    this.selectedCategoryId,
    required this.categories,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final allCategories = [...categories];

    return ColoredBox(
      color: AppColors.lightBackground,
      child: SizedBox(
        width: double.infinity,
        child: SizedBox(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 0, 10),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: allCategories.asMap().entries.map((entry) {
                final index = entry.key;
                final category = entry.value;
                final isSelected =
                    selectedCategoryId == category.id ||
                    (selectedCategoryId == null && index == 0);

                return Padding(
                  padding: EdgeInsets.only(
                    right: index < allCategories.length - 1 ? 10 : 0,
                  ),
                  child: _CategoryButton(
                    label: category.getNameForLang(
                      LanguageProvider.instance.lang,
                    ),
                    isSelected: isSelected,
                    onTap: () => onCategorySelected(category.id),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: BistroButton(
          onPressed: onTap,
          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 10),
          color: isSelected ? AppColors.primary : AppColors.white,
          textColor: AppColors.textBlack,
          style: AppStyle.b1Semibold,
          fontWeight: FontWeight.w600,
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppColors.primaryShadow
                  : AppColors.secondaryShadow,
              blurRadius: 0,
              spreadRadius: 0,
              offset: const Offset(0, 3),
            ),
          ],
          text: label,
        ),
      ),
    );
  }
}
