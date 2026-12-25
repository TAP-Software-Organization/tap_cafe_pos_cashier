import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../models/staff_member.dart';
import '../../providers/auth_provider.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/style.dart';
import '../../widgets/confirm_dialog.dart';
import 'invite_staff_card.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_section_scaffold.dart';

/// Widths of the cells that are not always filled, so every row's chips and
/// buttons line up under each other. Wide enough for the longest label in any
/// of the three languages.
const double _roleColumn = 140;
const double _pinColumn = 170;
const double _tablesColumn = 168;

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
    // Роль может быть не одна: бокс разрешает человеку держать в филиале
    // несколько назначений, и столы нужны ему, если официант — хоть одно из
    // них.
    final isWaiter = member.hasRoleNamed('WAITER');
    // На экране уже 1200 справа стоит колонка действий, и строке не хватает
    // ширины на все столбцы: имя сжималось до трёх букв. Столбец «нужна
    // смена PIN» там убирается, а сама пометка встаёт под ролью.
    final narrow = GlassLayout.of(context).narrow;
    final active = member.isActive;

    // Строка макета GlassStaff: кружок с инициалами, имя и телефон серым,
    // роли таблетками, «Назначить столы» и «Права», выключатель и стрелка.
    return InkWell(
      // The whole row opens the person's card: the name, the phone, the
      // role and the PIN are all edited in one place, and a list row is
      // where a manager looks for them first.
      onTap: () =>
          context.read<StaffControlBloc>().add(StaffControlOpenEdit(member.id)),
      child: Container(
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
              child: Text(
                _initials,
                style: AppStyle.body.copyWith(
                  fontWeight: FontWeight.w800,
                  color: active ? AppColors.ink : AppColors.ink3,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    member.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: active ? AppColors.ink : AppColors.ink2,
                    ),
                  ),
                  Text(
                    member.phone,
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
            // A staff list is read down its columns, not across one row: who
            // is a waiter, who still owes a PIN change. Each optional cell
            // holds its width whether or not it is filled, which costs a
            // little space and buys a straight edge.
            SizedBox(
              width: _roleColumn,
              child: Align(
                alignment: Alignment.centerLeft,
                // Все роли человека, а не первая попавшаяся: строка одна,
                // таблеток столько, сколько ролей — в столбец они не влезают
                // рядом, поэтому переносятся.
                child: Wrap(
                  spacing: AppSpace.s1,
                  runSpacing: AppSpace.s1,
                  children: [
                    for (final role in member.roles)
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: _roleColumn,
                        ),
                        child: GlassChip(
                          label: localizedRoleName(context, role.name),
                          kind: role.name.toUpperCase() == 'WAITER'
                              ? GlassChipKind.ok
                              : GlassChipKind.soft,
                        ),
                      ),
                    if (narrow && member.mustChangePin)
                      GlassChip(
                        label: l10n.mustChangePin,
                        kind: GlassChipKind.wait,
                      ),
                  ],
                ),
              ),
            ),
            if (!narrow)
              SizedBox(
                width: _pinColumn,
                child: member.mustChangePin
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: GlassChip(
                          label: l10n.mustChangePin,
                          kind: GlassChipKind.wait,
                        ),
                      )
                    : null,
              ),
            const SizedBox(width: AppSpace.s2),
            SizedBox(
              width: _tablesColumn,
              child: isWaiter
                  ? Align(
                      alignment: Alignment.centerRight,
                      child: GlassRowEditPill(
                        label: l10n.assignTables,
                        icon: null,
                        onPressed: () => context.read<StaffControlBloc>().add(
                          StaffControlOpenAssignTables(member.id),
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: AppSpace.s2),
            GlassRowEditPill(
              label: l10n.permissions,
              icon: null,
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
            const SizedBox(width: AppSpace.s2),
            // Says the row leads somewhere, since everything else on it is a
            // control that stops the tap before it reaches the row.
            const GlassGlyph(GlassIcons.chevR, size: 18, color: AppColors.ink2),
            const SizedBox(width: 4),
          ],
        ),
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
