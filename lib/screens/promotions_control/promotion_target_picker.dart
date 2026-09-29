import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../widgets/buttons.dart';
import 'promotion_pick_entity.dart';

/// Item picker rendered as a *page inside* [PromotionEditorDrawer] — the
/// drawer swaps its body for this and shows a back arrow. Replaces the old
/// flat dropdown that held every category, dish and combo in one unsearchable
/// list.
class PromotionTargetPicker extends StatefulWidget {
  const PromotionTargetPicker({
    super.key,
    required this.entities,
    required this.initialSelected,
    required this.onDone,
    required this.onCancel,
  });

  final List<PickEntity> entities;
  final Set<String> initialSelected;
  final void Function(Set<String> ids) onDone;
  final VoidCallback onCancel;

  @override
  State<PromotionTargetPicker> createState() => _PromotionTargetPickerState();
}

class _PromotionTargetPickerState extends State<PromotionTargetPicker> {
  late final TextEditingController _search;
  late Set<String> _selected;
  PickKind _tab = PickKind.category;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController();
    _selected = {...widget.initialSelected};
    // Open on the tab that already has something selected, so re-opening the
    // picker lands where the admin left off.
    for (final kind in PickKind.values) {
      if (widget.entities.any(
        (e) => e.kind == kind && _selected.contains(e.id),
      )) {
        _tab = kind;
        break;
      }
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<PickEntity> _visible() {
    final query = _search.text.trim().toLowerCase();
    return widget.entities
        .where((e) => e.kind == _tab)
        .where((e) => query.isEmpty || e.name.toLowerCase().contains(query))
        .toList();
  }

  int _selectedIn(PickKind kind) => widget.entities
      .where((e) => e.kind == kind && _selected.contains(e.id))
      .length;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final visible = _visible();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          // The list is meant to be scanned and tapped; autofocusing the
          // search box would open the keyboard over the very rows it filters.
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: l10n.promoPickerSearch,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(_search.clear),
                    ),
              filled: true,
              fillColor: AppColors.cardBackground,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.borderDefault),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.borderDefault),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              for (final kind in PickKind.values) ...[
                Expanded(
                  child: _PickerTab(
                    label: switch (kind) {
                      PickKind.category => l10n.promoTabCategories,
                      PickKind.dish => l10n.promoTabDishes,
                      PickKind.combo => l10n.promoTabCombos,
                    },
                    badge: _selectedIn(kind),
                    selected: _tab == kind,
                    onTap: () => setState(() => _tab = kind),
                  ),
                ),
                if (kind != PickKind.values.last) const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Text(
                    l10n.promoPickerNothing,
                    style: AppStyle.b1Regular.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  itemCount: visible.length,
                  itemBuilder: (_, i) {
                    final entity = visible[i];
                    final checked = _selected.contains(entity.id);
                    return CheckboxListTile(
                      value: checked,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(entity.name, style: AppStyle.b1Regular),
                      onChanged: (value) => setState(() {
                        if (value == true) {
                          _selected.add(entity.id);
                        } else {
                          _selected.remove(entity.id);
                        }
                      }),
                    );
                  },
                ),
        ),
        Container(
          decoration: const BoxDecoration(
            color: AppColors.cardBackground,
            border: Border(top: BorderSide(color: AppColors.borderDefault)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.promoSelectedCount(_selected.length),
                  style: AppStyle.b2Regular.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (_selected.isNotEmpty)
                TextButton(
                  onPressed: () => setState(_selected.clear),
                  child: Text(l10n.promoPickerClear),
                ),
              const SizedBox(width: 8),
              BistroButton.primary(
                onPressed: () => widget.onDone(_selected),
                text: l10n.promoPickerDone,
                style: AppStyle.b1Semibold,
                boxShadow: const [],
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PickerTab extends StatelessWidget {
  const _PickerTab({
    required this.label,
    required this.badge,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.backgroundBrandSoft
          : AppColors.backgroundSecondary,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.borderFocus : AppColors.borderDefault,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: selected ? AppStyle.b2Semibold : AppStyle.b2Regular,
                ),
              ),
              if (badge > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundBrand,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$badge',
                    style: AppStyle.b3Semibold.copyWith(
                      color: AppColors.textOnBrand,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
