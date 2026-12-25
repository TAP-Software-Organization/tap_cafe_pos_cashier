import 'package:flutter/material.dart';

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
class PayrollSection extends StatelessWidget {
  const PayrollSection({
    super.key,
    required this.api,
    required this.month,
    required this.reloadKey,
    required this.canManage,
    required this.now,
    required this.onChanged,
  });

  final AccountingApiService api;

  /// YYYY-MM.
  final String month;
  final Object reloadKey;
  final bool canManage;
  final DateTime now;
  final VoidCallback onChanged;

  static String rateLabel(AppLocalizations l10n, ReportJson rate) {
    if (!rate.has('kind')) return l10n.accNoRate;
    return switch (rate.s('kind')) {
      'MONTHLY' => l10n.accRateMonthly(rpMoney(rate.n('amount'))),
      'HOURLY' => l10n.accRateHourly(rpMoney(rate.n('amount'))),
      _ => l10n.accRateNone,
    };
  }

  Future<void> _entry(
    BuildContext context,
    ReportJson person,
    String kind,
  ) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PayrollEntryForm(
          api: api,
          person: person,
          kind: kind,
          month: month,
          now: now,
        ),
      ),
    );
    if (saved == true) onChanged();
  }

  Future<void> _advance(BuildContext context, ReportJson person) async {
    final saved = await showTillCashSheet(
      context,
      type: CashMovementType.salaryAdvance,
      staffId: person.s('userId'),
    );
    if (saved != null) onChanged();
  }

  Future<void> _deleteEntry(BuildContext context, ReportJson e) async {
    final l10n = l10nOfRead(context);
    if (!await accConfirm(context, l10n.accConfirmDelete, l10n.accDelete)) {
      return;
    }
    try {
      await api.deleteEntry(e.s('id')!);
      onChanged();
    } catch (err) {
      if (context.mounted) accToast(context, err);
    }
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
    final actions = canManage || canAdvance;
    final l10n = l10nOf(context);
    String kindLabel(String? k) => switch (k) {
      'PAYOUT' => l10n.accPaid,
      'BONUS' => l10n.accBonus,
      'DEDUCTION' => l10n.accDeduction,
      _ => k ?? '',
    };
    return AccLoader(
      load: () => api.payroll(month),
      reloadKey: reloadKey,
      builder: (context, data) {
        final staff = data.l('staff');
        final t = data.o('totals');
        final entries = [
          for (final p in staff)
            for (final e in p.l('entries')) (p, e),
        ];
        return RpBody(
          children: [
            AccNote(l10n.accRatesNote),
            RpKpiGrid(
              children: [
                RpKpi(label: l10n.accAccrued, value: rpMoney(t.n('accrued'))),
                RpKpi(label: l10n.accBonuses, value: rpMoney(t.n('bonuses'))),
                RpKpi(
                  label: l10n.accDeductions,
                  value: rpMoney(t.n('deductions')),
                ),
                RpKpi(label: l10n.accAdvances, value: rpMoney(t.n('advances'))),
                RpKpi(label: l10n.accPaid, value: rpMoney(t.n('paid'))),
                RpKpi(
                  key: const ValueKey('acc-payroll-left'),
                  label: l10n.accLeft,
                  value: rpMoney(t.n('left')),
                ),
              ],
            ),
            RpPanel(
              title: l10n.accPayroll,
              child: RpTable(
                empty: l10n.accNoStaff,
                columns: [
                  RpCol(l10n.accEmployee, flex: 3),
                  RpCol(l10n.accRate, flex: 2),
                  RpCol(l10n.accAccrued, numeric: true),
                  RpCol(l10n.accBonuses, numeric: true),
                  RpCol(l10n.accDeductions, numeric: true),
                  RpCol(l10n.accAdvances, numeric: true),
                  RpCol(l10n.accPaid, numeric: true),
                  RpCol(l10n.accLeft, numeric: true),
                  if (actions) const RpCol('', flex: 3),
                ],
                rows: [
                  for (final p in staff)
                    [
                      // «Официант · 12.5 ч»: the role, then the hours.
                      RpTwoLine(
                        p.s('name') ?? '—',
                        [
                          staffRolesLabel(context, rolesFromJson(p['roles'])),
                          if (p.i('minutes') > 0)
                            l10n.accHours(
                              (p.i('minutes') / 60).toStringAsFixed(1),
                            ),
                        ].where((x) => x.isNotEmpty).join(' · '),
                        bold: true,
                      ),
                      rateLabel(l10n, p.o('rate')),
                      rpMoney(p.n('accrued')),
                      rpMoney(p.n('bonuses')),
                      rpMoney(p.n('deductions')),
                      rpMoney(p.n('advances')),
                      rpMoney(p.n('paid')),
                      RpStrong(rpMoney(p.n('left')), error: p.n('left') < 0),
                      if (actions)
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            if (canAdvance)
                              DsButton(
                                size: DsButtonSize.sm,
                                label: l10n.accAdvance,
                                onPressed: () => _advance(context, p),
                              ),
                            if (canManage) ...[
                              // Не красная: таких кнопок по одной на
                              // сотрудника, а красный на экране один.
                              DsButton(
                                size: DsButtonSize.sm,
                                variant: DsButtonVariant.stroke,
                                label: l10n.accPayout,
                                onPressed: () => _entry(context, p, 'PAYOUT'),
                              ),
                              DsButton(
                                size: DsButtonSize.sm,
                                label: l10n.accBonus,
                                onPressed: () => _entry(context, p, 'BONUS'),
                              ),
                              DsButton(
                                size: DsButtonSize.sm,
                                label: l10n.accDeduction,
                                onPressed: () =>
                                    _entry(context, p, 'DEDUCTION'),
                              ),
                            ],
                          ],
                        ),
                    ],
                ],
              ),
            ),
            if (entries.isNotEmpty)
              RpPanel(
                title: l10n.accEntries,
                child: RpTable(
                  columns: [
                    RpCol(l10n.accDate.split(' (').first),
                    RpCol(l10n.accEmployee, flex: 3),
                    RpCol(l10n.accType),
                    RpCol(l10n.accComment, flex: 3),
                    RpCol(l10n.accAmount, numeric: true),
                    if (canManage) const RpCol('', flex: 1),
                  ],
                  rows: [
                    for (final (p, e) in entries)
                      [
                        accDayLabel(e.s('date')),
                        staffLabel(
                          context,
                          p.s('name') ?? '',
                          rolesFromJson(p['roles']),
                        ),
                        e.has('deletedAt')
                            ? DsPill(
                                label: l10n.accDeletedBadge,
                                tone: DsTone.error,
                              )
                            : kindLabel(e.s('kind')),
                        e.s('comment') ?? '',
                        RpStrong(rpMoney(e.n('amount'))),
                        if (canManage)
                          e.has('deletedAt')
                              ? const SizedBox.shrink()
                              : GlassIconButton(
                                  icon: Icons.delete_outline,
                                  tooltip: l10n.accDelete,
                                  size: 44,
                                  blur: false,
                                  color: AppColors.tintInk,
                                  onPressed: () => _deleteEntry(context, e),
                                ),
                      ],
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
        ? widget.person.n('left').toStringAsFixed(2)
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
