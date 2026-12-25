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
import 'ds/ds.dart';
import 'glass_order_parts.dart';

/// Выносит часть заказа в новый заказ.
///
/// Кассир не закрыл заказ ушедших гостей, а новые за тем же столом
/// дозаказали поверх него. Здесь отмечают, что было не их — заход целиком
/// или сколько штук блюда, — и это уходит в отдельный заказ со своим номером
/// и своим счётом. Кухне новой бумаги не уходит: блюда уже готовились.
///
/// Новый заказ встаёт без стола: на столе живёт один заказ за раз.
class SplitOrderDrawer extends StatefulWidget {
  const SplitOrderDrawer({super.key, required this.order});

  final PosOrder order;

  @override
  State<SplitOrderDrawer> createState() => _SplitOrderDrawerState();
}

class _SplitOrderDrawerState extends State<SplitOrderDrawer> {
  /// Сколько штук каждой строки уходит. Нет ключа — ноль.
  final Map<String, int> _picked = {};

  bool _busy = false;
  String? _error;

  /// Строки, которые можно вынести, по заходам. Отменённые остаются: бокс их
  /// не переносит, и считать их нечего.
  late final Map<int, List<PosOrderItem>> _rounds = () {
    final byRound = <int, List<PosOrderItem>>{};
    for (final item in widget.order.items) {
      if (item.isCancelled) continue;
      byRound.putIfAbsent(item.roundNumber, () => []).add(item);
    }
    final numbers = byRound.keys.toList()..sort();
    return {for (final n in numbers) n: byRound[n]!};
  }();

  int get _liveUnits => _rounds.values
      .expand((items) => items)
      .fold(0, (sum, i) => sum + i.quantity);

  int get _pickedUnits => _picked.values.fold(0, (sum, q) => sum + q);

  double get _pickedFood => _rounds.values
      .expand((items) => items)
      .fold(0.0, (sum, i) => sum + i.unitPrice * (_picked[i.id] ?? 0));

  bool get _takesEverything => _pickedUnits >= _liveUnits;

  bool _roundPicked(List<PosOrderItem> items) =>
      items.every((i) => (_picked[i.id] ?? 0) == i.quantity);

  void _toggleRound(List<PosOrderItem> items) {
    final on = !_roundPicked(items);
    setState(() {
      for (final item in items) {
        if (on) {
          _picked[item.id] = item.quantity;
        } else {
          _picked.remove(item.id);
        }
      }
    });
  }

  void _step(PosOrderItem item, int delta) {
    final next = ((_picked[item.id] ?? 0) + delta).clamp(0, item.quantity);
    setState(() {
      if (next == 0) {
        _picked.remove(item.id);
      } else {
        _picked[item.id] = next;
      }
    });
  }

  Future<void> _split() async {
    final provider = context.read<OrderProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final done = l10nOfRead(context).splitOrderDone;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final made = await provider.splitOrder(
        widget.order.id,
        lines: [
          for (final entry in _picked.entries)
            if (entry.value > 0) (itemId: entry.key, quantity: entry.value),
        ],
      );
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(done)));
      // Straight to the new bill: at its table beside the main one, or — from
      // an older box, which leaves it on no table — in «Все заказы».
      provider.focusOrder(orderId: made.id, tableId: made.tableId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = apiErrorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final nothing = _pickedUnits == 0;
    final everything = !nothing && _takesEverything;

    return DsDrawerSheet(
      title: l10n.splitOrder,
      subtitle: '#${widget.order.publicNumber} · ${l10n.splitOrderHint}',
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null || everything) ...[
            Container(
              padding: const EdgeInsets.all(AppSpace.s3),
              decoration: BoxDecoration(
                color: AppColors.backgroundErrorSoft,
                borderRadius: BorderRadius.circular(AppRadius.inner),
              ),
              child: Text(
                _error ?? l10n.splitOrderKeepOne,
                style: AppStyle.paraSm.copyWith(color: AppColors.textError),
              ),
            ),
            const SizedBox(height: AppSpace.s3),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  nothing
                      ? l10n.splitOrderNothingPicked
                      : l10n.billPickerDishes(_pickedUnits),
                  style: AppStyle.caption.copyWith(
                    color: AppColors.ink2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.g3),
              Text(
                Money.format(_pickedFood),
                style: AppStyle.total.copyWith(color: AppColors.ink),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s3),
          GlassPrimaryButton(
            key: const ValueKey('split-order-confirm'),
            label: l10n.splitOrderConfirm,
            icon: Icons.vertical_split_outlined,
            busy: _busy,
            onPressed: nothing || everything || _busy ? null : _split,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final entry in _rounds.entries) ...[
            // Подача: отметка выбирает её целиком.
            InkWell(
              key: ValueKey('split-round-${entry.key}'),
              borderRadius: BorderRadius.circular(AppRadius.inner),
              onTap: _busy ? null : () => _toggleRound(entry.value),
              child: SizedBox(
                height: AppLayout.control,
                child: Row(
                  children: [
                    const SizedBox(width: 4),
                    GlassTick(on: _roundPicked(entry.value)),
                    const SizedBox(width: AppSpace.g5),
                    Expanded(
                      child: Text(
                        l10n.billPickerRound(entry.key),
                        style: AppStyle.body.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            for (final (index, item) in entry.value.indexed) ...[
              if (index > 0) const GlassHair(),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 0, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item.nameForLang(lang),
                            style: AppStyle.body.copyWith(color: AppColors.ink),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            Money.amount(item.unitPrice),
                            style: AppStyle.caption.copyWith(
                              color: AppColors.ink3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.g3),
                    GlassQtyStepper(
                      quantity: _picked[item.id] ?? 0,
                      label: '${_picked[item.id] ?? 0}/${item.quantity}',
                      dim: (_picked[item.id] ?? 0) == 0,
                      downKey: ValueKey('split-minus-${item.id}'),
                      upKey: ValueKey('split-plus-${item.id}'),
                      onDown: _busy || (_picked[item.id] ?? 0) == 0
                          ? null
                          : () => _step(item, -1),
                      onUp: _busy || (_picked[item.id] ?? 0) >= item.quantity
                          ? null
                          : () => _step(item, 1),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpace.g5),
          ],
        ],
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
Future<void> showSplitOrder(
  BuildContext context, {
  required PosOrder order,
}) async {
  if (ModalRoute.of(context)?.isCurrent == false) return;
  await showDsDrawer<void>(
    context: context,
    builder: (_) => SplitOrderDrawer(order: order),
  );
}
