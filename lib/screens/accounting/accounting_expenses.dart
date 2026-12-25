import 'package:flutter/material.dart';

import '../../utils/money.dart';
import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../services/accounting_api_service.dart';
import '../../services/cash_movements_api_service.dart' show newMovementId;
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

/// «Расходы»: the branch's expenses of one month, the till's way of keeping
/// them — add, change, delete, take back.
class ExpensesSection extends StatefulWidget {
  const ExpensesSection({
    super.key,
    required this.api,
    required this.month,
    required this.reloadKey,
    required this.canManage,
    required this.now,
    required this.onChanged,
    this.addSignal,
  });

  final AccountingApiService api;

  /// «Добавить» из правой колонки вкладки. Без него (раздел стоит сам по
  /// себе) кнопка остаётся в разделе.
  final AccAddSignal? addSignal;

  /// YYYY-MM.
  final String month;
  final Object reloadKey;
  final bool canManage;
  final DateTime now;
  final VoidCallback onChanged;

  @override
  State<ExpensesSection> createState() => _ExpensesSectionState();
}

class _ExpensesSectionState extends State<ExpensesSection> {
  bool _deleted = false;

  /// Расходы месяца, как их отдал бокс: форма показывает их под собой.
  /// Записываются по ответу бокса вместе с месяцем, за который он ответил;
  /// пока бокс не ответил за выбранный месяц, под формой списка нет.
  ReportJson? _loaded;
  String? _loadedMonth;

  Future<ReportJson> _load() async {
    final month = widget.month;
    final deleted = _deleted;
    final data = await widget.api.expenses(month, deleted: deleted);
    if (mounted && month == widget.month && deleted == _deleted) {
      _loaded = deleted ? null : data;
      _loadedMonth = deleted ? null : month;
    }
    return data;
  }

