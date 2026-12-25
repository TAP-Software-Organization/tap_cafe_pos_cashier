import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/iam_role.dart';
import '../../models/staff_member.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import 'invite_staff_card.dart';

/// The chip that shows couriers instead of a role. Couriers are not a role
/// in IAM — a courier is an account with a courier record — so the filter
/// carries a sentinel rather than an id from the roles table.
const String kCourierFilterId = '__couriers__';

/// Роли, под которыми в филиале действительно кто-то работает.
///
/// Бокс в `GET /iam/roles` отдаёт все активные роли ветки — у Алтына их
/// тринадцать, — а людей держат на четырёх. Полоса рисовала чип на каждую
/// роль, и девять из них открывались в «Нет сотрудников с этой ролью»: фильтр
/// предлагал выбрать то, чего нет. Порядок ролей оставляем как пришёл от
/// бокса, чтобы полоса не перетасовывалась от загрузки к загрузке.
List<IamRole> staffFilterRoles(List<IamRole> roles, List<StaffMember> staff) {
  final taken = <String>{
    for (final member in staff)
      for (final role in member.roles) role.id,
  };
  return [
    for (final role in roles)
      if (taken.contains(role.id)) role,
  ];
}

/// Есть ли из чего выбирать. Одна роль и ни одного курьера — это выбор между
/// «Все» и ровно тем же списком, поэтому полосу не показываем вовсе.
bool shouldShowStaffFilter({
  required List<IamRole> roles,
  required bool showCouriers,
}) {
  return roles.length + (showCouriers ? 1 : 0) >= 2;
}

/// Narrows the staff list to one role. The same segment control the orders
/// filter and the section switcher use, so all three read as one family.
class StaffRoleFilter extends StatelessWidget {
  const StaffRoleFilter({
    super.key,
    required this.roles,
    required this.showCouriers,
    required this.selectedRoleId,
    required this.onSelected,
  });

  final List<IamRole> roles;

  /// Чип «Курьеры». Курьеров грузят только при праве `canAssignDeliveries`, и
  /// без курьеров чип нажимался в пустоту — поэтому его ставит экран, который
  /// видит и право, и список.
  final bool showCouriers;

  final String? selectedRoleId;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    // Таблетки, а не полоса с прокруткой: на экране 1024 роли в ряд не
    // входят, и «Курьеры» — последние — прятались за краем. Что не вошло,
    // уходит в «Ещё» и открывается списком; выбранная роль из ушедших
    // называет «Ещё» своим именем.
    return GlassTabs<String?>(
      value: selectedRoleId,
      onChanged: onSelected,
      moreLabel: l10nOf(context).glassMore,
      height: AppLayout.touchMin,
      blur: false,
      tabs: [
        GlassTab(value: null, label: l10nOf(context).all),
        for (final role in roles)
          GlassTab(
            value: role.id,
            label: localizedRoleName(context, role.name),
          ),
        if (showCouriers)
          GlassTab(
            value: kCourierFilterId,
            label: l10nOf(context).couriersInStaff,
          ),
      ],
    );
  }
}
