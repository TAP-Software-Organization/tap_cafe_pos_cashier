import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import 'buttons.dart';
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

        return Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isOpen ? AppColors.success500 : AppColors.textError,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isOpen
                    ? l10nOf(context).shiftOpen
                    : l10nOf(context).shiftClosed,
                style: AppStyle.b2Semibold,
              ),
              if (isOpen && canClose) ...[
                const SizedBox(width: 10),
                BistroButton(
                  onPressed: state.isSaving
                      ? () {}
                      : () => showCloseShiftDialog(context),
                  text: l10nOf(context).closeShift,
                  style: AppStyle.b3Semibold.copyWith(
                    color: AppColors.textError,
                  ),
                  color: AppColors.backgroundErrorSoft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                ),
              ] else if (!isOpen && canOpen) ...[
                const SizedBox(width: 10),
                BistroButton.primary(
                  onPressed: state.isSaving
                      ? () {}
                      : () => showOpenShiftDialog(context),
                  text: l10nOf(context).openShift,
                  style: AppStyle.b3Semibold,
                  boxShadow: const [],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                ),
              ],
            ],
          ),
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
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.backgroundWarningSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.warning300),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: AppColors.warning700),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10nOf(context).shiftClosedBanner,
                  style: AppStyle.b2Medium.copyWith(
                    color: AppColors.warning700,
                  ),
                ),
              ),
              if (canOpen)
                BistroButton.primary(
                  onPressed: state.isSaving
                      ? () {}
                      : () => showOpenShiftDialog(context),
                  text: l10nOf(context).openShift,
                  style: AppStyle.b2Semibold,
                  boxShadow: const [],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
