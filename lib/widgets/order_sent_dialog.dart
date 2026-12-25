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
import 'package:tap_console/widgets/ds/ds.dart';
import 'menu_cart_sidebar.dart' show orderTypeLabel;
import 'package:tap_console/widgets/glass_order_parts.dart';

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

    // Карточка «Стекла»: заголовок, строки чека как на экране заказа,
    // итог и внизу действия — закрыть и одно главное.
    return Center(
      child: Container(
        width: 520,
        margin: const EdgeInsets.all(AppSpace.g5),
        decoration: BoxDecoration(
          color: AppColors.solid,
          borderRadius: BorderRadius.circular(AppRadius.card),
          boxShadow: const [
            BoxShadow(
              color: Color(0x380E121B),
              blurRadius: 60,
              offset: Offset(0, 24),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      height: 52,
                      width: 52,
                      decoration: const BoxDecoration(
                        color: AppColors.okSoft,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const GlassGlyph.of(
                        Icons.check,
                        size: 26,
                        color: AppColors.ok,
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
                            style: AppStyle.title.copyWith(
                              fontSize: 24,
                              height: 30 / 24,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            [
                              if (tableName != null) tableName!,
                              orderTypeLabel(l10n, orderType),
                            ].join(' · '),
                            style: AppStyle.body.copyWith(
                              color: AppColors.ink2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (game case final game?)
                  Container(
                    key: const ValueKey('order-sent-game'),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(AppSpace.s3),
                    decoration: BoxDecoration(
                      color: game.started ? AppColors.okSoft : AppColors.tint,
                      borderRadius: BorderRadius.circular(AppRadius.inner),
                    ),
                    child: Row(
                      children: [
                        GlassGlyph.of(
                          game.started
                              ? Icons.timer_outlined
                              : Icons.error_outline,
                          size: 20,
                          color: game.started
                              ? AppColors.ok
                              : AppColors.tintInk,
                        ),
                        const SizedBox(width: AppSpace.s2),
                        Expanded(
                          child: Text(
                            game.text,
                            style: AppStyle.label.copyWith(
                              fontWeight: FontWeight.w600,
                              color: game.started
                                  ? AppColors.ok
                                  : AppColors.tintInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                // Capped and scrollable: a table of six ordering twenty
                // dishes must not push the buttons off the screen.
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final item in lines)
                            GlassSentLine(
                              quantity: item.quantity,
                              name: item.product.getNameForLang(lang),
                              status: _details(item, lang),
                              price: Money.amount(item.lineTotal),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const GlassHair(),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GlassTotalRow(
                    label: l10n.total,
                    value: Money.format(total),
                  ),
                ),
                const SizedBox(height: 6),
                // Nothing reaches the kitchen until a waiter takes it, so
                // the copy says what is still to happen, not "sent".
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    footnote,
                    style: AppStyle.caption.copyWith(
                      color: AppColors.ink3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: GlassPill(
                        label: l10n.close,
                        tone: GlassPillTone.strong,
                        height: 56,
                        expand: true,
                        blur: false,
                        onPressed: onClose,
                      ),
                    ),
                    if (onSecondary != null && secondaryLabel != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: GlassPrimaryButton(
                          label: secondaryLabel!,
                          height: 56,
                          onPressed: onSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
