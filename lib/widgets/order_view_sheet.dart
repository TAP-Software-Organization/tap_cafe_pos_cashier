import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../models/pos_order.dart';
import '../providers/language_provider.dart';
import '../services/orders_api_service.dart';
import '../utils/colors.dart';
import '../utils/date_locale.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'glass_order_window_parts.dart';

/// Read-only look at one order: what was eaten, the sums and what was paid.
///
/// Opened from a debt row (Rasul, 11 Dec 2026: «в списке долгов добавь
/// возможность посмотреть заказ долга») — a debt is an order nobody paid, and
/// the first question about it is always «what did they have».
Future<void> showOrderViewSheet(
  BuildContext context, {
  required String orderId,
  OrdersApiService? api,
  String? backLabel,
}) {
  return showGlassOrderWindow<void>(
    context: context,
    backLabel: backLabel,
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

  String _when(DateTime? at) => at == null
      ? ''
      : cashierDateFormat('dd.MM.yyyy HH:mm').format(at.toLocal());

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final o = _order;
    return GlassOrderWindow(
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
      backTileLabel: l10n.back,
      child: _error != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlassWindowNote(text: l10n.orderViewFailed),
                const SizedBox(height: AppSpace.s3),
                GlassWindowSoftPill(
                  label: l10n.retry,
                  height: 48,
                  onPressed: _load,
                ),
              ],
            )
          : o == null
          ? const Center(child: CircularProgressIndicator())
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
    }) => SizedBox(
      height: strong ? 44 : 36,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: strong
                  ? const TextStyle(
                      fontFamily: AppStyle.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    )
                  : AppStyle.body.copyWith(
                      color: AppColors.ink2,
                      fontWeight: FontWeight.w600,
                    ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${minus ? '−' : ''}${Money.format(value)}',
            maxLines: 1,
            softWrap: false,
            style: (strong ? AppStyle.total : AppStyle.body).copyWith(
              color: minus ? AppColors.ok : AppColors.ink,
            ),
          ),
        ],
      ),
    );

    // Слева — что ели, справа — из чего сумма и чем платили.
    final dishes = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassWindowLabel(l10n.billPickerDishes(o.items.length)),
        const SizedBox(height: 4),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, item) in o.items.indexed) ...[
                  if (index > 0) const GlassHair(),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 40,
                            child: Text(
                              '${item.quantity}×',
                              maxLines: 1,
                              softWrap: false,
                              style: AppStyle.body.copyWith(
                                color: AppColors.ink2,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  item.nameForLang(lang),
                                  style: AppStyle.body.copyWith(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (item.note != null && item.note!.isNotEmpty)
                                  Text(
                                    item.note!,
                                    style: AppStyle.caption.copyWith(
                                      color: AppColors.ink3,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            Money.format(item.totalPrice),
                            maxLines: 1,
                            softWrap: false,
                            style: AppStyle.body.copyWith(color: AppColors.ink),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );

    final money = SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          line(l10n.subtotal, o.subtotal),
          if (o.discountTotal > 0)
            line(l10n.discount, o.discountTotal, minus: true),
          if (o.serviceCharge > 0) line(l10n.serviceCharge, o.serviceCharge),
          if (o.deliveryFee > 0) line(l10n.orderViewDelivery, o.deliveryFee),
          const GlassHair(),
          line(l10n.total, o.total, strong: true),
          if (o.note != null && o.note!.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s3),
            // Комментарий к заказу читают целиком: в нём бывает и адрес, и
            // просьба гостя — в одну строку он не помещается.
            Container(
              key: const ValueKey('order-view-note'),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(AppRadius.inner),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: GlassGlyph.of(
                      Icons.chat_bubble_outline,
                      size: 18,
                      color: AppColors.ink3,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      o.note!,
                      style: AppStyle.body.copyWith(
                        color: AppColors.ink2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_payments.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s4),
            GlassWindowLabel(l10n.orderViewPayments),
            const SizedBox(height: 4),
            for (final p in _payments)
              SizedBox(
                height: 36,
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.body.copyWith(
                          color: AppColors.ink2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      Money.format(double.tryParse('${p['amount']}') ?? 0),
                      maxLines: 1,
                      softWrap: false,
                      style: AppStyle.body.copyWith(color: AppColors.ink),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 13, child: dishes),
        const SizedBox(width: 20),
        Container(width: 1, color: AppColors.hair),
        const SizedBox(width: 20),
        Expanded(flex: 10, child: money),
      ],
    );
  }
}
