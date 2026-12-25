import 'package:flutter/material.dart';

import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';

/// Общее окно подтверждения в облике «Стекло»: карточка со скруглением 30,
/// заголовок 21/800, текст 15/600 и две кнопки-таблетки по 48 px.
///
/// Отмена — светлая, главное действие — чёрная таблетка. Опасное
/// (`confirmIsDestructive`: удаление, отмена заказа) — красный текст на
/// светлом: красной заливки нет, красная кнопка на кассе одна — главная.
///
/// Текст многострочный и не обрезается: в него пишут номер заказа, гостя,
/// адрес и курьера. Если он выше окна — листается, кнопки остаются на виду.
///
/// Returns true when confirmed, false when cancelled, null when dismissed.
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
    builder: (ctx) => SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            // Material, а не голый Container: без него текст внутри рисуется
            // аварийным шрифтом — красным с жёлтым подчёркиванием.
            child: Material(
              key: const ValueKey('confirm-dialog-card'),
              color: AppColors.solid,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              title,
                              style: AppStyle.title.copyWith(
                                fontSize: 21,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              message,
                              style: AppStyle.body.copyWith(
                                fontSize: 15,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    // В один ряд справа; длинные подписи, которым в ряд
                    // тесно, встают друг под другом, а не обрезаются.
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _ConfirmPill(
                          key: const ValueKey('confirm-dialog-cancel'),
                          label: cancelLabel ?? 'Cancel',
                          fill: AppColors.soft,
                          ink: AppColors.ink,
                          onPressed: () => Navigator.of(ctx).pop(false),
                        ),
                        // Предлагается всегда; флаг выбирает только цвет.
                        _ConfirmPill(
                          key: const ValueKey('confirm-dialog-confirm'),
                          label: confirmLabel ?? 'Delete',
                          fill: confirmIsDestructive
                              ? AppColors.soft
                              : AppColors.selected,
                          ink: confirmIsDestructive
                              ? AppColors.tintInk
                              : AppColors.onSelected,
                          strong: !confirmIsDestructive,
                          onPressed: () {
                            Navigator.of(ctx).pop(true);
                            onConfirm?.call();
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Кнопка-таблетка окна: 48 px, по ширине подписи, не уже 112.
class _ConfirmPill extends StatelessWidget {
  const _ConfirmPill({
    super.key,
    required this.label,
    required this.fill,
    required this.ink,
    required this.onPressed,
    this.strong = false,
  });

  final String label;
  final Color fill;
  final Color ink;
  final VoidCallback onPressed;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: fill,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: 112,
              minHeight: AppLayout.control,
              maxHeight: AppLayout.control,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.body.copyWith(
                    color: ink,
                    fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