  Future<void> _edit(ReportJson? expense) async {
    final ReportJson cats;
    try {
      cats = await widget.api.categories();
    } catch (err) {
      // Бокс не ответил: говорим об этом, а не молчим с необработанной
      // ошибкой.
      if (mounted) accToast(context, err);
      return;
    }
    if (!mounted) return;
    // Форма — во весь экран, по макету GlassAccExpenseNew; под ней тот же
    // список расходов месяца, что уже загружен.
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ExpenseForm(
          api: widget.api,
          categories: cats.l('items'),
          expense: expense,
          month: widget.month,
          now: widget.now,
          loaded: !_deleted && _loadedMonth == widget.month ? _loaded : null,
        ),
      ),
    );
    if (saved == true) widget.onChanged();
  }

  Future<void> _delete(ReportJson e) async {
    final l10n = l10nOfRead(context);
    if (!await accConfirm(context, l10n.accConfirmDelete, l10n.accDelete)) {
      return;
    }
    try {
      await widget.api.deleteExpense(e.s('id')!);
      widget.onChanged();
    } catch (err) {
      if (mounted) accToast(context, err);
    }
  }

  Future<void> _restore(ReportJson e) async {
    try {
      await widget.api.restoreExpense(e.s('id')!);
      widget.onChanged();
    } catch (err) {
      if (mounted) accToast(context, err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return AccAddListener(
      signal: widget.canManage ? widget.addSignal : null,
      onAdd: () => _edit(null),
      child: _list(l10n),
    );
  }

  Widget _list(AppLocalizations l10n) {
    return AccLoader(
      onReady: (ok) => widget.addSignal?.ready.value = ok,
      load: _load,
      reloadKey: Object.hash(widget.reloadKey, _deleted),
      builder: (context, data) {
        final rows = data.l('expenses');
        return RgFill(
          children: [
            // Макет GlassAccounting: итог месяца крупно, справа «Расходы /
            // Удалённые»; ниже список до низа экрана.
            RgCard(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RgText(
                          l10n.accTotal,
                          size: 16,
                          color: AppColors.ink2,
                          lh: 20,
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Flexible(
                              child: RgNum(
                                rpMoney(data.n('total')),
                                size: 40,
                                weight: rgW8,
                                lh: 46,
                                right: false,
                              ),
                            ),
                            const SizedBox(width: AppSpace.g6),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: RgText(
                                '× ${data.i('count')}',
                                size: 14,
                                color: AppColors.ink3,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.g5),
                  RgPills<bool>(
                    flat: true,
                    value: _deleted,
                    onChanged: (v) => setState(() => _deleted = v),
                    pills: [
                      RgPill(false, l10n.accExpenses),
                      RgPill(true, l10n.accShowDeleted),
                    ],
                  ),
                  if (widget.canManage && widget.addSignal == null) ...[
                    const SizedBox(width: AppSpace.g5),
                    DsButton.primary(
                      key: const ValueKey('acc-add-expense'),
                      label: l10n.accAddExpense,
                      icon: Icons.add,
                      onPressed: () => _edit(null),
                    ),
                  ],
                ],
              ),
            ),
            RgCard(
              padding: const EdgeInsets.all(16),
              child: RgTable(
                empty: l10n.accNoExpenses,
                rowHeight: 60,
                headHeight: 28,
                gap: 12,
                minFlexWidth: 150,
                columns: [
                  RgCol(l10n.accPaidOn.split(' (').first, width: 102),
                  RgCol(l10n.accCategory, width: 200),
                  RgCol(l10n.accComment),
                  RgCol(l10n.accAmount, width: 112, right: true),
                  if (widget.canManage)
                    const RgCol('', width: 100, right: true),
                ],
                rows: [
                  for (final e in rows)
                    RgRow([
                      RgText(accDayLabel(e.s('paidOn')), color: AppColors.ink2),
                      RgTwo(
                        accName(e.o('category')),
                        e.s('periodMonth') != null &&
                                e
                                        .s('paidOn')
                                        ?.startsWith(e.s('periodMonth')!) !=
                                    true
                            ? '– ${accMonthLabel(e.s('periodMonth'))}'
                            : null,
                        weight: rgW8,
                      ),
                      Row(
                        children: [
                          if (e.s('comment') != null)
                            Flexible(
                              child: RgText(
                                e.s('comment')!,
                                size: 14,
                                weight: rgW6,
                                color: AppColors.ink2,
                              ),
                            ),
                          if (e.has('templateId')) ...[
                            const SizedBox(width: 10),
                            GlassChip(label: l10n.accFromRecurring),
                          ],
                          if (e.has('salaryEntryId')) ...[
                            const SizedBox(width: 10),
                            GlassChip(
                              label: l10n.accPayroll,
                              kind: GlassChipKind.time,
                            ),
                          ],
                          if (e.has('deletedAt')) ...[
                            const SizedBox(width: 10),
                            GlassChip(
                              label: l10n.accDeletedBadge,
                              kind: GlassChipKind.tint,
                            ),
                          ],
                        ],
                      ),
                      RgNum(rpMoney(e.n('amount')), size: 16, weight: rgW8),
                      if (widget.canManage) _actions(e),
                    ]),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _actions(ReportJson e) {
    final l10n = l10nOf(context);
    // A payout's expense moves only with its payout («Зарплата»).
    if (e.has('salaryEntryId')) {
      return Tooltip(
        message: l10n.accSalaryRow,
        child: const Padding(
          padding: EdgeInsets.only(right: 38),
          child: GlassGlyph.of(
            Icons.lock_outline,
            size: 18,
            color: AppColors.ink3,
          ),
        ),
      );
    }
    if (e.has('deletedAt')) {
      return GlassPill(
        label: l10n.accRestore,
        height: 44,
        horizontalPadding: 12,
        blur: false,
        onPressed: () => _restore(e),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassIconButton(
          icon: Icons.edit_outlined,
          tooltip: l10n.accEditExpense,
          size: 44,
          blur: false,
          onPressed: () => _edit(e),
        ),
        const SizedBox(width: 6),
        GlassIconButton(
          icon: Icons.delete_outline,
          tooltip: l10n.accDelete,
          size: 44,
          blur: false,
          color: AppColors.tintInk,
          onPressed: () => _delete(e),
        ),
      ],
    );
  }
}

/// Add or change one expense. A new one carries the till's own id, so a
/// second press after a dropped answer finds the row it made.
class ExpenseForm extends StatefulWidget {
  const ExpenseForm({
    super.key,
    required this.api,
    required this.categories,
    required this.month,
    required this.now,
    this.expense,
    this.loaded,
  });

  final AccountingApiService api;
  final List<ReportJson> categories;
  final ReportJson? expense;

  /// Расходы месяца с экрана, откуда форму открыли: список под формой.
  final ReportJson? loaded;
  final String month;
  final DateTime now;

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  late final String _id = newMovementId();
  late String? _category = widget.expense?.o('category').s('id');
  late final _amount = TextEditingController(
    text: widget.expense == null
        ? ''
        : Money.input(widget.expense!.n('amount')),
  );
  late final _paidOn = TextEditingController(
    text: accDayLabel(
      widget.expense?.s('paidOn') ??
          (accMonth(widget.now) == widget.month
              ? accDay(widget.now)
              : '${widget.month}-01'),
    ),
  );
  late final _period = TextEditingController(
    text: widget.expense == null
        ? ''
        : accMonthLabel(widget.expense!.s('periodMonth')),
  );
  late final _comment = TextEditingController(
    text: widget.expense?.s('comment') ?? '',
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _paidOn.dispose();
    _period.dispose();
    _comment.dispose();
    super.dispose();
  }

  String? get _periodValue =>
      _period.text.trim().isEmpty ? null : accParseMonth(_period.text);

  bool get _ok =>
      _category != null &&
      accParseAmount(_amount.text) != null &&
      accParseDay(_paidOn.text) != null &&
      (_period.text.trim().isEmpty || _periodValue != null);

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final body = expenseBody(
        id: widget.expense == null ? _id : null,
        categoryId: _category!,
        amount: accParseAmount(_amount.text)!,
        paidOn: accParseDay(_paidOn.text)!,
        periodMonth: _periodValue,
        comment: _comment.text,
      );
      if (widget.expense == null) {
        await widget.api.createExpense(body);
      } else {
        await widget.api.updateExpense(widget.expense!.s('id')!, body);
      }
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
    final current = widget.expense?.o('category').s('id');
    final live = [
      for (final c in widget.categories)
        if (c['archived'] != true || c.s('id') == current) c,
    ];
    final loaded = widget.loaded;
    return AccFormScaffold(
      title: widget.expense == null ? l10n.accAddExpense : l10n.accEditExpense,
      subtitle:
          '${l10n.accTab} · ${l10n.accExpenses.toLowerCase()} · '
          '${accMonthLabel(widget.month)}',
      saveKey: const ValueKey('acc-expense-save'),
      busy: _busy,
      error: _error,
      onSave: _ok ? _save : null,
      onChanged: () => setState(() {}),
      fields: [
        AccPadField(
          fieldKey: const ValueKey('acc-expense-amount'),
          label: l10n.accAmount,
          controller: _amount,
          kind: AccPadKind.amount,
        ),
        AccPadField(
          label: l10n.accPaidOn,
          controller: _paidOn,
          kind: AccPadKind.day,
          error: accParseDay(_paidOn.text) == null ? l10n.accBadDate : null,
        ),
        AccPadField(
          label: l10n.accPeriodMonth,
          controller: _period,
          kind: AccPadKind.month,
          hint: l10n.accPeriodMonthHint,
          error: _period.text.trim().isNotEmpty && _periodValue == null
              ? l10n.accBadMonth
              : null,
        ),
      ],
      sheet: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AccFormLabel(l10n.accCategory),
          const SizedBox(height: AppSpace.g4),
          if (live.isEmpty)
            AccNote(l10n.accNoCategories)
          else
            AccChoiceGrid<String>(
              choices: [
                for (final c in live) AccChoice(c.s('id')!, accName(c)),
              ],
              selected: _category,
              onSelected: (v) => setState(() => _category = v),
            ),
          const SizedBox(height: 18),
          AccFormLabel(
            l10n.accComment,
            note: '${_comment.text.characters.length} / 500',
          ),
          const SizedBox(height: AppSpace.g3),
          GlassTextField(
            key: const ValueKey('acc-expense-comment'),
            controller: _comment,
            keyboardLabel: l10n.accComment,
            maxLength: 500,
            minLines: 1,
            maxLines: 3,
            radius: AppRadius.tile,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 20,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      below: loaded == null
          ? null
          : ExpenseJournal(loaded, month: widget.month),
    );
  }
}

/// Расходы месяца списком под формой: день, статья с пометками, комментарий,
/// сумма.
class ExpenseJournal extends StatelessWidget {
  const ExpenseJournal(this.data, {super.key, required this.month});

  final ReportJson data;
  final String month;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final rows = data.l('expenses');
    return RgCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 32,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  Expanded(
                    child: RgHead(
                      title: l10n.accExpenses,
                      sub: accMonthLabel(month),
                    ),
                  ),
                  RgText(
                    l10n.accTotal,
                    size: 13,
                    weight: rgW6,
                    color: AppColors.ink3,
                  ),
                  const SizedBox(width: AppSpace.g4),
                  RgText(rpMoney(data.n('total')), size: 16, weight: rgW8),
                  const SizedBox(width: AppSpace.g4),
                  RgText(
                    '× ${data.i('count')}',
                    size: 13,
                    weight: rgW6,
                    color: AppColors.ink3,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: rows.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(6),
                    child: RgText(
                      l10n.accNoExpenses,
                      size: 14,
                      weight: rgW6,
                      color: AppColors.ink3,
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.zero,
                    itemExtent: 58,
                    itemCount: rows.length,
                    itemBuilder: (context, i) {
                      final e = rows[i];
                      final other =
                          e.s('periodMonth') != null &&
                          e.s('paidOn')?.startsWith(e.s('periodMonth')!) !=
                              true;
                      final sub = [
                        ?e.s('comment'),
                        if (other) '→ ${accMonthLabel(e.s('periodMonth'))}',
                      ].join(' · ');
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          border: i == rows.length - 1
                              ? null
                              : const Border(
                                  bottom: BorderSide(color: AppColors.hair),
                                ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 96,
                              child: RgText(
                                accDayLabel(e.s('paidOn')),
                                size: 14,
                                color: AppColors.ink2,
                              ),
                            ),
                            const SizedBox(width: AppSpace.g5),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: RgText(
                                          accName(e.o('category')),
                                          lh: 19,
                                        ),
                                      ),
                                      if (e.has('templateId')) ...[
                                        const SizedBox(width: 10),
                                        GlassChip(label: l10n.accFromRecurring),
                                      ],
                                      if (e.has('salaryEntryId')) ...[
                                        const SizedBox(width: 10),
                                        GlassChip(
                                          label: l10n.accPayroll,
                                          kind: GlassChipKind.time,
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (sub.isNotEmpty)
                                    RgText(
                                      rpScreenText(sub),
                                      size: 13,
                                      weight: rgW6,
                                      color: AppColors.ink3,
                                      lh: 16,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpace.g5),
                            RgText(
                              rpMoney(e.n('amount')),
                              size: 16,
                              weight: rgW8,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// «Регулярные»: what the branch pays every month (rent, internet). Each
/// month's row is made by itself, on the box and in the cabinet alike.
class RecurringSection extends StatelessWidget {
  const RecurringSection({
    super.key,
    required this.api,
    required this.reloadKey,
    required this.canManage,
    required this.now,
    required this.onChanged,
    this.addSignal,
  });

  final AccountingApiService api;
  final Object reloadKey;
  final bool canManage;
  final DateTime now;
  final VoidCallback onChanged;

  /// «Добавить» из правой колонки вкладки; без него кнопка стоит в разделе.
  final AccAddSignal? addSignal;

  Future<void> _add(BuildContext context) async {
    final ReportJson cats;
    try {
      cats = await api.categories();
    } catch (err) {
      if (context.mounted) accToast(context, err);
      return;
    }
    if (!context.mounted) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            TemplateForm(api: api, categories: cats.l('items'), now: now),
      ),
    );
    if (saved == true) onChanged();
  }

  Future<void> _stop(BuildContext context, ReportJson t) async {
    final l10n = l10nOfRead(context);
    if (!await accConfirm(context, l10n.accConfirmStop, l10n.accStop)) return;
    try {
      await api.stopTemplate(t.s('id')!);
      onChanged();
    } catch (err) {
      if (context.mounted) accToast(context, err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return AccAddListener(
      signal: canManage ? addSignal : null,
      onAdd: () => _add(context),
      child: _list(context, l10n),
    );
  }

  Widget _list(BuildContext context, AppLocalizations l10n) {
    return AccLoader(
      onReady: (ok) => addSignal?.ready.value = ok,
      load: () => api.templates(),
      reloadKey: reloadKey,
      builder: (context, data) {
        final rows = data.l('items');
        final narrow = GlassLayout.of(context).narrow;
        // Макет GlassAccRecurring: одна карточка до низа экрана — название,
        // пояснение и список; остановленный расход серый, с меткой.
        return RgFill(
          minFill: 320,
          children: [
            RgCard(
              key: const ValueKey('acc-recurring-list'),
              padding: const EdgeInsets.all(18),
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
                            RgText(
                              l10n.accRecurring,
                              size: 20,
                              weight: rgW8,
                              lh: 26,
                            ),
                            const SizedBox(height: 2),
                            RgText(
                              l10n.accRecurringNote,
                              size: 13,
                              weight: rgW6,
                              color: AppColors.ink3,
                              maxLines: 2,
                            ),
                          ],
                        ),
                      ),
                      if (canManage && addSignal == null) ...[
                        const SizedBox(width: AppSpace.g5),
                        DsButton.primary(
                          key: const ValueKey('acc-add-recurring'),
                          label: l10n.accAddRecurring,
                          icon: Icons.add,
                          onPressed: () => _add(context),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: RgTable(
                      empty: l10n.accNoTemplates,
                      rowHeight: 60,
                      rowPad: 8,
                      gap: 14,
                      minFlexWidth: 120,
                      columns: [
                        RgCol(l10n.accCategory, width: narrow ? 130 : 180),
                        RgCol(l10n.accMonth, width: narrow ? 230 : 290),
                        RgCol(l10n.accComment),
                        RgCol(l10n.accAmount, width: 110, right: true),
                        if (canManage) const RgCol('', width: 148, right: true),
                      ],
                      rows: [for (final t in rows) _row(context, l10n, t)],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  RgRow _row(BuildContext context, AppLocalizations l10n, ReportJson t) {
    final stopped = t['stopped'] == true;
    final ink = stopped ? AppColors.ink3 : AppColors.ink;
    return RgRow(key: ValueKey('acc-template-${t.s('id')}'), [
      RgText(accName(t.o('category')), color: ink),
      RgTwo(
        l10n.accEveryMonth(t.i('dayOfMonth')),
        t.has('endMonth')
            ? l10n.accFromTo(
                accMonthLabel(t.s('startMonth')),
                accMonthLabel(t.s('endMonth')),
              )
            : l10n.accFromOn(accMonthLabel(t.s('startMonth'))),
        weight: rgW6,
        color: ink,
      ),
      stopped
          ? GlassChip(label: l10n.accStopped, kind: GlassChipKind.wait)
          : RgText(
              t.s('comment') ?? '',
              size: 14,
              weight: rgW6,
              color: AppColors.ink2,
              maxLines: 2,
            ),
      RgNum(rpMoney(t.n('amount')), size: 17, weight: rgW8, color: ink),
      if (canManage)
        stopped
            ? null
            : GlassPill(
                label: l10n.accStop,
                icon: Icons.stop_circle_outlined,
                height: 44,
                horizontalPadding: 14,
                blur: false,
                onPressed: () => _stop(context, t),
              ),
    ]);
  }
}

class TemplateForm extends StatefulWidget {
  const TemplateForm({
    super.key,
    required this.api,
    required this.categories,
    required this.now,
  });

  final AccountingApiService api;
  final List<ReportJson> categories;
  final DateTime now;

  @override
  State<TemplateForm> createState() => _TemplateFormState();
}

class _TemplateFormState extends State<TemplateForm> {
  late final String _id = newMovementId();
  String? _category;
  final _amount = TextEditingController();
  final _day = TextEditingController(text: '1');
  late final _start = TextEditingController(
    text: accMonthLabel(accMonth(widget.now)),
  );
  final _end = TextEditingController();
  final _comment = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_amount, _day, _start, _end, _comment]) {
      c.dispose();
    }
    super.dispose();
  }

  int? get _dayValue {
    final d = int.tryParse(_day.text.trim());
    return d != null && d >= 1 && d <= 31 ? d : null;
  }

  bool get _ok =>
      _category != null &&
      accParseAmount(_amount.text) != null &&
      _dayValue != null &&
      accParseMonth(_start.text) != null &&
      (_end.text.trim().isEmpty || accParseMonth(_end.text) != null);

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.createTemplate({
        'id': _id,
        'categoryId': _category,
        'amount': double.parse(
          accParseAmount(_amount.text)!.toStringAsFixed(2),
        ),
        'dayOfMonth': _dayValue,
        'startMonth': accParseMonth(_start.text),
        if (_end.text.trim().isNotEmpty) 'endMonth': accParseMonth(_end.text),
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
    final live = [
      for (final c in widget.categories)
        if (c['archived'] != true) c,
    ];
    return AccFormScaffold(
      title: l10n.accAddRecurring,
      subtitle: '${l10n.accTab} · ${l10n.accRecurring.toLowerCase()}',
      saveKey: const ValueKey('acc-template-save'),
      busy: _busy,
      error: _error,
      onSave: _ok ? _save : null,
      onChanged: () => setState(() {}),
      fields: [
        AccPadField(
          fieldKey: const ValueKey('acc-template-amount'),
          label: l10n.accAmount,
          controller: _amount,
          kind: AccPadKind.amount,
        ),
        AccPadField(
          label: l10n.accDayOfMonth,
          controller: _day,
          kind: AccPadKind.number,
        ),
        AccPadField(
          label: l10n.accStartMonth,
          controller: _start,
          kind: AccPadKind.month,
          error: accParseMonth(_start.text) == null ? l10n.accBadMonth : null,
        ),
        AccPadField(
          label: l10n.accEndMonth,
          controller: _end,
          kind: AccPadKind.month,
        ),
      ],
      sheet: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AccFormLabel(l10n.accCategory),
          const SizedBox(height: AppSpace.g4),
          if (live.isEmpty)
            AccNote(l10n.accNoCategories)
          else
            AccChoiceGrid<String>(
              choices: [
                for (final c in live) AccChoice(c.s('id')!, accName(c)),
              ],
              selected: _category,
              onSelected: (v) => setState(() => _category = v),
            ),
          const SizedBox(height: 18),
          AccFormLabel(
            l10n.accComment,
            note: '${_comment.text.characters.length} / 500',
          ),
          const SizedBox(height: AppSpace.g3),
          GlassTextField(
            controller: _comment,
            keyboardLabel: l10n.accComment,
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
          const SizedBox(height: 18),
          AccNote(l10n.accRecurringNote),
        ],
      ),
    );
  }
}
