import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/models.dart';
import '../../../providers/language_provider.dart';
import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../widgets/buttons.dart';
import '../../../widgets/confirm_dialog.dart';
import '../shared/menu_control_section.dart';
import '../shared/menu_control_section_switcher.dart';
import 'modificator_row.dart';
import '../../../utils/tokens.dart';

class ExtrasTab extends StatefulWidget {
  final ValueChanged<MenuControlSection> onSectionSelected;
  final List<MenuControlSection> visibleSections;

  const ExtrasTab({
    required this.onSectionSelected,
    required this.visibleSections,
  });

  @override
  State<ExtrasTab> createState() => ExtrasTabState();
}

class ExtrasTabState extends State<ExtrasTab> {
  bool _isCreatingNew = false;

  void _loadModificators() {
    context.read<MenuControlBloc>().add(const MenuControlFetchExtras());
  }

  void _addNew() {
    setState(() {
      _isCreatingNew = true;
    });
  }

  void _cancelCreate() {
    setState(() {
      _isCreatingNew = false;
    });
  }

  void _onSaved() {
    _loadModificators();
    setState(() {
      _isCreatingNew = false;
    });
  }

  void _onDelete(int id) async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10nOfRead(context).menuControlNotConnected)),
    );
  }

  Future<void> _onDeleteAll() async {
    final modificators = context.read<MenuControlBloc>().state.extras;
    if (modificators.isEmpty) return;
    final confirmed = await showConfirmDialog(
      context: context,
      title: l10nOfRead(context).deleteModificator,
      message: l10nOfRead(context).deleteAllExtrasConfirm(modificators.length),
      cancelLabel: l10nOfRead(context).cancel,
      confirmLabel: l10nOfRead(context).delete,
      confirmIsDestructive: true,
    );
    if (confirmed != true || !mounted) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10nOfRead(context).menuControlNotConnected)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MenuControlBloc, MenuControlState>(
      builder: (context, state) {
        final modificators = state.extras;
        final isLoading = state.isLoadingExtras;
        final itemCount = modificators.length + (_isCreatingNew ? 1 : 0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Categories/Extras/Combos switcher
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  MenuControlSectionSwitcher(
                    selected: MenuControlSection.extras,
                    onSelected: widget.onSectionSelected,
                    visibleSections: widget.visibleSections,
                  ),
                ],
              ),
            ),
            // Extras section header: icon, title, count, Add extra, Delete All, toggle
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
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
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(24),
                                topRight: Radius.circular(24),
                              ),
                              color: AppColors.backgroundSecondary,
                            ),
                            child: Row(
                              children: [
                                Text(
                                  l10nOf(context).extras,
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
                                const SizedBox(width: 20),
                                Container(
                                  width: 1,
                                  height: 24,
                                  color: AppColors.borderDefault,
                                ),
                                const Spacer(),
                                AppButton.primary(
                                  onPressed: _addNew,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  boxShadow: [],
                                  text: l10nOf(context).addExtra,
                                  style: AppStyle.b2Semibold,
                                ),
                                const SizedBox(width: 12),
                                AppButton(
                                  onPressed: modificators.isEmpty
                                      ? () {}
                                      : _onDeleteAll,
                                  color: modificators.isEmpty
                                      ? AppColors.backgroundDefault
                                      : AppColors.backgroundErrorSoft,
                                  text: l10nOf(context).deleteAll,
                                  padding: EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 16,
                                  ),
                                  style: AppStyle.b2Semibold.copyWith(
                                    color: modificators.isEmpty
                                        ? AppColors.textTertiary
                                        : AppColors.textError,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isLoading)
                            const Center(child: CircularProgressIndicator())
                          else if (modificators.isEmpty && !_isCreatingNew)
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(
                                  l10nOf(context).noModificatorsYet,
                                  style: AppStyle.h5Regular.copyWith(
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ),
                            )
                          else
                            ...List.generate(
                              modificators.length + (_isCreatingNew ? 1 : 0),
                              (index) => index == 0 && _isCreatingNew
                                  ? ModificatorRow(
                                      key: const ValueKey('new'),
                                      isCreating: true,
                                      onSaved: _onSaved,
                                      onCancel: _cancelCreate,
                                    )
                                  : ModificatorRow(
                                      key: ValueKey(
                                        modificators[index -
                                                (_isCreatingNew ? 1 : 0)]
                                            .id,
                                      ),
                                      modificator:
                                          modificators[index -
                                              (_isCreatingNew ? 1 : 0)],
                                      onSaved: _onSaved,
                                      onDelete: () => _onDelete(
                                        modificators[index -
                                                (_isCreatingNew ? 1 : 0)]
                                            .id,
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Modificators list
          ],
        );
      },
    );
  }
}
