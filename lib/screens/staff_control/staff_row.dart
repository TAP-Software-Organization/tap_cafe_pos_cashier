import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../models/staff_member.dart';
import '../../providers/auth_provider.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../widgets/confirm_dialog.dart';
import 'invite_staff_card.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';

class StaffRowCard extends StatelessWidget {
  const StaffRowCard({
    super.key,
    required this.member,
    required this.isCurrentUser,
  });

  final StaffMember member;
  final bool isCurrentUser;

  String get _initials {
    final parts = member.displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '—';
    return parts.take(2).map((p) => p.characters.first.toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final isWaiter = member.roleName.toUpperCase() == 'WAITER';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: DsRow(
        children: [
          DsAvatar(initials: _initials, size: 40),
          const SizedBox(width: AppSpace.s3),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  member.displayName,
                  style: AppStyle.labelSm.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  member.phone,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: DsBadge(
                label: localizedRoleName(context, member.roleName),
                tone: isWaiter ? DsTone.brand : DsTone.neutral,
              ),
            ),
          ),
          if (member.mustChangePin) ...[
            DsPill(label: l10n.mustChangePin, tone: DsTone.warning),
            const SizedBox(width: AppSpace.s2),
          ],
          if (isWaiter) ...[
            DsButton(
              label: l10n.assignTables,
              size: DsButtonSize.sm,
              onPressed: () => context.read<StaffControlBloc>().add(
                StaffControlOpenAssignTables(member.id),
              ),
            ),
            const SizedBox(width: AppSpace.s2),
          ],
          DsButton(
            label: l10n.permissions,
            size: DsButtonSize.sm,
            onPressed: () => context.read<StaffControlBloc>().add(
              StaffControlOpenOverrides(member.id),
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          DsSwitch(
            value: member.isActive,
            semanticLabel: member.displayName,
            // You cannot switch yourself off and lock yourself out.
            onChanged: isCurrentUser
                ? null
                : (value) => _onToggleActive(context, value),
          ),
        ],
      ),
    );
  }

  void _onToggleActive(BuildContext context, bool isActive) {
    if (isActive) {
      context.read<StaffControlBloc>().add(
        StaffControlToggleActive(userId: member.id, isActive: true),
      );
      return;
    }

    showConfirmDialog(
      context: context,
      title: l10nOfRead(context).deactivateStaff,
      message: l10nOfRead(context).deactivateStaffConfirm(member.displayName),
      cancelLabel: l10nOfRead(context).cancel,
      confirmLabel: l10nOfRead(context).deactivate,
      confirmIsDestructive: true,
      onConfirm: () {
        context.read<StaffControlBloc>().add(
          StaffControlToggleActive(userId: member.id, isActive: false),
        );
      },
    );
  }
}

bool isCurrentStaffUser(BuildContext context, String userId) {
  return context.read<AuthProvider>().user?.id == userId;
}
