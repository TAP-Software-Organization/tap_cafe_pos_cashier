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

/// Widths of the cells that are not always filled, so every row's chips and
/// buttons line up under each other. Wide enough for the longest label in any
/// of the three languages.
const double _roleColumn = 140;
const double _pinColumn = 170;
const double _tablesColumn = 155;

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

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: DsRow(
        // The whole row opens the person's card: the name, the phone, the
        // role and the PIN are all edited in one place, and a list row is
        // where a manager looks for them first.
        onTap: () => context.read<StaffControlBloc>().add(
          StaffControlOpenEdit(member.id),
        ),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          // A staff list is read down its columns, not across one row: who is
          // a waiter, who still owes a PIN change. The cells after the name
          // used to be laid one after another, so a row with no warning — or
          // with no table button, because the person is not a waiter — pulled
          // its role chip left, and the column zig-zagged down the screen.
          // Each optional cell now holds its width whether or not it is
          // filled, which costs a little space and buys a straight edge.
          SizedBox(
            width: _roleColumn,
            child: Align(
              alignment: Alignment.centerLeft,
              // Все роли человека, а не первая попавшаяся: раньше он стоял в
              // списке двумя строками, по одной на назначение, и строка,
              // которую управляющий открывал, зависела от порядка ответа
              // бокса. Строка одна, значков столько, сколько ролей — в столбец
              // они не влезают рядом, поэтому переносятся.
              child: Wrap(
                spacing: AppSpace.s1,
                runSpacing: AppSpace.s1,
                children: [
                  for (final role in member.roles)
                    DsBadge(
                      label: localizedRoleName(context, role.name),
                      tone: role.name.toUpperCase() == 'WAITER'
                          ? DsTone.brand
                          : DsTone.neutral,
                      maxWidth: _roleColumn,
                    ),
                  if (narrow && member.mustChangePin)
                    DsPill(label: l10n.mustChangePin, tone: DsTone.warning),
                ],
              ),
            ),
          ),
          if (!narrow)
            SizedBox(
              width: _pinColumn,
              child: member.mustChangePin
                  ? Align(
                      alignment: Alignment.centerRight,
                      child: DsPill(
                        label: l10n.mustChangePin,
                        tone: DsTone.warning,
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
                    child: DsButton(
                      label: l10n.assignTables,
                      size: DsButtonSize.sm,
                      onPressed: () => context.read<StaffControlBloc>().add(
                        StaffControlOpenAssignTables(member.id),
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(width: AppSpace.s2),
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
          const SizedBox(width: AppSpace.s2),
          // Says the row leads somewhere, since everything else on it is a
          // control that stops the tap before it reaches the row.
          const Icon(
            Icons.chevron_right,
            size: 20,
            color: AppColors.textTertiary,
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
