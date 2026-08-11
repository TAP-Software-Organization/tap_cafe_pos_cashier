import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/promotion.dart';
import '../../services/promotions_api_service.dart';

enum PickKind { category, dish, combo }

class PickEntity {
  const PickEntity({required this.id, required this.name, required this.kind});
  final String id;
  final String name;
  final PickKind kind;

  String get label {
    switch (kind) {
      case PickKind.category:
        return 'Категория: $name';
      case PickKind.dish:
        return 'Блюдо: $name';
      case PickKind.combo:
        return 'Комбо: $name';
    }
  }
}

const _types = ['PERCENT_OFF', 'FIXED_OFF', 'FIXED_PRICE', 'BUY_X_GET_Y'];
const _typeLabels = {
  'PERCENT_OFF': 'Процент (−%)',
  'FIXED_OFF': 'Фикс. скидка (−сумма)',
  'FIXED_PRICE': 'Фикс. цена позиции',
  'BUY_X_GET_Y': 'Купи X — получи Y',
};
const _weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

class _TargetDraft {
  _TargetDraft({this.role = 'APPLIES', this.entity, this.quantity = 1, this.discountPercent});
  String role;
  PickEntity? entity;
  int quantity;
  double? discountPercent;
}

class PromotionEditor extends StatefulWidget {
  const PromotionEditor({
    super.key,
    required this.api,
    required this.entities,
    this.existing,
  });

  final PromotionsApiService api;
  final List<PickEntity> entities;
  final Promotion? existing;

  @override
  State<PromotionEditor> createState() => _PromotionEditorState();
}

