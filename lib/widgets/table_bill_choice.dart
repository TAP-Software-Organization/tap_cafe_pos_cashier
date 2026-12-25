import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../services/orders_api_service.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import 'ds/ds.dart';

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

    final bills = [
      main,
      for (final b in _bills)
        if (b.id != main.id) b,
    ];
    final chosen = bills.where((b) => b.id == picked).firstOrNull;
    // Под таблетками — что за счёт выбран: чей стол, сколько к оплате.
    final caption = cart.newBill
        ? l10n.billChoiceNewHint
        : chosen == null
        ? ''
        : [
            if (chosen.tableId != _tableId) ?chosen.tableName,
            Money.format(chosen.amountDue),
            if (chosen.billRequested) l10n.billAsked,
          ].join(' · ');

    return Padding(
      key: const ValueKey('table-bill-choice'),
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Semantics(
        label: l10n.billChoiceTitle,
        container: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Счета стола таблетками, как в чеке на макете: «Счёт 1»,
            // «Счёт 2» и «+» — новый.
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final bill in bills)
                  GlassPill(
                    key: ValueKey('bill-choice-${bill.id}'),
                    label: l10n.orderWinGlassBillNo(bill.publicNumber),
                    tooltip: l10n.billChoiceAdd(bill.publicNumber),
                    height: 40,
                    horizontalPadding: 16,
                    tone: GlassPillTone.strong,
                    blur: false,
                    selected: picked == bill.id,
                    onPressed: () => bloc.add(_pick(bill)),
                  ),
                GlassPill(
                  key: const ValueKey('bill-choice-new'),
                  label: cart.newBill ? l10n.billChoiceNew : null,
                  icon: Icons.add,
                  tooltip: l10n.billChoiceNew,
                  height: 40,
                  horizontalPadding: 16,
                  tone: GlassPillTone.strong,
                  blur: false,
                  selected: cart.newBill,
                  onPressed: () => bloc.add(const CartPickBill(newBill: true)),
                ),
              ],
            ),
            if (caption.isNotEmpty) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.caption.copyWith(color: AppColors.ink3),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
