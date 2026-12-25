import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/pos_order.dart';
import '../providers/providers.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'confirm_dialog.dart';
import 'ds/ds.dart';

/// Оплаты заказа, и у каждой принятой — «Отменить».
///
/// Кассир ошибся суммой или способом, или оплатили не тот заказ. Отменённая
/// оплата снимается с заказа; если она его закрыла, заказ возвращается в
/// работу, и счёт можно напечатать и оплатить заново.
class VoidPaymentDrawer extends StatefulWidget {
  const VoidPaymentDrawer({super.key, required this.order});

  final PosOrder order;

  @override
  State<VoidPaymentDrawer> createState() => _VoidPaymentDrawerState();
}

class _VoidPaymentDrawerState extends State<VoidPaymentDrawer> {
  List<Map<String, dynamic>>? _payments;
  String? _error;

  /// Какая оплата сейчас отменяется. Одна за раз: второе нажатие, пока первая
  /// в работе, ничего не делает.
  String? _voiding;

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
          _payments = const [];
          _error = apiErrorMessage(e);
        });
      }
    }
  }

  Future<void> _void(Map<String, dynamic> payment) async {
    if (_voiding != null) return;
    final id = '${payment['id']}';
    final amount = double.tryParse('${payment['amount']}') ?? 0;
    final l10n = l10nOfRead(context);
    final provider = context.read<OrderProvider>();

    final sure = await showConfirmDialog(
      context: context,
      title: l10n.voidPaymentTitle,
      message: l10n.voidPaymentConfirm(Money.format(amount)),
      cancelLabel: l10n.back,
      confirmLabel: l10n.voidPaymentAction,
      confirmIsDestructive: true,
    );
    if (sure != true || !mounted || _voiding != null) return;

    setState(() {
      _voiding = id;
      _error = null;
    });
    try {
      await provider.voidPayment(id);
      if (!mounted) return;
      setState(() => _voiding = null);
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _voiding = null;
        _error = apiErrorMessage(e);
      });
    }
  }

  String _method(String? type) {
    final l10n = l10nOf(context);
    return switch (type?.toUpperCase()) {
      'CASH' => l10n.paymentCash,
      'CARD' => l10n.paymentCard,
      _ => type ?? '',
    };
  }

  String _when(Object? at) {
    final parsed = DateTime.tryParse('${at ?? ''}')?.toLocal();
    if (parsed == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(parsed.day)}.${two(parsed.month)} '
        '${two(parsed.hour)}:${two(parsed.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final payments = _payments;

    return DsDrawerSheet(
      title: l10n.voidPaymentTitle,
      subtitle: '#${widget.order.publicNumber}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(AppSpace.s3),
              decoration: BoxDecoration(
                color: AppColors.backgroundErrorSoft,
                borderRadius: BorderRadius.circular(AppRadius.inner),
              ),
              child: Text(
                _error!,
                style: AppStyle.paraSm.copyWith(color: AppColors.textError),
              ),
            ),
            const SizedBox(height: AppSpace.s3),
          ],
          if (payments == null)
            const Padding(
              padding: EdgeInsets.all(AppSpace.s5),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (payments.isEmpty)
            Text(
              l10n.voidPaymentNone,
              style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
            )
          else
            for (final p in payments)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s2),
                child: _PaymentRow(
                  method: _method(p['type'] as String?),
                  amount: double.tryParse('${p['amount']}') ?? 0,
                  who: p['createdByName'] as String?,
                  when: _when(p['createdAt']),
                  status: '${p['status']}'.toUpperCase(),
                  busy: _voiding == '${p['id']}',
                  onVoid: _voiding == null ? () => _void(p) : null,
                ),
              ),
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.method,
    required this.amount,
    required this.who,
    required this.when,
    required this.status,
    required this.busy,
    required this.onVoid,
  });

  final String method;
  final double amount;
  final String? who;
  final String when;
  final String status;
  final bool busy;
  final VoidCallback? onVoid;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final captured = status == 'CAPTURED';
    final meta = [
      if (who != null && who!.isNotEmpty) who!,
      if (when.isNotEmpty) when,
      if (status == 'VOIDED') l10n.voidPaymentVoided,
      if (status == 'REFUNDED') l10n.voidPaymentRefunded,
    ].join(' · ');

    return GlassSurface(
      level: captured ? GlassLevel.soft : GlassLevel.strong,
      radius: AppRadius.tile,
      blur: false,
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppLayout.control),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$method · ${Money.format(amount)}',
                    style: AppStyle.body.copyWith(
                      color: captured ? AppColors.ink : AppColors.ink3,
                      fontWeight: FontWeight.w800,
                      decoration: status == 'VOIDED'
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (meta.isNotEmpty)
                    Text(
                      meta,
                      style: AppStyle.caption.copyWith(color: AppColors.ink3),
                    ),
                ],
              ),
            ),
            // Опасное — красным текстом на светлом, не заливкой.
            if (captured && busy)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else if (captured) ...[
              const SizedBox(width: AppSpace.g3),
              GlassPill(
                label: l10n.voidPaymentAction,
                tone: GlassPillTone.danger,
                blur: false,
                onPressed: onVoid,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Открывает шторку — одну.
///
/// Нажатия, накопившиеся, пока тяжёлая карточка перерисовывалась, приходили
/// в старое дерево, и каждое открывало свою шторку поверх предыдущей. Пока
/// поверх карточки уже что-то открыто, её маршрут не верхний — нажатие
/// ничего не делает. Без общего флага: шторка, закрытая как угодно, не
/// оставит его поднятым.
Future<void> showVoidPayment(
  BuildContext context, {
  required PosOrder order,
}) async {
  if (ModalRoute.of(context)?.isCurrent == false) return;
  await showDsDrawer<void>(
    context: context,
    builder: (_) => VoidPaymentDrawer(order: order),
  );
}
