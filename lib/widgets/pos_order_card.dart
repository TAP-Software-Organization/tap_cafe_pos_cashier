import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/models/models.dart';
import 'package:baytown_admin/models/pos_order.dart';
import 'package:baytown_admin/providers/providers.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/buttons.dart';
import 'package:baytown_admin/widgets/placeholder_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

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

  Color _statusBackground(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return AppColors.backgroundWarningSoft;
      case 'OPEN':
        return AppColors.backgroundSuccessSoft;
      case 'CLOSED':
        return AppColors.backgroundDefault;
      case 'CANCELLED':
        return AppColors.backgroundErrorSoft;
      default:
        return AppColors.backgroundDefault;
    }
  }

  Color _statusTextColor(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return AppColors.textWarning;
      case 'OPEN':
        return AppColors.textSuccess;
      case 'CLOSED':
        return AppColors.textSecondary;
      case 'CANCELLED':
        return AppColors.textError;
      default:
        return AppColors.textPrimary;
    }
  }

  String _statusIconAsset(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return 'Timer';
      case 'OPEN':
      case 'CLOSED':
        return 'CheckCircle';
      case 'CANCELLED':
        return 'Prohibit';
      default:
        return 'Timer';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        children: [
          _buildHeader(context),
          Container(
            width: double.infinity,
            height: 1,
            color: AppColors.backgroundDefault,
          ),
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
      Text('#${order.orderNumber}', style: AppStyle.b1Semibold),
      if (order.tableName != null)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.table_restaurant_outlined,
              size: 18,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(order.tableName!, style: AppStyle.b1Semibold),
          ],
        ),
      Text(
        _orderTypeLabel(context),
        style: AppStyle.b1Medium.copyWith(color: AppColors.textTertiary),
      ),
      Text(
        '${order.total.toStringAsFixed(2)} man',
        style: AppStyle.b1Semibold.copyWith(color: AppColors.textBrand),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Row(
        children: [
          for (var i = 0; i < facts.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(width: 20),
              _headerDivider(),
              const SizedBox(width: 20),
            ],
            facts[i],
          ],
          const Spacer(),
          Text(
            _formatOrderDateTime(
              order.updatedAt?.toLocal().add(const Duration(hours: 5)),
            ),
            style: AppStyle.b1Medium.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(width: 32),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              color: _statusBackground(order.orderStatus),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  height: 20,
                  width: 20,
                  'assets/icons/${_statusIconAsset(order.orderStatus)}.svg',
                ),
                const SizedBox(width: 6),
                Text(
                  order.orderStatus,
                  style: AppStyle.b2Semibold.copyWith(
                    color: _statusTextColor(order.orderStatus),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerDivider() {
    return Container(height: 24, width: 1, color: AppColors.backgroundDefault);
  }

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
                    .map((item) => _buildItemCard(item))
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
          Text('$value man', style: AppStyle.b2Semibold.copyWith(color: color)),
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
        if (canPay)
          // Closing is two moves: the bill prints, the guest checks it, then
          // they pay. Paying stays out of reach until the bill has been out,
          // so the order of events at the counter is the order on screen.
          Row(
            children: [
              Expanded(
                child: BistroButton(
                  onPressed: order.billRequested
                      ? () {}
                      : () => _requestBill(context),
                  text: order.billRequested
                      ? l10nOf(context).billPrinted
                      : l10nOf(context).requestBill,
                  color: order.billRequested
                      ? AppColors.backgroundSuccessSoft
                      : AppColors.backgroundDefault,
                  style: AppStyle.b2Semibold.copyWith(
                    color: order.billRequested
                        ? AppColors.textSuccess
                        : AppColors.textPrimary,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: BistroButton(
                  onPressed: order.billRequested
                      ? () => _payOrder(context)
                      : () {},
                  text: l10nOf(context).payOrder,
                  color: order.billRequested
                      ? AppColors.foregroundSuccess
                      : AppColors.grayscale300,
                  style: AppStyle.b2Semibold.copyWith(
                    color: order.billRequested
                        ? AppColors.white
                        : AppColors.textTertiary,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ],
          ),
        if (canPay && canCancel) const SizedBox(height: 10),
        if (canCancel)
          BistroButton(
            onPressed: () => _cancelOrder(context),
            text: l10nOf(context).cancelOrder,
            color: AppColors.backgroundErrorSoft,
            style: AppStyle.b2Semibold.copyWith(color: AppColors.textError),
            padding: const EdgeInsets.symmetric(vertical: 10),
          ),
      ],
    );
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
                    child: BistroButton.secondary(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 8,
                      ),
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      color: AppColors.backgroundSecondary,
                      boxShadow: const [
                        BoxShadow(
                          offset: Offset(0, 3),
                          color: AppColors.backgroundDefault,
                        ),
                      ],
                      child: Text(
                        l10nOf(dialogContext).no,
                        style: AppStyle.b2Semibold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BistroButton.primary(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 8,
                      ),
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      child: Text(
                        l10nOf(dialogContext).yes,
                        style: AppStyle.b2Semibold,
                      ),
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

  Widget _buildItemCard(PosOrderItem item) {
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
                  style: AppStyle.b3Semibold,
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.totalPrice.toStringAsFixed(2)} TMT',
                  style: AppStyle.b3Semibold.copyWith(
                    color: AppColors.textBrand,
                  ),
                ),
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
                  child: BistroButton.secondary(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 8,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    color: AppColors.backgroundSecondary,
                    boxShadow: const [
                      BoxShadow(
                        offset: Offset(0, 3),
                        color: AppColors.backgroundDefault,
                      ),
                    ],
                    child: Text(l10nOf(context).no, style: AppStyle.b2Semibold),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: BistroButton.primary(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 8,
                    ),
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(_reasonController.text.trim()),
                    child: Text(
                      l10nOf(context).yes,
                      style: AppStyle.b2Semibold,
                    ),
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
