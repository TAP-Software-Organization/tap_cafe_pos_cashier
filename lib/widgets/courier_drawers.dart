import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_l10n.dart';
import '../models/courier.dart';
import '../models/courier_delivery.dart';
import '../models/pos_order.dart';
import '../utils/colors.dart';
import '../utils/glass_layout.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'courier_labels.dart';
import 'delivery_stage.dart';
import 'ds/ds.dart';
import 'glass_order_window_parts.dart';
import 'order_delivery_panel.dart' show deliveryStatusChipKind;

/// Who takes this order. A window rather than a menu that drops out of a
/// button: the row has to say whether the courier's phone is even connected,
/// and that does not fit on one line of a dropdown.
///
/// Вернёт id выбранного курьера или null, если окно закрыли. На макете
/// (`GlassCourier.png`) курьера сначала отмечают, потом жмут «Назначить».
///
/// Всё, кроме [couriers], необязательно — без этого окно прежнее, один
/// список:
///  * [order] — заказ: его номер в полосе, чек справа и три суммы поездки
///    (только у доставки, где курьер платит при получении);
///  * [delivery] — кто везёт сейчас: блок «Сейчас на заказе»;
///  * [onUnassign] — «Снять с заказа»: кнопка есть, только если есть что
///    вызвать. Окно зовёт колбэк и закрывается без выбора;
///  * [backLabel] — куда вернёт кнопка в полосе; по умолчанию «Назад».
Future<String?> showAssignCourierDrawer({
  required BuildContext context,
  required List<Courier> couriers,
  PosOrder? order,
  CourierDelivery? delivery,
  VoidCallback? onUnassign,
  String? backLabel,
}) {
  return showGlassOrderWindow<String>(
    context: context,
    backLabel: backLabel,
    builder: (_) => AssignCourierWindow(
      couriers: couriers,
      order: order,
      delivery: delivery,
      onUnassign: onUnassign,
    ),
  );
}

class AssignCourierWindow extends StatefulWidget {
  const AssignCourierWindow({
    super.key,
    required this.couriers,
    this.order,
    this.delivery,
    this.onUnassign,
  });

  final List<Courier> couriers;
  final PosOrder? order;
  final CourierDelivery? delivery;
  final VoidCallback? onUnassign;

  @override
  State<AssignCourierWindow> createState() => _AssignCourierWindowState();
}

class _AssignCourierWindowState extends State<AssignCourierWindow> {
  String? _pickedId;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final g = GlassLayout.of(context);
    final couriers = widget.couriers;
    final picked = couriers.where((c) => c.id == _pickedId).firstOrNull;
    final order = widget.order;
    final delivery = widget.delivery;
    final current = delivery?.courier;
    // Три суммы — те же, что считает панель доставки ([DeliveryMoney]), и
    // только там, где курьер платит при получении.
    final money = order != null && isCourierPrepayDelivery(order)
        ? DeliveryMoney.of(order)
        : null;

