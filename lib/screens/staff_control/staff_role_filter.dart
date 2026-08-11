import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/iam_role.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import 'invite_staff_card.dart';

class StaffRoleFilter extends StatelessWidget {
  const StaffRoleFilter({
    super.key,
    required this.roles,
    required this.selectedRoleId,
    required this.onSelected,
  });

  final List<IamRole> roles;
  final String? selectedRoleId;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(40),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _chip(
              context,
              label: l10nOf(context).all,
              roleId: null,
            ),
            for (final role in roles)
              _chip(
                context,
                label: localizedRoleName(context, role.name),
                roleId: role.id,
              ),
          ],
        ),
      ),
    );
  }

  Widget _chip(
    BuildContext context, {
    required String label,
    required String? roleId,
  }) {
    final isSelected = selectedRoleId == roleId;
    return InkWell(
      onTap: () => onSelected(roleId),
      borderRadius: BorderRadius.circular(40),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.backgroundDefault : Colors.transparent,
          borderRadius: BorderRadius.circular(40),
        ),
        child: Text(label, style: AppStyle.b1Semibold),
      ),
    );
  }
}
