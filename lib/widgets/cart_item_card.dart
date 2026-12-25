import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/cart_item.dart';
import 'package:tap_console/models/modificator.dart';
import 'package:tap_console/models/product.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/config/api_config.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/utils/tokens.dart';
import 'package:tap_console/widgets/buttons.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../l10n/app_l10n.dart';
import '../utils/money.dart';
import 'dish_photo_placeholder.dart';
import 'glass_order_parts.dart';
import '../utils/photo_decode.dart';

/// One line of the basket: a single 64px row.
///
/// It used to be a 100px card with the dish photo at 100×100 and its own
/// stepper below the price — three lines of chrome for one dish, and a basket
/// of five filled the rail twice over. What is left is what the guest checks:
/// which dish, what it comes to, and how many. Everything they chose hangs
/// underneath as chips, so nothing has to be opened to be verified.
///
/// [isSmall] is the collapsed rail — there the line is only a thumbnail.
///
/// The console's copy carries one thing the tablet's does not: with
/// [onRemoveModificator] the extras become removable. A guest correcting a
/// basket can simply take the line off and add it again; a cashier editing an
/// order the kitchen already has cannot, so one extra has to come off on its
/// own.
class CartItemCard extends StatelessWidget {
  final CartItem item;
  final bool isSmall;
  final VoidCallback? onRemove;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  /// Takes one extra off the line. Null in the basket, where taking the whole
  /// line off and adding it again is the simpler move.
  final void Function(int modificatorId)? onRemoveModificator;

  const CartItemCard({
    super.key,
    required this.item,
    required this.isSmall,
    this.onRemove,
    this.onDecrement,
    this.onIncrement,
    this.onRemoveModificator,
    this.glass = false,
  });

  /// Строка чека «Стекла»: без снимка, имя и сумма слева, «− n +» справа.
  /// Действия те же, что у обычной строки.
  final bool glass;

  bool get _isCombo => item.comboSlotSelections.isNotEmpty;

  /// What was picked, as text: a plain dish lists its extras, a combo lists
  /// the dishes in it and whatever was added to each.
  ///
  /// The id rides along so an extra can be taken off on its own; a combo's
  /// contents have none, because a combo comes apart at the sheet, not here.
  List<({String label, int? modificatorId})> _chips(String lang) {
    final ids = MenuIdRegistry.instance;

    if (_isCombo) {
      return [
        for (final slot in item.comboSlotSelections)
          (
            label: slot.extraIds.isEmpty
                ? ids.dishDisplayName(slot.dishId, lang)
                : '${ids.dishDisplayName(slot.dishId, lang)} + '
                      '${slot.extraIds.map((id) => ids.extraDisplayName(id, lang)).join(', ')}',
            modificatorId: null,
          ),
      ];
    }

    final portion = item.variantNameForLang(lang);
    return [
      // The size comes first and carries no id: it is what the dish *is*, not
      // something added to it, so it cannot be taken off on its own.
      if (portion != null) (label: portion, modificatorId: null),
      for (final mod in item.product.getSelectedModificators(
        item.modificatorIds,
      ))
        (
          label: '${mod.getNameForLang(lang)} ${Money.addition(mod.price)}',
          modificatorId: mod.id,
        ),
    ];
  }

  void _decrement(BuildContext context) {
    final onDec = onDecrement;
    if (onDec != null) {
      onDec();
      return;
    }
    context.read<CartBloc>().add(
      CartDecrementProduct(
        item.product.id,
        modificatorIds: item.modificatorIds,
        comboSlotSelections: item.comboSlotSelections,
        variantId: item.variantId,
      ),
    );
  }

  void _remove(BuildContext context) {
    final onRem = onRemove;
    if (onRem != null) {
      onRem();
      return;
    }
    context.read<CartBloc>().add(
      CartRemoveProduct(
        item.product.id,
        modificatorIds: item.modificatorIds,
        comboSlotSelections: item.comboSlotSelections,
        variantId: item.variantId,
      ),
    );
  }

