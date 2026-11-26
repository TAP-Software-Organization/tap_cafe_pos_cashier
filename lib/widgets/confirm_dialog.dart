import 'package:flutter/material.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import 'buttons.dart';
import '../utils/tokens.dart';

/// A confirm dialog styled like the order-created dialog:
/// fixed width, rounded container, icon, title, message, two buttons.
/// Returns true when confirmed, false when cancelled.
Future<bool?> showConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String? cancelLabel,
  String? confirmLabel,
  VoidCallback? onConfirm,
  bool confirmIsDestructive = false,
}) async {
  return showDialog<bool>(
    context: context,
    // Material, а не голый Container: без него текст внутри рисуется
    // аварийным шрифтом — красным с жёлтым подчёркиванием. Так выглядел
    // каждый диалог подтверждения в кассе.
    builder: (ctx) => Center(
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.r16),
        clipBehavior: Clip.antiAlias,
        child: Container(
          width: 423,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                height: 88,
                width: 88,
                decoration: BoxDecoration(
                  color: confirmIsDestructive
                      ? AppColors.backgroundErrorSoft
                      : AppColors.backgroundSuccess,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Icon(
                  confirmIsDestructive ? Icons.delete_outline : Icons.check,
                  color: AppColors.textError,
                  size: 44,
                ),
              ),
              const SizedBox(height: 32),
              Text(
                title,
                style: AppStyle.h3Semibold,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: AppStyle.h5Regular.copyWith(
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              // Always offered. It used to be drawn only for a destructive
              // action, so a plain "are you sure" had one button — Cancel —
              // and could not be answered yes at all. Every caller happened
              // to be a deletion, so nobody had met it. The flag now picks
              // the colour and nothing else.
              AppButton.primary(
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 16,
                ),
                textColor: AppColors.white,
                onPressed: () {
                  Navigator.of(ctx).pop(true);
                  onConfirm?.call();
                },
                text: confirmLabel ?? 'Delete',
                style: AppStyle.b1Semibold,
              ),
              const SizedBox(height: 12),
              AppButton.secondary(
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 16,
                ),
                color: AppColors.backgroundSecondary,
                onPressed: () => Navigator.of(ctx).pop(false),
                text: cancelLabel ?? 'Cancel',
                style: AppStyle.b1Semibold,
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.backgroundDefault,
                    blurRadius: 0,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
