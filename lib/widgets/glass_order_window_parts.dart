import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../providers/language_provider.dart';
import '../utils/bill_discounts.dart';
import '../utils/colors.dart';
import '../utils/date_locale.dart';
import '../utils/glass_layout.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

// Общие части окон заказа в облике «Стекло» («Разделить», «Пересадить»,
// «Счёт», «Курьер», «Отмена оплаты», время стола и т. д.).
//
// Размеры и веса — из макета, `zakazet-design-glass/src/more_order.py`:
// окно занимает место экрана — верхняя полоса с возвратом, слева рабочая
// карточка (`sheet`), справа чек заказа 372 px и колонка с плиткой возврата.

/// Открывает окно заказа во весь экран, поверх того, откуда его позвали.
///
/// Тот же навигатор и та же судьба результата, что у прежней шторки
/// (`showDsDrawer`): корневой навигатор, `pop(value)` отдаёт значение.
/// Касанием мимо не закрывается — мимо окна ничего нет.
///
/// [backLabel] — подпись кнопки возврата в верхней полосе: название того,
/// куда окно вернёт («Заказы», «Тарифы»). Не задана — «Назад».
Future<T?> showGlassOrderWindow<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? backLabel,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (context, _, _) => backLabel == null
        ? builder(context)
        : GlassWindowBackLabel(
            label: backLabel,
            child: Builder(builder: builder),
          ),
    transitionBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

/// Куда вернёт окно — подпись его кнопки возврата. Кладёт тот, кто окно
/// открыл ([showGlassOrderWindow]); каркас читает сам.
class GlassWindowBackLabel extends InheritedWidget {
  const GlassWindowBackLabel({
    super.key,
    required this.label,
    required super.child,
  });

  final String label;

  static String? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassWindowBackLabel>()?.label;

  @override
  bool updateShouldNotify(GlassWindowBackLabel oldWidget) =>
      oldWidget.label != label;
}

/// Заголовок окна по заказу: «Стол 7» или «Доставка № 214».
String glassOrderWindowTitle(AppLocalizations l10n, PosOrder order) {
  final table = order.tableName?.trim() ?? '';
  if (table.isNotEmpty) return table;
  return '${_kindLabel(l10n, order)} № ${order.publicNumber}';
}

/// Подзаголовок окна по заказу: номер, вид, когда пробит.
String glassOrderWindowSubtitle(AppLocalizations l10n, PosOrder order) {
  final table = order.tableName?.trim() ?? '';
  final at = order.createdAt?.toLocal();
  return [
    if (table.isNotEmpty) '№ ${order.publicNumber}',
    if (table.isNotEmpty) _kindLabel(l10n, order),
    if (at != null) cashierDateFormat('HH:mm').format(at),
    if ((order.customerName ?? '').trim().isNotEmpty)
      order.customerName!.trim(),
  ].join(' · ');
}

String _kindLabel(AppLocalizations l10n, PosOrder order) =>
    switch (OrderType.fromString(order.orderType)) {
      OrderType.dineIn => l10n.orderTypeDineIn,
      OrderType.takeaway => l10n.orderTypeTakeaway,
      OrderType.delivery => l10n.orderTypeDelivery,
      OrderType.staff => l10n.orderTypeStaff,
    };

/// Каркас окна: верхняя полоса, рабочая карточка, чек и плитка возврата.
///
/// [check] — правая карточка 372 px (на узком экране 320); без неё рабочая
/// карточка занимает всё место. Плитка возврата внизу правой колонки и
/// кнопка в верхней полосе закрывают окно ([onBack], по умолчанию `pop`).
class GlassOrderWindow extends StatelessWidget {
  const GlassOrderWindow({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.check,
    this.onBack,
    this.backTileLabel,
    this.backEnabled = true,
    this.sheetPadding = const EdgeInsets.all(24),
  });

  final String title;
  final String? subtitle;

  /// Содержимое рабочей карточки — колонка во всю высоту.
  final Widget child;
  final Widget? check;

  /// Null — `Navigator.pop()`.
  final VoidCallback? onBack;

  /// Подпись плитки возврата; null — «К заказу».
  final String? backTileLabel;

  /// `false`, пока окно ждёт ответа бокса: уйти нельзя ни плиткой, ни
  /// кнопкой в полосе, ни системным «назад» — иначе ответ придёт в никуда.
  final bool backEnabled;
  final EdgeInsets sheetPadding;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final g = GlassLayout.of(context);
    final back = !backEnabled
        ? null
        : (onBack ?? () => Navigator.of(context).maybePop());

