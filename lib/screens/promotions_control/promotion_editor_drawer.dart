import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/promotion.dart';
import '../../providers/language_provider.dart';
import '../../services/promotions_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_text_field.dart';
import '../../widgets/pay_glass_kit.dart';
import 'promotion_pick_entity.dart';
import 'promotion_target_picker.dart';

const double kPromotionDrawerWidth = 620;

const _types = ['PERCENT_OFF', 'FIXED_OFF', 'FIXED_PRICE', 'BUY_X_GET_Y'];

String _typeLabel(AppLocalizations l10n, String type) => switch (type) {
  'PERCENT_OFF' => l10n.promoTypePercent,
  'FIXED_OFF' => l10n.promoTypeFixedOff,
  'FIXED_PRICE' => l10n.promoTypeFixedPrice,
  _ => l10n.promoTypeBuyGet,
};

String _typeHint(AppLocalizations l10n, String type) => switch (type) {
  'PERCENT_OFF' => l10n.promoTypePercentHint,
  'FIXED_OFF' => l10n.promoTypeFixedOffHint,
  'FIXED_PRICE' => l10n.promoTypeFixedPriceHint,
  _ => l10n.promoTypeBuyGetHint,
};

IconData _typeIcon(String type) => switch (type) {
  'PERCENT_OFF' => Icons.percent,
  'FIXED_OFF' => Icons.remove,
  'FIXED_PRICE' => Icons.sell_outlined,
  _ => Icons.add,
};

/// Weekday abbreviations by app language (Mon..Sun / Пн..Вс / Duş..Ýek).
List<String> _weekdayLabels(String lang) => switch (lang) {
  'ru' => const ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'],
  'tm' => const ['Duş', 'Siş', 'Çar', 'Pen', 'Ann', 'Şen', 'Ýek'],
  _ => const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
};

class _TargetDraft {
  _TargetDraft({
    required this.role,
    required this.entity,
    this.quantity = 1,
    this.discountPercent,
  }) : bxgyRole = role == 'APPLIES' ? null : role;

  String role;
  PickEntity entity;
  int quantity;
  double? discountPercent;

  /// Remembered BUY/GET side, so leaving buy-x-get-y for another type and
  /// coming back restores the split instead of flattening everything to BUY.
  String? bxgyRole;
}

/// Right-side editor drawer for a promotion. Lives in the tab's widget tree
/// (see [PromotionsControlTabScreen]) rather than in a dialog route, so the
/// promotion list stays visible and nothing is stacked in an overlay.
class PromotionEditorDrawer extends StatefulWidget {
  const PromotionEditorDrawer({
    super.key,
    required this.api,
    required this.entities,
    required this.onClose,
    this.existing,
  });

  final PromotionsApiService api;
  final List<PickEntity> entities;

  /// Called with `true` when the promotion was saved, `false` on cancel.
  final void Function(bool saved) onClose;
  final Promotion? existing;

  @override
  State<PromotionEditorDrawer> createState() => _PromotionEditorDrawerState();
}

class _PromotionEditorDrawerState extends State<PromotionEditorDrawer> {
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
  DateTime? _startsAt;
  DateTime? _endsAt;
  final List<_TargetDraft> _targets = [];

  bool _saving = false;
  String? _error;

