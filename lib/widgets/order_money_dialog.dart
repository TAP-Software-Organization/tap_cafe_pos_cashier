import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/pos_order.dart';
import '../providers/providers.dart';
import '../utils/bill_discounts.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Everything about the money on one bill: how it was arrived at and how it
/// was settled.
///
/// The card only has room for the running figures — subtotal, discount,
/// service, total. Where the money actually came from lives in the payments
/// table, and until now nothing on the console showed it: a cashier asked
/// "did they pay cash?" had to go and look in the database.
class OrderMoneyDialog extends StatefulWidget {
  const OrderMoneyDialog({super.key, required this.order});

  final PosOrder order;

  @override
  State<OrderMoneyDialog> createState() => _OrderMoneyDialogState();
}

class _OrderMoneyDialogState extends State<OrderMoneyDialog> {
  List<Map<String, dynamic>>? _payments;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await context.read<OrderProvider>().paymentsFor(
        widget.order.id,
      );
      if (mounted) setState(() => _payments = rows);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _payments = const [];
        });
      }
    }
  }

  /// Название услуги и её ставка, если она процентная: «Персонал 20%»
  /// рядом с суммой отвечает на «почему столько» без похода в настройки.
  String _serviceLabel(PosOrderServiceCharge service) {
    final name = service.nameForLang(LanguageProvider.instance.lang);
    if (!service.isPercent) return name;
    final rate = service.amount == service.amount.roundToDouble()
        ? service.amount.toStringAsFixed(0)
        : '${service.amount}';
    return '$name $rate%';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final order = widget.order;

    return Dialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r20),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s5,
                AppSpace.s5,
                AppSpace.s4,
                AppSpace.s4,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.moneyDialogTitle,
                          style: AppStyle.h4Semibold.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          [
                            '#${order.publicNumber}',
                            if (order.tableName != null) order.tableName!,
                          ].join(' · '),
                          style: AppStyle.paraSm.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  DsIconButton(
                    icon: Icons.close,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.s5,
                  0,
                  AppSpace.s5,
                  AppSpace.s5,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Section(label: l10n.moneyDialogHowMuch),
                    _MoneyRow(
                      label: l10n.subtotal,
                      value: Money.format(order.subtotal),
                    ),
                    // A line per promotion, named, exactly as the card and
                    // the printed bill do it. This dialog is where a cashier
                    // comes to answer "what is this discount?", and until now
                    // it was the one place that still would not say.
                    for (final line in discountLines(
                      discountTotal: order.discountTotal,
                      promotions: [
                        for (final p in order.promotions)
                          AppliedPromotion(
                            name: p.nameForLang(LanguageProvider.instance.lang),
                            amount: p.amount,
                          ),
                      ],
                      plainLabel: l10n.discount,
                    ))
                      _MoneyRow(
                        label: line.label,
                        value: '-${Money.format(line.amount)}',
                        color: AppColors.textSuccess,
                      ),
                    if (order.deliveryFee > 0)
                      _MoneyRow(
                        label: l10n.orderTypeDelivery,
                        value: Money.format(order.deliveryFee),
                      ),
                    // Same reason as on the card: the figure is in the total
                    // either way, and a cashier asked to read it out should be
                    // able to see where it came from.
                    if (order.bookingFee > 0)
                      _MoneyRow(
                        label: l10n.bookingFee,
                        value: Money.format(order.bookingFee),
                      ),
                    if (order.serviceCharge > 0)
                      _MoneyRow(
                        label: order.serviceChargePercent != null
                            ? '${l10n.serviceCharge} '
                                  '${order.serviceChargePercent!.toStringAsFixed(0)}%'
                            : l10n.serviceCharge,
                        value: Money.format(order.serviceCharge),
                      ),
                    // Услуги филиала — здесь по той же причине, по какой они
                    // есть на карточке: разбивка, в которой итог больше суммы
                    // своих строк, хуже, чем никакой. Этот диалог открывают
                    // как раз тогда, когда гость спросил «за что».
                    for (final service in order.serviceCharges)
                      _MoneyRow(
                        label: _serviceLabel(service),
                        value: service.isDiscount
                            ? '-${Money.format(service.total)}'
                            : Money.format(service.total),
                        color: service.isDiscount
                            ? AppColors.textSuccess
                            : null,
                      ),
                    const SizedBox(height: AppSpace.s2),
                    const Divider(height: 1, color: AppColors.borderDefault),
                    const SizedBox(height: AppSpace.s2),
                    _MoneyRow(
                      label: l10n.paymentTotal,
                      value: Money.format(order.total),
                      emphasis: true,
                    ),

                    const SizedBox(height: AppSpace.s5),
                    _Section(label: l10n.moneyDialogHowPaid),
                    if (_payments == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpace.s4),
                        child: Center(
                          child: SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    else if (_payments!.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpace.s3,
                        ),
                        child: Text(
                          _error ?? l10n.moneyDialogNothingPaid,
                          style: AppStyle.paraSm.copyWith(
                            color: _error != null
                                ? AppColors.textError
                                : AppColors.textTertiary,
                          ),
                        ),
                      )
                    else
                      for (final payment in _payments!)
                        _PaymentRow(payment: payment),

                    const SizedBox(height: AppSpace.s4),
                    _MoneyRow(
                      label: l10n.paymentPaid,
                      value: Money.format(order.amountPaid),
                      color: AppColors.textSuccess,
                    ),
                    if (order.writeOffAmount > 0)
                      _MoneyRow(
                        label: l10n.moneyDialogWrittenOff,
                        value: Money.format(order.writeOffAmount),
                        color: AppColors.textWarning,
                      ),
                    // What is still owed is the total less what came in *and*
                    // less what was given up: a written-off bill is settled,
                    // and showing it as outstanding would have the branch
                    // chasing money it decided not to collect.
                    if (order.amountDue - order.writeOffAmount > 0.001)
                      _MoneyRow(
                        label: l10n.paymentDue,
                        value: Money.format(
                          order.amountDue - order.writeOffAmount,
                        ),
                        color: AppColors.textError,
                        emphasis: true,
                      ),

                    // Written last and in full: it is the one line here that
                    // is somebody's decision rather than arithmetic.
                    if (order.writeOffReason != null) ...[
                      const SizedBox(height: AppSpace.s4),
                      Container(
                        padding: const EdgeInsets.all(AppSpace.s3),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundWarningSoft,
                          borderRadius: BorderRadius.circular(AppRadius.r10),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.money_off,
                              size: 18,
                              color: AppColors.textWarning,
                            ),
                            const SizedBox(width: AppSpace.s2),
                            Expanded(
                              child: Text(
                                order.writeOffReason!,
                                style: AppStyle.paraSm.copyWith(
                                  color: AppColors.textWarning,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.s2),
    child: Text(
      label.toUpperCase(),
      style: AppStyle.b3Semibold.copyWith(
        color: AppColors.textFaint,
        letterSpacing: 12 * 0.06,
      ),
    ),
  );
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({
    required this.label,
    required this.value,
    this.color,
    this.emphasis = false,
  });

  final String label;
  final String value;
  final Color? color;
  final bool emphasis;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        // The label gives way, never the figure.
        Expanded(
          child: Text(
            label,
            style: (emphasis ? AppStyle.labelSm : AppStyle.paraSm).copyWith(
              color: color ?? AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpace.s2),
        Text(
          value,
          style: (emphasis ? AppStyle.h4Semibold : AppStyle.labelSm).copyWith(
            color: color ?? AppColors.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}

/// One capture: what was taken, how, by whom, and what went back as change.
class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payment});

  final Map<String, dynamic> payment;

  double _num(String key) => double.tryParse('${payment[key] ?? 0}') ?? 0;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final isCash = payment['type'] == 'CASH';
    final voided = payment['status'] != 'CAPTURED';
    final lastFour = payment['cardLastFour'] as String?;
    final given = _num('givenAmount');
    final change = _num('changeAmount');

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: AppColors.backgroundDefault,
        borderRadius: BorderRadius.circular(AppRadius.r10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isCash ? Icons.payments_outlined : Icons.credit_card,
            size: 18,
            color: voided ? AppColors.textFaint : AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  [
                    isCash ? l10n.paymentCash : l10n.paymentCard,
                    if (lastFour != null && lastFour.isNotEmpty)
                      '•••• $lastFour',
                    if (voided) '(${payment['status']})',
                  ].join(' · '),
                  style: AppStyle.labelSm.copyWith(
                    color: voided
                        ? AppColors.textTertiary
                        : AppColors.textPrimary,
                  ),
                ),
                // Only when the guest handed over more than the bill took —
                // otherwise it is the same number twice.
                if (isCash && change > 0)
                  Text(
                    '${l10n.paymentReceived} ${Money.amount(given)} · '
                    '${l10n.paymentChange} ${Money.amount(change)}',
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          Text(
            Money.format(_num('amount')),
            style: AppStyle.labelSm.copyWith(
              color: voided ? AppColors.textTertiary : AppColors.textPrimary,
              decoration: voided ? TextDecoration.lineThrough : null,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the money breakdown for one bill.
Future<void> showOrderMoneyDialog(
  BuildContext context, {
  required PosOrder order,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => OrderMoneyDialog(order: order),
  );
}
