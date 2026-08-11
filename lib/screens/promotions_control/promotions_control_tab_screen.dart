import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/promotion.dart';
import '../../services/auth_service.dart';
import '../../services/promotions_api_service.dart';
import 'promotion_editor.dart';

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
    final response =
        await AuthService.instance.authenticatedDio.get('/public/menu/catalog');
    final data = response.data;
    final result = <PickEntity>[];
    final categories = (data is Map ? data['categories'] : data) as List? ?? const [];
    for (final c in categories) {
      final cat = c as Map<String, dynamic>;
      final catName = (cat['nameEn'] ?? cat['name'] ?? '—').toString();
      result.add(PickEntity(id: cat['id'] as String, name: catName, kind: PickKind.category));
      for (final d in (cat['dishes'] as List? ?? const [])) {
        final dish = d as Map<String, dynamic>;
        result.add(PickEntity(
          id: dish['id'] as String,
          name: (dish['nameEn'] ?? dish['name'] ?? '—').toString(),
          kind: PickKind.dish,
        ));
      }
      for (final cb in (cat['combos'] as List? ?? const [])) {
        final combo = cb as Map<String, dynamic>;
        result.add(PickEntity(
          id: combo['id'] as String,
          name: (combo['nameEn'] ?? combo['name'] ?? '—').toString(),
          kind: PickKind.combo,
        ));
      }
    }
    // De-duplicate by id (a dish can sit in several categories).
    final seen = <String>{};
    return result.where((e) => seen.add(e.id)).toList();
  }

  Future<void> _openEditor([Promotion? existing]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 760),
          child: PromotionEditor(
            api: _api,
            entities: _entities,
            existing: existing,
          ),
        ),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _delete(Promotion p) async {
    final l10n = l10nOfRead(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.delete),
        content: Text(l10n.deletePromotionConfirm(p.displayName)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.delete)),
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: Text(l10n.newPromotion),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _buildBody(l10n),
      ),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          Center(child: Text('$_error', textAlign: TextAlign.center)),
          const SizedBox(height: 16),
          Center(child: FilledButton(onPressed: _load, child: Text(l10n.retry))),
        ],
      );
    }
    if (_promotions.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 160),
          Center(child: Text(l10n.noPromotions)),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _promotions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final p = _promotions[i];
        return Card(
          child: ListTile(
            title: Text(p.displayName,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(promotionSummary(l10n, p)),
            leading: CircleAvatar(child: Text(_typeShort(p.type))),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Switch(value: p.isActive, onChanged: (v) => _toggleActive(p, v)),
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _openEditor(p),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(p),
                ),
              ],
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
  buf.write(p.scope == 'ORDER' ? ' • ${l10n.promoOnOrder}' : ' • ${l10n.promoOnItems}');
  if (!p.isActive) buf.write(' • ${l10n.promoOffTag}');
  if (p.isExclusive) buf.write(' • ${l10n.promoExclusiveTag}');
  return buf.toString();
}

String _num(double? v) {
  if (v == null) return '0';
  return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}
