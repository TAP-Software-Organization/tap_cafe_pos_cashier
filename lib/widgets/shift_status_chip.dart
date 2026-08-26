import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'shift_dialogs.dart';

class ShiftStatusChip extends StatelessWidget {
  const ShiftStatusChip({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final canOpen = user?.canOpenShift ?? false;
    final canClose = user?.canCloseShift ?? false;

    return BlocBuilder<ShiftBloc, ShiftState>(
      builder: (context, state) {
        final isOpen = state.isOpen;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DsBadge(
              label: isOpen
                  ? l10nOf(context).shiftOpen
                  : l10nOf(context).shiftClosed,
              tone: isOpen ? DsTone.success : DsTone.neutral,
              showDot: true,
            ),
            if (isOpen && canClose) ...[
              const SizedBox(width: 8),
              DsButton(
                label: l10nOf(context).closeShift,
                variant: DsButtonVariant.danger,
                size: DsButtonSize.sm,
                onPressed: state.isSaving
                    ? null
                    : () => showCloseShiftDialog(context),
              ),
            ] else if (!isOpen && canOpen) ...[
              const SizedBox(width: 8),
              DsButton.primary(
                label: l10nOf(context).openShift,
                size: DsButtonSize.sm,
                onPressed: state.isSaving
                    ? null
                    : () => showOpenShiftDialog(context),
              ),
            ],
          ],
        );
      },
    );
  }
}

class ShiftClosedBanner extends StatelessWidget {
  const ShiftClosedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final canOpen = context.watch<AuthProvider>().user?.canOpenShift ?? false;

    return BlocBuilder<ShiftBloc, ShiftState>(
      buildWhen: (previous, current) =>
          previous.isOpen != current.isOpen ||
          previous.isLoading != current.isLoading ||
          previous.isSaving != current.isSaving,
      builder: (context, state) {
        if (state.isLoading || state.isOpen) {
          return const SizedBox.shrink();
        }

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.backgroundWarningSoft,
            borderRadius: BorderRadius.circular(AppRadius.r12),
            border: Border.all(color: AppColors.warning200),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.info_outline,
                size: 20,
                color: AppColors.textWarning,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10nOf(context).shiftClosedBanner,
                  style: AppStyle.labelSm.copyWith(
                    color: AppColors.textWarning,
                  ),
                ),
              ),
              if (canOpen)
                DsButton.primary(
                  label: l10nOf(context).openShift,
                  size: DsButtonSize.sm,
                  onPressed: state.isSaving
                      ? null
                      : () => showOpenShiftDialog(context),
                ),
            ],
          ),
        );
      },
    );
  }
}