    return PopScope(
      canPop: backEnabled,
      child: GlassBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                g.screenPad,
                0,
                g.screenPad,
                g.screenPad,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      // Кнопка возврата своя, а не полосы: выключенная она
                      // остаётся на месте, а не пропадает.
                      Opacity(
                        opacity: backEnabled ? 1 : 0.45,
                        child: GlassBackButton(
                          key: const ValueKey('order-window-top-back'),
                          label: GlassWindowBackLabel.of(context) ?? l10n.back,
                          onPressed: back,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: GlassTopBar(
                          title: title,
                          subtitle: subtitle,
                          actions: const [GlassClock()],
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: GlassCard(
                            key: const ValueKey('order-window-sheet'),
                            padding: sheetPadding,
                            child: child,
                          ),
                        ),
                        if (check != null) ...[
                          SizedBox(width: g.screenPad),
                          SizedBox(width: g.checkWidth, child: check),
                        ],
                        SizedBox(width: g.screenPad),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            GlassActionTile(
                              key: const ValueKey('order-window-back'),
                              label: backTileLabel ?? l10n.orderWinGlassToOrder,
                              icon: Icons.arrow_back,
                              onPressed: back,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Шапка рабочей карточки: заголовок 24/800 и пояснение 15/600.
class GlassWindowHead extends StatelessWidget {
  const GlassWindowHead({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppStyle.fontFamily,
                  fontSize: 24,
                  height: 30 / 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.body.copyWith(
                    color: AppColors.ink2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 16), trailing!],
      ],
    );
  }
}

/// Подпись группы в карточке: 14/700 серым.
class GlassWindowLabel extends StatelessWidget {
  const GlassWindowLabel(this.text, {super.key, this.color = AppColors.ink3});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppStyle.label.copyWith(color: color, height: 18 / 14),
    );
  }
}

/// Отметка 28 px: квадрат (галочка), круг (выбор одного) или замок.
class GlassWindowTick extends StatelessWidget {
  const GlassWindowTick({
    super.key,
    required this.on,
    this.round = false,
    this.locked = false,
  });

  final bool on;

  /// Круглая — выбор одного из списка.
  final bool round;

  /// Вместо отметки замок: строку уже не выбрать.
  final bool locked;

  @override
  Widget build(BuildContext context) {
    if (locked) {
      return const SizedBox(
        width: 28,
        height: 28,
        child: Center(
          child: GlassGlyph.of(
            Icons.lock_outline,
            size: 18,
            color: AppColors.ink3,
          ),
        ),
      );
    }
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: on ? AppColors.ink : AppColors.solid,
        borderRadius: BorderRadius.circular(round ? 14 : 9),
        border: on ? null : Border.all(color: AppColors.ink3, width: 2),
      ),
      child: on
          ? GlassGlyph.of(
              Icons.check,
              size: round ? 16 : 18,
              color: AppColors.onSelected,
            )
          : null,
    );
  }
}

