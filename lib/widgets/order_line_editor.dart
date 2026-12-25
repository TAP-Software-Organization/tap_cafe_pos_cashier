import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/pos_order.dart';
import '../providers/providers.dart';
import '../utils/colors.dart';
import '../utils/menu_id_registry.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import '../models/menu_combo.dart';
import '../providers/language_provider.dart';

/// Changes one line of an order that is already with the kitchen.
///
/// Only a cashier reaches this — the server refuses a waiter past acceptance —
/// and only downwards on quantity: asking for more portions is a new line, so
/// the kitchen gets a ticket for the difference instead of a rewritten one it
/// cannot reconcile against what is already made.
class OrderLineEditor extends StatefulWidget {
  const OrderLineEditor({super.key, required this.orderId, required this.item});

  final String orderId;
  final PosOrderItem item;

  @override
  State<OrderLineEditor> createState() => _OrderLineEditorState();
}

class _OrderLineEditorState extends State<OrderLineEditor> {
  late int _quantity;
  late Set<String> _extraIds;

  /// What the guest asked for about this dish in particular — "no onions",
  /// "well done". It prints on the kitchen ticket and shows on the kitchen
  /// screen, so it is worth typing where the dish is being changed anyway.
  late final TextEditingController _note;

  /// Catalog slot id -> the dish ids picked for it, one entry per portion the
  /// slot takes. A list, not a set: a slot of two may hold the same dish
  /// twice.
  late Map<String, List<String>> _slotPicks;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _quantity = widget.item.quantity;
    // The catalog id, not the order line's own row id. Matching on the row id
    // left every box unchecked and made Save send ids the server had never
    // heard of — "one or more extras are not offered on this dish".
    _extraIds = widget.item.extras
        .map((e) => e.extraId)
        .whereType<String>()
        .toSet();
    _note = TextEditingController(text: widget.item.note ?? '');
    _slotPicks = {
      for (final slot in widget.item.comboSlots)
        if (slot.comboSlotId != null)
          slot.comboSlotId!: [
            for (final option in slot.options)
              if (option.dishId != null)
                // `pick` is how many portions of this dish the slot holds.
                ...List.filled(option.pick, option.dishId!),
          ],
    };
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// The combo as the catalog defines it — where the slots, their sizes and
  /// the dishes they offer come from.
  MenuCombo? get _combo {
    final comboId = widget.item.comboId;
    if (comboId == null) return null;
    return MenuIdRegistry.instance.combosById[comboId];
  }

  /// What the dish offers, from the catalog the menu tab already loaded.
  List<MenuExtraOption> get _available {
    final dishId = widget.item.dishId;
    if (dishId == null) return const [];
    return MenuIdRegistry.instance
        .extrasForDish(dishId)
        .where((extra) => extra.isActive)
        .map(
          (extra) => MenuExtraOption(
            extra.id,
            MenuIdRegistry.instance.extraDisplayName(
              extra.id,
              LanguageProvider.instance.lang,
            ),
            extra.priceDelta,
          ),
        )
        .toList();
  }

  bool get _changed =>
      _quantity != widget.item.quantity ||
      _note.text.trim() != (widget.item.note ?? '').trim() ||
      !_setEquals(
        _extraIds,
        widget.item.extras.map((e) => e.extraId).whereType<String>().toSet(),
      ) ||
      _slotsChanged;

  bool get _slotsChanged {
    for (final slot in widget.item.comboSlots) {
      final id = slot.comboSlotId;
      if (id == null) continue;
      final was = [
        for (final option in slot.options)
          if (option.dishId != null)
            ...List.filled(option.pick, option.dishId!),
      ]..sort();
      final now = [...?_slotPicks[id]]..sort();
      if (was.length != now.length) return true;
      for (var i = 0; i < was.length; i++) {
        if (was[i] != now[i]) return true;
      }
    }
    return false;
  }

  /// Every slot has to be filled to the size the combo says, or the server
  /// rejects the whole selection.
  bool get _slotsComplete {
    final combo = _combo;
    if (combo == null) return true;
    for (final slot in combo.slots) {
      if ((_slotPicks[slot.id]?.length ?? 0) != slot.quantity) return false;
    }
    return true;
  }

