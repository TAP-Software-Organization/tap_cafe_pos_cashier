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
import 'glass_order_window_parts.dart';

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
      // Окно могли закрыть, пока бокс отвечал: чужой маршрут не снимаем.
      // К новому счёту ведём всё равно — он уже есть.
      if (mounted) navigator.pop();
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
    final hint = l10n.splitOrderHint;

    final rows = <Widget>[];
    for (final (roundIndex, entry) in _rounds.entries.indexed) {
      if (roundIndex > 0) rows.add(const SizedBox(height: 8));
      // Подача: отметка выбирает её целиком.
      rows.add(
        InkWell(
          key: ValueKey('split-round-${entry.key}'),
          borderRadius: BorderRadius.circular(AppRadius.inner),
          onTap: _busy ? null : () => _toggleRound(entry.value),
          child: SizedBox(
            height: 48,
            child: Row(
              children: [
                const SizedBox(width: 6),
                GlassWindowTick(on: _roundPicked(entry.value)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.billPickerRound(entry.key),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
      );
      for (final (index, item) in entry.value.indexed) {
        final picked = _picked[item.id] ?? 0;
        if (index > 0) rows.add(const GlassHair());
        rows.add(
          Container(
            // Не ниже 56; длинному названию — вторая строка, а не обрезка.
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.fromLTRB(46, 4, 6, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.nameForLang(lang),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.body.copyWith(
                          color: AppColors.ink,
                          height: 20 / 16,
                          fontWeight: picked > 0
                              ? FontWeight.w800
                              : FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        Money.amount(item.unitPrice),
                        maxLines: 1,
                        style: AppStyle.caption.copyWith(
                          color: AppColors.ink3,
                          height: 16 / 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                GlassWindowStepper(
                  label: l10n.orderWinGlassOf(picked, item.quantity),
                  active: picked > 0,
                  downKey: ValueKey('split-minus-${item.id}'),
                  upKey: ValueKey('split-plus-${item.id}'),
                  onDown: _busy || picked == 0 ? null : () => _step(item, -1),
                  onUp: _busy || picked >= item.quantity
                      ? null
                      : () => _step(item, 1),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 84,
                  child: Text(
                    picked > 0 ? Money.amount(item.unitPrice * picked) : '—',
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: AppStyle.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: picked > 0 ? AppColors.ink : AppColors.ink3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    return GlassOrderWindow(
      title: glassOrderWindowTitle(l10n, widget.order),
      subtitle: glassOrderWindowSubtitle(l10n, widget.order),
      check: GlassWindowCheck(order: widget.order),
      backEnabled: !_busy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassWindowHead(
            title: l10n.splitOrder,
            subtitle: hint.isEmpty
                ? hint
                : hint[0].toUpperCase() + hint.substring(1),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rows,
              ),
            ),
          ),
          if (_error != null || everything) ...[
            const SizedBox(height: 10),
            GlassWindowNote(text: _error ?? l10n.splitOrderKeepOne),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 10,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GlassWindowLabel(
                        nothing
                            ? l10n.splitOrderNothingPicked
                            : '${l10n.orderWinGlassSplitInto} · '
                                  '${l10n.billPickerDishes(_pickedUnits)}',
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          Money.format(_pickedFood),
                          maxLines: 1,
                          softWrap: false,
                          style: const TextStyle(
                            fontFamily: AppStyle.fontFamily,
                            fontSize: 30,
                            height: 34 / 30,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 13,
                child: GlassPrimaryButton(
                  key: const ValueKey('split-order-confirm'),
                  label: l10n.splitOrderConfirm,
                  icon: Icons.vertical_split_outlined,
                  busy: _busy,
                  onPressed: nothing || everything || _busy ? null : _split,
                ),
              ),
            ],
          ),
        ],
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
Future<void> showSplitOrder(
  BuildContext context, {
  required PosOrder order,
  String? backLabel,
}) async {
  if (ModalRoute.of(context)?.isCurrent == false) return;
  await showGlassOrderWindow<void>(
    context: context,
    backLabel: backLabel,
    builder: (_) => SplitOrderDrawer(order: order),
  );
}