/// Большая плитка-кнопка карточки (`bigtile` макета): подпись 16/700 в одну
/// строку со значком слева; выбранная — чёрная, опасная — красным текстом.
class GlassWindowTile extends StatelessWidget {
  const GlassWindowTile({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.selected = false,
    this.danger = false,
    this.height = 64,
    this.busy = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool selected;
  final bool danger;
  final double height;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final Color fg;
    if (selected) {
      fg = AppColors.onSelected;
    } else if (!enabled) {
      fg = AppColors.textFaint;
    } else if (danger) {
      fg = AppColors.tintInk;
    } else {
      fg = AppColors.ink;
    }
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected ? true : null,
      child: GlassSurface(
        level: selected ? GlassLevel.selected : GlassLevel.strong,
        radius: AppRadius.tile > height / 2 ? height / 2 : AppRadius.tile,
        height: height,
        blur: false,
        onTap: enabled ? onPressed : null,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy) ...[
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                ),
                const SizedBox(width: 10),
              ] else if (icon != null) ...[
                GlassGlyph.of(icon, size: 24, color: fg),
                const SizedBox(width: 10),
              ],
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: AppStyle.fontFamily,
                  fontSize: 16,
                  height: 20 / 16,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Тихая таблетка 44 px на сером (`softpill` макета): «Напечатать повторно».
class GlassWindowSoftPill extends StatelessWidget {
  const GlassWindowSoftPill({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.height = 44,
    this.danger = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg = !enabled
        ? AppColors.textFaint
        : (danger ? AppColors.tintInk : AppColors.ink);
    return Semantics(
      button: true,
      enabled: enabled,
      child: GlassSurface(
        level: GlassLevel.strong,
        radius: height / 2,
        height: height,
        blur: false,
        onTap: onPressed,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Center(
          widthFactor: 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                GlassGlyph.of(icon, size: 18, color: fg),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.label.copyWith(color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Счётчик «1 из 2» на сером: минус, сколько выбрано, плюс (`qstep` макета).
class GlassWindowStepper extends StatelessWidget {
  const GlassWindowStepper({
    super.key,
    required this.label,
    required this.active,
    this.onDown,
    this.onUp,
    this.downKey,
    this.upKey,
    this.labelWidth = 62,
  });

  /// «1 из 2».
  final String label;

  /// Что-то выбрано: подпись чёрная и жирная.
  final bool active;
  final VoidCallback? onDown;
  final VoidCallback? onUp;
  final Key? downKey;
  final Key? upKey;
  final double labelWidth;

  Widget _button(Key? key, IconData icon, VoidCallback? onTap) => InkResponse(
    key: key,
    onTap: onTap,
    radius: 24,
    child: SizedBox(
      width: 48,
      height: 48,
      child: Center(
        child: Opacity(
          opacity: onTap == null ? 0.45 : 1,
          child: GlassGlyph.of(
            icon,
            size: 20,
            color: onTap == null ? AppColors.ink3 : AppColors.ink,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.soft,
      borderRadius: BorderRadius.circular(24),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _button(downKey, Icons.remove, onDown),
          SizedBox(
            width: labelWidth,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppStyle.fontFamily,
                  fontSize: 16,
                  height: 20 / 16,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active ? AppColors.ink : AppColors.ink3,
                ),
              ),
            ),
          ),
          _button(upKey, Icons.add, onUp),
        ],
      ),
    );
  }
}

/// Сообщение об ошибке или запрете в карточке окна: бледно-красная плашка.
class GlassWindowNote extends StatelessWidget {
  const GlassWindowNote({
    super.key,
    required this.text,
    this.warning = false,
    this.onDismissed,
    this.maxLines = 3,
  });

  final String text;

  /// Сколько строк показать; null — текст целиком (причина списания, по
  /// которой потом разбирают деньги, резаться не должна).
  final int? maxLines;

  /// Жёлтая (предупреждение) вместо красной (ошибка).
  final bool warning;
  final VoidCallback? onDismissed;

  @override
  Widget build(BuildContext context) {
    final fg = warning ? AppColors.waitInk : AppColors.tintInk;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: warning ? AppColors.waitSoft : AppColors.tint,
        borderRadius: BorderRadius.circular(AppRadius.r14),
      ),
      child: Row(
        children: [
          GlassGlyph.of(Icons.warning_amber, size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              maxLines: maxLines,
              overflow: maxLines == null ? null : TextOverflow.ellipsis,
              style: AppStyle.label.copyWith(color: fg),
            ),
          ),
          if (onDismissed != null)
            InkResponse(
              onTap: onDismissed,
              radius: 22,
              child: SizedBox(
                width: 32,
                height: 32,
                child: Center(
                  child: GlassGlyph.of(Icons.close, size: 18, color: fg),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Строка «подпись — значение» в итогах: 14/600 серым и 14/700.
class GlassWindowKv extends StatelessWidget {
  const GlassWindowKv({
    super.key,
    required this.label,
    required this.value,
    this.color,
    this.size = 14,
  });

  final String label;
  final String value;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppStyle.fontFamily,
              fontSize: size,
              height: 18 / 14,
              fontWeight: FontWeight.w600,
              color: AppColors.ink2,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontFamily: AppStyle.fontFamily,
            fontSize: size,
            height: 18 / 14,
            fontWeight: FontWeight.w700,
            color: color ?? AppColors.ink,
          ),
        ),
      ],
    );
  }
}

/// Чек заказа справа от рабочей карточки — только посмотреть.
///
/// Строки по заходам («Заказ 1 · 18:50»), под названием — где блюдо сейчас;
/// внизу разбор суммы и итог. Кнопки «Оплатить» здесь нет: красная кнопка
/// на экране одна — главное действие окна.
class GlassWindowCheck extends StatelessWidget {
  const GlassWindowCheck({
    super.key,
    required this.order,
    this.highlightItemId,
    this.header,
  });

  final PosOrder order;

  /// Строка, о которой идёт речь в окне, — обведена.
  final String? highlightItemId;

  /// Вместо таблетки с номером заказа: чип состояния, строки гостя.
  final Widget? header;

  String _state(AppLocalizations l10n, PosOrderItem item) {
    if (item.served) return l10n.statusServed;
    if (item.status.toUpperCase() == 'READY') return l10n.orderStatusReady;
    if (item.kitchenHasIt) return l10n.orderStatusCooking;
    return l10n.orderStatusAccepted;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;

    final byRound = <int, List<PosOrderItem>>{};
    for (final item in order.items) {
      // Снятое в чеке не показывается — кроме того, что кассир оставил в
      // счёте после отмены официантом: за него гость платит.
      if (item.isCancelled && !item.chargedAfterWaiterRemoval) continue;
      byRound.putIfAbsent(item.roundNumber, () => []).add(item);
    }
    final rounds = byRound.keys.toList()..sort();

    final lines = <Widget>[];
    for (final (index, round) in rounds.indexed) {
      final items = byRound[round]!;
      final at = items
          .map((i) => i.createdAt)
          .whereType<DateTime>()
          .fold<DateTime?>(null, (a, b) => a == null || b.isBefore(a) ? b : a)
          ?.toLocal();
      if (index > 0) {
        lines.add(
          const Padding(
            padding: EdgeInsets.fromLTRB(0, 6, 0, 2),
            child: GlassHair(),
          ),
        );
      }
      lines.add(
        _CheckCaption(
          label: [
            l10n.billPickerRound(round),
            if (at != null) cashierDateFormat('HH:mm').format(at),
          ].join(' · '),
          value: Money.amount(
            items.fold<double>(0, (s, i) => s + i.totalPrice),
          ),
        ),
      );
      for (final item in items) {
        final cooking =
            !item.served &&
            item.status.toUpperCase() != 'READY' &&
            item.kitchenHasIt;
        lines.add(
          _CheckLine(
            quantity: item.quantity,
            name: item.nameForLang(lang),
            state: _state(l10n, item),
            stateColor: cooking ? AppColors.ok : AppColors.ink3,
            sum: Money.amount(item.totalPrice),
            highlighted: item.id == highlightItemId,
          ),
        );
      }
    }

    final discounts = discountLines(
      discountTotal: order.discountTotal,
      promotions: [
        for (final p in order.promotions)
          AppliedPromotion(name: p.nameForLang(lang), amount: p.amount),
      ],
      plainLabel: l10n.discount,
    );

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header ??
              Align(
                alignment: Alignment.centerLeft,
                child: GlassPill(
                  label: '№ ${order.publicNumber}',
                  selected: true,
                  height: 40,
                  horizontalPadding: 16,
                ),
              ),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: lines,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const GlassHair(),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (order.hasMoneyBreakdown) ...[
                  GlassWindowKv(
                    label: l10n.subtotal,
                    value: Money.amount(order.subtotal),
                  ),
                  for (final line in discounts) ...[
                    const SizedBox(height: 4),
                    GlassWindowKv(
                      label: line.label,
                      value: '− ${Money.amount(line.amount)}',
                      color: AppColors.ok,
                    ),
                  ],
                  if (order.deliveryFee > 0) ...[
                    const SizedBox(height: 4),
                    GlassWindowKv(
                      label: l10n.orderTypeDelivery,
                      value: Money.amount(order.deliveryFee),
                    ),
                  ],
                  if (order.bookingFee > 0) ...[
                    const SizedBox(height: 4),
                    GlassWindowKv(
                      label: l10n.bookingFee,
                      value: Money.amount(order.bookingFee),
                    ),
                  ],
                  if (order.serviceCharge > 0) ...[
                    const SizedBox(height: 4),
                    GlassWindowKv(
                      label: order.serviceChargePercent != null
                          ? '${l10n.serviceCharge} ${order.serviceChargePercent!.toStringAsFixed(0)}%'
                          : l10n.serviceCharge,
                      value: Money.amount(order.serviceCharge),
                    ),
                  ],
                  for (final service in order.serviceCharges) ...[
                    const SizedBox(height: 4),
                    GlassWindowKv(
                      label: service.nameForLang(lang),
                      value: service.isDiscount
                          ? '− ${Money.amount(service.total)}'
                          : Money.amount(service.total),
                      color: service.isDiscount ? AppColors.ok : null,
                    ),
                  ],
                  const SizedBox(height: 8),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        l10n.total,
                        maxLines: 1,
                        style: const TextStyle(
                          fontFamily: AppStyle.fontFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          Money.format(order.total),
                          maxLines: 1,
                          softWrap: false,
                          style: AppStyle.total.copyWith(color: AppColors.ink),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckCaption extends StatelessWidget {
  const _CheckCaption({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.caption.copyWith(
      color: AppColors.ink3,
      fontWeight: FontWeight.w700,
    );
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.bottomCenter,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          const SizedBox(width: 8),
          Text(value, maxLines: 1, softWrap: false, style: style),
        ],
      ),
    );
  }
}

class _CheckLine extends StatelessWidget {
  const _CheckLine({
    required this.quantity,
    required this.name,
    required this.state,
    required this.stateColor,
    required this.sum,
    required this.highlighted,
  });

  final int quantity;
  final String name;
  final String state;
  final Color stateColor;
  final String sum;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: highlighted
          ? BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(AppRadius.inner),
              border: Border.all(color: AppColors.ink, width: 2),
            )
          : null,
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '$quantity ×',
              maxLines: 1,
              softWrap: false,
              style: AppStyle.body.copyWith(color: AppColors.ink2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.body.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  state,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.caption.copyWith(
                    color: stateColor,
                    height: 16 / 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            sum,
            maxLines: 1,
            softWrap: false,
            style: AppStyle.body.copyWith(color: AppColors.ink),
          ),
        ],
      ),
    );
  }
}

/// Поле ввода в виде макета (`fld`): подпись 14/700 над серым полем 56 px.
///
/// Внутри — [GlassTextField]: по касанию пальцем выезжает своя клавиатура
/// кассы (число — цифровая панель), системная не появляется; мышь и
/// настоящая клавиатура работают как в обычном поле.
class GlassWindowField extends StatelessWidget {
  const GlassWindowField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.helperText,
    this.icon,
    this.enabled = true,
    this.onChanged,
    this.keyboardType,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.autofocus = false,
    this.textInputAction,
    this.keyboardLabel,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 20,
      vertical: 18,
    ),
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final String? helperText;
  final IconData? icon;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final bool autofocus;
  final TextInputAction? textInputAction;

  /// Что написать в строке клавиатуры; по умолчанию — [label], потом
  /// [hintText].
  final String? keyboardLabel;

  /// Поля вокруг набора; ими же задаётся высота плашки.
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    const text = TextStyle(
      fontFamily: AppStyle.fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    );
    final helper = helperText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label.isNotEmpty) ...[
          GlassWindowLabel(label, color: AppColors.ink2),
          const SizedBox(height: 6),
        ],
        GlassTextField(
          controller: controller,
          enabled: enabled,
          autofocus: autofocus,
          onChanged: onChanged,
          keyboardType: keyboardType,
          keyboardLabel: keyboardLabel ?? (label.isNotEmpty ? label : hintText),
          maxLines: maxLines,
          minLines: minLines,
          maxLength: maxLength,
          textInputAction: textInputAction,
          style: text,
          hintText: hintText,
          hintStyle: text.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.ink3,
          ),
          prefixIcon: icon == null
              ? null
              : Padding(
                  // Ещё 4 px между значком и набором добавляет само поле.
                  padding: const EdgeInsets.only(left: 16, right: 6),
                  child: GlassGlyph.of(icon, size: 20, color: AppColors.ink3),
                ),
          prefixIconConstraints: const BoxConstraints(minHeight: 20),
          // Набор занимает плашку целиком: касание в любом её месте —
          // касание по полю.
          contentPadding: contentPadding,
          frame: (context, on, field) => DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.r14),
              border: on ? Border.all(color: AppColors.ink, width: 2) : null,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(AppRadius.r14),
              ),
              child: field,
            ),
          ),
        ),
        if (helper != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: Text(
              helper,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.caption.copyWith(color: AppColors.tintInk),
            ),
          ),
      ],
    );
  }
}
