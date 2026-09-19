import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/iam_role.dart';
import '../../widgets/ds/ds.dart';
import 'invite_staff_card.dart';

/// The chip that shows couriers instead of a role. Couriers are not a role
/// in IAM — a courier is an account with a courier record — so the filter
/// carries a sentinel rather than an id from the roles table.
const String kCourierFilterId = '__couriers__';

/// Narrows the staff list to one role. The same segment control the orders
/// filter and the section switcher use, so all three read as one family.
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
    return DsSegment<String?>(
      value: selectedRoleId,
      onChanged: onSelected,
      items: [
        DsSegmentItem(value: null, label: l10nOf(context).all),
        for (final role in roles)
          DsSegmentItem(
            value: role.id,
            label: localizedRoleName(context, role.name),
          ),
        DsSegmentItem(
          value: kCourierFilterId,
          label: l10nOf(context).couriersInStaff,
        ),
      ],
    );
  }
}
