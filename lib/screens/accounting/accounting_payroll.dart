import 'package:flutter/material.dart';

import '../../utils/money.dart';
import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/role_names.dart';
import '../../models/report_json.dart';
import '../../services/accounting_api_service.dart';
import 'package:provider/provider.dart';

import '../../models/app_permissions.dart';
import '../../providers/auth_provider.dart';
import '../../services/cash_movements_api_service.dart'
    show CashMovementType, newMovementId;
import '../../widgets/till_cash_sheet.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../reports/report_kit.dart';
import '../../widgets/glass_text_field.dart';
import '../reports/report_glass.dart';
import 'accounting_form.dart';
import 'accounting_kit.dart';

/// «Зарплата» of the month: accrued by the rates (set in the cabinet) and the
/// hours of «Рабочее время», bonuses and deductions, the till's advances and
/// the payouts — and what is left to pay. A payout makes the month's
/// «Зарплата» expense in the same step, on the box.
///
/// Макет GlassAccPayroll: сотрудник выбирается касанием строки, а «Выплатить»,
/// «Аванс», «Премия» и «Удержание» — плитки правой колонки над выбранным.
class PayrollSection extends StatefulWidget {
  const PayrollSection({
    super.key,
    required this.api,
    required this.month,
    required this.reloadKey,
    required this.canManage,
    required this.now,
    required this.onChanged,
    this.tiles,
  });

  final AccountingApiService api;

  /// YYYY-MM.
  final String month;
  final Object reloadKey;
  final bool canManage;
  final DateTime now;
  final VoidCallback onChanged;

  /// Куда раздел кладёт плитки действий; без него (раздел стоит сам по
  /// себе) те же действия — рядом таблеток над списком.
  final AccTileSlot? tiles;

  static String rateLabel(AppLocalizations l10n, ReportJson rate) {
    if (!rate.has('kind')) return l10n.accNoRate;
    return switch (rate.s('kind')) {
      'MONTHLY' => l10n.accRateMonthly(rpMoney(rate.n('amount'))),
      'HOURLY' => l10n.accRateHourly(rpMoney(rate.n('amount'))),
      _ => l10n.accRateNone,
    };
  }

  @override
  State<PayrollSection> createState() => _PayrollSectionState();
}

class _PayrollSectionState extends State<PayrollSection> {
  /// userId выбранного сотрудника. Пока строки не коснулись, не выбран
  /// никто: плитки денег действуют только на того, кого кассир выбрал сам.
  String? _picked;

  /// Бокс ещё отвечает, на экране прежний список — плитки молчат.
  bool _reloading = false;

  @override
  void didUpdateWidget(PayrollSection old) {
    super.didUpdateWidget(old);
    // Другой месяц — другие суммы: выбор прежнего месяца не переносим.
    if (old.month != widget.month) _picked = null;
  }

  /// Запись сделана: выбор снят, следующая выплата — снова с касания строки.
  void _done() {
    if (mounted) setState(() => _picked = null);
    widget.onChanged();
  }

  /// Открыт список записей, а не сотрудников.
  bool _entries = false;

