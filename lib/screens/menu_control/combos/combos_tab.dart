import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_l10n.dart';
import '../../../widgets/confirm_dialog.dart';
import '../shared/menu_control_section.dart';
import '../shared/menu_control_section_switcher.dart';
import 'combo_editor.dart';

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

  /// Категория, по которой отобраны комбо. Null — все.
  int? _categoryId;

  /// У каких строк открыта правка. Смена отбора слева убрала бы такую
  /// строку из списка вместе с набранным.
  final Set<Object> _editing = {};

  void _onEditing(Object id, bool editing) {
    // Строка сообщает из своего setState — во время кадра вкладку не
    // перестраиваем, набор читается только при касании списка слева.
    editing ? _editing.add(id) : _editing.remove(id);
  }

  /// Смена отбора слева. При открытой правке сперва спрашивает — тем же
  /// окном, что и правка блюда при выходе.
  Future<void> _pickCategory(int? id) async {
    if (id == _categoryId) return;
    if (_editing.isNotEmpty) {
      final l10n = l10nOfRead(context);
      final leave = await showConfirmDialog(
        context: context,
        title: l10n.discardChangesTitle,
        message: l10n.discardChangesMessage,
        cancelLabel: l10n.cancel,
        confirmLabel: l10n.discardChanges,
        confirmIsDestructive: true,
      );
      if (leave != true || !mounted) return;
      _editing.clear();
    }
    setState(() => _categoryId = id);
  }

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
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;

    return BlocBuilder<MenuControlBloc, MenuControlState>(
      builder: (context, state) {
        final combos = state.combos;

        // Слева — «Все комбо» и категории, в которых комбо продаются.
        final groups = <(Category, List<MenuCombo>)>[];
        for (final category in state.categories) {
          final uuid = MenuIdRegistry.instance.categoryIds.uuidFor(category.id);
          if (uuid == null) continue;
          final inside = combos
              .where((c) => c.categoryIds.contains(uuid))
              .toList();
          if (inside.isNotEmpty) groups.add((category, inside));
        }
        final picked = groups.where((g) => g.$1.id == _categoryId).firstOrNull;
        final shown = picked?.$2 ?? combos;
        _editing.removeWhere((id) => !combos.any((c) => c.id == id));
        final creating = _isCreating && canManageMenu;

        final Widget rows;
        if (state.isLoadingCombos && combos.isEmpty) {
          rows = const Center(child: CircularProgressIndicator());
        } else if (shown.isEmpty && !creating) {
          rows = GlassSectionEmpty(l10n.noCombosYet);
        } else {
          rows = ListView(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: [
              if (creating)
                ComboEditor(
                  key: const ValueKey('new_combo'),
                  isCreating: true,
                  categories: state.categories,
                  dishes: state.dishes,
                  onCancel: () => setState(() => _isCreating = false),
                  // Новое комбо может не входить в отбор слева — отбор
                  // сбрасывается на «Все», чтобы запись была видна.
                  onSaved: () => setState(() {
                    _isCreating = false;
                    _categoryId = null;
                  }),
                ),
              for (final combo in shown)
                ComboEditor(
                  key: ValueKey(combo.id),
                  combo: combo,
                  categories: state.categories,
                  dishes: state.dishes,
                  onEditingChanged: (on) => _onEditing(combo.id, on),
                ),
            ],
          );
        }

        // Раскладка макета GlassMenu: слева список со счётчиками, справа
        // карточка со строками, «Новое комбо» — плиткой в правой колонке.
        return GlassSectionScaffold(
          tabs: MenuControlSectionSwitcher(
            selected: MenuControlSection.combos,
            onSelected: widget.onSectionSelected,
            visibleSections: widget.visibleSections,
          ),
          actions: [
            if (canManageMenu)
              GlassSectionAction(
                label: l10n.addCombo,
                icon: Icons.add,
                tone: GlassTileTone.primary,
                onPressed: () => setState(() => _isCreating = true),
              ),
          ],
          child: GlassMasterDetail(
            master: ListView(
              padding: EdgeInsets.zero,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: GlassMasterRow(
                    label: l10n.secGlassMenuAllCombos,
                    selected: picked == null,
                    count: '${combos.length}',
                    onTap: () => _pickCategory(null),
                  ),
                ),
                for (final (category, inside) in groups)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: GlassMasterRow(
                      label: category.getNameForLang(lang),
                      selected: picked?.$1.id == category.id,
                      count: '${inside.length}',
                      onTap: () => _pickCategory(category.id),
                    ),
                  ),
              ],
            ),
            detail: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GlassSectionHeader(
                  title: picked == null
                      ? l10n.combos
                      : picked.$1.getNameForLang(lang),
                  subtitle:
                      '${l10n.items(shown.length)} · '
                      '${l10n.secGlassMenuOnSale(shown.where((c) => c.isActive).length)}',
                ),
                Expanded(child: rows),
              ],
            ),
          ),
        );
      },
    );
  }
}