  /// Non-null while the nested item picker page is showing. The picker is a
  /// page *inside* this drawer, not another modal on top of it.
  String? _pickerRole;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _nameEn = TextEditingController(text: p?.nameEn ?? '');
    _nameRu = TextEditingController(text: p?.nameRu ?? '');
    _nameTm = TextEditingController(text: p?.nameTm ?? '');
    _percent = TextEditingController(text: _fmtNum(p?.percent));
    _amount = TextEditingController(text: _fmtNum(p?.amount));
    _maxDiscount = TextEditingController(text: _fmtNum(p?.maxDiscountAmount));
    _maxRewardSets = TextEditingController(
      text: p?.maxRewardSets?.toString() ?? '',
    );
    _minOrder = TextEditingController(text: _fmtNum(p?.minOrderAmount));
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
      _startsAt = p.startsAt;
      _endsAt = p.endsAt;
      for (final t in p.targets) {
        _targets.add(
          _TargetDraft(
            role: t.role,
            // A deleted dish resolves to a `missing` placeholder instead of
            // null, so it survives to the UI and blocks a silent save.
            entity: _findEntity(t) ?? PickEntity.missing(t),
            quantity: t.quantity,
            discountPercent: t.discountPercent,
          ),
        );
      }
    }
  }

  static String _fmtNum(double? v) {
    if (v == null) return '';
    return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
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
      _nameEn,
      _nameRu,
      _nameTm,
      _percent,
      _amount,
      _maxDiscount,
      _maxRewardSets,
      _minOrder,
      _maxUses,
      _priority,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _isBxgy => _type == 'BUY_X_GET_Y';
  bool get _isOrderScopeAllowed =>
      _type == 'PERCENT_OFF' || _type == 'FIXED_OFF';
  bool get _showTargets => _scope == 'ITEMS';

  List<_TargetDraft> _targetsOf(String role) =>
      _targets.where((t) => t.role == role).toList();

  bool get _hasMissingTarget => _targets.any((t) => t.entity.isMissing);

  void _onTypeChanged(String value) {
    if (value == _type) return;
    setState(() {
      final wasBxgy = _isBxgy;
      _type = value;
      // FIXED_PRICE and BUY_X_GET_Y are item-scoped only.
      if (!_isOrderScopeAllowed) _scope = 'ITEMS';
      if (_isBxgy && !wasBxgy) {
        // Entering bxgy: restore each target to the side it was last on,
        // defaulting to the BUY condition.
        for (final t in _targets) {
          t.role = t.bxgyRole ?? 'BUY';
          if (t.role == 'GET') t.discountPercent ??= 100;
        }
      } else if (!_isBxgy && wasBxgy) {
        // Leaving bxgy: everything collapses to APPLIES, de-duplicated because
        // the same dish may have been both the condition and the reward. The
        // side is remembered for the trip back.
        final seen = <String>{};
        for (final t in _targets) {
          t.bxgyRole = t.role;
          t.role = 'APPLIES';
          t.quantity = 1;
        }
        _targets.removeWhere((t) => !seen.add(t.entity.id));
      }
    });
  }

  // ---------------------------------------------------------------- picker

  void _openPicker(String role) {
    FocusScope.of(context).unfocus();
    setState(() => _pickerRole = role);
  }

  void _applyPicker(Set<String> ids) {
    final role = _pickerRole!;
    setState(() {
      // Keep existing drafts (and their quantity / discount) for ids that
      // survived; drop the rest; append newly picked ones.
      _targets.removeWhere((t) => t.role == role && !ids.contains(t.entity.id));
      final existing = _targetsOf(role).map((t) => t.entity.id).toSet();
      for (final id in ids) {
        if (existing.contains(id)) continue;
        final entity = widget.entities.firstWhere((e) => e.id == id);
        _targets.add(
          _TargetDraft(
            role: role,
            entity: entity,
            discountPercent: role == 'GET' ? 100 : null,
          ),
        );
      }
      _pickerRole = null;
      _error = null;
    });
  }

  // ------------------------------------------------------------------ save

  /// Every optional field is sent on every save, `null` when it does not
  /// apply. The backend PATCH merges omitted fields from the stored row, so
  /// omitting them would (a) keep a cleared time window or campaign period
  /// alive and (b) fail validation when the type changes, because the previous
  /// type's `percent`/`amount` would be merged back in.
  Map<String, dynamic> _buildPayload() {
    double? parseD(TextEditingController c) =>
        c.text.trim().isEmpty ? null : double.tryParse(c.text.trim());
    int? parseI(TextEditingController c) =>
        c.text.trim().isEmpty ? null : int.tryParse(c.text.trim());
    String? text(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();

    final isPercent = _type == 'PERCENT_OFF';
    final isAmount = _type == 'FIXED_OFF' || _type == 'FIXED_PRICE';

    return <String, dynamic>{
      'nameEn': _nameEn.text.trim(),
      'nameRu': text(_nameRu),
      'nameTm': text(_nameTm),
      'type': _type,
      'scope': _scope,
      'priority': parseI(_priority) ?? 0,
      'isExclusive': _isExclusive,
      'isActive': _isActive,
      'daysOfWeek': _days.toList()..sort(),
      'percent': isPercent ? parseD(_percent) : null,
      'amount': isAmount ? parseD(_amount) : null,
      'maxDiscountAmount': isPercent ? parseD(_maxDiscount) : null,
      'maxRewardSets': _isBxgy ? parseI(_maxRewardSets) : null,
      'minOrderAmount': parseD(_minOrder),
      'maxUses': parseI(_maxUses),
      // Validated as a pair before we get here, so these are both set or both
      // null — the engine ignores a half-open window anyway.
      'timeFromMinutes': _timeFrom,
      'timeToMinutes': _timeTo,
      'startsAt': _startsAt?.toUtc().toIso8601String(),
      'endsAt': _endsAt?.toUtc().toIso8601String(),
      // Always sent, empty for order-scope promotions. Omitting it leaves the
      // stored targets attached, which an ORDER-scope promotion then rejects.
      'targets': _showTargets
          ? _targets
                .map(
                  (t) => {
                    'role': t.role,
                    ...t.entity.idPayload,
                    'quantity': t.quantity,
                    if (t.role == 'GET')
                      'discountPercent': t.discountPercent ?? 100,
                  },
                )
                .toList()
          : const <Map<String, dynamic>>[],
    };
  }

  String? _validateBusinessRules(AppLocalizations l10n) {
    if ((_timeFrom == null) != (_timeTo == null)) {
      return l10n.promoTimeBothRequired;
    }
    if (_startsAt != null && _endsAt != null && _endsAt!.isBefore(_startsAt!)) {
      return l10n.promoDateRangeInvalid;
    }
    if (!_showTargets) return null;
    if (_hasMissingTarget) return l10n.promoResolveMissingTargets;
    if (_isBxgy) {
      if (_targetsOf('BUY').isEmpty) return l10n.promoNeedBuyTarget;
      if (_targetsOf('GET').isEmpty) return l10n.promoNeedGetTarget;
      return null;
    }
    if (_targetsOf('APPLIES').isEmpty) return l10n.promoNeedTarget;
    return null;
  }

  Future<void> _save() async {
    final l10n = l10nOfRead(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final problem = _validateBusinessRules(l10n);
    if (problem != null) {
      setState(() => _error = problem);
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
      widget.onClose(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString().replaceFirst(
          RegExp(r'^(Exception|StateError): '),
          '',
        );
      });
    }
  }

  // --------------------------------------------------------------- pickers

  Future<void> _pickTime(bool isFrom) async {
    final current = isFrom ? _timeFrom : _timeTo;
    final initial = current == null
        ? const TimeOfDay(hour: 12, minute: 0)
        : TimeOfDay(hour: current ~/ 60, minute: current % 60);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    setState(() {
      final minutes = picked.hour * 60 + picked.minute;
      if (isFrom) {
        _timeFrom = minutes;
      } else {
        _timeTo = minutes;
      }
      _error = null;
    });
  }

  Future<void> _pickDate(bool isStart) async {
    final now = DateTime.now();
    final current = isStart ? _startsAt : _endsAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        // Start of day / end of day, so an inclusive range behaves as read.
        _startsAt = DateTime(picked.year, picked.month, picked.day);
      } else {
        _endsAt = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
      }
      _error = null;
    });
  }

  String _fmtTime(int? m) => m == null
      ? '—'
      : '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

  String _fmtDate(DateTime? d) => d == null
      ? '—'
      : '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  /// True when the time window runs past midnight (22:00 → 02:00). The engine
  /// treats that as valid, so it is surfaced as a hint, not an error.
  bool get _wrapsMidnight =>
      _timeFrom != null && _timeTo != null && _timeFrom! > _timeTo!;

  // ----------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    // Белая панель со скруглённым левым краем — как остальные панели «Стекла».
    const shape = BorderRadius.horizontal(
      left: Radius.circular(AppRadius.card),
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: shape,
        boxShadow: AppShadow.glass,
      ),
      child: Material(
        color: AppColors.solid,
        borderRadius: shape,
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: kPromotionDrawerWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(l10n),
              const GlassHair(),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: _pickerRole == null
                      ? _buildForm(l10n)
                      : PromotionTargetPicker(
                          key: ValueKey(_pickerRole),
                          entities: widget.entities,
                          initialSelected: _targetsOf(
                            _pickerRole!,
                          ).map((t) => t.entity.id).toSet(),
                          onDone: _applyPicker,
                          onCancel: () => setState(() => _pickerRole = null),
                        ),
                ),
              ),
              if (_pickerRole == null) _buildFooter(l10n),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n) {
    final inPicker = _pickerRole != null;
    final title = inPicker
        ? l10n.promoPickerTitle
        : (widget.existing == null ? l10n.newPromotion : l10n.editPromotion);
    final subtitle = inPicker
        ? switch (_pickerRole) {
            'BUY' => l10n.promoBuyGroup,
            'GET' => l10n.promoGetGroup,
            _ => l10n.promoAppliesTo,
          }
        : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 18, 14),
      child: Row(
        children: [
          if (inPicker) ...[
            GlassIconButton(
              icon: Icons.arrow_back,
              tooltip: l10n.back,
              level: GlassLevel.soft,
              size: AppLayout.touchMin,
              onPressed: () => setState(() => _pickerRole = null),
            ),
            const SizedBox(width: AppSpace.g5),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.title.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.label.copyWith(
                      color: AppColors.ink2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.g3),
          GlassIconButton(
            icon: Icons.close,
            tooltip: l10n.cancel,
            level: GlassLevel.soft,
            size: AppLayout.touchMin,
            onPressed: _saving ? null : () => widget.onClose(false),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(AppLocalizations l10n) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        children: [
          _Section(
            title: l10n.promoSectionBasics,
            child: Column(
              children: [
                GlassTextField(
                  controller: _nameEn,
                  label: l10n.promoNameEnField,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? l10n.promoRequiredField
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GlassTextField(
                        controller: _nameRu,
                        label: l10n.promoNameRuField,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GlassTextField(
                        controller: _nameTm,
                        label: l10n.promoNameTmField,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SwitchRow(
                  title: l10n.promoActiveField,
                  hint: _isActive
                      ? l10n.promoActiveOnHint
                      : l10n.promoActiveOffHint,
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
              ],
            ),
          ),
          _Section(
            title: l10n.promoSectionType,
            child: Column(
              children: [
                for (final t in _types) ...[
                  _TypeCard(
                    icon: _typeIcon(t),
                    title: _typeLabel(l10n, t),
                    hint: _typeHint(l10n, t),
                    selected: _type == t,
                    onTap: () => _onTypeChanged(t),
                  ),
                  if (t != _types.last) const SizedBox(height: 8),
                ],
                const SizedBox(height: 16),
                ..._buildValueFields(l10n),
                if (_isOrderScopeAllowed) ...[
                  const SizedBox(height: 16),
                  _buildScopeSelector(l10n),
                ],
              ],
            ),
          ),
          if (_showTargets)
            _Section(
              title: _isBxgy
                  ? l10n.promoSectionTargetsBuyGet
                  : l10n.promoSectionTargets,
              child: _isBxgy
                  ? Column(
                      children: [
                        _buildTargetGroup(l10n, 'BUY', l10n.promoBuyGroup),
                        const SizedBox(height: 20),
                        _buildTargetGroup(l10n, 'GET', l10n.promoGetGroup),
                      ],
                    )
                  : _buildTargetGroup(l10n, 'APPLIES', null),
            ),
          _Section(
            title: l10n.promoSectionSchedule,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDaysPicker(l10n),
                const SizedBox(height: 16),
                _buildTimePicker(l10n),
                const SizedBox(height: 16),
                _buildDatePicker(l10n),
              ],
            ),
          ),
          _AdvancedSection(
            title: l10n.promoSectionAdvanced,
            children: [
              Row(
                children: [
                  Expanded(
                    child: GlassTextField(
                      controller: _minOrder,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      label: l10n.promoMinOrderField,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GlassTextField(
                      controller: _maxUses,
                      keyboardType: TextInputType.number,
                      label: l10n.promoMaxUsesField,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GlassTextField(
                controller: _priority,
                keyboardType: TextInputType.number,
                label: l10n.promoPriorityField,
                helperText: l10n.promoPriorityHint,
              ),
              const SizedBox(height: 12),
              _SwitchRow(
                title: l10n.promoExclusiveField,
                hint: l10n.promoExclusiveHint,
                value: _isExclusive,
                onChanged: (v) => setState(() => _isExclusive = v),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildValueFields(AppLocalizations l10n) {
    String? required(String? v) => (double.tryParse((v ?? '').trim()) == null)
        ? l10n.promoEnterNumber
        : null;
    switch (_type) {
      case 'PERCENT_OFF':
        return [
          GlassTextField(
            controller: _percent,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            label: l10n.promoPercentField,
            suffixText: '%',
            validator: required,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          GlassTextField(
            controller: _maxDiscount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            label: l10n.promoMaxDiscountField,
          ),
        ];
      case 'FIXED_OFF':
        return [
          GlassTextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            label: l10n.promoAmountField,
            validator: required,
            onChanged: (_) => setState(() {}),
          ),
        ];
      case 'FIXED_PRICE':
        return [
          GlassTextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            label: l10n.promoNewPriceField,
            validator: required,
            onChanged: (_) => setState(() {}),
          ),
        ];
      case 'BUY_X_GET_Y':
        return [
          GlassTextField(
            controller: _maxRewardSets,
            keyboardType: TextInputType.number,
            label: l10n.promoMaxRewardSetsField,
            helperText: l10n.promoBuyGetHint,
          ),
        ];
      default:
        return const [];
    }
  }

  Widget _buildScopeSelector(AppLocalizations l10n) {
    Widget option(String value, String label, String hint) => Expanded(
      child: _ChoiceCard(
        title: label,
        hint: hint,
        selected: _scope == value,
        onTap: () => setState(() => _scope = value),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.promoScopeField, style: _fieldLabel),
        const SizedBox(height: 8),
        Row(
          children: [
            option('ITEMS', l10n.promoScopeItems, l10n.promoScopeItemsHint),
            const SizedBox(width: 12),
            option('ORDER', l10n.promoScopeOrder, l10n.promoScopeOrderHint),
          ],
        ),
      ],
    );
  }

  Widget _buildTargetGroup(
    AppLocalizations l10n,
    String role,
    String? groupLabel,
  ) {
    final drafts = _targetsOf(role);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                groupLabel ?? l10n.promoAppliesTo,
                style: _fieldLabel,
              ),
            ),
            GlassPill(
              label: drafts.isEmpty
                  ? l10n.promoSelectItems
                  : l10n.promoSelectedCount(drafts.length),
              icon: Icons.add,
              tone: GlassPillTone.strong,
              height: AppLayout.touchMin,
              blur: false,
              onPressed: () => _openPicker(role),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (drafts.isEmpty)
          _EmptyHint(text: l10n.promoTargetsEmpty)
        else if (role == 'APPLIES')
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final d in drafts)
                _TargetChip(
                  entity: d.entity,
                  missingLabel: l10n.promoTargetMissing,
                  onDeleted: () => setState(() => _targets.remove(d)),
                ),
            ],
          )
        else
          Column(
            children: [
              for (final d in drafts)
                _TargetRow(
                  key: ValueKey('$role:${d.entity.id}'),
                  draft: d,
                  l10n: l10n,
                  showDiscount: role == 'GET',
                  onDelete: () => setState(() => _targets.remove(d)),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildDaysPicker(AppLocalizations l10n) {
    final weekdays = _weekdayLabels(LanguageProvider.instance.lang);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.promoDaysField, style: _fieldLabel),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: List.generate(7, (i) {
            final iso = i + 1;
            return GlassPill(
              label: weekdays[i],
              selected: _days.contains(iso),
              tone: GlassPillTone.strong,
              height: AppLayout.touchMin,
              horizontalPadding: 14,
              blur: false,
              onPressed: () => setState(() {
                if (_days.contains(iso)) {
                  _days.remove(iso);
                } else {
                  _days.add(iso);
                }
              }),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildTimePicker(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.promoTimeField, style: _fieldLabel),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _PickerButton(
                icon: Icons.schedule,
                label: l10n.promoTimeFromBtn(_fmtTime(_timeFrom)),
                onPressed: () => _pickTime(true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PickerButton(
                icon: Icons.schedule,
                label: l10n.promoTimeToBtn(_fmtTime(_timeTo)),
                onPressed: () => _pickTime(false),
              ),
            ),
            if (_timeFrom != null || _timeTo != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: GlassIconButton(
                  icon: Icons.close,
                  tooltip: l10n.promoResetTime,
                  level: GlassLevel.strong,
                  size: AppLayout.touchMin,
                  blur: false,
                  onPressed: () => setState(() {
                    _timeFrom = null;
                    _timeTo = null;
                    _error = null;
                  }),
                ),
              ),
          ],
        ),
        if (_wrapsMidnight) ...[
          const SizedBox(height: 6),
          _InfoHint(text: l10n.promoOvernightHint),
        ],
      ],
    );
  }

  Widget _buildDatePicker(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.promoDateRangeField, style: _fieldLabel),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _PickerButton(
                icon: Icons.event,
                label: l10n.promoDateFromBtn(_fmtDate(_startsAt)),
                onPressed: () => _pickDate(true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PickerButton(
                icon: Icons.event_outlined,
                label: l10n.promoDateToBtn(_fmtDate(_endsAt)),
                onPressed: () => _pickDate(false),
              ),
            ),
            if (_startsAt != null || _endsAt != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: GlassIconButton(
                  icon: Icons.close,
                  tooltip: l10n.promoResetDates,
                  level: GlassLevel.strong,
                  size: AppLayout.touchMin,
                  blur: false,
                  onPressed: () => setState(() {
                    _startsAt = null;
                    _endsAt = null;
                    _error = null;
                  }),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildFooter(AppLocalizations l10n) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const GlassHair(),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) ...[
                PayGlassNote(message: _error!),
                const SizedBox(height: 12),
              ],
              Text(
                _liveSummary(l10n),
                style: AppStyle.caption.copyWith(
                  color: AppColors.ink3,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: GlassPill(
                      label: l10n.cancel,
                      tone: GlassPillTone.strong,
                      height: 56,
                      expand: true,
                      blur: false,
                      onPressed: _saving ? null : () => widget.onClose(false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Чёрная, а не красная: красная на этом экране — «Новая
                  // акция».
                  Expanded(
                    flex: 2,
                    child: GlassPill(
                      label: l10n.save,
                      icon: Icons.check,
                      tone: GlassPillTone.selected,
                      height: 56,
                      expand: true,
                      onPressed: _saving ? null : _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// One plain-language line describing what the promotion will do, kept in
  /// sync with the form so the admin is never guessing at the outcome.
  String _liveSummary(AppLocalizations l10n) {
    final buf = StringBuffer();
    switch (_type) {
      case 'PERCENT_OFF':
        final v = _percent.text.trim();
        buf.write(v.isEmpty ? l10n.promoSummaryNoValue : '−$v%');
      case 'FIXED_OFF':
        final v = _amount.text.trim();
        buf.write(v.isEmpty ? l10n.promoSummaryNoValue : '−$v');
      case 'FIXED_PRICE':
        final v = _amount.text.trim();
        buf.write(v.isEmpty ? l10n.promoSummaryNoValue : v);
      case 'BUY_X_GET_Y':
        buf.write(l10n.promoTypeBuyGet);
    }
    buf.write(' · ');
    buf.write(_scope == 'ORDER' ? l10n.promoOnOrder : l10n.promoOnItems);
    if (_showTargets) {
      final count = _targets.where((t) => !t.entity.isMissing).length;
      buf.write(' · ${l10n.promoSelectedCount(count)}');
    }
    if (_days.isNotEmpty) {
      final weekdays = _weekdayLabels(LanguageProvider.instance.lang);
      final sorted = _days.toList()..sort();
      buf.write(' · ${sorted.map((d) => weekdays[d - 1]).join(', ')}');
    }
    if (_timeFrom != null && _timeTo != null) {
      buf.write(' · ${_fmtTime(_timeFrom)}–${_fmtTime(_timeTo)}');
    }
    if (!_isActive) buf.write(' · ${l10n.promoOffTag}');
    if (_isExclusive) buf.write(' · ${l10n.promoExclusiveTag}');
    return buf.toString();
  }
}

// ------------------------------------------------------------ small pieces

/// Подпись над группой полей: «Дни недели», «Уровень».
final TextStyle _fieldLabel = AppStyle.label.copyWith(
  color: AppColors.ink2,
  fontWeight: FontWeight.w700,
);

final TextStyle _quiet = AppStyle.caption.copyWith(
  color: AppColors.ink3,
  fontWeight: FontWeight.w600,
);

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title,
              style: AppStyle.body.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(AppRadius.tile),
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}

/// Выключатель с названием и пояснением; нажимается вся строка.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.hint,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(AppRadius.inner),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppLayout.touchMin),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: AppStyle.body.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(hint, style: _quiet),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              DsSwitch(
                value: value,
                semanticLabel: title,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rarely-touched knobs, collapsed by default so the common path stays short.
class _AdvancedSection extends StatefulWidget {
  const _AdvancedSection({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  State<_AdvancedSection> createState() => _AdvancedSectionState();
}

class _AdvancedSectionState extends State<_AdvancedSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: AppStyle.body.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    GlassGlyph(
                      _open ? GlassIcons.chevU : GlassIcons.chevD,
                      size: 20,
                      color: AppColors.ink3,
                    ),
                  ],
                ),
              ),
            ),
            if (_open)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: widget.children,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Плитка выбора в форме: выбранная — чёрная, как всё выбранное в «Стекле».
class _PickCard extends StatelessWidget {
  const _PickCard({
    required this.title,
    required this.hint,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final IconData? icon;
  final String title;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.onSelected : AppColors.ink;
    final sub = selected ? AppColors.onSelectedMuted : AppColors.ink3;
    return Semantics(
      button: true,
      selected: selected ? true : null,
      child: Material(
        color: selected ? AppColors.selected : AppColors.solid,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.inner),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                if (icon != null) ...[
                  GlassGlyph.of(icon!, size: 22, color: fg),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: AppStyle.body.copyWith(
                          color: fg,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w700,
                        ),
                      ),
                      Text(hint, style: _quiet.copyWith(color: sub)),
                    ],
                  ),
                ),
                if (selected && icon != null)
                  GlassGlyph(GlassIcons.check, size: 20, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.icon,
    required this.title,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _PickCard(
    icon: icon,
    title: title,
    hint: hint,
    selected: selected,
    onTap: onTap,
  );
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.title,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      _PickCard(title: title, hint: hint, selected: selected, onTap: onTap);
}

class _TargetChip extends StatelessWidget {
  const _TargetChip({
    required this.entity,
    required this.missingLabel,
    required this.onDeleted,
  });

  final PickEntity entity;
  final String missingLabel;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    final missing = entity.isMissing;
    final fg = missing ? AppColors.tintInk : AppColors.ink;
    return Container(
      height: AppLayout.touchMin,
      padding: const EdgeInsets.only(left: 14),
      decoration: BoxDecoration(
        color: missing ? AppColors.tint : AppColors.solid,
        borderRadius: BorderRadius.circular(AppLayout.touchMin / 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (missing) ...[
            GlassGlyph(GlassIcons.alert, size: 16, color: fg),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              missing ? '${entity.kindLabel}: $missingLabel' : entity.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.caption.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkResponse(
              onTap: onDeleted,
              radius: 22,
              child: SizedBox(
                width: AppLayout.touchMin,
                height: AppLayout.touchMin,
                child: Center(
                  child: GlassGlyph(
                    GlassIcons.x,
                    size: 16,
                    color: missing ? fg : AppColors.ink3,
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

/// A BUY/GET target: entity name plus the quantity (and reward discount) the
/// buy-x-get-y engine needs.
class _TargetRow extends StatefulWidget {
  const _TargetRow({
    super.key,
    required this.draft,
    required this.l10n,
    required this.showDiscount,
    required this.onDelete,
  });

  final _TargetDraft draft;
  final AppLocalizations l10n;
  final bool showDiscount;
  final VoidCallback onDelete;

  @override
  State<_TargetRow> createState() => _TargetRowState();
}

class _TargetRowState extends State<_TargetRow> {
  // Те же начальные значения, что были у полей: количество и «100» скидки.
  late final TextEditingController _qty = TextEditingController(
    text: widget.draft.quantity.toString(),
  );
  late final TextEditingController _percent = TextEditingController(
    text: widget.draft.discountPercent?.toStringAsFixed(0) ?? '100',
  );

  @override
  void dispose() {
    _qty.dispose();
    _percent.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final l10n = widget.l10n;
    final missing = draft.entity.isMissing;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: missing ? AppColors.tint : AppColors.solid,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    missing
                        ? '${draft.entity.kindLabel}: ${l10n.promoTargetMissing}'
                        : draft.entity.name,
                    style: AppStyle.body.copyWith(
                      color: missing ? AppColors.tintInk : AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    missing
                        ? l10n.promoTargetMissingHint
                        : draft.entity.kindLabel,
                    style: _quiet.copyWith(
                      color: missing ? AppColors.tintInk : AppColors.ink3,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 76,
            child: GlassTextField(
              controller: _qty,
              label: l10n.promoQtyField,
              keyboardType: const TextInputType.numberWithOptions(),
              textAlign: TextAlign.center,
              fillColor: AppColors.soft,
              onChanged: (v) => draft.quantity = int.tryParse(v) ?? 1,
            ),
          ),
          if (widget.showDiscount) ...[
            const SizedBox(width: 8),
            SizedBox(
              width: 104,
              child: GlassTextField(
                controller: _percent,
                label: l10n.promoGetPercentField,
                helperText: l10n.promoFreeHint,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textAlign: TextAlign.center,
                fillColor: AppColors.soft,
                onChanged: (v) => draft.discountPercent = double.tryParse(v),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 22),
            child: GlassIconButton(
              icon: Icons.delete_outline,
              tooltip: l10n.delete,
              level: GlassLevel.soft,
              size: AppLayout.touchMin,
              color: AppColors.ink3,
              blur: false,
              onPressed: widget.onDelete,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.solid,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Text(text, style: _quiet),
    );
  }
}

class _InfoHint extends StatelessWidget {
  const _InfoHint({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const GlassGlyph(GlassIcons.alert, size: 16, color: AppColors.waitInk),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, style: _quiet.copyWith(color: AppColors.ink2)),
        ),
      ],
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => GlassPill(
    label: label,
    icon: icon,
    tone: GlassPillTone.strong,
    expand: true,
    blur: false,
    onPressed: onPressed,
  );
}
