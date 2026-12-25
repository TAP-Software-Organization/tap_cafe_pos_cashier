import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../services/accounting_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../reports/report_glass.dart';
import '../reports/report_kit.dart';
import 'accounting_expenses.dart';
import 'accounting_kit.dart';
import 'accounting_payroll.dart';
import 'accounting_profit.dart';

/// The tabs of «Бухгалтерия», in the cabinet's order.
enum AccSection { expenses, categories, recurring, profit, cash, payroll }

/// «Бухгалтерия» on the till (cashier 1.6.25, box 1.1.26; Rasul 9 Dec 2026:
/// «нужно добавить бухгалтерию тоже в локальный бокс»). The cabinet's six
/// tabs, answered by the box, so the cafe keeps its books with the internet
/// down. Everything is about this branch; company-wide expenses, categories
/// and salary rates are kept in the cabinet.
///
/// Reading needs `accounting.view` (or `.manage`); [canManage] —
/// `accounting.manage` — adds, changes and pays out. The box checks the same.
class AccountingTabScreen extends StatefulWidget {
  const AccountingTabScreen({
    super.key,
    this.api,
    this.canManage = false,
    this.now,
    this.initialSection,
  });

  final AccountingApiService? api;
  final bool canManage;

  /// Today, for tests; the till's clock otherwise.
  final DateTime? now;
  final AccSection? initialSection;

  @override
  State<AccountingTabScreen> createState() => _AccountingTabScreenState();
}

class _AccountingTabScreenState extends State<AccountingTabScreen> {
  late final AccountingApiService _api = widget.api ?? AccountingApiService();
  late AccSection _section = widget.initialSection ?? AccSection.expenses;
  late DateTime _month = _firstOf(widget.now ?? DateTime.now());
  int _refresh = 0;

  /// Красная «Добавить» правой колонки: раздел слушает и открывает форму.
  final _add = AccAddSignal();

  /// Плитки, которые ставит раздел («Зарплата»: действия над выбранным).
  final _tiles = AccTileSlot();

  @override
  void dispose() {
    _tiles.dispose();
    _add.dispose();
    super.dispose();
  }

  static DateTime _firstOf(DateTime d) => DateTime(d.year, d.month);

  String _label(AppLocalizations l10n, AccSection s) => switch (s) {
    AccSection.expenses => l10n.accExpenses,
    AccSection.categories => l10n.accCategories,
    AccSection.recurring => l10n.accRecurring,
    AccSection.profit => l10n.accProfit,
    AccSection.cash => l10n.accCash,
    AccSection.payroll => l10n.accPayroll,
  };

  bool get _usesMonth =>
      _section != AccSection.categories && _section != AccSection.recurring;

