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
                borderRadius: BorderRadius.circular(AppRadius.r10),
              ),
              child: Text(
                _error ?? l10n.splitOrderKeepOne,
                style: AppStyle.paraSm.copyWith(color: AppColors.textError),
              ),
            ),
            const SizedBox(height: AppSpace.s3),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  nothing
                      ? l10n.splitOrderNothingPicked
                      : l10n.billPickerDishes(_pickedUnits),
                  style: AppStyle.labelSm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                Money.format(_pickedFood),
                style: AppStyle.h4Semibold.copyWith(
                  color: AppColors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s3),
          DsButton.primary(
            key: const ValueKey('split-order-confirm'),
            label: l10n.splitOrderConfirm,
            icon: Icons.call_split,
            expand: true,
            busy: _busy,
            onPressed: nothing || everything || _busy ? null : _split,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final entry in _rounds.entries) ...[
            Container(
              decoration: BoxDecoration(
                color: _roundPicked(entry.value)
                    ? AppColors.primary50
                    : AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.r14),
                border: Border.all(
                  color: _roundPicked(entry.value)
                      ? AppColors.accentBrand
                      : AppColors.borderDefault,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    key: ValueKey('split-round-${entry.key}'),
                    onTap: _busy ? null : () => _toggleRound(entry.value),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _roundPicked(entry.value)
                                ? Icons.check_box
                                : Icons.check_box_outline_blank,
                            size: 22,
                            color: _roundPicked(entry.value)
                                ? AppColors.accentBrand
                                : AppColors.textTertiary,
                          ),
                          const SizedBox(width: AppSpace.s3),
                          Expanded(
                            child: Text(
                              l10n.billPickerRound(entry.key),
                              style: AppStyle.labelSm.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  for (final item in entry.value)
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 14,
                        right: 6,
                        bottom: 6,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.nameForLang(lang),
                              style: AppStyle.paraSm.copyWith(
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            Money.amount(item.unitPrice),
                            style: AppStyle.paraSm.copyWith(
                              color: AppColors.textTertiary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpace.s2),
                          DsIconButton(
                            key: ValueKey('split-minus-${item.id}'),
                            icon: Icons.remove,
                            size: 36,
                            onPressed: _busy || (_picked[item.id] ?? 0) == 0
                                ? null
                                : () => _step(item, -1),
                          ),
                          SizedBox(
                            width: 48,
                            child: Text(
                              '${_picked[item.id] ?? 0}/${item.quantity}',
                              textAlign: TextAlign.center,
                              style: AppStyle.labelSm.copyWith(
                                color: (_picked[item.id] ?? 0) > 0
                                    ? AppColors.textPrimary
                                    : AppColors.textTertiary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          DsIconButton(
                            key: ValueKey('split-plus-${item.id}'),
                            icon: Icons.add,
                            size: 36,
                            onPressed:
                                _busy ||
                                    (_picked[item.id] ?? 0) >= item.quantity
                                ? null
                                : () => _step(item, 1),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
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