class _PromotionEditorState extends State<PromotionEditor> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameEn;
  late final TextEditingController _nameRu;
  late final TextEditingController _nameTm;
  late final TextEditingController _percent;
  late final TextEditingController _amount;
  late final TextEditingController _maxDiscount;
  late final TextEditingController _maxRewardSets;
  late final TextEditingController _minOrder;
  late final TextEditingController _maxUses;
  late final TextEditingController _priority;

  String _type = 'PERCENT_OFF';
  String _scope = 'ITEMS';
  bool _isExclusive = false;
  bool _isActive = true;
  final Set<int> _days = {};
  int? _timeFrom;
  int? _timeTo;
  final List<_TargetDraft> _targets = [];

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _nameEn = TextEditingController(text: p?.nameEn ?? '');
    _nameRu = TextEditingController(text: p?.nameRu ?? '');
    _nameTm = TextEditingController(text: p?.nameTm ?? '');
    _percent = TextEditingController(text: p?.percent?.toString() ?? '');
    _amount = TextEditingController(text: p?.amount?.toString() ?? '');
    _maxDiscount = TextEditingController(text: p?.maxDiscountAmount?.toString() ?? '');
    _maxRewardSets = TextEditingController(text: p?.maxRewardSets?.toString() ?? '');
    _minOrder = TextEditingController(text: p?.minOrderAmount?.toString() ?? '');
    _maxUses = TextEditingController(text: p?.maxUses?.toString() ?? '');
    _priority = TextEditingController(text: (p?.priority ?? 0).toString());
    if (p != null) {
      _type = p.type;
      _scope = p.scope;
      _isExclusive = p.isExclusive;
      _isActive = p.isActive;
      _days.addAll(p.daysOfWeek);
      _timeFrom = p.timeFromMinutes;
      _timeTo = p.timeToMinutes;
      for (final t in p.targets) {
        _targets.add(_TargetDraft(
          role: t.role,
          entity: _findEntity(t),
          quantity: t.quantity,
          discountPercent: t.discountPercent,
        ));
      }
    }
  }

  PickEntity? _findEntity(PromotionTarget t) {
    final id = t.dishId ?? t.categoryId ?? t.comboId;
    for (final e in widget.entities) {
      if (e.id == id) return e;
    }
    return null;
  }

  @override
  void dispose() {
    for (final c in [
      _nameEn, _nameRu, _nameTm, _percent, _amount, _maxDiscount,
      _maxRewardSets, _minOrder, _maxUses, _priority,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _isBxgy => _type == 'BUY_X_GET_Y';
  bool get _isOrderScopeAllowed => _type == 'PERCENT_OFF' || _type == 'FIXED_OFF';
  bool get _showTargets => _scope == 'ITEMS';

  void _onTypeChanged(String? value) {
    if (value == null) return;
    setState(() {
      _type = value;
      // FIXED_PRICE and BUY_X_GET_Y are item-scoped only.
      if (!_isOrderScopeAllowed) _scope = 'ITEMS';
      // Reset target roles when switching in/out of bxgy.
      for (final t in _targets) {
        t.role = _isBxgy ? 'BUY' : 'APPLIES';
      }
    });
  }

  Map<String, dynamic> _buildPayload() {
    double? parseD(TextEditingController c) =>
        c.text.trim().isEmpty ? null : double.tryParse(c.text.trim());
    int? parseI(TextEditingController c) =>
        c.text.trim().isEmpty ? null : int.tryParse(c.text.trim());

    final payload = <String, dynamic>{
      'nameEn': _nameEn.text.trim(),
      if (_nameRu.text.trim().isNotEmpty) 'nameRu': _nameRu.text.trim(),
      if (_nameTm.text.trim().isNotEmpty) 'nameTm': _nameTm.text.trim(),
      'type': _type,
      'scope': _scope,
      'priority': parseI(_priority) ?? 0,
      'isExclusive': _isExclusive,
      'isActive': _isActive,
      'daysOfWeek': _days.toList()..sort(),
    };

    if (_type == 'PERCENT_OFF') {
      payload['percent'] = parseD(_percent);
      final cap = parseD(_maxDiscount);
      if (cap != null) payload['maxDiscountAmount'] = cap;
    } else if (_type == 'FIXED_OFF' || _type == 'FIXED_PRICE') {
      payload['amount'] = parseD(_amount);
    }
    if (_isBxgy) {
      final sets = parseI(_maxRewardSets);
      if (sets != null) payload['maxRewardSets'] = sets;
    }
    final minOrder = parseD(_minOrder);
    if (minOrder != null) payload['minOrderAmount'] = minOrder;
    final maxUses = parseI(_maxUses);
    if (maxUses != null) payload['maxUses'] = maxUses;
    if (_timeFrom != null && _timeTo != null) {
      payload['timeFromMinutes'] = _timeFrom;
      payload['timeToMinutes'] = _timeTo;
    }

    if (_showTargets) {
      payload['targets'] = _targets
          .where((t) => t.entity != null)
          .map((t) => {
                'role': t.role,
                if (t.entity!.kind == PickKind.dish) 'dishId': t.entity!.id,
                if (t.entity!.kind == PickKind.category) 'categoryId': t.entity!.id,
                if (t.entity!.kind == PickKind.combo) 'comboId': t.entity!.id,
                'quantity': t.quantity,
                if (t.role == 'GET') 'discountPercent': t.discountPercent ?? 100,
              })
          .toList();
    }
    return payload;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_showTargets && _targets.where((t) => t.entity != null).isEmpty) {
      setState(() => _error = 'Добавьте хотя бы одну цель');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final payload = _buildPayload();
      if (widget.existing == null) {
        await widget.api.create(payload);
      } else {
        await widget.api.update(widget.existing!.id, payload);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _pickTime(bool isFrom) async {
    final current = isFrom ? _timeFrom : _timeTo;
    final initial = current == null
        ? const TimeOfDay(hour: 12, minute: 0)
        : TimeOfDay(hour: current ~/ 60, minute: current % 60);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    setState(() {
      final minutes = picked.hour * 60 + picked.minute;
      if (isFrom) {
        _timeFrom = minutes;
      } else {
        _timeTo = minutes;
      }
    });
  }

  String _fmtTime(int? m) =>
      m == null ? '—' : '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return Column(
      children: [
        AppBar(
          title: Text(widget.existing == null ? l10n.newPromotion : l10n.editPromotion),
          automaticallyImplyLeading: false,
          actions: [
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context, false),
            ),
          ],
        ),
        Expanded(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: _nameEn,
                  decoration: const InputDecoration(labelText: 'Название (EN) *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Обязательно' : null,
                ),
                TextFormField(
                  controller: _nameRu,
                  decoration: const InputDecoration(labelText: 'Название (RU)'),
                ),
                TextFormField(
                  controller: _nameTm,
                  decoration: const InputDecoration(labelText: 'Название (TM)'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Тип'),
                  items: _types
                      .map((t) => DropdownMenuItem(value: t, child: Text(_typeLabels[t]!)))
                      .toList(),
                  onChanged: _onTypeChanged,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _scope,
                  decoration: const InputDecoration(labelText: 'Уровень'),
                  items: [
                    const DropdownMenuItem(value: 'ITEMS', child: Text('На позиции')),
                    if (_isOrderScopeAllowed)
                      const DropdownMenuItem(value: 'ORDER', child: Text('На весь заказ')),
                  ],
                  onChanged: _isOrderScopeAllowed
                      ? (v) => setState(() => _scope = v ?? 'ITEMS')
                      : null,
                ),
                const SizedBox(height: 8),
                ..._buildValueFields(),
                const SizedBox(height: 12),
                _buildDaysPicker(),
                const SizedBox(height: 8),
                _buildTimePicker(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _minOrder,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Мин. сумма заказа'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _maxUses,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Лимит применений'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _priority,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Приоритет'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Эксклюзивная (не комбинируется)'),
                  value: _isExclusive,
                  onChanged: (v) => setState(() => _isExclusive = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Активна'),
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
                if (_showTargets) ...[
                  const Divider(),
                  _buildTargetsSection(),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context, false),
                child: Text(l10n.cancel),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(l10n.save),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildValueFields() {
    switch (_type) {
      case 'PERCENT_OFF':
        return [
          TextFormField(
            controller: _percent,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Процент скидки *', suffixText: '%'),
            validator: (v) => (double.tryParse(v ?? '') == null) ? 'Введите число' : null,
          ),
          TextFormField(
            controller: _maxDiscount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Макс. сумма скидки (необяз.)'),
          ),
        ];
      case 'FIXED_OFF':
        return [
          TextFormField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Сумма скидки *'),
            validator: (v) => (double.tryParse(v ?? '') == null) ? 'Введите число' : null,
          ),
        ];
      case 'FIXED_PRICE':
        return [
          TextFormField(
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Новая цена позиции *'),
            validator: (v) => (double.tryParse(v ?? '') == null) ? 'Введите число' : null,
          ),
        ];
      case 'BUY_X_GET_Y':
        return [
          TextFormField(
            controller: _maxRewardSets,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Макс. наборов на заказ (необяз.)',
              helperText: 'Условие/награда задаются целями BUY и GET ниже',
            ),
          ),
        ];
      default:
        return const [];
    }
  }

  Widget _buildDaysPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Дни недели (пусто = все дни)'),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          children: List.generate(7, (i) {
            final iso = i + 1;
            return FilterChip(
              label: Text(_weekdays[i]),
              selected: _days.contains(iso),
              onSelected: (sel) => setState(() {
                if (sel) {
                  _days.add(iso);
                } else {
                  _days.remove(iso);
                }
              }),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildTimePicker() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => _pickTime(true),
            child: Text('С ${_fmtTime(_timeFrom)}'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            onPressed: () => _pickTime(false),
            child: Text('До ${_fmtTime(_timeTo)}'),
          ),
        ),
        if (_timeFrom != null || _timeTo != null)
          IconButton(
            icon: const Icon(Icons.clear),
            tooltip: 'Сбросить время',
            onPressed: () => setState(() {
              _timeFrom = null;
              _timeTo = null;
            }),
          ),
      ],
    );
  }

  Widget _buildTargetsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_isBxgy ? 'Цели (BUY — условие, GET — награда)' : 'На что действует',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            TextButton.icon(
              onPressed: () => setState(() =>
                  _targets.add(_TargetDraft(role: _isBxgy ? 'BUY' : 'APPLIES'))),
              icon: const Icon(Icons.add),
              label: const Text('Добавить'),
            ),
          ],
        ),
        ..._targets.asMap().entries.map((entry) => _buildTargetRow(entry.key, entry.value)),
      ],
    );
  }

  Widget _buildTargetRow(int index, _TargetDraft draft) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Row(
              children: [
                if (_isBxgy)
                  SizedBox(
                    width: 110,
                    child: DropdownButtonFormField<String>(
                      initialValue: draft.role == 'APPLIES' ? 'BUY' : draft.role,
                      decoration: const InputDecoration(labelText: 'Роль', isDense: true),
                      items: const [
                        DropdownMenuItem(value: 'BUY', child: Text('BUY')),
                        DropdownMenuItem(value: 'GET', child: Text('GET')),
                      ],
                      onChanged: (v) => setState(() => draft.role = v ?? 'BUY'),
                    ),
                  ),
                if (_isBxgy) const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: draft.entity?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Товар/категория', isDense: true),
                    items: widget.entities
                        .map((e) => DropdownMenuItem(
                            value: e.id, child: Text(e.label, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (id) => setState(() =>
                        draft.entity = widget.entities.firstWhere((e) => e.id == id)),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => setState(() => _targets.removeAt(index)),
                ),
              ],
            ),
            if (_isBxgy)
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: draft.quantity.toString(),
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Кол-во', isDense: true),
                      onChanged: (v) => draft.quantity = int.tryParse(v) ?? 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (draft.role == 'GET')
                    Expanded(
                      child: TextFormField(
                        initialValue: draft.discountPercent?.toString() ?? '',
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Скидка %', isDense: true, hintText: '100 = бесплатно'),
                        onChanged: (v) => draft.discountPercent = double.tryParse(v),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
