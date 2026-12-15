import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../services/orders_api_service.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';

/// На какой счёт занятого стола пойдут блюда.
///
/// Блюда, пробитые на занятый стол, молча ложились в его открытый счёт — и
/// если за стол сели другие гости, прошлым приходил чужой ужин. Теперь выбор
/// стоит прямо над кнопкой отправки: дописать в счёт №12 (как и было) или
/// завести новый. У свободного стола выбирать нечего, и блока нет.
class TableBillChoice extends StatefulWidget {
  const TableBillChoice({super.key, required this.cart, this.orders});

  final CartState cart;
  final OrdersApiService? orders;

  @override
  State<TableBillChoice> createState() => _TableBillChoiceState();
}

class _TableBillChoiceState extends State<TableBillChoice> {
  List<PosOrder> _bills = const [];
  String? _tableId;

  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(TableBillChoice old) {
    super.didUpdateWidget(old);
    _follow();
  }

  void _follow() {
    final tableId = widget.cart.orderType == OrderType.dineIn
        ? widget.cart.tableId
        : null;
    if (tableId == _tableId) return;
    _tableId = tableId;
    _bills = const [];
    if (tableId != null) _load(tableId);
  }

  Future<void> _load(String tableId) async {
    try {
      final page = await (widget.orders ?? OrdersApiService()).fetchOrders(
        tableId: tableId,
        status: kOrdersLive,
        limit: 50,
      );
      if (!mounted || tableId != _tableId) return;
      final bills = [
        for (final order in page.items)
          if (!order.isSettled) order,
      ];
      setState(() => _bills = bills);
      if (bills.isEmpty) await _loadGameBill(tableId);
    } catch (_) {
      // Не узнали — блюда лягут на счёт стола, как ложились всегда.
    }
  }

  /// За бильярдным столом своего счёта нет, но играют на счёт гостей из зала:
  /// чай к бильярду — им же, а не в новый счёт на пустом месте.
  Future<void> _loadGameBill(String tableId) async {
    final timer = context
        .read<TablesControlBloc>()
        .state
        .tables
        .where((t) => t.id == tableId)
        .firstOrNull
        ?.timer;
    final orderId = timer?.orderId;
    if (orderId == null || timer?.orderTableId == tableId) return;
    final order = await (widget.orders ?? OrdersApiService()).fetchOrder(
      orderId,
    );
    if (!mounted || tableId != _tableId || order.isSettled) return;
    setState(() => _bills = [order]);
    final cart = widget.cart;
    if (cart.newBill || cart.billOrderId != null) return;
    context.read<CartBloc>().add(_pick(order));
  }

  /// Основной счёт стола — без имени, как было всегда; любой другой — по имени.
  CartPickBill _pick(PosOrder bill) =>
      bill.id == _main?.id && bill.tableId == _tableId
      ? const CartPickBill()
      : CartPickBill(orderId: bill.id, orderNumber: bill.orderNumber);

  /// Основной счёт: в него бокс кладёт блюда, посланные просто «на стол».
  PosOrder? get _main =>
      _bills.where((b) => b.splitFromOrderId == null).firstOrNull ??
      _bills.firstOrNull;

  @override
  Widget build(BuildContext context) {
    final main = _main;
    if (main == null) return const SizedBox.shrink();
    final l10n = l10nOf(context);
    final cart = widget.cart;
    final bloc = context.read<CartBloc>();
    final picked = cart.newBill ? null : cart.billOrderId ?? main.id;

    return Column(
      key: const ValueKey('table-bill-choice'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.billChoiceTitle,
          style: AppStyle.b2Medium.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpace.s2),
        for (final bill in [
          main,
          for (final b in _bills)
            if (b.id != main.id) b,
        ]) ...[
          _Choice(
            key: ValueKey('bill-choice-${bill.id}'),
            title: l10n.billChoiceAdd(bill.publicNumber),
            caption: [
              if (bill.tableId != _tableId) ?bill.tableName,
              Money.format(bill.amountDue),
              if (bill.billRequested) l10n.billAsked,
            ].join(' · '),
            selected: picked == bill.id,
            onTap: () => bloc.add(_pick(bill)),
          ),
          const SizedBox(height: AppSpace.s2),
        ],
        _Choice(
          key: const ValueKey('bill-choice-new'),
          title: l10n.billChoiceNew,
          caption: l10n.billChoiceNewHint,
          selected: cart.newBill,
          onTap: () => bloc.add(const CartPickBill(newBill: true)),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.title,
    required this.caption,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String caption;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.backgroundBrandSoft
          : AppColors.backgroundTertiary,
      borderRadius: BorderRadius.circular(AppRadius.r12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s3,
            vertical: AppSpace.s2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.r12),
            border: Border.all(
              color: selected ? AppColors.accentBrand : AppColors.borderDefault,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 20,
                color: selected
                    ? AppColors.accentBrand
                    : AppColors.textTertiary,
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: AppStyle.labelSm),
                    Text(
                      caption,
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