  static bool _setEquals(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final provider = context.read<OrderProvider>();

    setState(() => _saving = true);
    try {
      await provider.updateItem(
        orderId: widget.orderId,
        itemId: widget.item.id,
        quantity: _quantity == widget.item.quantity ? null : _quantity,
        // Trimmed, and sent as an empty string when the cashier cleared it —
        // that is what takes the note off the line.
        note: _note.text.trim() == (widget.item.note ?? '').trim()
            ? null
            : _note.text.trim(),
        // Sent whole, not as a delta: the server replaces the set, so leaving
        // one out is how an extra gets removed.
        extraIds: _available.isEmpty ? null : _extraIds.toList(),
        comboSlotSelections: _slotsChanged
            ? [
                for (final entry in _slotPicks.entries)
                  {
                    'comboSlotId': entry.key,
                    'picks': [
                      for (final dishId in entry.value) {'dishId': dishId},
                    ],
                  },
              ]
            : null,
      );
      navigator.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  List<Widget> _buildSlots(BuildContext context) {
    final l10n = l10nOf(context);
    final combo = _combo;

    // The combo is not in the catalog this device loaded — an old line, or a
    // combo since deleted. Say so rather than showing an empty picker that
    // would silently send nothing.
    if (combo == null) {
      return [
        const SizedBox(height: AppSpace.s5),
        Text(
          l10n.comboNotInCatalog,
          style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
        ),
      ];
    }

    final lang = LanguageProvider.instance.lang;

    return [
      for (final slot in combo.slots) ...[
        const SizedBox(height: AppSpace.s5),
        Row(
          children: [
            Expanded(
              child: Text(
                slot.nameForLang(lang),
                style: AppStyle.labelXs.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            DsPill(
              label: '${_slotPicks[slot.id]?.length ?? 0} / ${slot.quantity}',
              tone: (_slotPicks[slot.id]?.length ?? 0) == slot.quantity
                  ? DsTone.success
                  : DsTone.warning,
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final option in slot.options)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s2),
            child: _SlotOptionRow(
              label: option.displayName(lang),
              priceDelta: option.priceDelta,
              count: (_slotPicks[slot.id] ?? const [])
                  .where((id) => id == option.dishId)
                  .length,
              // A slot of one behaves like a radio: picking another dish
              // replaces what was there instead of refusing the tap.
              canAdd:
                  (_slotPicks[slot.id]?.length ?? 0) < slot.quantity ||
                  slot.quantity == 1,
              onAdd: () => setState(() {
                final picks = _slotPicks.putIfAbsent(slot.id, () => []);
                if (slot.quantity == 1) {
                  picks
                    ..clear()
                    ..add(option.dishId);
                } else if (picks.length < slot.quantity) {
                  picks.add(option.dishId);
                }
              }),
              onRemove: () => setState(() {
                _slotPicks[slot.id]?.remove(option.dishId);
              }),
            ),
          ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final available = _available;

    return DsDrawerSheet(
      title: widget.item.nameForLang(LanguageProvider.instance.lang),
      subtitle: l10n.editLineSubtitle,
      footer: Row(
        children: [
          Expanded(
            child: DsButton(
              label: l10n.cancel,
              expand: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: DsButton.primary(
              label: l10n.save,
              expand: true,
              busy: _saving,
              onPressed: _changed && _slotsComplete ? _save : null,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.quantity,
            style: AppStyle.labelXs.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              DsIconButton(
                icon: Icons.remove,
                onPressed: _quantity > 1
                    ? () => setState(() => _quantity--)
                    : null,
              ),
              SizedBox(
                width: 56,
                child: Text(
                  '$_quantity',
                  textAlign: TextAlign.center,
                  style: AppStyle.h4Semibold.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              // Deliberately capped at what the kitchen already has. More
              // portions are a new line, added from the menu.
              DsIconButton(
                icon: Icons.add,
                onPressed: _quantity < widget.item.quantity
                    ? () => setState(() => _quantity++)
                    : null,
              ),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Text(
                  l10n.morePortionsAsNewLine,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s5),
          Text(
            l10n.dishNote,
            style: AppStyle.labelXs.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _note,
            maxLength: 250,
            textCapitalization: TextCapitalization.sentences,
            style: AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: l10n.dishNoteHint,
              hintStyle: AppStyle.paraSm.copyWith(color: AppColors.textFaint),
              counterText: '',
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (available.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s5),
            Text(
              l10n.extras,
              style: AppStyle.labelXs.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 6),
            for (final extra in available)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s2),
                child: DsRow(
                  minHeight: 52,
                  onTap: () => setState(() {
                    if (!_extraIds.remove(extra.id)) _extraIds.add(extra.id);
                  }),
                  children: [
                    GlassGlyph.of(
                      _extraIds.contains(extra.id)
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      size: 20,
                      color: _extraIds.contains(extra.id)
                          ? AppColors.textBrand
                          : AppColors.textFaint,
                    ),
                    const SizedBox(width: AppSpace.s3),
                    Expanded(
                      child: Text(
                        extra.name,
                        style: AppStyle.labelSm.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      Money.addition(extra.price),
                      style: AppStyle.paraSm.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (widget.item.isCombo) ..._buildSlots(context),
        ],
      ),
    );
  }
}

/// One dish a combo slot offers, with how many portions of it are picked.
class _SlotOptionRow extends StatelessWidget {
  const _SlotOptionRow({
    required this.label,
    required this.priceDelta,
    required this.count,
    required this.canAdd,
    required this.onAdd,
    required this.onRemove,
  });

  final String label;
  final double priceDelta;
  final int count;
  final bool canAdd;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return DsRow(
      minHeight: 52,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppStyle.labelSm.copyWith(
              color: count > 0
                  ? AppColors.textPrimary
                  : AppColors.textSecondary,
            ),
          ),
        ),
        if (priceDelta > 0) ...[
          Text(
            Money.addition(priceDelta),
            style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(width: AppSpace.s3),
        ],
        DsIconButton(
          icon: Icons.remove,
          size: 36,
          iconSize: 18,
          onPressed: count > 0 ? onRemove : null,
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$count',
            textAlign: TextAlign.center,
            style: AppStyle.labelSm.copyWith(
              color: count > 0 ? AppColors.textPrimary : AppColors.textFaint,
            ),
          ),
        ),
        DsIconButton(
          icon: Icons.add,
          size: 36,
          iconSize: 18,
          onPressed: canAdd ? onAdd : null,
        ),
      ],
    );
  }
}

/// One extra a dish offers, flattened out of the catalog model.
class MenuExtraOption {
  const MenuExtraOption(this.id, this.name, this.price);

  final String id;
  final String name;
  final double price;
}

/// Opens the editor for one line.
Future<void> showOrderLineEditor(
  BuildContext context, {
  required String orderId,
  required PosOrderItem item,
}) {
  return showDsDrawer<void>(
    context: context,
    builder: (_) => OrderLineEditor(orderId: orderId, item: item),
  );
}
