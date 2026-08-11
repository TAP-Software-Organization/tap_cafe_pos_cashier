import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../models/staff_member.dart';
import '../../providers/auth_provider.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../widgets/buttons.dart';
import '../../widgets/confirm_dialog.dart';
import 'invite_staff_card.dart';

class StaffRowCard extends StatelessWidget {
  const StaffRowCard({
    super.key,
    required this.member,
    required this.isCurrentUser,
  });

  final StaffMember member;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.displayName, style: AppStyle.h4Semibold),
                const SizedBox(height: 4),
                Text(member.phone, style: AppStyle.b2Regular),
              ],
            ),
          ),
          Expanded(
            child: Text(
              localizedRoleName(context, member.roleName),
              style: AppStyle.b1Medium,
            ),
          ),
          if (member.mustChangePin)
            Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.backgroundWarningSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                l10nOf(context).mustChangePin,
                style: AppStyle.b3Medium.copyWith(color: AppColors.warning700),
              ),
            ),
          if (member.roleName.toUpperCase() == 'WAITER') ...[
            BistroButton.secondary(
              onPressed: () => context.read<StaffControlBloc>().add(
                StaffControlOpenAssignTables(member.id),
              ),
              text: l10nOf(context).assignTables,
              style: AppStyle.b2Semibold,
              color: AppColors.backgroundDefault,
              boxShadow: [],
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            const SizedBox(width: 12),
          ],
          BistroButton.secondary(
            onPressed: () => context.read<StaffControlBloc>().add(
              StaffControlOpenOverrides(member.id),
            ),
            text: l10nOf(context).permissions,
            style: AppStyle.b2Semibold,
            color: AppColors.backgroundDefault,
            boxShadow: [],
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          const SizedBox(width: 12),
          Switch(
            value: member.isActive,
            inactiveTrackColor: AppColors.backgroundDefault,
            inactiveThumbColor: AppColors.backgroundDefault,
            activeTrackColor: AppColors.success500,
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
