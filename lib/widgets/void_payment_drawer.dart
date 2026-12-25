import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/pos_order.dart';
import '../providers/providers.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import 'confirm_dialog.dart';
import 'ds/ds.dart';
import 'glass_order_window_parts.dart';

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

    return GlassOrderWindow(
      title: glassOrderWindowTitle(l10n, widget.order),
      subtitle: glassOrderWindowSubtitle(l10n, widget.order),
      check: GlassWindowCheck(order: widget.order),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassWindowHead(
            title: l10n.voidPaymentTitle,
            subtitle: l10n.orderWinGlassVoidHint,
          ),
          const SizedBox(height: 14),
          if (_error != null) ...[
            GlassWindowNote(text: _error!),
            const SizedBox(height: 12),
          ],
          Expanded(
            child: payments == null
                ? const Center(child: CircularProgressIndicator())
                : payments.isEmpty
                ? Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      l10n.voidPaymentNone,
                      style: AppStyle.body.copyWith(
                        color: AppColors.ink3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (index, p) in payments.indexed) ...[
                          if (index > 0) const GlassHair(),
                          _PaymentRow(
                            cash: '${p['type']}'.toUpperCase() == 'CASH',
                            method: _method(p['type'] as String?),
                            amount: double.tryParse('${p['amount']}') ?? 0,
                            who: p['createdByName'] as String?,
                            when: _when(p['createdAt']),
                            status: '${p['status']}'.toUpperCase(),
                            busy: _voiding == '${p['id']}',
                            onVoid: _voiding == null ? () => _void(p) : null,
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Строка оплаты: способ и кто принял слева, сумма и «Отменить» справа.
class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.cash,
    required this.method,
    required this.amount,
    required this.who,
    required this.when,
    required this.status,
    required this.busy,
    required this.onVoid,
  });

  final bool cash;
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
    final ink = captured ? AppColors.ink : AppColors.ink3;

    return SizedBox(
      height: 76,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.soft2,
                shape: BoxShape.circle,
              ),
              child: GlassGlyph.of(
                cash ? Icons.payments_outlined : Icons.credit_card,
                size: 20,
                color: captured ? AppColors.ink2 : AppColors.ink3,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$method · ${Money.format(amount)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppStyle.fontFamily,
                      fontSize: 17,
                      height: 22 / 17,
                      fontWeight: FontWeight.w800,
                      color: ink,
                      decoration: status == 'VOIDED'
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.caption.copyWith(
                        color: AppColors.ink3,
                        height: 16 / 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Опасное — красным текстом на светлом, не заливкой.
            if (captured) ...[
              const SizedBox(width: 12),
              SizedBox(
                width: 168,
                child: GlassWindowTile(
                  label: l10n.voidPaymentAction,
                  icon: Icons.close,
                  danger: true,
                  height: 52,
                  busy: busy,
                  onPressed: onVoid,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Открывает окно — одно.
///
/// Нажатия, накопившиеся, пока тяжёлая карточка перерисовывалась, приходили
/// в старое дерево, и каждое открывало своё окно поверх предыдущего. Пока
/// поверх карточки уже что-то открыто, её маршрут не верхний — нажатие
/// ничего не делает. Без общего флага: окно, закрытое как угодно, не
/// оставит его поднятым.
Future<void> showVoidPayment(
  BuildContext context, {
  required PosOrder order,
  String? backLabel,
}) async {
  if (ModalRoute.of(context)?.isCurrent == false) return;
  await showGlassOrderWindow<void>(
    context: context,
    backLabel: backLabel,
    builder: (_) => VoidPaymentDrawer(order: order),
  );
}
