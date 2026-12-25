import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/models.dart';
import '../../../providers/language_provider.dart';
import '../../../widgets/ds/ds.dart';
import '../../../widgets/glass_section_scaffold.dart';
import '../../../widgets/confirm_dialog.dart';
import '../shared/menu_control_section.dart';
import '../shared/menu_control_section_switcher.dart';
import 'modificator_row.dart';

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

  /// Категория, по которой отобраны дополнения. Null — все.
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

  /// Какие дополнения идут с блюдами категории — по самим блюдам.
  Set<int> _extrasOf(Category category) => {
    for (final product in category.products)
      for (final Modificator extra in product.modificators) extra.id,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    return BlocBuilder<MenuControlBloc, MenuControlState>(
      builder: (context, state) {
        final modificators = state.extras;
        final isLoading = state.isLoadingExtras;

        // Слева — «Все дополнения» и категории, с блюдами которых идут
        // дополнения; число — сколько их там.
        final groups = <(Category, Set<int>)>[
          for (final category in state.categories)
            if (_extrasOf(category).isNotEmpty) (category, _extrasOf(category)),
        ];
        final picked = groups.where((g) => g.$1.id == _categoryId).firstOrNull;
        _editing.removeWhere((id) => !modificators.any((m) => m.id == id));
        final shown = picked == null
            ? modificators
            : modificators.where((m) => picked.$2.contains(m.id)).toList();
        // В скольких блюдах стоит дополнение — серая вторая строка.
        int dishesWith(int id) => state.categories.fold(
          0,
          (sum, c) =>
              sum +
              c.products
                  .where((p) => p.modificators.any((m) => m.id == id))
                  .length,
        );

        final Widget rows;
        if (isLoading) {
          rows = const Center(child: CircularProgressIndicator());
        } else if (shown.isEmpty && !_isCreatingNew) {
          rows = GlassSectionEmpty(l10n.noModificatorsYet);
        } else {
          rows = ListView(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: [
              if (_isCreatingNew)
                ModificatorRow(
                  key: const ValueKey('new'),
                  isCreating: true,
                  // Новое дополнение ещё не стоит ни в одном блюде и в
                  // отбор по категории не попало бы — отбор сбрасывается
                  // на «Все», чтобы запись была видна.
                  onSaved: () {
                    _onSaved();
                    setState(() => _categoryId = null);
                  },
                  onCancel: _cancelCreate,
                ),
              for (final extra in shown)
                ModificatorRow(
                  key: ValueKey(extra.id),
                  modificator: extra,
                  dishCount: dishesWith(extra.id),
                  onSaved: _onSaved,
                  onDelete: () => _onDelete(extra.id),
                  onEditingChanged: (on) => _onEditing(extra.id, on),
                ),
            ],
          );
        }

        // Раскладка макета GlassMenu: слева список со счётчиками, справа
        // карточка со строками, действия — плитками в правой колонке.
        return GlassSectionScaffold(
          tabs: MenuControlSectionSwitcher(
            selected: MenuControlSection.extras,
            onSelected: widget.onSectionSelected,
            visibleSections: widget.visibleSections,
          ),
          actions: [
            GlassSectionAction(
              label: l10n.addExtra,
              icon: Icons.add,
              tone: GlassTileTone.primary,
              onPressed: _addNew,
            ),
            // Опасное — красным текстом, не заливкой. Пока удалять нечего,
            // плитка не нажимается.
            GlassSectionAction(
              label: l10n.deleteAll,
              icon: Icons.delete_outline,
              tone: GlassTileTone.danger,
              onPressed: modificators.isEmpty ? null : _onDeleteAll,
            ),
          ],
          child: GlassMasterDetail(
            master: ListView(
              padding: EdgeInsets.zero,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: GlassMasterRow(
                    label: l10n.secGlassMenuAllExtras,
                    selected: picked == null,
                    count: '${modificators.length}',
                    onTap: () => _pickCategory(null),
                  ),
                ),
                for (final (category, ids) in groups)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: GlassMasterRow(
                      label: category.getNameForLang(lang),
                      selected: picked?.$1.id == category.id,
                      count: '${ids.length}',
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
                      ? l10n.extras
                      : picked.$1.getNameForLang(lang),
                  subtitle: l10n.items(shown.length + (_isCreatingNew ? 1 : 0)),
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
