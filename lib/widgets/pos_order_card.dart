import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/models/models.dart';
import 'package:baytown_admin/models/pos_order.dart';
import 'package:baytown_admin/providers/providers.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/placeholder_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../utils/money.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'order_line_editor.dart';

class _AddonRow {
  const _AddonRow(this.label, this.price);

  final String label;
  final double price;
}

class PosOrderCard extends StatelessWidget {
  const PosOrderCard({super.key, required this.order});

  final PosOrder order;

  String _formatOrderDateTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    final time = DateFormat('HH:mm').format(dateTime);
    final date = DateFormat('dd / MM / yyyy').format(dateTime);
    return '$time  $date';
  }

  String _orderTypeLabel(BuildContext context) {
    final l10n = l10nOf(context);
    switch (order.orderType.toUpperCase()) {
      case 'DINE_IN':
        return l10n.orderTypeDineIn;
      case 'TAKEAWAY':
      case 'TAKE_AWAY':
        return l10n.orderTypeTakeaway;
      case 'DELIVERY':
        return l10n.orderTypeDelivery;
      default:
        return order.orderType;
    }
  }

  /// Tone for the status badge. CLOSED stays neutral: a closed order is a
  /// finished one, not a good or bad one.
  DsTone _statusTone(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return DsTone.warning;
      case 'OPEN':
      case 'SENT_TO_KITCHEN':
      case 'COOKING':
      case 'READY':
        return DsTone.success;
      case 'CANCELLED':
        return DsTone.error;
      default:
        return DsTone.neutral;
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return Icons.schedule;
      case 'CANCELLED':
        return Icons.block;
      default:
        return Icons.check_circle_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.backgroundTertiary,
        borderRadius: BorderRadius.circular(AppRadius.r14),
        border: Border.all(color: AppColors.borderDefault),
        boxShadow: AppShadow.xs,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _buildHeader(context),
          const Divider(height: 1, color: AppColors.borderDefault),
          _buildContent(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    // The leading facts, joined by dividers rather than each carrying one, so
    // a takeaway order — which has no table — does not leave a dangling
    // separator behind.
    final facts = <Widget>[
      // Per-shift sequence, not the id — this is the number the kitchen and the
      // receipt call the order by, so it stays even though the table now says
      // which order this is.
      Text(
        '#${order.orderNumber}',
        style: AppStyle.labelMd.copyWith(color: AppColors.textPrimary),
      ),
      if (order.tableName != null)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.table_restaurant_outlined,
              size: 18,
              color: AppColors.textTertiary,
            ),
            const SizedBox(width: 6),
            Text(
              order.tableName!,
              style: AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
            ),
          ],
        ),
      Text(
        _orderTypeLabel(context),
        style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
      ),
      if (order.deliveryAddress != null)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: AppColors.textTertiary,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  order.deliveryAddress!,
                  style: AppStyle.paraSm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      Text(
        Money.format(order.total),
        style: AppStyle.labelMd.copyWith(color: AppColors.textPrimary),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s3,
      ),
      child: Row(
        children: [
          for (var i = 0; i < facts.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(width: AppSpace.s3),
              _headerDivider(),
              const SizedBox(width: AppSpace.s3),
            ],
            facts[i],
          ],
          const Spacer(),
          Text(
            _formatOrderDateTime(order.updatedAt?.toLocal()),
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(width: AppSpace.s4),
          DsBadge(
            label: order.orderStatus,
            tone: _statusTone(order.orderStatus),
            icon: _statusIcon(order.orderStatus),
          ),
        ],
      ),
    );
  }

  Widget _headerDivider() =>
      Container(height: 20, width: 1, color: AppColors.borderDefault);

  Widget _buildContent(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 10,
              child: Wrap(
                spacing: 12,
                runSpacing: 20,
                children: order.items
                    .map((item) => _buildItemCard(context, item))
                    .toList(),
              ),
            ),
            Container(
              width: 1,
              margin: const EdgeInsets.only(right: 20),
              color: AppColors.backgroundDefault,
            ),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10nOf(context).comment,
                    style: AppStyle.b2Medium.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                  Text(
                    order.note?.trim().isNotEmpty == true
                        ? order.note!
                        : l10nOf(context).nothingInComments,
                    style: AppStyle.b1Medium,
                  ),
                  if (order.customerName?.trim().isNotEmpty == true) ...[
                    const SizedBox(height: 12),
                    Text(
                      order.customerName!,
                      style: AppStyle.b2Medium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  if (_canShowActions) ...[
                    const Spacer(),
                    _buildActionButtons(context),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _canShowActions {
    final status = order.orderStatus.toUpperCase();
    return status != 'CANCELLED' && status != 'CLOSED';
  }

  Widget _moneyRow(
    BuildContext context,
    String label,
    String value, {
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppStyle.b2Regular.copyWith(color: AppColors.textSecondary),
          ),
          Text(
            '$value ${Money.currency}',
            style: AppStyle.b2Semibold.copyWith(color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final canPay = user?.canCapturePayments ?? false;
    final canCancel = user?.canCancelOrders ?? false;

    if (!canPay && !canCancel) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A total bigger than the food needs saying why: the discount that came
        // off and the service charge that went on, before the pay button.
        if (order.hasMoneyBreakdown) ...[
          _moneyRow(
            context,
            l10nOf(context).subtotal,
            order.subtotal.toStringAsFixed(2),
          ),
          if (order.discountTotal > 0)
            _moneyRow(
              context,
              l10nOf(context).discount,
              '-${order.discountTotal.toStringAsFixed(2)}',
              color: AppColors.textSuccess,
            ),
          if (order.deliveryFee > 0)
            _moneyRow(
              context,
              l10nOf(context).orderTypeDelivery,
              Money.amount(order.deliveryFee),
            ),
          if (order.serviceCharge > 0)
            _moneyRow(
              context,
              order.serviceChargePercent != null
                  ? '${l10nOf(context).serviceCharge} ${order.serviceChargePercent!.toStringAsFixed(0)}%'
                  : l10nOf(context).serviceCharge,
              order.serviceCharge.toStringAsFixed(2),
            ),
          const SizedBox(height: 10),
        ],
        // A waiter has asked for a line to come off. The money decision is
        // the cashier's, and it sits above bill/pay for the same reason the
        // acceptance banner does — you would not close a bill mid-argument.
        if (order.hasItemsAwaitingCancelDecision) ...[
          for (final item in order.itemsAwaitingCancelDecision)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s2),
              child: _CancelDecisionRow(order: order, item: item),
            ),
        ],
        // A guest ordering again onto an order the kitchen already has does
        // not reach the pass on their own — someone accepts the new lines
        // first. Sits above bill/pay because you would not close a bill with
        // dishes still unsent.
        if (order.hasItemsAwaitingAcceptance) ...[
          Container(
            padding: const EdgeInsets.all(AppSpace.s3),
            decoration: BoxDecoration(
              color: AppColors.backgroundWarningSoft,
              borderRadius: BorderRadius.circular(AppRadius.r10),
              border: Border.all(color: AppColors.warning200),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.room_service_outlined,
                  size: 18,
                  color: AppColors.textWarning,
                ),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: Text(
                    l10nOf(context).newItemsFromGuest(
                      order.itemsAwaitingAcceptance.fold(
                        0,
                        (sum, item) => sum + item.quantity,
                      ),
                    ),
                    style: AppStyle.labelSm.copyWith(
                      color: AppColors.textWarning,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                DsButton.primary(
                  label: l10nOf(context).acceptNewItems,
                  size: DsButtonSize.sm,
                  onPressed: () => _acceptPendingItems(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s2),
        ],
        if (canPay)
          // Closing is two moves: the bill prints, the guest checks it, then
          // they pay. Paying stays out of reach until the bill has been out,
          // so the order of events at the counter is the order on screen.
          Row(
            children: [
              Expanded(
                child: DsButton(
                  label: order.billRequested
                      ? l10nOf(context).billPrinted
                      : l10nOf(context).requestBill,
                  icon: order.billRequested ? Icons.check : Icons.receipt_long,
                  expand: true,
                  // Already printed: the state is the information, there is
                  // nothing left to press.
                  onPressed: order.billRequested
                      ? null
                      : () => _requestBill(context),
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: DsButton.primary(
                  label: l10nOf(context).payOrder,
                  expand: true,
                  onPressed: order.billRequested
                      ? () => _payOrder(context)
                      : null,
                ),
              ),
            ],
          ),
        if (canPay && canCancel) const SizedBox(height: AppSpace.s2),
        if (canCancel)
          DsButton(
            label: l10nOf(context).cancelOrder,
            variant: DsButtonVariant.danger,
            expand: true,
            onPressed: () => _cancelOrder(context),
          ),
      ],
    );
  }

  Future<void> _acceptPendingItems(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<OrderProvider>();
    try {
      await provider.acceptPendingItems(order.id);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _requestBill(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<OrderProvider>();
    try {
      await provider.requestBill(order.id);
      messenger.showSnackBar(
        SnackBar(content: Text('Bill printed for order #${order.orderNumber}')),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _payOrder(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 16,
        ),
        backgroundColor: AppColors.backgroundTertiary,
        content: SizedBox(
          width: 280,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                height: 72,
                width: 72,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.backgroundSuccessSoft,
                  borderRadius: BorderRadius.circular(100),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.check_rounded,
                  size: 48,
                  color: AppColors.textSuccess,
                ),
              ),
              Text(l10nOf(dialogContext).payOrder, style: AppStyle.h4Semibold),
              const SizedBox(height: 2),
              Text(
                'Close order #${order.orderNumber}?',
                textAlign: TextAlign.center,
                style: AppStyle.b1Medium,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DsButton(
                      label: l10nOf(dialogContext).no,
                      expand: true,
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s2),
                  Expanded(
                    child: DsButton.primary(
                      label: l10nOf(dialogContext).yes,
                      expand: true,
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<OrderProvider>().payOrder(order.id, order.total);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order #${order.orderNumber} closed'),
          backgroundColor: AppColors.foregroundSuccess,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: AppColors.textError,
        ),
      );
    }
  }

  Future<void> _cancelOrder(BuildContext context) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) =>
          _CancelOrderDialog(orderNumber: order.orderNumber),
    );

    if (reason == null || !context.mounted) return;

    try {
      await context.read<OrderProvider>().cancelOrder(order.id, reason: reason);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10nOf(context).orderCancelled('#${order.orderNumber}'),
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: AppColors.textError,
        ),
      );
    }
  }

  List<_AddonRow> _addonsForItem(PosOrderItem item) {
    if (item.isCombo) {
      final rows = <_AddonRow>[];
      for (final slot in item.comboSlots) {
        for (final option in slot.options) {
          rows.add(
            _AddonRow(
              '${slot.nameSnapshot}: ${option.nameSnapshot}',
              option.priceDelta,
            ),
          );
          for (final extra in option.extras) {
            rows.add(_AddonRow(extra.nameSnapshot, extra.priceDelta));
          }
        }
      }
      return rows;
    }

    return item.extras
        .map((extra) => _AddonRow(extra.nameSnapshot, extra.priceDelta))
        .toList();
  }

  /// Whether a cashier may still change lines on this order. The server has
  /// the last word; this only keeps a button off a row where it would fail.
  bool get _linesAreEditable => const [
    'PENDING',
    'OPEN',
    'SENT_TO_KITCHEN',
    'COOKING',
    'READY',
  ].contains(order.orderStatus.toUpperCase());

  Widget _buildItemCard(BuildContext context, PosOrderItem item) {
    final addons = _addonsForItem(item);

    return Padding(
      padding: const EdgeInsets.only(right: 30),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  height: 80,
                  width: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: AppColors.backgroundDefault,
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Positioned.fill(
                        child: Center(child: PlaceholderImage()),
                      ),
                      Positioned(
                        top: -10,
                        left: -12,
                        child: Container(
                          height: 32,
                          width: 32,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Center(
                            child: Text(
                              '${item.quantity}x',
                              style: AppStyle.b2Semibold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.nameSnapshot,
                  textAlign: TextAlign.center,
                  style: AppStyle.b3Semibold.copyWith(
                    color: item.isCancelled && !item.billed
                        ? AppColors.textTertiary
                        : AppColors.textPrimary,
                    decoration: item.isCancelled
                        ? TextDecoration.lineThrough
                        : null,
                    decorationColor: AppColors.textTertiary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  Money.format(item.totalPrice),
                  style: AppStyle.b3Semibold.copyWith(
                    color: AppColors.textBrand,
                  ),
                ),
                if (_linesAreEditable && !item.isCancelled) ...[
                  const SizedBox(height: 6),
                  DsButton(
                    label: l10nOf(context).editLine,
                    size: DsButtonSize.sm,
                    onPressed: () => showOrderLineEditor(
                      context,
                      orderId: order.id,
                      item: item,
                    ),
                  ),
                ],
                if (item.isCancelled) ...[
                  const SizedBox(height: 6),
                  DsPill(
                    label: item.billed
                        ? l10nOf(context).stillCharged
                        : l10nOf(context).cancelledLabel,
                    tone: item.billed ? DsTone.warning : DsTone.neutral,
                  ),
                ] else if (item.awaitsCancelDecision) ...[
                  const SizedBox(height: 6),
                  DsPill(
                    label: l10nOf(context).refusedDish,
                    tone: DsTone.error,
                  ),
                ],
                // Says which of these the kitchen does not have yet, so the
                // banner above has something to point at.
                if (item.awaitsAcceptance) ...[
                  const SizedBox(height: 6),
                  DsPill(
                    label: l10nOf(context).awaitingAcceptance,
                    tone: DsTone.warning,
                  ),
                ],
              ],
            ),
          ),
          if (addons.isNotEmpty) ...[
            Container(
              margin: const EdgeInsets.only(top: 16),
              width: 12,
              height: 8,
              color: AppColors.backgroundDefault,
            ),
            Container(
              constraints: const BoxConstraints(maxWidth: 260),
              decoration: BoxDecoration(
                color: AppColors.backgroundDefault,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.all(6),
              child: IntrinsicWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: List.generate(addons.length, (index) {
                    final addon = addons[index];
                    return Container(
                      margin: EdgeInsets.only(top: index == 0 ? 0 : 7),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(40),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Text(
                                addon.label,
                                style: AppStyle.b3Semibold,
                              ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 12,
                            color: AppColors.backgroundDefault,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            addon.price > 0
                                ? '${addon.price.toStringAsFixed(2)}m'
                                : '0m',
                            style: AppStyle.b3Medium.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CancelOrderDialog extends StatefulWidget {
  const _CancelOrderDialog({required this.orderNumber});

  final int orderNumber;

  @override
  State<_CancelOrderDialog> createState() => _CancelOrderDialogState();
}

class _CancelOrderDialogState extends State<_CancelOrderDialog> {
  late final TextEditingController _reasonController;

  @override
  void initState() {
    super.initState();
    _reasonController = TextEditingController();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      backgroundColor: AppColors.backgroundTertiary,
      content: SizedBox(
        width: 280,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              height: 72,
              width: 72,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.backgroundErrorSoft,
                borderRadius: BorderRadius.circular(100),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.close_rounded,
                size: 48,
                color: AppColors.textError,
              ),
            ),
            Text(l10nOf(context).cancelOrderTitle, style: AppStyle.h4Semibold),
            const SizedBox(height: 2),
            Text(
              l10nOf(context).cancelOrderConfirm('#${widget.orderNumber}'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _reasonController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Reason',
                hintStyle: AppStyle.b2Medium.copyWith(
                  color: AppColors.textDisabled,
                ),
                filled: true,
                fillColor: AppColors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.borderSubtle),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DsButton(
                    label: l10nOf(context).no,
                    expand: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: DsButton(
                    label: l10nOf(context).yes,
                    variant: DsButtonVariant.danger,
                    expand: true,
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(_reasonController.text.trim()),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One refused line waiting on a cashier: what it was, why, and the two ways
/// out — write it off, or leave it on the bill.
class _CancelDecisionRow extends StatelessWidget {
  const _CancelDecisionRow({required this.order, required this.item});

  final PosOrder order;
  final PosOrderItem item;

  String _reasonLabel(BuildContext context) {
    final l10n = l10nOf(context);
    switch (item.cancelReason) {
      case 'GUEST_CHANGED_MIND':
        return l10n.cancelReasonGuestChangedMind;
      case 'TOO_SLOW':
        return l10n.cancelReasonTooSlow;
      case 'WRONG_ITEM':
        return l10n.cancelReasonWrongItem;
      case 'QUALITY':
        return l10n.cancelReasonQuality;
      case 'OUT_OF_STOCK':
        return l10n.cancelReasonOutOfStock;
      default:
        return l10n.cancelReasonOther;
    }
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final provider = context.read<OrderProvider>();
    final note = item.cancelNote;

    return Container(
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: AppColors.backgroundErrorSoft,
        borderRadius: BorderRadius.circular(AppRadius.r10),
        border: Border.all(color: AppColors.error200),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.remove_circle_outline,
            size: 18,
            color: AppColors.textError,
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${item.quantity} × ${item.nameSnapshot} · ${Money.format(item.totalPrice)}',
                  style: AppStyle.labelSm.copyWith(color: AppColors.textError),
                ),
                Text(
                  [
                    l10n.refusedByWaiter,
                    '${l10n.reasonLabel}: ${_reasonLabel(context)}',
                    if (note != null && note.isNotEmpty) note,
                  ].join(' · '),
                  style: AppStyle.paraXs.copyWith(color: AppColors.textError),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          DsButton(
            label: l10n.keepCharge,
            size: DsButtonSize.sm,
            onPressed: () => _run(
              context,
              () => provider.settleItemCancel(
                orderId: order.id,
                itemId: item.id,
                chargeGuest: true,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          DsButton(
            label: l10n.writeOff,
            variant: DsButtonVariant.danger,
            size: DsButtonSize.sm,
            onPressed: () => _run(
              context,
              () => provider.settleItemCancel(
                orderId: order.id,
                itemId: item.id,
                chargeGuest: false,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          DsIconButton(
            icon: Icons.undo,
            tooltip: l10n.rejectRequest,
            onPressed: () => _run(
              context,
              () =>
                  provider.rejectItemCancel(orderId: order.id, itemId: item.id),
            ),
          ),
        ],
      ),
    );
  }
}
