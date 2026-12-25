import '../../widgets/ds/ds.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../l10n/permission_texts.dart';
import '../../models/iam_permission.dart';
import '../../models/permission_override.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';

enum _OverrideChoice { inherit, grant, deny }

class PermissionOverridesDrawer extends StatelessWidget {
  const PermissionOverridesDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StaffControlBloc, StaffControlState>(
      buildWhen: (previous, current) =>
          previous.overridesStaffId != current.overridesStaffId ||
          previous.overrides != current.overrides ||
          previous.isOverridesLoading != current.isOverridesLoading ||
          previous.isSaving != current.isSaving,
      builder: (context, state) {
        final member = state.overridesStaff;
        if (member == null) return const SizedBox.shrink();

        final role = state.roleForStaff(member);
        final grouped = _groupPermissions(state.permissions);

        return Material(
          elevation: 16,
          child: Container(
            width: 480,
            color: AppColors.lightBackground,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10nOf(context).permissionOverrides,
                              style: AppStyle.h3Semibold,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              member.displayName,
                              style: AppStyle.b2Regular.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => context.read<StaffControlBloc>().add(
                          const StaffControlCloseOverrides(),
                        ),
                        icon: const GlassGlyph.of(Icons.close),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: state.isOverridesLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                          children: [
                            for (final entry in grouped.entries) ...[
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 8,
                                  top: 8,
                                ),
                                child: Text(
                                  permissionGroupTitle(context, entry.key),
                                  style: AppStyle.b1Semibold.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              for (final permission in entry.value)
                                _PermissionRow(
                                  permission: permission,
                                  roleHasDefault:
                                      role?.hasPermission(permission.name) ??
                                      false,
                                  permissionOverride: _findOverride(
                                    state.overrides,
                                    permission.id,
                                  ),
                                  isSaving: state.isSaving,
                                ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// By area, areas and permissions in a fixed, readable order (8 Dec 2026).
  /// Platform permissions are never given to a cafe's staff, so not shown.
  Map<String, List<IamPermission>> _groupPermissions(
    List<IamPermission> permissions,
  ) {
    final grouped = <String, List<IamPermission>>{};
    for (final permission in permissions) {
      if (permission.name.startsWith('super_admin.')) continue;
      grouped
          .putIfAbsent(
            permissionGroupOf(permission.name, permission.groupName),
            () => [],
          )
          .add(permission);
    }
    final areas = grouped.keys.toList()
      ..sort((a, b) {
        final byOrder = permissionGroupOrder(
          a,
        ).compareTo(permissionGroupOrder(b));
        return byOrder != 0 ? byOrder : a.compareTo(b);
      });
    return {
      for (final area in areas)
        area: grouped[area]!
          ..sort((a, b) {
            final byOrder = permissionOrder(
              a.name,
            ).compareTo(permissionOrder(b.name));
            return byOrder != 0 ? byOrder : a.name.compareTo(b.name);
          }),
    };
  }

  PermissionOverride? _findOverride(
    List<PermissionOverride> overrides,
    String permissionId,
  ) {
    for (final override in overrides) {
      if (override.permissionId == permissionId) return override;
    }
    return null;
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.permission,
    required this.roleHasDefault,
    required this.permissionOverride,
    required this.isSaving,
  });

  final IamPermission permission;
  final bool roleHasDefault;
  final PermissionOverride? permissionOverride;
  final bool isSaving;

  _OverrideChoice get _choice {
    if (permissionOverride == null) return _OverrideChoice.inherit;
    return permissionOverride!.isGranted
        ? _OverrideChoice.grant
        : _OverrideChoice.deny;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            permissionTitle(context, permission.name),
            style: AppStyle.b2Semibold,
          ),
          if (permissionHint(context, permission.name).isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              permissionHint(context, permission.name),
              style: AppStyle.b3Regular.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            roleHasDefault
                ? l10nOf(context).roleDefaultGranted
                : l10nOf(context).roleDefaultDenied,
            style: AppStyle.b3Regular.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          SegmentedButton<_OverrideChoice>(
            segments: [
              ButtonSegment(
                value: _OverrideChoice.inherit,
                label: Text(l10nOf(context).permissionDefault),
              ),
              ButtonSegment(
                value: _OverrideChoice.grant,
                label: Text(l10nOf(context).permissionGrant),
              ),
              ButtonSegment(
                value: _OverrideChoice.deny,
                label: Text(l10nOf(context).permissionDeny),
              ),
            ],
            selected: {_choice},
            onSelectionChanged: isSaving
                ? null
                : (selection) => _onSelectionChanged(context, selection.first),
          ),
        ],
      ),
    );
  }

  void _onSelectionChanged(BuildContext context, _OverrideChoice choice) {
    if (choice == _choice) return;

    final bloc = context.read<StaffControlBloc>();
    if (choice == _OverrideChoice.inherit) {
      bloc.add(StaffControlClearOverride(permission.id));
      return;
    }

    bloc.add(
      StaffControlSetOverride(
        permissionId: permission.id,
        isGranted: choice == _OverrideChoice.grant,
      ),
    );
  }
}
