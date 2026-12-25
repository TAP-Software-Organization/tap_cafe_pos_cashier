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

    return Padding(
      key: const ValueKey('table-bill-choice'),
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l10n.billChoiceTitle,
              style: AppStyle.caption.copyWith(
                color: AppColors.ink2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Счета стола таблетками, как в чеке на макете, и «+» — новый.
          // В каждой — сколько к оплате: кассир выбирает счёт по сумме, не
          // переключая их по очереди.
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final bill in bills)
                _BillPill(
                  key: ValueKey('bill-choice-${bill.id}'),
                  title: '№${bill.publicNumber}',
                  caption: [
                    if (bill.tableId != _tableId) ?bill.tableName,
                    Money.format(bill.amountDue),
                    if (bill.billRequested) l10n.billAsked,
                  ].join(' · '),
                  tooltip: l10n.billChoiceAdd(bill.publicNumber),
                  selected: picked == bill.id,
                  onPressed: () => bloc.add(_pick(bill)),
                ),
              _BillPill(
                key: const ValueKey('bill-choice-new'),
                icon: Icons.add,
                title: l10n.billChoiceNew,
                selected: cart.newBill,
                onPressed: () => bloc.add(const CartPickBill(newBill: true)),
              ),
            ],
          ),
          if (cart.newBill) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                l10n.billChoiceNewHint,
                style: AppStyle.caption.copyWith(color: AppColors.ink3),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Таблетка счёта: «№214 · 85.00 m», у чужого стола и запрошенного счёта —
/// с пометкой. Длинная подпись переносится на вторую строку, а не режется.
class _BillPill extends StatelessWidget {
  const _BillPill({
    super.key,
    required this.title,
    required this.selected,
    required this.onPressed,
    this.caption,
    this.icon,
    this.tooltip,
  });

  final String title;
  final String? caption;
  final IconData? icon;
  final String? tooltip;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.onSelected : AppColors.ink;
    final muted = selected ? AppColors.onSelectedMuted : AppColors.ink2;
    final titleStyle = AppStyle.label.copyWith(
      color: fg,
      height: 18 / 14,
      fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
    );
    final captionStyle = AppStyle.label.copyWith(
      color: muted,
      height: 18 / 14,
      fontWeight: FontWeight.w600,
    );
    final pill = Semantics(
      button: true,
      selected: selected ? true : null,
      child: GlassSurface(
        level: selected ? GlassLevel.selected : GlassLevel.strong,
        radius: 20,
        blur: false,
        onTap: onPressed,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                GlassGlyph.of(icon, size: 18, color: fg),
                const SizedBox(width: 6),
              ],
              Text(title, maxLines: 1, softWrap: false, style: titleStyle),
              if (caption != null) ...[
                Text(' · ', style: captionStyle),
                Flexible(child: Text(caption!, style: captionStyle)),
              ],
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? pill : Tooltip(message: tooltip, child: pill);
  }
}
