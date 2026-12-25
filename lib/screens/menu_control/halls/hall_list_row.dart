import 'package:flutter/material.dart';

import '../../../utils/colors.dart';
import '../../../utils/tokens.dart';
import '../../../widgets/ds/ds.dart';
import '../../../widgets/glass_section_scaffold.dart';

/// Строка зала в списке слева на «Залах и столах»: название, число столов,
/// выбранная — чёрная.
///
/// Отдельный виджет с ключом зала, чтобы список можно было заменить на
/// `ReorderableListView.builder`, не перекладывая строку: слева у неё место
/// под ручку. Ручка появляется, когда строке дали [index] — место в списке,
/// за которое её тянут; без него (сейчас — всегда, и у черновика нового
/// зала — всегда) ручки нет и строка выглядит как на макете `GlassHalls`.
class HallListRow extends StatelessWidget {
  const HallListRow({
    super.key,
    required this.hallId,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.index,
  });

  final String hallId;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  /// Место в списке залов — за что тянуть. Null — зал не перетаскивается.
  final int? index;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: GlassMasterRow(
        label: label,
        selected: selected,
        count: '$count',
        leading: index == null
            ? null
            : GlassDragHandle(
                key: ValueKey('drag-hall-$hallId'),
                index: index!,
                color: selected ? AppColors.onSelectedMuted : AppColors.ink3,
              ),
        onTap: onTap,
      ),
    );
  }
}

/// Ручка порядка слева у строки зала или стола: зона 44 px, за неё строку
/// тянут в `ReorderableListView`. Вне такого списка ничего не делает.
class GlassDragHandle extends StatelessWidget {
  const GlassDragHandle({super.key, required this.index, this.color});

  final int index;
  final Color? color;

  @override
  Widget build(BuildContext context) => ReorderableDragStartListener(
    index: index,
    child: SizedBox(
      width: AppLayout.touchMin,
      height: AppLayout.touchMin,
      child: Center(
        child: GlassGlyph(
          // У макета своего значка «тянуть» нет — тот же, что в «Меню».
          GlassIcons.swap,
          size: 20,
          color: color ?? AppColors.ink3,
        ),
      ),
    ),
  );
}
