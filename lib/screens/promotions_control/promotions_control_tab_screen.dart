import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/promotion.dart';
import '../../services/auth_service.dart';
import '../../services/promotions_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import 'promotion_editor_drawer.dart';
import 'promotion_pick_entity.dart';
import '../../utils/tokens.dart';
import '../../utils/glass_layout.dart';
import '../../widgets/ds/ds.dart';
import '../../utils/style.dart';

/// Admin tab for managing the promotion catalog (`/promotions`). The backend
/// order engine auto-applies eligible promotions; here they are created,
/// edited, toggled active, and deleted.
class PromotionsControlTabScreen extends StatefulWidget {
  const PromotionsControlTabScreen({super.key, this.api, this.loadEntities});

  /// Для тестов и снимков: откуда брать акции и что можно выбрать целью.
  /// В кассе оба пусты — работает бокс.
  final PromotionsApiService? api;
  final Future<List<PickEntity>> Function()? loadEntities;

  @override
  State<PromotionsControlTabScreen> createState() =>
      _PromotionsControlTabScreenState();
}

class _PromotionsControlTabScreenState
    extends State<PromotionsControlTabScreen> {
  late final PromotionsApiService _api = widget.api ?? PromotionsApiService();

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
      final entities =
          await (widget.loadEntities?.call() ?? _loadCatalogEntities());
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
    final g = GlassLayout.of(context);
    final pad = g.screenPad;
    return Stack(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(pad, 0, pad, pad),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: GlassCard(
                  padding: const EdgeInsets.all(AppSpace.g5),
                  clip: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: _load,
                          child: _buildBody(l10n),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: pad),
              // Действия раздела — правой колонкой; главное здесь одно.
              SizedBox(
                width: g.actionTileWideWidth,
                child: GlassActionColumn(
                  children: [
                    GlassActionTile.wide(
                      label: l10n.newPromotion,
                      icon: Icons.add,
                      tone: GlassTileTone.primary,
                      onPressed: () => _openEditor(),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
              icon: Icons.wifi,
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
              // Красная «Новая акция» уже стоит справа; здесь — её тихая
              // копия под рукой.
              action: DsButton(
                label: l10n.newPromotion,
                icon: Icons.add,
                onPressed: () => _openEditor(),
              ),
            ),
          ),
        ],
      );
    }

    final narrow = GlassLayout.of(context).narrow;
    return ListView.separated(
      padding: EdgeInsets.zero,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: _promotions.length,
      separatorBuilder: (_, _) => const GlassHair(),
      itemBuilder: (_, i) {
        final promo = _promotions[i];
        final on = promo.isActive;
        final cond = promotionCondition(l10n, promo);
        // Когда действует — своей колонкой, как на макете.
        final when = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              promotionSchedule(l10n, promo),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.label.copyWith(
                color: on ? AppColors.ink2 : AppColors.ink3,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (cond != null)
              Text(
                cond,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppStyle.caption.copyWith(
                  color: AppColors.ink3,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        );
        final Widget? chip = promo.isExclusive
            ? GlassChip(label: l10n.promoExclusiveTag, kind: GlassChipKind.book)
            : (on
                  ? null
                  : GlassChip(
                      label: l10n.promoOffTag,
                      kind: GlassChipKind.soft,
                    ));
        return Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => _openEditor(promo),
            borderRadius: BorderRadius.circular(AppRadius.inner),
            child: Container(
              constraints: const BoxConstraints(minHeight: 82),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  _TypeMark(label: _typeShort(promo.type), muted: !on),
                  const SizedBox(width: AppSpace.g6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          promo.displayName,
                          style: AppStyle.body.copyWith(
                            color: on ? AppColors.ink : AppColors.ink3,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          promotionSummary(l10n, promo),
                          style: AppStyle.caption.copyWith(
                            color: AppColors.ink3,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.g6),
                  // Колонки одной ширины во всех строках, иначе расписание
                  // «прыгает» от строки к строке.
                  SizedBox(width: narrow ? 150 : 230, child: when),
                  const SizedBox(width: AppSpace.g6),
                  SizedBox(
                    width: narrow ? 92 : 104,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: chip == null
                          ? null
                          : FittedBox(fit: BoxFit.scaleDown, child: chip),
                    ),
                  ),
                  const SizedBox(width: AppSpace.g6),
                  DsSwitch(
                    value: promo.isActive,
                    semanticLabel: promo.displayName,
                    onChanged: (v) => _toggleActive(promo, v),
                  ),
                  const SizedBox(width: AppSpace.g6),
                  if (narrow)
                    GlassIconButton(
                      icon: Icons.edit_outlined,
                      tooltip: l10n.edit,
                      level: GlassLevel.strong,
                      onPressed: () => _openEditor(promo),
                    )
                  else
                    GlassPill(
                      label: l10n.edit,
                      icon: Icons.edit_outlined,
                      tone: GlassPillTone.strong,
                      blur: false,
                      onPressed: () => _openEditor(promo),
                    ),
                  const SizedBox(width: AppSpace.g6),
                  // Опасное — красный значок на светлом, не заливка.
                  GlassIconButton(
                    icon: Icons.delete_outline,
                    tooltip: l10n.delete,
                    level: GlassLevel.strong,
                    size: AppLayout.touchMin,
                    color: AppColors.tintInk,
                    onPressed: () => _delete(promo),
                  ),
                ],
              ),
            ),
          ),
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
  const _TypeMark({required this.label, this.muted = false});

  final String label;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.soft2,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Text(
        label,
        style: AppStyle.body.copyWith(
          fontSize: 16,
          color: muted ? AppColors.ink3 : AppColors.ink,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Что даёт акция и на что: «−10 % · на заказ», «Цена 65.00 m · на позиции».
/// «Выкл» и «эксклюзив» в строке списка стоят своими метками.
String promotionSummary(AppLocalizations l10n, Promotion p) {
  final buf = StringBuffer();
  switch (p.type) {
    case 'PERCENT_OFF':
      buf.write('−${_num(p.percent)} %');
      if (p.maxDiscountAmount != null) {
        buf.write(
          ' (${l10n.promoMaxTag} ${Money.format(p.maxDiscountAmount!)})',
        );
      }
      break;
    case 'FIXED_OFF':
      buf.write('−${Money.format(p.amount ?? 0)}');
      break;
    case 'FIXED_PRICE':
      buf.write(l10n.payGlassPromoPrice(Money.format(p.amount ?? 0)));
      break;
    case 'BUY_X_GET_Y':
      buf.write(l10n.promoTypeBuyGet);
      break;
  }
  buf.write(
    p.scope == 'ORDER' ? ' · ${l10n.promoOnOrder}' : ' · ${l10n.promoOnItems}',
  );
  return buf.toString();
}

/// Когда действует: «Пн–Пт · 14:00–17:00», «25.12 — 31.12», «Каждый день».
/// Дни — ISO, 1 = понедельник, как их пишет редактор.
String promotionSchedule(AppLocalizations l10n, Promotion p) {
  final names = [
    l10n.weekdayMonShort,
    l10n.weekdayTueShort,
    l10n.weekdayWedShort,
    l10n.weekdayThuShort,
    l10n.weekdayFriShort,
    l10n.weekdaySatShort,
    l10n.weekdaySunShort,
  ];
  final days = p.daysOfWeek.where((d) => d >= 1 && d <= 7).toSet().toList()
    ..sort();
  String? daysText;
  if (days.isNotEmpty && days.length < 7) {
    final run = days.last - days.first == days.length - 1;
    daysText = run && days.length > 2
        ? '${names[days.first - 1]}–${names[days.last - 1]}'
        : days.map((d) => names[d - 1]).join(', ');
  }
  String clock(int m) =>
      '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  final from = p.timeFromMinutes;
  final to = p.timeToMinutes;
  final timeText = from != null && to != null
      ? '${clock(from)}–${clock(to)}'
      : null;
  String date(DateTime d) {
    final local = d.toLocal();
    return '${local.day.toString().padLeft(2, '0')}.${local.month.toString().padLeft(2, '0')}';
  }

  final datesText = p.startsAt == null && p.endsAt == null
      ? null
      : '${p.startsAt == null ? '' : date(p.startsAt!)} — ${p.endsAt == null ? '' : date(p.endsAt!)}'
            .trim();
  final parts = [
    ?datesText,
    if (daysText != null)
      daysText
    else if (datesText == null)
      l10n.payGlassPromoEveryDay,
    ?timeText,
  ];
  return parts.join(' · ');
}

/// Условие акции под расписанием: «Заказ от 500.00 m». Нет условия — null.
String? promotionCondition(AppLocalizations l10n, Promotion p) {
  final min = p.minOrderAmount;
  if (min == null || min <= 0) return null;
  return l10n.payGlassPromoMinOrder(Money.format(min));
}

String _num(double? v) {
  if (v == null) return '0';
  return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}
