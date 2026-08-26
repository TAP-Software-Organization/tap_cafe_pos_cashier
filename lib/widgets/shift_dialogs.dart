import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import 'buttons.dart';
import '../utils/tokens.dart';

Future<void> showOpenShiftDialog(BuildContext context) async {
  final cashController = TextEditingController(text: '0');

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 423,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.r16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10nOf(ctx).openShift, style: AppStyle.h3Semibold),
              const SizedBox(height: 8),
              Text(
                l10nOf(ctx).openShiftDescription,
                style: AppStyle.h5Regular.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: cashController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: InputDecoration(
                  labelText: l10nOf(ctx).openingCash,
                  fillColor: AppColors.backgroundSecondary,
                  filled: true,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
                style: AppStyle.b2Medium,
              ),
              const SizedBox(height: 24),
              BlocBuilder<ShiftBloc, ShiftState>(
                buildWhen: (previous, current) =>
                    previous.isSaving != current.isSaving,
                builder: (context, state) {
                  return BistroButton.primary(
                    onPressed: state.isSaving
                        ? () {}
                        : () => Navigator.of(ctx).pop(true),
                    text: l10nOf(ctx).openShift,
                    style: AppStyle.b1Semibold,
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 16,
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              BistroButton.secondary(
                onPressed: () => Navigator.of(ctx).pop(false),
                text: l10nOf(ctx).cancel,
                style: AppStyle.b1Semibold,
                color: AppColors.backgroundSecondary,
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  if (confirmed != true || !context.mounted) {
    cashController.dispose();
    return;
  }

  final cash = double.tryParse(cashController.text.trim()) ?? 0;
  cashController.dispose();
  context.read<ShiftBloc>().add(ShiftOpen(openingCash: cash < 0 ? 0 : cash));
}

Future<void> showCloseShiftDialog(BuildContext context) async {
  final cashController = TextEditingController(text: '0');
  final notesController = TextEditingController();

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 423,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.r16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10nOf(ctx).closeShift, style: AppStyle.h3Semibold),
              const SizedBox(height: 8),
              Text(
                l10nOf(ctx).closeShiftDescription,
                style: AppStyle.h5Regular.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: cashController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: InputDecoration(
                  labelText: l10nOf(ctx).closingCash,
                  fillColor: AppColors.backgroundSecondary,
                  filled: true,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
                style: AppStyle.b2Medium,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: l10nOf(ctx).shiftNotes,
                  alignLabelWithHint: true,
                  fillColor: AppColors.backgroundSecondary,
                  filled: true,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
                style: AppStyle.b2Medium,
              ),
              const SizedBox(height: 24),
              BlocBuilder<ShiftBloc, ShiftState>(
                buildWhen: (previous, current) =>
                    previous.isSaving != current.isSaving,
                builder: (context, state) {
                  return BistroButton.primary(
                    onPressed: state.isSaving
                        ? () {}
                        : () => Navigator.of(ctx).pop(true),
                    text: l10nOf(ctx).closeShift,
                    style: AppStyle.b1Semibold,
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 16,
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              BistroButton.secondary(
                onPressed: () => Navigator.of(ctx).pop(false),
                text: l10nOf(ctx).cancel,
                style: AppStyle.b1Semibold,
                color: AppColors.backgroundSecondary,
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  if (confirmed != true || !context.mounted) {
    cashController.dispose();
    notesController.dispose();
    return;
  }

  final cash = double.tryParse(cashController.text.trim()) ?? 0;
  final notes = notesController.text.trim();
  cashController.dispose();
  notesController.dispose();

  context.read<ShiftBloc>().add(
    ShiftClose(
      closingCash: cash < 0 ? 0 : cash,
      notes: notes.isEmpty ? null : notes,
    ),
  );
}
