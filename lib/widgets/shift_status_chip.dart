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
import 'buttons.dart';
import 'ds/ds.dart';
import 'shift_dialogs.dart';

/// Состояние смены — одной нажимаемой плашкой.
///
/// Их было две: бейдж «Смена открыта» и красная кнопка «Закрыть смену»
/// рядом. Две плашки об одном и том же съедали полшапки, а читались как
/// разные вещи — хотя говорить о смене можно только одно: открыта она или
/// нет, и что с этим сделать.
///
/// Нажатие ведёт в тот же диалог, что и кнопка: закрытие спрашивает про
/// наличные в кассе, открытие — про стартовую сумму. Случайным касанием
/// смену не закроешь.
///
/// Кому смену трогать не разрешено, видит ту же плашку, но не нажимаемую:
/// состояние смены — не секрет, оно объясняет, почему касса не принимает
/// заказы.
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
        final l10n = l10nOf(context);
        final mayAct = isOpen ? canClose : canOpen;

        // Стеклянная таблетка 44 px с точкой состояния: зелёная — смена
        // открыта, серая — закрыта.
        final badge = GlassSurface(
          radius: AppLayout.touchMin / 2,
          height: AppLayout.touchMin,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isOpen ? AppColors.ok : AppColors.textFaint,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isOpen ? l10n.shiftOpen : l10n.shiftClosed,
                maxLines: 1,
                style: AppStyle.label.copyWith(color: AppColors.ink),
              ),
            ],
          ),
        );

        if (!mayAct || state.isSaving) return badge;

        return Tooltip(
          message: isOpen ? l10n.closeShift : l10n.openShift,
          child: AppPressable(
            borderRadius: BorderRadius.circular(AppRadius.full),
            onPressed: () => isOpen
                ? showCloseShiftDialog(context)
                : showOpenShiftDialog(context),
            child: badge,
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
          margin: const EdgeInsets.fromLTRB(
            AppLayout.screenPad,
            0,
            AppLayout.screenPad,
            AppSpace.g3,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.waitSoft,
            borderRadius: BorderRadius.circular(AppRadius.tile),
          ),
          child: Row(
            children: [
              const GlassGlyph.of(
                Icons.error_outline,
                size: 20,
                color: AppColors.textWarning,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10nOf(context).shiftClosedBanner,
                  style: AppStyle.label.copyWith(
                    color: AppColors.waitInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              // Чёрная, а не красная: баннер стоит над любым разделом, и
              // красная кнопка там уже может быть своя.
              if (canOpen)
                GlassPill(
                  label: l10nOf(context).openShift,
                  tone: GlassPillTone.selected,
                  height: AppLayout.touchMin,
                  blur: false,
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
