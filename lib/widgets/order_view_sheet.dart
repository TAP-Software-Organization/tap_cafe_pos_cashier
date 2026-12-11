import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_l10n.dart';
import '../models/pos_order.dart';
import '../providers/language_provider.dart';
import '../services/orders_api_service.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Read-only look at one order: what was eaten, the sums and what was paid.
///
/// Opened from a debt row (Rasul, 11 Dec 2026: «в списке долгов добавь
/// возможность посмотреть заказ долга») — a debt is an order nobody paid, and
/// the first question about it is always «what did they have».
Future<void> showOrderViewSheet(
  BuildContext context, {
  required String orderId,
  OrdersApiService? api,
}) {
  return showDsDrawer<void>(
    context: context,
    builder: (_) => OrderViewSheet(orderId: orderId, api: api),
  );
}

class OrderViewSheet extends StatefulWidget {
  const OrderViewSheet({super.key, required this.orderId, this.api});

  final String orderId;
  final OrdersApiService? api;

  @override
  State<OrderViewSheet> createState() => _OrderViewSheetState();
}

class _OrderViewSheetState extends State<OrderViewSheet> {
  late final OrdersApiService _api = widget.api ?? OrdersApiService();
  PosOrder? _order;
  List<Map<String, dynamic>> _payments = const [];
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final order = await _api.fetchOrder(widget.orderId);
      List<Map<String, dynamic>> payments = const [];
      try {
        payments = await _api.listPayments(widget.orderId);
      } catch (_) {
        // Без оплат заказ всё равно видно.
      }
      if (!mounted) return;
      setState(() {
        _order = order;
        _payments = payments;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  String _when(DateTime? at) =>
      at == null ? '' : DateFormat('dd.MM.yyyy HH:mm').format(at.toLocal());

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final o = _order;
    return DsDrawerSheet(
      title: o == null
          ? l10n.orderViewTitle
          : '${l10n.orderViewTitle} #${o.orderNumber}',
      subtitle: o == null
          ? null
          : [
              if (o.tableName != null) o.tableName!,
              _when(o.createdAt),
              if (o.closedByName != null) o.closedByName!,
            ].where((s) => s.isNotEmpty).join(' · '),
      onClose: () => Navigator.of(context).pop(),
      child: _error != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.orderViewFailed,
                  style: AppStyle.b2Regular.copyWith(
                    color: AppColors.textError,
                  ),
                ),
                const SizedBox(height: AppSpace.s3),
                DsButton(label: l10n.retry, onPressed: _load),
              ],
            )
          : o == null
          ? const Padding(
              padding: EdgeInsets.all(AppSpace.s6),
              child: Center(child: CircularProgressIndicator()),
            )
          : _body(o),
    );
  }

  Widget _body(PosOrder o) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    Widget line(
      String label,
      double value, {
      bool strong = false,
      bool minus = false,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: strong ? AppStyle.b1Semibold : AppStyle.b2Regular,
            ),
          ),
          Text(
            '${minus ? '−' : ''}${Money.format(value)}',
            style: strong ? AppStyle.b1Semibold : AppStyle.b2Regular,
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in o.items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s1),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 36,
                  child: Text('${item.quantity}×', style: AppStyle.b2Regular),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.nameForLang(lang), style: AppStyle.b2Regular),
                      if (item.note != null && item.note!.isNotEmpty)
                        Text(
                          item.note!,
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                    ],
                  ),
                ),
                Text(Money.format(item.totalPrice), style: AppStyle.b2Regular),
              ],
            ),
          ),
        const Divider(height: AppSpace.s6),
        line(l10n.subtotal, o.subtotal),
        if (o.discountTotal > 0)
          line(l10n.discount, o.discountTotal, minus: true),
        if (o.serviceCharge > 0) line(l10n.serviceCharge, o.serviceCharge),
        if (o.deliveryFee > 0) line(l10n.orderViewDelivery, o.deliveryFee),
        line(l10n.total, o.total, strong: true),
        if (o.note != null && o.note!.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s3),
          Text(
            o.note!,
            style: AppStyle.b2Regular.copyWith(color: AppColors.textSecondary),
          ),
        ],
        if (_payments.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s4),
          Text(l10n.orderViewPayments, style: AppStyle.b1Semibold),
          const SizedBox(height: AppSpace.s1),
          for (final p in _payments)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      [
                        switch ('${p['type'] ?? ''}'.toUpperCase()) {
                          'CASH' => l10n.paymentCash,
                          'CARD' => l10n.paymentCard,
                          final other => other,
                        },
                        _when(DateTime.tryParse('${p['createdAt'] ?? ''}')),
                      ].where((s) => s.isNotEmpty).join(' · '),
                      style: AppStyle.b2Regular,
                    ),
                  ),
                  Text(
                    Money.format(double.tryParse('${p['amount']}') ?? 0),
                    style: AppStyle.b2Regular,
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
