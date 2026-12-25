import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../models/courier.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/courier_drawers.dart';
import '../../widgets/courier_labels.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_section_scaffold.dart';

/// A courier in the staff list.
///
/// Standing one down never deletes them — the runs they carried point at the
/// row — it only takes them out of the assignment picker. This list keeps
/// showing them, greyed, so they can be put back on the line.
class CourierRow extends StatelessWidget {
  const CourierRow({super.key, required this.courier, this.canManage = false});

  final Courier courier;

  /// Whoever may hand an order over may also keep the roster.
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final active = courier.isActive;
    // Строка макета GlassStaff: кружок со значком, имя и серым телефон с
    // транспортом, состояние таблеткой, справа «Снять с линии» / «Вернуть».
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.hair)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.soft2,
              shape: BoxShape.circle,
            ),
            child: GlassGlyph(
              GlassIcons.truck,
              size: 20,
              color: active ? AppColors.ink : AppColors.ink3,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  courier.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: active ? AppColors.ink : AppColors.ink2,
                  ),
                ),
                Text(
                  '${courier.phone} · ${vehicleLabel(context, courier.vehicle)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          if (active)
            courierPresenceBadge(context, courier)
          else
            GlassChip(label: l10n.courierStoodDown),
          if (canManage) ...[
            const SizedBox(width: AppSpace.s3),
            if (active)
              GlassPill(
                label: l10n.standCourierDown,
                tone: GlassPillTone.danger,
                height: AppLayout.touchMin,
                horizontalPadding: AppSpace.g6,
                blur: false,
                onPressed: () => _confirm(context),
              )
            else
              GlassRowEditPill(
                label: l10n.bringCourierBack,
                icon: null,
                onPressed: () => context.read<CouriersBloc>().add(
                  CouriersSetActive(courierId: courier.id, isActive: true),
                ),
              ),
          ],
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  void _confirm(BuildContext context) {
    final bloc = context.read<CouriersBloc>();
    final l10n = l10nOfRead(context);
    showConfirmDialog(
      context: context,
      title: l10n.standCourierDown,
      message: l10n.standCourierDownConfirm(courier.name),
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.standCourierDown,
      confirmIsDestructive: true,
      onConfirm: () =>
          bloc.add(CouriersSetActive(courierId: courier.id, isActive: false)),
    );
  }
}
