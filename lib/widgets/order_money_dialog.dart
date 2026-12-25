import 'package:flutter/material.dart';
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
import 'glass_order_window_parts.dart';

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
    final lang = LanguageProvider.instance.lang;

    final howMuch = <Widget>[
      _Section(label: l10n.moneyDialogHowMuch),
      _MoneyRow(label: l10n.subtotal, value: Money.format(order.subtotal)),
      // A line per promotion, named, exactly as the card and the printed
      // bill do it. This window is where a cashier comes to answer "what is
      // this discount?", and until now it was the one place that still would
      // not say.
      for (final line in discountLines(
        discountTotal: order.discountTotal,
        promotions: [
          for (final p in order.promotions)
            AppliedPromotion(name: p.nameForLang(lang), amount: p.amount),
        ],
        plainLabel: l10n.discount,
      ))
        _MoneyRow(
          label: line.label,
          value: '-${Money.format(line.amount)}',
          color: AppColors.ok,
        ),
      if (order.deliveryFee > 0)
        _MoneyRow(
          label: l10n.orderTypeDelivery,
          value: Money.format(order.deliveryFee),
        ),
      // Same reason as on the card: the figure is in the total either way,
      // and a cashier asked to read it out should be able to see where it
      // came from.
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
      // Услуги филиала — здесь по той же причине, по какой они есть на
      // карточке: разбивка, в которой итог больше суммы своих строк, хуже,
      // чем никакой. Это окно открывают как раз тогда, когда гость спросил
      // «за что».
      for (final service in order.serviceCharges)
        _MoneyRow(
          label: _serviceLabel(service),
          value: service.isDiscount
              ? '-${Money.format(service.total)}'
              : Money.format(service.total),
          color: service.isDiscount ? AppColors.ok : null,
        ),
      const SizedBox(height: 8),
      const GlassHair(),
      const SizedBox(height: 8),
      _MoneyRow(
        label: l10n.paymentTotal,
        value: Money.format(order.total),
        emphasis: true,
      ),
    ];

    final howPaid = <Widget>[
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
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
          child: Text(
            _error ?? l10n.moneyDialogNothingPaid,
            style: AppStyle.body.copyWith(
              fontWeight: FontWeight.w600,
              color: _error != null ? AppColors.tintInk : AppColors.ink3,
            ),
          ),
        )
      else
        for (final payment in _payments!) _PaymentRow(payment: payment),
      const SizedBox(height: 8),
      _MoneyRow(
        label: l10n.paymentPaid,
        value: Money.format(order.amountPaid),
        color: AppColors.ok,
      ),
      if (order.writeOffAmount > 0)
        _MoneyRow(
          label: l10n.moneyDialogWrittenOff,
          value: Money.format(order.writeOffAmount),
          color: AppColors.waitInk,
        ),
      // What is still owed is the total less what came in *and* less what
      // was given up: a written-off bill is settled, and showing it as
      // outstanding would have the branch chasing money it decided not to
      // collect.
      if (order.amountDue - order.writeOffAmount > 0.001)
        _MoneyRow(
          label: l10n.paymentDue,
          value: Money.format(order.amountDue - order.writeOffAmount),
          color: AppColors.tintInk,
          emphasis: true,
        ),
      // Written last and in full: it is the one line here that is somebody's
      // decision rather than arithmetic.
      if (order.writeOffReason != null) ...[
        const SizedBox(height: 12),
        GlassWindowNote(
          text: order.writeOffReason!,
          warning: true,
          maxLines: null,
        ),
      ],
    ];

    Widget column(List<Widget> children) => SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );

    return GlassOrderWindow(
      title: glassOrderWindowTitle(l10n, order),
      subtitle: glassOrderWindowSubtitle(l10n, order),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassWindowHead(
            title: l10n.moneyDialogTitle,
            subtitle: [
              '#${order.publicNumber}',
              if (order.tableName != null) order.tableName!,
            ].join(' · '),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: column(howMuch)),
                const SizedBox(width: 20),
                Container(width: 1, color: AppColors.hair),
                const SizedBox(width: 20),
                Expanded(child: column(howPaid)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: GlassWindowLabel(label),
  );
}

/// Строка разбора: 36 px, подпись 15/600 серым, значение 15/700; итог — 28/800.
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
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 36),
    child: Row(
      children: [
        // The label gives way, never the figure.
        Expanded(
          child: Text(
            label,
            style: emphasis
                ? TextStyle(
                    fontFamily: AppStyle.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: color ?? AppColors.ink,
                  )
                : AppStyle.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: color ?? AppColors.ink2,
                  ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpace.s2),
        Text(
          value,
          maxLines: 1,
          softWrap: false,
          style: (emphasis ? AppStyle.total : AppStyle.body).copyWith(
            color: color ?? AppColors.ink,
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
    final ink = voided ? AppColors.ink3 : AppColors.ink;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: GlassSurface(
        level: GlassLevel.strong,
        radius: AppRadius.inner,
        blur: false,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 30),
          child: Row(
            children: [
              GlassGlyph.of(
                isCash ? Icons.payments_outlined : Icons.credit_card,
                size: 18,
                color: voided ? AppColors.ink3 : AppColors.ink2,
              ),
              const SizedBox(width: 10),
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.label.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    // Only when the guest handed over more than the bill
                    // took — otherwise it is the same number twice.
                    if (isCash && change > 0)
                      Text(
                        '${l10n.paymentReceived} ${Money.amount(given)} · '
                        '${l10n.paymentChange} ${Money.amount(change)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.caption.copyWith(color: AppColors.ink3),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              Text(
                Money.format(_num('amount')),
                maxLines: 1,
                softWrap: false,
                style: AppStyle.body.copyWith(
                  color: ink,
                  decoration: voided ? TextDecoration.lineThrough : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the money breakdown for one bill.
Future<void> showOrderMoneyDialog(
  BuildContext context, {
  required PosOrder order,
  String? backLabel,
}) {
  return showGlassOrderWindow<void>(
    context: context,
    backLabel: backLabel,
    builder: (_) => OrderMoneyDialog(order: order),
  );
}