  void _shift(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final month = accMonth(_month);
    final key = Object.hash(month, _refresh);
    void changed() => setState(() => _refresh++);
    final now = widget.now ?? DateTime.now();

    final body = switch (_section) {
      AccSection.expenses => ExpensesSection(
        api: _api,
        month: month,
        reloadKey: key,
        canManage: widget.canManage,
        now: now,
        onChanged: changed,
        addSignal: _add,
      ),
      AccSection.categories => CategoriesSection(api: _api, reloadKey: key),
      AccSection.recurring => RecurringSection(
        api: _api,
        reloadKey: key,
        canManage: widget.canManage,
        now: now,
        onChanged: changed,
        addSignal: _add,
      ),
      AccSection.profit => ProfitSection(
        api: _api,
        month: _month,
        reloadKey: key,
        now: now,
      ),
      AccSection.cash => CashSection(api: _api, month: _month, reloadKey: key),
      AccSection.payroll => PayrollSection(
        api: _api,
        month: month,
        reloadKey: key,
        canManage: widget.canManage,
        now: now,
        onChanged: changed,
        tiles: _tiles,
      ),
    };

    final g = GlassLayout.of(context);
    // «Добавить» есть у расходов и у регулярных, и только с правом вести
    // бухгалтерию — как и раньше, когда кнопка стояла внутри раздела.
    final addKey = switch (_section) {
      AccSection.expenses => 'acc-add-expense',
      AccSection.recurring => 'acc-add-recurring',
      _ => null,
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(g.screenPad, 0, g.screenPad, g.screenPad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    // Вкладки — сегментом, как на макете GlassAccounting.
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: RgSegment<AccSection>(
                          key: const ValueKey('acc-sections'),
                          value: _section,
                          onChanged: (s) => setState(() {
                            _section = s;
                            _tiles.put(const []);
                          }),
                          items: [
                            for (final s in AccSection.values)
                              RgPill(s, _label(l10n, s)),
                          ],
                        ),
                      ),
                    ),
                    if (_usesMonth) ...[
                      const SizedBox(width: AppSpace.g3),
                      GlassIconButton(
                        key: const ValueKey('acc-month-prev'),
                        icon: Icons.chevron_left,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).previousMonthTooltip,
                        onPressed: () => _shift(-1),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: SizedBox(
                          width: 84,
                          child: Text(
                            accMonthLabel(month),
                            key: const ValueKey('acc-month'),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            style: rgStyle(17, rgW8, lh: 22),
                          ),
                        ),
                      ),
                      GlassIconButton(
                        key: const ValueKey('acc-month-next'),
                        icon: Icons.chevron_right,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).nextMonthTooltip,
                        onPressed: () => _shift(1),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpace.g4),
                Expanded(
                  // Высота под раздел: по ней список тянется до низа экрана.
                  child: LayoutBuilder(
                    builder: (context, box) => RgViewport(
                      height: box.maxHeight,
                      child: SingleChildScrollView(
                        child: KeyedSubtree(
                          key: ValueKey(_section),
                          child: body,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.g4),
          SizedBox(
            width: g.actionTileWideWidth,
            child: ValueListenableBuilder<List<AccTile>>(
              valueListenable: _tiles,
              builder: (context, tiles, _) => GlassActionColumn(
                children: [
                  // Плитки денег выключены, пока сотрудник не выбран: об
                  // этом сказано на их месте.
                  if (_section == AccSection.payroll && _tiles.hint != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      child: Text(
                        _tiles.hint!,
                        key: const ValueKey('acc-payroll-hint'),
                        textAlign: TextAlign.center,
                        maxLines: 4,
                        style: rgStyle(13, rgW6, color: AppColors.ink2, lh: 17),
                      ),
                    ),
                  if (_section == AccSection.payroll)
                    for (final t in tiles)
                      // Красная «Выплатить» — своей плиткой: под подписью
                      // белым стоит имя того, кому платят.
                      if (t.primary)
                        AccAddTile(
                          key: ValueKey('acc-tile-${t.id}'),
                          label: t.label,
                          sub: t.sub,
                          icon: t.icon,
                          onPressed: t.onPressed,
                        )
                      else
                        GlassActionTile.wide(
                          key: ValueKey('acc-tile-${t.id}'),
                          label: t.label,
                          count: t.sub,
                          icon: t.icon,
                          onPressed: t.onPressed,
                        ),
                  if (widget.canManage && addKey != null)
                    // Раздел не загрузился — добавлять некуда: плитка стоит
                    // выключенной.
                    ValueListenableBuilder<bool>(
                      valueListenable: _add.ready,
                      builder: (context, ready, _) => AccAddTile(
                        key: ValueKey(addKey),
                        // «Добавить расход» в две строки, как на макете; у
                        // регулярных — то же действие своим словом.
                        label: _section == AccSection.expenses
                            ? l10n.accAddExpense.replaceFirst(' ', '\n')
                            : l10n.repGlassAddRecurring,
                        onPressed: ready ? _add.fire : null,
                      ),
                    ),
                  GlassActionTile.wide(
                    label: l10n.reportRefresh,
                    icon: Icons.swap_vert,
                    onPressed: changed,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// «Статьи»: the company's categories, read-only on the till.
class CategoriesSection extends StatelessWidget {
  const CategoriesSection({
    super.key,
    required this.api,
    required this.reloadKey,
  });

  final AccountingApiService api;
  final Object reloadKey;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return AccLoader(
      load: () => api.categories(archived: true),
      reloadKey: reloadKey,
      builder: (context, data) {
        final rows = data.l('items');
        final narrow = GlassLayout.of(context).narrow;
        Widget explain(Widget mark, String text) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            mark,
            const SizedBox(height: 8),
            RgText(
              text,
              size: 14,
              weight: rgW6,
              color: AppColors.ink2,
              lh: 20,
              maxLines: 6,
            ),
          ],
        );
        // Макет GlassAccCategories: список слева до низа экрана, справа —
        // почему его нельзя править и что значат метки.
        final list = RgCard(
          key: const ValueKey('acc-categories-list'),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RgText(l10n.accCategories, size: 20, weight: rgW8, lh: 26),
              const SizedBox(height: 2),
              RgText(
                l10n.repGlassCategoriesSub(
                  rows.length,
                  rows.where((c) => c['accrual'] == true).length,
                  rows.where((c) => c['archived'] == true).length,
                ),
                size: 13,
                weight: rgW6,
                color: AppColors.ink3,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: RgTable(
                  empty: l10n.accNoCategories,
                  rowHeight: 46,
                  rowPad: 8,
                  gap: 12,
                  minFlexWidth: 100,
                  columns: [
                    RgCol(l10n.accCategory),
                    RgCol('', width: narrow ? 190 : 300, right: true),
                  ],
                  rows: [
                    for (final c in rows)
                      RgRow([
                        RgText(
                          accName(c),
                          size: 16,
                          color: c['archived'] == true
                              ? AppColors.ink3
                              : AppColors.ink,
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 2,
                          alignment: WrapAlignment.end,
                          children: [
                            if (c['accrual'] == true)
                              GlassChip(
                                label: l10n.accAccrual,
                                kind: GlassChipKind.soft,
                              ),
                            if (c['archived'] == true)
                              GlassChip(
                                label: l10n.accArchived,
                                kind: GlassChipKind.wait,
                              ),
                          ],
                        ),
                      ]),
                  ],
                ),
              ),
            ],
          ),
        );
        final legend = RgCard(
          key: const ValueKey('acc-categories-legend'),
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const GlassGlyph.of(
                    Icons.lock_outline,
                    size: 20,
                    color: AppColors.ink2,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: RgText(
                      l10n.repGlassReadOnly,
                      size: 16,
                      weight: rgW8,
                      lh: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              RgText(
                l10n.accCategoriesNote,
                weight: rgW6,
                color: AppColors.ink2,
                lh: 21,
                maxLines: 8,
              ),
              const SizedBox(height: 16),
              Container(height: 1, color: AppColors.hair),
              const SizedBox(height: 16),
              explain(
                GlassChip(label: l10n.accAccrual, kind: GlassChipKind.soft),
                l10n.repGlassAccrualExplain,
              ),
              const SizedBox(height: 16),
              explain(
                GlassChip(label: l10n.accArchived, kind: GlassChipKind.wait),
                l10n.repGlassArchivedExplain,
              ),
            ],
          ),
        );
        return RgFill(
          minFill: 420,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: list),
                const SizedBox(width: AppSpace.g4),
                SizedBox(
                  width: narrow ? 260 : 380,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SingleChildScrollView(child: legend),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// «Касса»: money taken from the till or put in it in the month — the till's
/// own rows (cash_movements), read-only here; written from the header's
/// «Касса» button in the open shift.
class CashSection extends StatelessWidget {
  const CashSection({
    super.key,
    required this.api,
    required this.month,
    required this.reloadKey,
  });

  final AccountingApiService api;
  final DateTime month;
  final Object reloadKey;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    String type(String? t) => switch (t) {
      'EXPENSE' => l10n.accTypeExpense,
      'SALARY_ADVANCE' => l10n.accTypeAdvance,
      'CASH_IN' => l10n.accTypeCashIn,
      'CASH_OUT' => l10n.accTypeCashOut,
      _ => t ?? '',
    };
    return AccLoader(
      load: () =>
          api.cashMovements(month, DateTime(month.year, month.month + 1)),
      reloadKey: reloadKey,
      builder: (context, data) {
        final rows = data.l('movements');
        final totals = data.o('totals');
        // Макет GlassAccCash, правая часть: четыре итога строкой и список
        // движений до низа экрана.
        return RgFill(
          children: [
            RgStats(
              key: const ValueKey('acc-cash-totals'),
              children: [
                for (final t in const [
                  'EXPENSE',
                  'SALARY_ADVANCE',
                  'CASH_IN',
                  'CASH_OUT',
                ])
                  RgStat(
                    label: '${type(t)} · × ${totals.o(t).i('count')}',
                    value: rpMoney(totals.o(t).n('amount')),
                  ),
              ],
            ),
            RgCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RgText(l10n.accCash, size: 16, weight: rgW8, lh: 20),
                  const SizedBox(height: 2),
                  // Под названием, а не за ним: на 1024 пояснение в одну
                  // строку с названием не входит.
                  RgText(
                    l10n.accCashNote,
                    size: 13,
                    weight: rgW6,
                    color: AppColors.ink3,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: RgTable(
                      key: const ValueKey('acc-cash-table'),
                      empty: l10n.accNoMovements,
                      rowHeight: 52,
                      rowPad: 8,
                      gap: 12,
                      minFlexWidth: 140,
                      columns: [
                        RgCol(l10n.accTime, width: 96),
                        RgCol(l10n.accType, width: 150),
                        RgCol(l10n.accComment),
                        RgCol(l10n.accAmount, width: 104, right: true),
                      ],
                      rows: [
                        for (final m in rows)
                          RgRow([
                            RgText(
                              rpWhen(m.at('createdAt')),
                              color: AppColors.ink2,
                            ),
                            RgTwo(
                              type(m.s('type')),
                              m.has('reversalOf') ? l10n.accReversal : null,
                            ),
                            RgText(
                              m.s('comment') ?? '',
                              size: 14,
                              weight: rgW6,
                              color: AppColors.ink2,
                              maxLines: 2,
                            ),
                            RgNum(
                              rpMoney(m.n('amount')),
                              size: 16,
                              weight: rgW8,
                              color: m.n('amount') < 0
                                  ? AppColors.tintInk
                                  : AppColors.ink,
                            ),
                          ]),
                      ],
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
}

/// A line of the expense or payroll list that says what the row is.
Widget accBadges(AppLocalizations l10n, ReportJson e) => Wrap(
  spacing: AppSpace.s2,
  runSpacing: 4,
  children: [
    if (e.has('templateId')) DsPill(label: l10n.accFromRecurring),
    if (e.has('salaryEntryId'))
      DsPill(label: l10n.accPayroll, tone: DsTone.info),
    if (e.has('deletedAt'))
      DsPill(label: l10n.accDeletedBadge, tone: DsTone.error),
  ],
);

/// Красная плитка «Добавить расход» с подписью в две строки (макет
/// GlassAccounting). Общая плитка действия пишет подпись одной строкой и
/// ужимает её; здесь подпись переносится и мельче 13 px не становится.
///
/// Она же — «Выплатить» зарплаты: под подписью вторая строка [sub], имя
/// того, кому платят, белым по красному.
class AccAddTile extends StatelessWidget {
  const AccAddTile({
    super.key,
    required this.label,
    this.onPressed,
    this.icon = Icons.add,
    this.sub,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData icon;

  /// Над кем действие; одной строкой, длинное — с многоточием.
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final g = GlassLayout.of(context);
    final enabled = onPressed != null;
    final fg = enabled ? AppColors.onBrand : AppColors.textFaint;
    final twoLines = label.contains('\n') || sub != null;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GlassGlyph.of(icon, size: twoLines ? 24 : 26, color: fg),
          SizedBox(height: twoLines ? 4 : 8),
          Text(
            label,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: rgStyle(
              g.narrow ? 13 : 14,
              enabled ? rgW8 : rgW7,
              color: fg,
              lh: twoLines ? 17 : 18,
            ),
          ),
          if (sub != null)
            Text(
              sub!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: rgStyle(12, rgW7, color: fg, lh: 16),
            ),
        ],
      ),
    );
    final height = twoLines && g.actionTileHeight < 86
        ? 86.0
        : g.actionTileHeight;
    if (!enabled) {
      return GlassSurface(
        radius: AppRadius.tile,
        width: g.actionTileWideWidth,
        height: height,
        child: content,
      );
    }
    final radius = BorderRadius.circular(AppRadius.tile);
    return Semantics(
      button: true,
      child: Container(
        width: g.actionTileWideWidth,
        height: height,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.brandTop, AppColors.brandBottom],
          ),
          boxShadow: AppShadow.primary,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: radius,
            splashColor: const Color(0x33FFFFFF),
            highlightColor: const Color(0x1AFFFFFF),
            child: content,
          ),
        ),
      ),
    );
  }
}