  Future<void> _entry(ReportJson person, String kind) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PayrollEntryForm(
          api: widget.api,
          person: person,
          kind: kind,
          month: widget.month,
          now: widget.now,
        ),
      ),
    );
    if (saved == true) _done();
  }

  Future<void> _advance(ReportJson person) async {
    final saved = await showTillCashSheet(
      context,
      type: CashMovementType.salaryAdvance,
      staffId: person.s('userId'),
    );
    if (saved != null) _done();
  }

  Future<void> _deleteEntry(ReportJson e) async {
    final l10n = l10nOfRead(context);
    if (!await accConfirm(context, l10n.accConfirmDelete, l10n.accDelete)) {
      return;
    }
    try {
      await widget.api.deleteEntry(e.s('id')!);
      widget.onChanged();
    } catch (err) {
      if (mounted) accToast(context, err);
    }
  }

  /// Действия над выбранным сотрудником — те же четыре, что раньше стояли
  /// кнопками в каждой строке, и с теми же правами.
  List<AccTile> _actions(
    AppLocalizations l10n,
    ReportJson? person, {
    required bool canAdvance,
  }) {
    VoidCallback? on(VoidCallback run) => person == null ? null : run;
    return [
      if (widget.canManage)
        AccTile(
          id: 'payout',
          label: l10n.accPayout,
          icon: Icons.payments_outlined,
          primary: true,
          // Кому — второй строкой плитки, до касания.
          sub: person?.s('name'),
          onPressed: on(() => _entry(person!, 'PAYOUT')),
        ),
      if (canAdvance)
        AccTile(
          id: 'advance',
          label: l10n.accAdvance,
          icon: Icons.person_outline,
          onPressed: on(() => _advance(person!)),
        ),
      if (widget.canManage) ...[
        AccTile(
          id: 'bonus',
          label: l10n.accBonus,
          icon: Icons.add,
          onPressed: on(() => _entry(person!, 'BONUS')),
        ),
        AccTile(
          id: 'deduction',
          label: l10n.accDeduction,
          icon: Icons.remove,
          onPressed: on(() => _entry(person!, 'DEDUCTION')),
        ),
      ],
    ];
  }

  void _publish(List<AccTile> tiles, String? hint) {
    final slot = widget.tiles;
    if (slot == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) slot.put(tiles, hint: hint);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Аванс из ящика кассы прямо со строки сотрудника (Расул, 11 Dec 2026).
    bool canAdvance;
    try {
      canAdvance = context.read<AuthProvider>().user?.canTillCash ?? false;
    } on ProviderNotFoundException {
      canAdvance = false; // без сессии денег из ящика не берём
    }
    final l10n = l10nOf(context);
    String kindLabel(String? k) => switch (k) {
      'PAYOUT' => l10n.accPaid,
      'BONUS' => l10n.accBonus,
      'DEDUCTION' => l10n.accDeduction,
      _ => k ?? '',
    };
    return AccLoader(
      load: () => widget.api.payroll(widget.month),
      reloadKey: widget.reloadKey,
      // Раздел не загрузился — действовать не над кем.
      onReady: (ok) {
        if (!ok) widget.tiles?.put(const []);
      },
      onLoading: (busy) => _reloading = busy,
      builder: (context, data) {
        final staff = data.l('staff');
        final t = data.o('totals');
        final entries = [
          for (final p in staff)
            for (final e in p.l('entries')) (p, e),
        ];
        final narrow = GlassLayout.of(context).narrow;
        // Выбранный — по userId, а не по месту в списке: бокс может
        // прислать список в другом порядке. Нет его в ответе — не выбран
        // никто.
        ReportJson? person;
        if (_picked != null) {
          for (final p in staff) {
            if (p.s('userId') == _picked) person = p;
          }
        }
        // На вкладке «Записи» выбранного не видно, а пока бокс отвечает,
        // суммы на экране прежние — плитки молчат.
        final target = _entries || _reloading ? null : person;
        final actions = _actions(l10n, target, canAdvance: canAdvance);
        final hint = actions.isNotEmpty && !_entries && person == null
            ? l10n.repGlassPickEmployee
            : null;
        _publish(actions, hint);

        final accrued = t.n('accrued');
        final bonuses = t.n('bonuses');
        final deductions = t.n('deductions');
        final advances = t.n('advances');
        final paid = t.n('paid');
        final left = t.n('left');
        // Знаки — только когда «осталось» бокса и правда так складывается.
        final adds =
            (accrued + bonuses - deductions - advances - paid - left).abs() <
            0.005;
        String? op(String sign) => adds ? sign : null;
        final steps = [
          RgStep(l10n.accAccrued, rpMoney(accrued)),
          RgStep(l10n.accBonuses, rpMoney(bonuses), op: op('+')),
          RgStep(l10n.accDeductions, rpMoney(deductions), op: op('−')),
          RgStep(l10n.accAdvances, rpMoney(advances), op: op('−')),
          RgStep(l10n.accPaid, rpMoney(paid), op: op('−')),
        ];
        final big = narrow ? 34.0 : 44.0;

        Color dim(num v) => v == 0 ? AppColors.ink3 : AppColors.ink;
        Widget sum(num v) => RgNum(rpMoney(v), color: dim(v));

        final people = RgTable(
          key: const ValueKey('acc-payroll-staff'),
          empty: l10n.accNoStaff,
          rowHeight: 56,
          rowPad: 8,
          gap: narrow ? 8 : 12,
          minFlexWidth: narrow ? 132 : 140,
          columns: [
            RgCol(l10n.accEmployee),
            RgCol(l10n.accRate, width: narrow ? 126 : 150),
            RgCol(l10n.accAccrued, width: narrow ? 84 : 100, right: true),
            RgCol(l10n.accBonuses, width: narrow ? 70 : 84, right: true),
            RgCol(l10n.accDeductions, width: narrow ? 78 : 92, right: true),
            RgCol(l10n.accAdvances, width: narrow ? 70 : 84, right: true),
            RgCol(l10n.accPaid, width: narrow ? 82 : 100, right: true),
            RgCol(l10n.accLeft, width: narrow ? 86 : 104, right: true),
          ],
          rows: [
            for (final p in staff)
              RgRow(
                key: ValueKey('acc-staff-${p.s('userId')}'),
                selected: identical(p, person),
                onTap: () => setState(() => _picked = p.s('userId')),
                [
                  // «Официант · 12.5 ч»: the role, then the hours.
                  RgTwo(
                    p.s('name') ?? '—',
                    [
                      staffRolesLabel(context, rolesFromJson(p['roles'])),
                      if (p.i('minutes') > 0)
                        l10n.accHours((p.i('minutes') / 60).toStringAsFixed(1)),
                    ].where((x) => x.isNotEmpty).join(' · '),
                  ),
                  RgNum(
                    PayrollSection.rateLabel(l10n, p.o('rate')),
                    right: false,
                    size: 14,
                    weight: rgW6,
                    color: p.o('rate').has('kind')
                        ? AppColors.ink2
                        : AppColors.ink3,
                  ),
                  sum(p.n('accrued')),
                  sum(p.n('bonuses')),
                  sum(p.n('deductions')),
                  sum(p.n('advances')),
                  sum(p.n('paid')),
                  RgNum(
                    rpMoney(p.n('left')),
                    size: 16,
                    weight: rgW8,
                    color: p.n('left') < 0
                        ? AppColors.tintInk
                        : dim(p.n('left')),
                  ),
                ],
              ),
          ],
        );

        final records = RgTable(
          key: const ValueKey('acc-payroll-entries'),
          empty: l10n.rpNoData,
          rowHeight: 56,
          rowPad: 8,
          gap: 12,
          minFlexWidth: 130,
          columns: [
            RgCol(l10n.accDate.split(' (').first, width: 96),
            RgCol(l10n.accEmployee),
            RgCol(l10n.accType, width: 110),
            RgCol(l10n.accComment),
            RgCol(l10n.accAmount, width: 104, right: true),
            if (widget.canManage) const RgCol('', width: 48, right: true),
          ],
          rows: [
            for (final (p, e) in entries)
              RgRow([
                RgText(accDayLabel(e.s('date')), color: AppColors.ink2),
                RgText(
                  staffLabel(
                    context,
                    p.s('name') ?? '',
                    rolesFromJson(p['roles']),
                  ),
                ),
                e.has('deletedAt')
                    ? GlassChip(
                        label: l10n.accDeletedBadge,
                        kind: GlassChipKind.tint,
                      )
                    : RgText(kindLabel(e.s('kind')), weight: rgW6),
                RgText(
                  e.s('comment') ?? '',
                  size: 14,
                  weight: rgW6,
                  color: AppColors.ink2,
                  maxLines: 2,
                ),
                RgNum(rpMoney(e.n('amount')), size: 16, weight: rgW8),
                if (widget.canManage)
                  e.has('deletedAt')
                      ? null
                      : GlassIconButton(
                          icon: Icons.delete_outline,
                          tooltip: l10n.accDelete,
                          size: 44,
                          blur: false,
                          color: AppColors.tintInk,
                          onPressed: () => _deleteEntry(e),
                        ),
              ]),
          ],
        );

        return RgFill(
          minFill: 320,
          children: [
            RgCard(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              child: Row(
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: narrow ? 210 : 320),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RgText(
                          l10n.accLeft,
                          size: 16,
                          color: AppColors.ink2,
                          lh: 20,
                        ),
                        RgNum(
                          rpMoney(left),
                          key: const ValueKey('acc-payroll-left'),
                          size: big,
                          weight: rgW8,
                          lh: big + 4,
                          right: false,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: narrow ? 14 : 26),
                  if (adds) ...[
                    Text(
                      '=',
                      style: rgStyle(22, rgW6, color: AppColors.ink3, lh: 26),
                    ),
                    SizedBox(width: narrow ? 14 : 26),
                  ],
                  Expanded(child: RgFlow(steps: steps, numberSize: 19)),
                ],
              ),
            ),
            RgCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      RgPills<bool>(
                        key: const ValueKey('acc-payroll-tabs'),
                        flat: true,
                        value: _entries,
                        onChanged: (v) => setState(() => _entries = v),
                        pills: [
                          RgPill(false, l10n.staff, count: '${staff.length}'),
                          RgPill(
                            true,
                            l10n.accEntries,
                            count: '${entries.length}',
                          ),
                        ],
                      ),
                      const SizedBox(width: AppSpace.g6),
                      Expanded(
                        child: RgText(
                          l10n.accRatesNote,
                          size: 13,
                          weight: rgW6,
                          color: AppColors.ink3,
                          maxLines: 2,
                          align: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                  if (widget.tiles == null && actions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (hint != null)
                          RgText(
                            hint,
                            key: const ValueKey('acc-payroll-hint'),
                            size: 14,
                            weight: rgW6,
                            color: AppColors.ink2,
                          ),
                        for (final a in actions)
                          GlassPill(
                            key: ValueKey('acc-tile-${a.id}'),
                            label: a.sub == null
                                ? a.label
                                : '${a.label} · ${a.sub}',
                            icon: a.icon,
                            height: 44,
                            blur: false,
                            onPressed: a.onPressed,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Expanded(child: _entries ? records : people),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A payout, bonus or deduction for one person and the month on screen.
class PayrollEntryForm extends StatefulWidget {
  const PayrollEntryForm({
    super.key,
    required this.api,
    required this.person,
    required this.kind,
    required this.month,
    required this.now,
  });

  final AccountingApiService api;
  final ReportJson person;

  /// PAYOUT, BONUS or DEDUCTION.
  final String kind;

  /// YYYY-MM.
  final String month;
  final DateTime now;

  @override
  State<PayrollEntryForm> createState() => _PayrollEntryFormState();
}

class _PayrollEntryFormState extends State<PayrollEntryForm> {
  late final String _id = newMovementId();
  late final _amount = TextEditingController(
    text: widget.kind == 'PAYOUT' && widget.person.n('left') > 0
        ? Money.input(widget.person.n('left'))
        : '',
  );
  late final _date = TextEditingController(
    text: accDayLabel(accDay(widget.now)),
  );
  final _comment = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _date.dispose();
    _comment.dispose();
    super.dispose();
  }

  bool get _needsWhy => widget.kind != 'PAYOUT';

  bool get _ok =>
      accParseAmount(_amount.text) != null &&
      accParseDay(_date.text) != null &&
      (!_needsWhy || _comment.text.trim().isNotEmpty);

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.createEntry({
        'id': _id,
        'userId': widget.person.s('userId'),
        'month': widget.month,
        'kind': widget.kind,
        'amount': double.parse(
          accParseAmount(_amount.text)!.toStringAsFixed(2),
        ),
        'date': accParseDay(_date.text),
        if (_comment.text.trim().isNotEmpty) 'comment': _comment.text.trim(),
      });
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = apiErrorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final kind = switch (widget.kind) {
      'PAYOUT' => l10n.accPayout,
      'BONUS' => l10n.accBonus,
      _ => l10n.accDeduction,
    };
    final who = staffLabel(
      context,
      widget.person.s('name') ?? '',
      rolesFromJson(widget.person['roles']),
    );
    return AccFormScaffold(
      title: l10n.accEntryFor(kind, who),
      subtitle:
          '${l10n.accTab} · ${l10n.accPayroll.toLowerCase()} · '
          '${accMonthLabel(widget.month)}',
      saveKey: const ValueKey('acc-entry-save'),
      busy: _busy,
      error: _error,
      onSave: _ok ? _save : null,
      onChanged: () => setState(() {}),
      fields: [
        AccPadField(
          fieldKey: const ValueKey('acc-entry-amount'),
          label: l10n.accAmount,
          controller: _amount,
          kind: AccPadKind.amount,
        ),
        AccPadField(
          label: l10n.accDate,
          controller: _date,
          kind: AccPadKind.day,
          error: accParseDay(_date.text) == null ? l10n.accBadDate : null,
        ),
      ],
      sheet: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RgText(kind, size: 14, color: AppColors.ink2),
                    RgText(who, size: 20, weight: rgW8, lh: 26, maxLines: 2),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.g6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: RgStat(
                  label: l10n.accLeft,
                  value: rpMoney(widget.person.n('left')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          AccFormLabel(
            l10n.accComment,
            note: '${_comment.text.characters.length} / 500',
          ),
          const SizedBox(height: AppSpace.g3),
          GlassTextField(
            key: const ValueKey('acc-entry-comment'),
            controller: _comment,
            keyboardLabel: l10n.accComment,
            hintText: _needsWhy ? l10n.accSayWhy : null,
            maxLength: 500,
            minLines: 1,
            maxLines: 2,
            radius: AppRadius.tile,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 20,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
    );
  }
}
