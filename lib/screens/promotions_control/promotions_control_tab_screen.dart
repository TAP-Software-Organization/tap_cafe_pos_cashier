import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/promotion.dart';
import '../../services/auth_service.dart';
import '../../services/promotions_api_service.dart';
import '../../utils/colors.dart';
import 'promotion_editor_drawer.dart';
import 'promotion_pick_entity.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../utils/style.dart';

/// Admin tab for managing the promotion catalog (`/promotions`). The backend
/// order engine auto-applies eligible promotions; here they are created,
/// edited, toggled active, and deleted.
class PromotionsControlTabScreen extends StatefulWidget {
  const PromotionsControlTabScreen({super.key});

  @override
  State<PromotionsControlTabScreen> createState() =>
      _PromotionsControlTabScreenState();
}

class _PromotionsControlTabScreenState
    extends State<PromotionsControlTabScreen> {
  final PromotionsApiService _api = PromotionsApiService();

  List<Promotion> _promotions = const [];
  List<PickEntity> _entities = const [];
  bool _loading = true;
  String? _error;

  /// Editor drawer state. It renders inside this tab's own [Stack] rather than
  /// on a dialog route, so the list stays visible behind it. [_editorMounted]
  /// outlives [_editorOpen] so the panel can finish sliding out before it is
  /// torn down.
  bool _editorOpen = false;
  bool _editorMounted = false;
  Promotion? _editing;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final promotions = await _api.list();
      final entities = await _loadCatalogEntities();
      if (!mounted) return;
      setState(() {
        _promotions = promotions;
        _entities = entities;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  /// Categories, dishes, and combos the admin can target, pulled from the
  /// public catalog (no extra endpoint needed).
  Future<List<PickEntity>> _loadCatalogEntities() async {
    final response = await AuthService.instance.authenticatedDio.get(
      '/public/menu/catalog',
    );
    final data = response.data;
    final result = <PickEntity>[];
    final categories =
        (data is Map ? data['categories'] : data) as List? ?? const [];
    for (final c in categories) {
      final cat = c as Map<String, dynamic>;
      final catName = (cat['nameEn'] ?? cat['name'] ?? '—').toString();
      result.add(
        PickEntity(
          id: cat['id'] as String,
          name: catName,
          kind: PickKind.category,
        ),
      );
      for (final d in (cat['dishes'] as List? ?? const [])) {
        final dish = d as Map<String, dynamic>;
        result.add(
          PickEntity(
            id: dish['id'] as String,
            name: (dish['nameEn'] ?? dish['name'] ?? '—').toString(),
            kind: PickKind.dish,
          ),
        );
      }
      for (final cb in (cat['combos'] as List? ?? const [])) {
        final combo = cb as Map<String, dynamic>;
        result.add(
          PickEntity(
            id: combo['id'] as String,
            name: (combo['nameEn'] ?? combo['name'] ?? '—').toString(),
            kind: PickKind.combo,
          ),
        );
      }
    }
    // De-duplicate by id (a dish can sit in several categories).
    final seen = <String>{};
    return result.where((e) => seen.add(e.id)).toList();
  }

  void _openEditor([Promotion? existing]) {
    setState(() {
      _editing = existing;
      _editorMounted = true;
    });
    // Mount at the off-screen offset first, flip on the next frame — otherwise
    // AnimatedSlide has nothing to animate from and the panel just appears.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _editorOpen = true);
    });
  }

  void _closeEditor(bool saved) {
    setState(() => _editorOpen = false);
    if (saved) _load();
  }

  /// Fired when the slide-out finishes. Guarded because the admin may have
  /// re-opened the editor while it was still animating away.
  void _onEditorSlideEnd() {
    if (_editorOpen || !_editorMounted) return;
    setState(() {
      _editorMounted = false;
      _editing = null;
    });
  }

  Future<void> _delete(Promotion p) async {
    final l10n = l10nOfRead(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.delete),
        content: Text(l10n.deletePromotionConfirm(p.displayName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _api.delete(p.id);
      _load();
    } catch (e) {
      _snack(e.toString());
    }
  }

  Future<void> _toggleActive(Promotion p, bool value) async {
    try {
      await _api.setActive(p.id, value);
      _load();
    } catch (e) {
      _snack(e.toString());
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return Stack(
      children: [
        Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s6,
                AppSpace.s4,
                AppSpace.s6,
                0,
              ),
              child: Row(
                children: [
                  Text(
                    l10n.promotions,
                    style: AppStyle.labelMd.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpace.s2),
                  DsPill(label: '${_promotions.length}', tone: DsTone.neutral),
                  const Spacer(),
                  DsButton.primary(
                    label: l10n.newPromotion,
                    icon: Icons.add,
                    onPressed: () => _openEditor(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: _buildBody(l10n),
              ),
            ),
          ],
        ),
        // Scrim + editor drawer, both in this tab's tree — no overlay route.
        // Positioned.fill, because a bare Container in a Stack is given loose
        // constraints and would collapse to nothing.
        if (_editorMounted)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !_editorOpen,
              child: AnimatedOpacity(
                opacity: _editorOpen ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: GestureDetector(
                  onTap: () => _closeEditor(false),
                  child: Container(color: AppColors.black.withAlpha(50)),
                ),
              ),
            ),
          ),
        if (_editorMounted)
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            child: AnimatedSlide(
              offset: _editorOpen ? Offset.zero : const Offset(1, 0),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              onEnd: _onEditorSlideEnd,
              child: PromotionEditorDrawer(
                // A fresh key per opened promotion resets the form state
                // instead of leaking the previous promotion's values.
                key: ValueKey(_editing?.id ?? '__new__'),
                api: _api,
                entities: _entities,
                existing: _editing,
                onClose: _closeEditor,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 320,
            child: DsEmptyState(
              icon: Icons.cloud_off_outlined,
              title: '$_error',
              action: DsButton(label: l10n.retry, onPressed: _load),
            ),
          ),
        ],
      );
    }
    if (_promotions.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 320,
            child: DsEmptyState(
              icon: Icons.sell_outlined,
              title: l10n.noPromotions,
              action: DsButton.primary(
                label: l10n.newPromotion,
                icon: Icons.add,
                onPressed: () => _openEditor(),
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpace.s6),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: _promotions.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s2),
      itemBuilder: (_, i) {
        final promo = _promotions[i];
        return DsRow(
          onTap: () => _openEditor(promo),
          children: [
            _TypeMark(type: promo.type, label: _typeShort(promo.type)),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    promo.displayName,
                    style: AppStyle.labelSm.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    promotionSummary(l10n, promo),
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            DsBadge(
              label: promo.scope == 'ORDER'
                  ? l10n.promoOnOrder
                  : l10n.promoOnItems,
              tone: promo.scope == 'ORDER' ? DsTone.info : DsTone.neutral,
            ),
            const SizedBox(width: AppSpace.s3),
            DsSwitch(
              value: promo.isActive,
              semanticLabel: promo.displayName,
              onChanged: (v) => _toggleActive(promo, v),
            ),
            const SizedBox(width: AppSpace.s2),
            DsIconButton(
              icon: Icons.edit_outlined,
              tooltip: l10n.edit,
              onPressed: () => _openEditor(promo),
            ),
            DsIconButton(
              icon: Icons.delete_outline,
              tooltip: l10n.delete,
              color: AppColors.textError,
              onPressed: () => _delete(promo),
            ),
          ],
        );
      },
    );
  }

  String _typeShort(String type) {
    switch (type) {
      case 'PERCENT_OFF':
        return '%';
      case 'FIXED_OFF':
        return '−';
      case 'FIXED_PRICE':
        return '=';
      case 'BUY_X_GET_Y':
        return 'XY';
      default:
        return '?';
    }
  }
}