  void _increment(BuildContext context) {
    final onInc = onIncrement;
    if (onInc != null) {
      onInc();
      return;
    }
    // Той же строке, что «−» и удаление: без добавок и слотов корзина
    // берёт первую строку этого блюда, и «+» на втором комбо набора
    // прибавлял к первому.
    context.read<CartBloc>().add(
      CartIncrementProduct(
        item.product.id,
        modificatorIds: item.modificatorIds,
        comboSlotSelections: item.comboSlotSelections,
        variantId: item.variantId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.instance.lang;

    if (isSmall) return _CollapsedThumb(item: item, isCombo: _isCombo);

    final l10n = l10nOf(context);
    final chips = _chips(lang);

    if (glass) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 0, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.product.getNameForLang(lang),
                        style: AppStyle.body.copyWith(color: AppColors.ink),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        [
                          Money.format(item.lineTotal),
                          if (item.quantity > 1) l10n.items(item.quantity),
                          if (_isCombo)
                            l10n.dishesCount(item.comboSlotSelections.length),
                        ].join(' · '),
                        style: AppStyle.caption.copyWith(color: AppColors.ink3),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.g3),
                GlassQtyStepper(
                  quantity: item.quantity,
                  // У последней порции «−» снимает строку.
                  onDown: item.quantity == 1
                      ? () => _remove(context)
                      : () => _decrement(context),
                  onUp: () => _increment(context),
                ),
              ],
            ),
            if (chips.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final chip in chips)
                      _Chip(
                        label: chip.label,
                        onRemove:
                            chip.modificatorId != null &&
                                onRemoveModificator != null
                            ? () => onRemoveModificator!(chip.modificatorId!)
                            : null,
                      ),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.backgroundSecondary)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 64,
            child: Row(
              children: [
                const SizedBox(width: 20),
                _Thumb(url: item.product.imageUrl, size: 44, radius: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.product.getNameForLang(lang),
                        style: AppStyle.b2Semibold.copyWith(
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        [
                          Money.format(item.lineTotal),
                          if (item.quantity > 1) l10n.items(item.quantity),
                          if (_isCombo)
                            l10n.dishesCount(item.comboSlotSelections.length),
                        ].join(' · '),
                        style: AppStyle.b3Medium.copyWith(
                          color: AppColors.textTertiary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _Stepper(
                  quantity: item.quantity,
                  // At one left there is nothing to step down to — the button
                  // takes the line off instead of going nowhere.
                  onDown: item.quantity == 1
                      ? () => _remove(context)
                      : () => _decrement(context),
                  onUp: () => _increment(context),
                ),
                const SizedBox(width: 20),
              ],
            ),
          ),
          if (chips.isNotEmpty)
            Padding(
              // Lined up under the name, past the thumbnail, so they read as
              // belonging to the dish above rather than to the list.
              padding: const EdgeInsets.fromLTRB(76, 0, 20, 10),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final chip in chips)
                    _Chip(
                      label: chip.label,
                      onRemove:
                          chip.modificatorId != null &&
                              onRemoveModificator != null
                          ? () => onRemoveModificator!(chip.modificatorId!)
                          : null,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// One extra, with a way off it when the caller offers one.
class _Chip extends StatelessWidget {
  const _Chip({required this.label, this.onRemove});

  final String label;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(8, 3, onRemove == null ? 8 : 4, 3),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: BorderRadius.circular(AppRadius.r6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppStyle.b3Medium.copyWith(color: AppColors.textSecondary),
          ),
          if (onRemove != null) ...[
            const SizedBox(width: 2),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onRemove,
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(
                  Icons.close,
                  size: 12,
                  color: AppColors.textTertiary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The line in the collapsed rail: a thumbnail, how many, and whether it is a
/// combo — enough to see the basket is not empty and roughly what is in it.
class _CollapsedThumb extends StatelessWidget {
  const _CollapsedThumb({required this.item, required this.isCombo});

  final CartItem item;
  final bool isCombo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        height: 64,
        width: 64,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            _Thumb(url: item.product.imageUrl, size: 64, radius: 16),
            if (isCombo)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  color: AppColors.black.withValues(alpha: 0.55),
                  child: Text(
                    l10nOf(context).comboLabel,
                    textAlign: TextAlign.center,
                    style: AppStyle.b4Semibold.copyWith(
                      color: AppColors.white,
                      fontSize: 10,
                      height: 12 / 10,
                    ),
                  ),
                ),
              ),
            if (item.quantity > 1)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  height: 22,
                  constraints: const BoxConstraints(minWidth: 22),
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    color: AppColors.accentBrand,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    // A ring in the rail's own white, so the badge reads as
                    // lifted off the thumbnail rather than printed on it.
                    border: Border.all(color: AppColors.white, width: 2),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      '${item.quantity}',
                      style: AppStyle.b4Semibold.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.url, required this.size, required this.radius});

  final String? url;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final has = url != null && url!.isNotEmpty;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: size,
        width: size,
        child: has
            ? CachedNetworkImage(
                imageUrl: '${ApiConfig.baseUrl}$url',
                memCacheWidth: photoDecodeWidth(context, size),
                fit: BoxFit.cover,
                placeholder: (_, _) => _ThumbFallback(size: size),
                errorWidget: (_, _, _) => _ThumbFallback(size: size),
              )
            : _ThumbFallback(size: size),
      ),
    );
  }
}

class _ThumbFallback extends StatelessWidget {
  const _ThumbFallback({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) =>
      DishPhotoPlaceholder(markSize: size * 0.42);
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.quantity,
    required this.onDown,
    required this.onUp,
  });

  final int quantity;
  final VoidCallback onDown;
  final VoidCallback onUp;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.backgroundDefault,
        borderRadius: BorderRadius.circular(AppRadius.r10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(icon: Icons.remove, onTap: onDown),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                '$quantity',
                textAlign: TextAlign.center,
                style: AppStyle.b3Semibold.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          _StepButton(icon: Icons.add, onTap: onUp),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressable(
    onPressed: onTap,
    borderRadius: BorderRadius.circular(AppRadius.r8),
    child: Container(
      height: 28,
      width: 30,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.r8),
      ),
      child: Icon(icon, size: 14, color: AppColors.textPrimary),
    ),
  );
}
