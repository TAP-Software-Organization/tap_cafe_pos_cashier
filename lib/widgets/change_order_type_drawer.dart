import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../models/pos_order.dart';
import '../providers/order_provider.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/phone_input_formatter.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Перевести заказ между «с собой» и доставкой.
///
/// Гость передумал забирать сам, или наоборот — приехал за тем, что просил
/// привезти. Тип заказа писался один раз, при создании, и поменять его было
/// нечем: кассиру оставалось отменить заказ и набрать заново, потеряв номер,
/// время и то, что кухня уже готовит.
///
/// Панель, а не переключатель на карточке: смена типа двигает сумму — за
/// доставку либо начинают брать, либо перестают, — и спрашивает адрес. Такое
/// показывают целиком, прежде чем нажать.
Future<void> showChangeOrderTypeDrawer(
  BuildContext context, {
  required PosOrder order,
}) {
  return showDsDrawer<void>(
    context: context,
    builder: (_) => ChangeOrderTypeDrawer(order: order),
  );
}

class ChangeOrderTypeDrawer extends StatefulWidget {
  const ChangeOrderTypeDrawer({super.key, required this.order});

  final PosOrder order;

  @override
  State<ChangeOrderTypeDrawer> createState() => _ChangeOrderTypeDrawerState();
}

class _ChangeOrderTypeDrawerState extends State<ChangeOrderTypeDrawer> {
  late final TextEditingController _address = TextEditingController(
    text: widget.order.deliveryAddress ?? '',
  );
  bool _busy = false;
  String? _error;

  bool get _isDelivery => widget.order.orderType.toUpperCase() == 'DELIVERY';

  /// Во что переводим: из доставки — в «с собой», и наоборот.
  String get _target => _isDelivery ? 'TAKEAWAY' : 'DELIVERY';

  bool get _needsAddress => !_isDelivery && _address.text.trim().isEmpty;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final l10n = l10nOfRead(context);
    try {
      await context.read<OrderProvider>().changeOrderType(
        orderId: widget.order.id,
        orderType: _target,
        deliveryAddress: _isDelivery ? null : _address.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n.orderTypeChangedTo(orderTypeLabelFor(l10n, _target)),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final fee = widget.order.deliveryFee;

    return DsDrawerSheet(
      title: l10n.changeOrderType,
      subtitle: '#${widget.order.publicNumber}',
      onClose: () => Navigator.of(context).pop(),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          DsButton(
            label: l10n.cancel,
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: AppSpace.s2),
          DsButton.primary(
            label: orderTypeLabelFor(l10n, _target),
            icon: _isDelivery
                ? Icons.shopping_bag_outlined
                : Icons.delivery_dining_outlined,
            busy: _busy,
            onPressed: _needsAddress ? null : _apply,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _isDelivery
                ? l10n.changeOrderTypeToTakeawayHint
                : l10n.changeOrderTypeToDeliveryHint,
            style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
          ),
          // Что будет с деньгами — до нажатия, а не после. Доставка либо
          // уходит из счёта, либо приходит в него, и цену трипа называет
          // филиал, а не тот, кто набирает заказ.
          //
          // Бесплатную доставку не объявляем: «уходит из счёта 0.00» — это
          // шум, сумма не двигается, и напечатанный счёт остаётся в силе.
          if (!_isDelivery || fee > 0) ...[
            const SizedBox(height: AppSpace.s4),
            _Notice(
              icon: Icons.receipt_long_outlined,
              background: AppColors.backgroundWarningSoft,
              border: AppColors.warning200,
              title: _isDelivery
                  ? l10n.deliveryFeeComesOff(Money.format(fee))
                  : l10n.deliveryFeeWillBeAdded,
              message: l10n.billReprintHint,
            ),
          ],
          if (!_isDelivery) ...[
            const SizedBox(height: AppSpace.s4),
            Text(
              l10n.deliveryAddressLabel.toUpperCase(),
              style: AppStyle.b3Semibold.copyWith(color: AppColors.textFaint),
            ),
            const SizedBox(height: AppSpace.s2),
            TextField(
              controller: _address,
              onChanged: (_) => setState(() {}),
              minLines: 1,
              maxLines: 2,
              style: AppStyle.b2Medium.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: l10n.deliveryAddressLabel,
                hintStyle: AppStyle.b2Medium.copyWith(
                  color: AppColors.textTertiary,
                ),
                filled: true,
                fillColor: AppColors.backgroundSecondary,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                  borderSide: const BorderSide(color: AppColors.borderDefault),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                  borderSide: const BorderSide(color: AppColors.borderDefault),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                  borderSide: const BorderSide(color: AppColors.accentBrand),
                ),
              ),
            ),
            // Курьеру звонить по этому номеру. Телефон не обязателен для
            // бокса, но доставка без него — это адрес и ни одной возможности
            // переспросить.
            if ((widget.order.customerPhone ?? '').trim().isEmpty) ...[
              const SizedBox(height: AppSpace.s2),
              Text(
                l10n.deliveryHasNoPhoneHint,
                style: AppStyle.b3Medium.copyWith(color: AppColors.textError),
              ),
            ] else ...[
              const SizedBox(height: AppSpace.s2),
              Text(
                turkmenPhoneDisplay(widget.order.customerPhone!),
                style: AppStyle.b3Medium.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ],
          if (_error != null) ...[
            const SizedBox(height: AppSpace.s4),
            _Notice(
              icon: Icons.error_outline,
              background: AppColors.backgroundErrorSoft,
              border: AppColors.accentRed,
              title: _error!,
            ),
          ],
        ],
      ),
    );
  }
}

/// Как называется тип заказа, когда он пришёл строкой с сервера.
String orderTypeLabelFor(AppLocalizations l10n, String apiValue) =>
    switch (apiValue.toUpperCase()) {
      'DELIVERY' => l10n.orderTypeDelivery,
      'TAKEAWAY' => l10n.orderTypeTakeaway,
      _ => l10n.orderTypeDineIn,
    };

/// Неподвижная полоска с предупреждением: не всплывает и не уезжает сама —
/// её читают перед тем, как нажать.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.background,
    required this.border,
    required this.title,
    this.message,
  });

  final IconData icon;
  final Color background;
  final Color border;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppStyle.b2Semibold.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                if (message != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    message!,
                    style: AppStyle.b3Medium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
