import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/models.dart';
import '../../../providers/language_provider.dart';
import '../../../utils/colors.dart';
import '../../../utils/menu_id_registry.dart';
import '../../../utils/style.dart';
import '../../../widgets/buttons.dart';

class AddExistingDishesDrawer extends StatefulWidget {
  const AddExistingDishesDrawer({
    super.key,
    required this.category,
    required this.onClose,
  });

  final Category category;
  final VoidCallback onClose;

  @override
  State<AddExistingDishesDrawer> createState() =>
      _AddExistingDishesDrawerState();
}

class _AddExistingDishesDrawerState extends State<AddExistingDishesDrawer> {
  late final Set<int> _selectedIds;

  @override
  void initState() {
    super.initState();
    _selectedIds = {};
  }

  List<MenuDish> _availableDishes(MenuControlState state) {
    final ids = MenuIdRegistry.instance;
    final categoryUuid = ids.categoryIds.uuidFor(widget.category.id);
    if (categoryUuid == null) return const [];

    return state.dishes.where((dish) {
      if (dish.deletedAt != null) return false;
      return !dish.categoryIds.contains(categoryUuid);
    }).toList()
      ..sort((a, b) {
        final lang = LanguageProvider.instance.lang;
        return a.displayName(lang).compareTo(b.displayName(lang));
      });
  }

  Future<void> _save() async {
    if (_selectedIds.isEmpty) return;
    final bloc = context.read<MenuControlBloc>();
    if (bloc.state.isUpdating) return;

    bloc.add(
      MenuControlAddDishesToCategory(
        categoryId: widget.category.id,
        productIds: _selectedIds.toList(),
      ),
    );

    await bloc.stream.firstWhere((state) => !state.isUpdating);
    if (!mounted) return;
    if (bloc.state.error == null) {
      widget.onClose();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(bloc.state.error!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.instance.lang;

    return Material(
      elevation: 16,
      child: Container(
        width: 420,
        color: AppColors.lightBackground,
        child: BlocBuilder<MenuControlBloc, MenuControlState>(
          builder: (context, state) {
            final dishes = _availableDishes(state);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Add existing dishes',
                              style: AppStyle.h3Semibold,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.category.getNameForLang(lang),
                              style: AppStyle.b2Regular.copyWith(
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: widget.onClose,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: state.isLoading && dishes.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : dishes.isEmpty
                      ? Center(
                          child: Text(
                            'No other dishes available',
                            style: AppStyle.b1Medium.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: dishes.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final dish = dishes[index];
                            final productId =
                                MenuIdRegistry.instance.productIds.idFor(
                              dish.id,
                            );
                            final selected = _selectedIds.contains(productId);
                            return InkWell(
                              onTap: () {
                                setState(() {
                                  if (selected) {
                                    _selectedIds.remove(productId);
                                  } else {
                                    _selectedIds.add(productId);
                                  }
                                });
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.borderDefault,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            dish.displayName(lang),
                                            style: AppStyle.b1Semibold,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${dish.price.toStringAsFixed(2)} TMT',
                                            style: AppStyle.b3Medium.copyWith(
                                              color: AppColors.textTertiary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Checkbox(
                                      value: selected,
                                      onChanged: (value) {
                                        setState(() {
                                          if (value == true) {
                                            _selectedIds.add(productId);
                                          } else {
                                            _selectedIds.remove(productId);
                                          }
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Row(
                    children: [
                      Expanded(
                        child: BistroButton.secondary(
                          onPressed: widget.onClose,
                          text: l10nOf(context).cancel,
                          style: AppStyle.b1Semibold,
                          color: AppColors.backgroundDefault,
                          boxShadow: const [],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: BistroButton.primary(
                          onPressed: _selectedIds.isEmpty || state.isUpdating
                              ? () {}
                              : _save,
                          text: state.isUpdating
                              ? '...'
                              : l10nOf(context).save,
                          style: AppStyle.b1Semibold,
                          boxShadow: const [],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

extension on MenuDish {
  String displayName(String lang) {
    switch (lang) {
      case 'tm':
        return (nameTm?.trim().isNotEmpty == true) ? nameTm! : name;
      case 'ru':
        return (nameRu?.trim().isNotEmpty == true) ? nameRu! : name;
      case 'en':
        return (nameEn?.trim().isNotEmpty == true) ? nameEn! : name;
      default:
        return name;
    }
  }
}