/// The short mark that stands in for a promotion type in a list.
class _TypeMark extends StatelessWidget {
  const _TypeMark({required this.type, required this.label});

  final String type;
  final String label;

  DsTone get _tone => switch (type) {
    'PERCENT_OFF' => DsTone.brand,
    'FIXED_OFF' => DsTone.warning,
    'FIXED_PRICE' => DsTone.info,
    'BUY_X_GET_Y' => DsTone.feature,
    _ => DsTone.neutral,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _tone.fill,
        borderRadius: BorderRadius.circular(AppRadius.r10),
      ),
      child: Text(
        label,
        style: AppStyle.labelSm.copyWith(color: _tone.foreground),
      ),
    );
  }
}

String promotionSummary(AppLocalizations l10n, Promotion p) {
  final buf = StringBuffer();
  switch (p.type) {
    case 'PERCENT_OFF':
      buf.write('−${_num(p.percent)}%');
      if (p.maxDiscountAmount != null) {
        buf.write(' (${l10n.promoMaxTag} ${_num(p.maxDiscountAmount)})');
      }
      break;
    case 'FIXED_OFF':
      buf.write('−${_num(p.amount)}');
      break;
    case 'FIXED_PRICE':
      buf.write(_num(p.amount));
      break;
    case 'BUY_X_GET_Y':
      buf.write(l10n.promoTypeBuyGet);
      break;
  }
  buf.write(
    p.scope == 'ORDER' ? ' • ${l10n.promoOnOrder}' : ' • ${l10n.promoOnItems}',
  );
  if (!p.isActive) buf.write(' • ${l10n.promoOffTag}');
  if (p.isExclusive) buf.write(' • ${l10n.promoExclusiveTag}');
  return buf.toString();
}

String _num(double? v) {
  if (v == null) return '0';
  return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}
