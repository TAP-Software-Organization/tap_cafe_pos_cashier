import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/widgets/buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_l10n.dart';
import '../shared/menu_control_section.dart';
import '../shared/menu_control_section_switcher.dart';
import 'combo_editor.dart';
import '../../../utils/tokens.dart';

class MenuControlCombosTab extends StatefulWidget {
  const MenuControlCombosTab({
    super.key,
    required this.onSectionSelected,
    required this.visibleSections,
  });

  final ValueChanged<MenuControlSection> onSectionSelected;
  final List<MenuControlSection> visibleSections;

  @override
  State<MenuControlCombosTab> createState() => _MenuControlCombosTabState();
}

class _MenuControlCombosTabState extends State<MenuControlCombosTab> {
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<MenuControlBloc>().add(const MenuControlFetchCombos());
    });
  }

  @override
  Widget build(BuildContext context) {
    final canManageMenu =
        context.watch<AuthProvider>().user?.canManageMenu ?? false;

    return BlocBuilder<MenuControlBloc, MenuControlState>(
      builder: (context, state) {
        final combos = state.combos;
        final itemCount = combos.length + (_isCreating ? 1 : 0);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  MenuControlSectionSwitcher(
                    selected: MenuControlSection.combos,
                    onSelected: widget.onSectionSelected,
                    visibleSections: widget.visibleSections,
                  ),
                  const Spacer(),
                  if (canManageMenu)
                    AppButton.primary(
                      onPressed: () => setState(() => _isCreating = true),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      boxShadow: const [],
                      text: l10nOf(context).addCombo,
                      style: AppStyle.b2Semibold,
                    ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.r14),
                    color: AppColors.white,
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 17,
                        ),
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(24),
                            topRight: Radius.circular(24),
                          ),
                          color: AppColors.backgroundSecondary,
                        ),
                        child: Row(
                          children: [
                            Text(
                              l10nOf(context).combos,
                              style: AppStyle.h3Semibold,
                            ),
                            const SizedBox(width: 20),
                            Container(
                              width: 1,
                              height: 24,
                              color: AppColors.borderDefault,
                            ),
                            const SizedBox(width: 20),
                            Text(
                              l10nOf(context).items(itemCount),
                              style: AppStyle.b1Medium,
                            ),
                          ],
                        ),
                      ),
                      if (state.isLoadingCombos && combos.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (combos.isEmpty && !_isCreating)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            l10nOf(context).noCombosYet,
                            style: AppStyle.h5Regular.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        )
                      else ...[
                        if (_isCreating && canManageMenu)
                          ComboEditor(
                            key: const ValueKey('new_combo'),
                            isCreating: true,
                            categories: state.categories,
                            dishes: state.dishes,
                            onCancel: () => setState(() => _isCreating = false),
                            onSaved: () => setState(() => _isCreating = false),
                          ),
                        for (final combo in combos)
                          ComboEditor(
                            key: ValueKey(combo.id),
                            combo: combo,
                            categories: state.categories,
                            dishes: state.dishes,
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
