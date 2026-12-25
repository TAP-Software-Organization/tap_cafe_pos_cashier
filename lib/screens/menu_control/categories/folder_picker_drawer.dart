import 'package:flutter/material.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/models.dart';
import '../../../providers/language_provider.dart';
import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../utils/tokens.dart';
import '../../../widgets/ds/ds.dart';

/// Putting a category into a folder, or taking it back out.
///
/// A folder is a category with categories inside it — there is no second
/// kind of row to create, so «сделать папкой» is this screen and nothing
/// else: point one category at another and the first becomes a folder.
///
/// Only the moves the backends will accept are offered, so the cashier is not
/// shown a choice that comes back as a refusal: one level, and a folder holds
/// no dishes. The server checks the same two rules again — this list is a
/// courtesy, not the guard.
class FolderPickerDrawer extends StatelessWidget {
  const FolderPickerDrawer({
    super.key,
    required this.category,
    required this.all,
    required this.onPick,
  });

  /// The category being moved.
  final Category category;

  /// Every category on the branch, as the screen has them.
  final List<Category> all;

  /// The folder it should go into; null takes it to the top level.
  final ValueChanged<int?> onPick;

  /// Categories this one may be put inside.
  ///
  /// Not itself; not one that already sits in a folder (that would be a
  /// second level); not one with dishes on it (a folder holds categories).
  /// And nothing at all when this category is already a folder — a folder
  /// cannot go into a folder.
  List<Category> get _candidates {
    final isFolder = all.any((c) => c.parentCategoryId == category.id);
    if (isFolder) return const [];
    return all
        .where(
          (c) =>
              c.id != category.id &&
              c.id != kNewCategoryId &&
              c.parentCategoryId == null &&
              c.products.isEmpty,
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final candidates = _candidates;
    final holds = all.where((c) => c.parentCategoryId == category.id).length;

    return DsDrawerSheet(
      title: category.getNameForLang(lang),
      subtitle: l10n.folderPickSubtitle,
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (holds > 0) ...[
            // It is a folder itself, so it has nowhere to go. Say that rather
            // than show an empty list.
            DsEmptyState(
              icon: Icons.folder_open,
              title: l10n.folderIsAFolder(holds),
              message: l10n.folderIsAFolderHint,
            ),
          ] else ...[
            if (category.parentCategoryId != null) ...[
              DsRow(
                onTap: () => onPick(null),
                padding: const EdgeInsets.all(AppSpace.s4),
                children: [
                  const GlassGlyph.of(
                    Icons.north,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppSpace.s3),
                  Expanded(
                    child: Text(l10n.folderTakeOut, style: AppStyle.labelMd),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s4),
            ],
            Text(l10n.folderPutInto, style: AppStyle.labelSm),
            const SizedBox(height: AppSpace.s2),
            if (candidates.isEmpty)
              DsEmptyState(
                icon: Icons.folder_off_outlined,
                title: l10n.folderNoCandidates,
                message: l10n.folderNoCandidatesHint,
              )
            else
              for (final c in candidates) ...[
                DsRow(
                  onTap: () => onPick(c.id),
                  padding: const EdgeInsets.all(AppSpace.s4),
                  children: [
                    const GlassGlyph.of(
                      Icons.folder_outlined,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: AppSpace.s3),
                    Expanded(
                      child: Text(
                        c.getNameForLang(lang),
                        style: AppStyle.labelMd,
                      ),
                    ),
                    if (c.id == category.parentCategoryId)
                      const GlassGlyph.of(
                        Icons.check,
                        size: 18,
                        color: AppColors.textSuccess,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.s2),
              ],
          ],
        ],
      ),
    );
  }
}
