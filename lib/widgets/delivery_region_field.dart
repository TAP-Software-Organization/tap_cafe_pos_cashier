import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../models/delivery_region.dart';
import '../services/delivery_regions_service.dart';
import '../utils/colors.dart';
import '../utils/delivery_price_input.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Район доставки: выбрал — цена встала сама, и заказ повезёт курьерская
/// служба.
///
/// Пока районов нет, поле не занимает места вовсе: у ресторана, не
/// подключённого к службе, доставка выглядит как раньше.
class DeliveryRegionField extends StatefulWidget {
  const DeliveryRegionField({
    super.key,
    required this.selected,
    required this.onChanged,
    this.header,
    this.padding = const EdgeInsets.only(top: AppSpace.s2),
    this.enabled = true,
  });

  final DeliveryRegion? selected;
  final ValueChanged<DeliveryRegion?> onChanged;

  /// Подпись над полем там, где поля подписаны.
  final Widget? header;
  final EdgeInsets padding;
  final bool enabled;

  @override
  State<DeliveryRegionField> createState() => _DeliveryRegionFieldState();
}

class _DeliveryRegionFieldState extends State<DeliveryRegionField> {
  late List<DeliveryRegion> _regions = DeliveryRegionsService.instance.regions;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final regions = await DeliveryRegionsService.instance.load();
    if (mounted) setState(() => _regions = regions);
  }

  Future<void> _open() async {
    final picked = await showDsDrawer<({DeliveryRegion? region})>(
      context: context,
      builder: (_) =>
          _RegionDrawer(regions: _regions, selected: widget.selected),
    );
    if (picked != null) widget.onChanged(picked.region);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    if (_regions.isEmpty && selected == null) return const SizedBox.shrink();
    final l10n = l10nOf(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.r12),
      side: BorderSide(
        color: selected == null
            ? AppColors.borderDefault
            : AppColors.accentBrand,
      ),
    );

    return Padding(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ?widget.header,
          SizedBox(
            height: 40,
            child: Material(
              color: AppColors.backgroundSecondary,
              shape: shape,
              child: InkWell(
                key: const ValueKey('delivery-region'),
                customBorder: shape,
                onTap: widget.enabled ? _open : null,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          selected?.name ?? l10n.deliveryRegion,
                          style: AppStyle.b2Medium.copyWith(
                            color: selected == null
                                ? AppColors.textTertiary
                                : AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (selected != null) ...[
                        const SizedBox(width: 6),
                        // Цена отдельно от названия: длинное название теряет
                        // буквы, цена терять их не должна.
                        Text(
                          '${deliveryPriceText(selected.fee)} ${Money.currency}',
                          style: AppStyle.b2Semibold.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                      const Icon(
                        Icons.expand_more,
                        size: 18,
                        color: AppColors.textTertiary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RegionDrawer extends StatefulWidget {
  const _RegionDrawer({required this.regions, required this.selected});

  final List<DeliveryRegion> regions;
  final DeliveryRegion? selected;

  @override
  State<_RegionDrawer> createState() => _RegionDrawerState();
}

class _RegionDrawerState extends State<_RegionDrawer> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final query = _query.trim().toLowerCase();
    final found = [
      for (final region in widget.regions)
        if (region.name.toLowerCase().contains(query)) region,
    ];

    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.r12),
      borderSide: BorderSide(color: color),
    );

    Widget row(DeliveryRegion? region) {
      final on = region?.id == widget.selected?.id;
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s2),
        child: DsRow(
          key: ValueKey('region-${region?.id ?? 'none'}'),
          onTap: () => Navigator.of(context).pop((region: region)),
          children: [
            Icon(
              on ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 20,
              color: on ? AppColors.textBrand : AppColors.textFaint,
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    region?.name ?? l10n.deliveryRegionNone,
                    style: AppStyle.labelSm.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (region == null)
                    Text(
                      l10n.deliveryRegionNoneHint,
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                ],
              ),
            ),
            if (region != null)
              Text(
                Money.format(region.fee),
                style: AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
              ),
          ],
        ),
      );
    }

    return DsDrawerSheet(
      title: l10n.deliveryRegion,
      subtitle: l10n.deliveryRegionHint,
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('region-search'),
            onChanged: (v) => setState(() => _query = v),
            style: AppStyle.b2Medium.copyWith(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: l10n.deliveryRegionSearch,
              hintStyle: AppStyle.b2Medium.copyWith(
                color: AppColors.textTertiary,
              ),
              prefixIcon: const Icon(
                Icons.search,
                size: 20,
                color: AppColors.textTertiary,
              ),
              isDense: true,
              filled: true,
              fillColor: AppColors.backgroundSecondary,
              enabledBorder: border(AppColors.borderDefault),
              focusedBorder: border(AppColors.accentBrand),
            ),
          ),
          const SizedBox(height: AppSpace.s3),
          if (query.isEmpty) row(null),
          for (final region in found) row(region),
          if (found.isEmpty)
            Text(
              l10n.deliveryRegionNotFound,
              style: AppStyle.paraSm.copyWith(color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }
}
