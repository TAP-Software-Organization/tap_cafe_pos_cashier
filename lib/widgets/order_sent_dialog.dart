import 'package:tap_console/l10n/app_l10n.dart';
import 'package:flutter/material.dart';

import '../models/cart_item.dart';
import '../models/modificator.dart';
import '../models/order_type.dart';
import '../models/product.dart';
import '../providers/language_provider.dart';
import '../utils/colors.dart';
import '../utils/menu_id_registry.dart';
import '../utils/money.dart';
import '../utils/order_number.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'buttons.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'menu_cart_sidebar.dart' show orderTypeLabel;

/// What was just sent, as a receipt.
///
/// Not a tick and a total: this is the only moment a guest can check that the
/// extras they picked and the dishes inside a combo actually went, and the
/// basket behind it has already been emptied. It names the order the way the
/// waiter will — by its number.
class OrderSentDialog extends StatelessWidget {
  const OrderSentDialog({
    required this.lines,
    required this.total,
    required this.orderNumber,
    required this.tableName,
    required this.orderType,
    required this.footnote,
    required this.onClose,
    this.game,
    this.onSecondary,
    this.secondaryLabel,
  });

  final List<CartItem> lines;
  final double total;
  final int? orderNumber;
  final String? tableName;
  final OrderType orderType;

  /// What happens next, in the caller's words — the console says where to
  /// watch the order, the tablet says a waiter has to take it.
  final String footnote;

  final VoidCallback onClose;

  /// Вместе с заказом включали время: пошло оно или нет — и почему. Заказ
  /// при этом уже на кухне, и кассир не должен подумать, что не ушёл и он.
  final ({bool started, String text})? game;

  /// The optional second button. The console offers "open it in orders" to
  /// whoever can see them, and nothing to whoever cannot.
  final VoidCallback? onSecondary;
  final String? secondaryLabel;

  /// The extras of a plain line, or the dishes of a combo with whatever was
  /// added to each — the same text as the chips in the basket.
  String _details(CartItem item, String lang) {
    final ids = MenuIdRegistry.instance;

    if (item.comboSlotSelections.isNotEmpty) {
      return [
        for (final slot in item.comboSlotSelections)
          if (slot.extraIds.isEmpty)
            ids.dishDisplayName(slot.dishId, lang)
          else
            '${ids.dishDisplayName(slot.dishId, lang)} + '
                '${slot.extraIds.map((id) => ids.extraDisplayName(id, lang)).join(', ')}',
      ].join(' · ');
    }

    return item.product
        .getSelectedModificators(item.modificatorIds)
        .map((m) => m.getNameForLang(lang))
        .join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;

    return Center(
      child: Container(
        width: 520,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [
            BoxShadow(
              color: Color(0x380E121B),
              blurRadius: 60,
              offset: Offset(0, 24),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
              child: Row(
                children: [
                  Container(
                    height: 48,
                    width: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.backgroundSuccessSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const GlassGlyph.of(
                      Icons.check,
                      size: 26,
                      color: AppColors.backgroundSuccess,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          orderNumber != null
                              ? l10n.orderNumberSent(
                                  publicOrderNumber(orderNumber!),
                                )
                              : l10n.orderSubmitted,
                          style: AppStyle.h4Semibold.copyWith(
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          [
                            if (tableName != null) tableName!,
                            orderTypeLabel(l10n, orderType),
                          ].join(' · '),
                          style: AppStyle.b2Medium.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (game case final game?)
              Container(
                key: const ValueKey('order-sent-game'),
                margin: const EdgeInsets.fromLTRB(24, 0, 24, 18),
                padding: const EdgeInsets.all(AppSpace.s3),
                decoration: BoxDecoration(
                  color: game.started
                      ? AppColors.backgroundSuccessSoft
                      : AppColors.backgroundErrorSoft,
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                ),
                child: Row(
                  children: [
                    GlassGlyph.of(
                      game.started
                          ? Icons.timer_outlined
                          : Icons.timer_off_outlined,
                      size: 20,
                      color: game.started
                          ? AppColors.textSuccess
                          : AppColors.textError,
                    ),
                    const SizedBox(width: AppSpace.s2),
                    Expanded(
                      child: Text(
                        game.text,
                        style: AppStyle.b2Medium.copyWith(
                          color: game.started
                              ? AppColors.textSuccess
                              : AppColors.textError,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // Capped and scrollable: a table of six ordering twenty dishes
            // must not push the buttons off the screen.
            Flexible(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 300),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: AppColors.backgroundSecondary),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final item in lines)
                        _ReceiptLine(
                          item: item,
                          details: _details(item, lang),
                          name: item.product.getNameForLang(lang),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.borderDefault)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        l10n.total,
                        style: AppStyle.b2Medium.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        Money.format(total),
                        style: AppStyle.h3Semibold.copyWith(
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Nothing reaches the kitchen until a waiter takes it, so
                  // the copy says what is still to happen, not "sent".
                  Text(
                    footnote,
                    style: AppStyle.b3Medium.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppPressable(
                          onPressed: onClose,
                          borderRadius: BorderRadius.circular(AppRadius.r14),
                          child: Container(
                            height: 52,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(
                                AppRadius.r14,
                              ),
                              border: Border.all(
                                color: AppColors.borderDefault,
                              ),
                            ),
                            child: Text(
                              l10n.close,
                              style: AppStyle.b1Semibold.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (onSecondary != null && secondaryLabel != null) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppPressable(
                            onPressed: onSecondary,
                            borderRadius: BorderRadius.circular(AppRadius.r14),
                            child: Container(
                              height: 52,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.accentBrand,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.r14,
                                ),
                              ),
                              child: Text(
                                secondaryLabel!,
                                style: AppStyle.b1Semibold.copyWith(
                                  color: AppColors.textOnBrand,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiptLine extends StatelessWidget {
  const _ReceiptLine({
    required this.item,
    required this.name,
    required this.details,
  });

  final CartItem item;
  final String name;
  final String details;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 24,
            constraints: const BoxConstraints(minWidth: 28),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: AppColors.backgroundDefault,
              borderRadius: BorderRadius.circular(AppRadius.r8),
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                '${item.quantity}×',
                style: AppStyle.b3Semibold.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  style: AppStyle.b2Semibold.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                if (details.isNotEmpty)
                  Text(
                    details,
                    style: AppStyle.b3Medium.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            Money.amount(item.lineTotal),
            style: AppStyle.b2Semibold.copyWith(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}
