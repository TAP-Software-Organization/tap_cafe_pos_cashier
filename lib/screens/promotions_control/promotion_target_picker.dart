import 'package:flutter/material.dart';

import '../../utils/search_match.dart';
import '../../l10n/app_l10n.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_text_field.dart';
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
    final query = _search.text.trim();
    return widget.entities
        .where((e) => e.kind == _tab)
        .where((e) => searchHit(query, [e.name]))
        .toList();
  }

  int _selectedIn(PickKind kind) => widget.entities
      .where((e) => e.kind == kind && _selected.contains(e.id))
      .length;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final visible = _visible();
    String? count(PickKind kind) {
      final n = _selectedIn(kind);
      return n == 0 ? null : '$n';
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 8),
          // The list is meant to be scanned and tapped; autofocusing the
          // search box would open the keyboard over the very rows it filters.
          child: GlassTextField.search(
            controller: _search,
            hintText: l10n.promoPickerSearch,
            onChanged: (_) => setState(() {}),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: GlassTabs<PickKind>(
            tabs: [
              GlassTab(
                value: PickKind.category,
                label: l10n.promoTabCategories,
                count: count(PickKind.category),
              ),
              GlassTab(
                value: PickKind.dish,
                label: l10n.promoTabDishes,
                count: count(PickKind.dish),
              ),
              GlassTab(
                value: PickKind.combo,
                label: l10n.promoTabCombos,
                count: count(PickKind.combo),
              ),
            ],
            value: _tab,
            fill: true,
            blur: false,
            moreLabel: l10n.glassMore,
            onChanged: (kind) => setState(() => _tab = kind),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Text(
                    l10n.promoPickerNothing,
                    style: AppStyle.body.copyWith(color: AppColors.ink3),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                  itemCount: visible.length,
                  separatorBuilder: (_, _) => const GlassHair(),
                  itemBuilder: (_, i) {
                    final entity = visible[i];
                    final checked = _selected.contains(entity.id);
                    return _PickRow(
                      name: entity.name,
                      checked: checked,
                      onTap: () => setState(() {
                        if (checked) {
                          _selected.remove(entity.id);
                        } else {
                          _selected.add(entity.id);
                        }
                      }),
                    );
                  },
                ),
        ),
        const GlassHair(),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.promoSelectedCount(_selected.length),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.label.copyWith(
                    color: AppColors.ink2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (_selected.isNotEmpty) ...[
                GlassPill(
                  label: l10n.promoPickerClear,
                  tone: GlassPillTone.strong,
                  blur: false,
                  onPressed: () => setState(_selected.clear),
                ),
                const SizedBox(width: 8),
              ],
              GlassPill(
                label: l10n.promoPickerDone,
                icon: Icons.check,
                tone: GlassPillTone.selected,
                horizontalPadding: 24,
                onPressed: () => widget.onDone(_selected),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Строка выбора: квадрат-галочка и название; нажимается вся строка.
class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.name,
    required this.checked,
    required this.onTap,
  });

  final String name;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: checked,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.inner),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: checked ? AppColors.selected : AppColors.soft2,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: checked
                        ? const GlassGlyph(
                            GlassIcons.check,
                            size: 16,
                            color: AppColors.onSelected,
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.body.copyWith(
                        color: AppColors.ink,
                        fontWeight: checked ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