    return GlassOrderWindow(
      title: order == null
          ? l10n.orderTypeDelivery
          : glassOrderWindowTitle(l10n, order),
      subtitle: order == null
          ? l10n.assignCourier
          : glassOrderWindowSubtitle(l10n, order),
      backTileLabel: order == null ? l10n.back : null,
      check: order == null ? null : GlassWindowCheck(order: order),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassWindowHead(
            title: l10n.pickCourier,
            subtitle: l10n.pickCourierNote,
          ),
          const SizedBox(height: 14),
          if (current != null) ...[
            GlassWindowLabel(l10n.orderWinGlassCourierNow),
            const SizedBox(height: 8),
            _now(context, current, delivery!, narrow: g.narrow),
            const SizedBox(height: 14),
            GlassWindowLabel(l10n.reassignCourier),
            const SizedBox(height: 6),
          ],
          Expanded(
            child: couriers.isEmpty
                ? Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      l10n.noCouriersYet,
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
                        for (final (index, courier) in couriers.indexed)
                          _CourierRow(
                            key: ValueKey('courier-pick-${courier.id}'),
                            courier: courier,
                            selected: courier.id == _pickedId,
                            // Волосок не рисуется у выбранной строки и над
                            // ней: у неё своя рамка.
                            line:
                                index < couriers.length - 1 &&
                                courier.id != _pickedId &&
                                couriers[index + 1].id != _pickedId,
                            onTap: () => setState(() => _pickedId = courier.id),
                          ),
                      ],
                    ),
                  ),
          ),
          if (money != null) ...[
            const SizedBox(height: 10),
            const GlassHair(),
            const SizedBox(height: 10),
            Padding(
              key: const ValueKey('courier-money'),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _fact(l10n.orderWinGlassCourierPays, money.toPay),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _fact(l10n.orderWinGlassFromGuest, money.fromGuest),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _fact(l10n.orderWinGlassFeeToCourier, money.fee),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          GlassPrimaryButton(
            key: const ValueKey('courier-pick-confirm'),
            label: l10n.assignCourier,
            sub: picked?.name,
            icon: Icons.check,
            onPressed: picked == null
                ? null
                : () => Navigator.of(context).pop(picked.id),
          ),
        ],
      ),
    );
  }

  /// Сумма поездки: подпись 13/600 серым, число 20/800.
  Widget _fact(String label, double value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppStyle.caption.copyWith(
          color: AppColors.ink3,
          fontWeight: FontWeight.w600,
          height: 16 / 13,
        ),
      ),
      const SizedBox(height: 1),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          Money.format(value),
          maxLines: 1,
          softWrap: false,
          style: const TextStyle(
            fontFamily: AppStyle.fontFamily,
            fontSize: 20,
            height: 26 / 20,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
      ),
    ],
  );

  /// «Сейчас на заказе»: кто везёт, на чём, с какого времени и что ответил.
  Widget _now(
    BuildContext context,
    Courier courier,
    CourierDelivery delivery, {
    required bool narrow,
  }) {
    final l10n = l10nOf(context);
    final name = courier.name.trim();
    final status = delivery.status;
    final at = delivery.assignedAt?.toLocal();
    final unassign = widget.onUnassign;
    final chip = status == null
        ? null
        : GlassChip(
            label: deliveryStatusLabel(context, status),
            kind: deliveryStatusChipKind(status),
          );
    final who = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          courier.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: AppStyle.fontFamily,
            fontSize: 17,
            height: 22 / 17,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          [
            vehicleLabel(context, courier.vehicle),
            if (at != null)
              l10n.orderWinGlassAssignedAt(DateFormat('HH:mm').format(at)),
          ].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppStyle.caption.copyWith(
            color: AppColors.ink3,
            height: 16 / 13,
          ),
        ),
      ],
    );
    return Container(
      key: const ValueKey('courier-now'),
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Row(
        children: [
          _CourierAvatar(name: name),
          const SizedBox(width: 14),
          // Чип состояния — сразу за именем, как на макете; на узком окне
          // под именем, чтобы «Ждём ответа курьера» читалось целиком.
          Expanded(
            child: narrow
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      who,
                      if (chip != null) ...[const SizedBox(height: 4), chip],
                    ],
                  )
                : Row(
                    children: [
                      Flexible(child: who),
                      if (chip != null) ...[
                        const SizedBox(width: 14),
                        Flexible(child: chip),
                      ],
                    ],
                  ),
          ),
          if (unassign != null) ...[
            const SizedBox(width: 12),
            SizedBox(
              width: narrow ? 150 : 196,
              child: GlassWindowTile(
                key: const ValueKey('courier-unassign'),
                label: l10n.unassignCourier,
                icon: Icons.close,
                danger: true,
                height: 52,
                onPressed: () {
                  // Сам вызов бокса — у того, кто открыл окно.
                  unassign();
                  Navigator.of(context).pop();
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Первая буква имени в кружке, как на макете.
class _CourierAvatar extends StatelessWidget {
  const _CourierAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.soft2,
        shape: BoxShape.circle,
      ),
      child: Text(
        name.isEmpty ? '' : name.characters.first.toUpperCase(),
        style: const TextStyle(
          fontFamily: AppStyle.fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

class _CourierRow extends StatelessWidget {
  const _CourierRow({
    super.key,
    required this.courier,
    required this.selected,
    required this.line,
    required this.onTap,
  });

  final Courier courier;
  final bool selected;
  final bool line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = courier.name.trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: selected ? AppColors.soft : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.inner),
            side: BorderSide(
              color: selected ? AppColors.ink : Colors.transparent,
              width: 2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 66,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    _CourierAvatar(name: name),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            courier.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppStyle.fontFamily,
                              fontSize: 17,
                              height: 22 / 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            vehicleLabel(context, courier.vehicle),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppStyle.caption.copyWith(
                              color: AppColors.ink3,
                              height: 16 / 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    courierPresenceChip(context, courier),
                    const SizedBox(width: 16),
                    GlassWindowTick(on: selected, round: true),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (line) const GlassHair(),
      ],
    );
  }
}

/// «Свободен» / «На заказе» / «Не в сети» чипом макета.
Widget courierPresenceChip(BuildContext context, Courier courier) {
  final l10n = l10nOf(context);
  if (!courier.isOnline) {
    return GlassChip(label: l10n.courierOffline);
  }
  return GlassChip(
    label: courier.isAvailable ? l10n.courierFree : l10n.courierBusy,
    kind: courier.isAvailable ? GlassChipKind.ok : GlassChipKind.wait,
  );
}

/// Whether the courier is reachable, and whether they are free — the two
/// things worth knowing before naming one.
Widget courierPresenceBadge(BuildContext context, Courier courier) {
  final l10n = l10nOf(context);
  if (!courier.isOnline) {
    return DsBadge(label: l10n.courierOffline, tone: DsTone.neutral);
  }
  return DsBadge(
    label: courier.isAvailable ? l10n.courierFree : l10n.courierBusy,
    tone: courier.isAvailable ? DsTone.success : DsTone.warning,
    showDot: true,
  );
}
