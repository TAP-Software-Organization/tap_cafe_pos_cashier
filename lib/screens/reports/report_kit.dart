import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_json.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';

/// The pieces every report of the «Отчёты» tab is drawn from — the till's
/// copy of the cabinet's `components/reports/kit.tsx`: KPI cards, titled
/// panels, bar rows, day columns and a plain table.

String rpMoney(num v) => Money.format(v);

/// `07.12`
String rpDayMonth(DateTime t) =>
    '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}';

/// `07.12 14:05`
String rpWhen(DateTime? t) => t == null
    ? '—'
    : '${rpDayMonth(t)} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// A branch date `2026-12-07` as a day.
DateTime? rpYmd(String? ymd) {
  if (ymd == null) return null;
  final p = ymd.split('-');
  if (p.length != 3) return null;
  final y = int.tryParse(p[0]), m = int.tryParse(p[1]), d = int.tryParse(p[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

/// Short weekday name, Monday = 1.
String rpWeekdayShort(BuildContext context, int weekday) {
  final l10n = l10nOf(context);
  final names = [
    l10n.weekdayMonShort,
    l10n.weekdayTueShort,
    l10n.weekdayWedShort,
    l10n.weekdayThuShort,
    l10n.weekdayFriShort,
    l10n.weekdaySatShort,
    l10n.weekdaySunShort,
  ];
  return weekday >= 1 && weekday <= 7 ? names[weekday - 1] : '$weekday';
}

/// Fetches one report and draws it, and says what went wrong in words when it
/// cannot: "update the box" for a box older than 1.1.13 (it answers 404 to
/// every `/reports/*` route but the summary), the box's own reason for a
/// refusal, and a retry for everything else.
///
/// Asks again whenever [reloadKey] changes — the period, a filter, the
/// refresh button.
/// [T] is whatever the report is made of — the box's JSON for most of them,
/// a list of documents for the ones the stock routes answer with.
class ReportLoader<T> extends StatefulWidget {
  const ReportLoader({
    super.key,
    required this.load,
    required this.reloadKey,
    required this.builder,
  });

  final Future<T> Function() load;
  final Object reloadKey;
  final Widget Function(BuildContext context, T data) builder;

  @override
  State<ReportLoader<T>> createState() => _ReportLoaderState<T>();
}

class _ReportLoaderState<T> extends State<ReportLoader<T>> {
  T? _data;
  Object? _error;
  bool _loading = true;
  int _ask = 0;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(ReportLoader<T> old) {
    super.didUpdateWidget(old);
    if (old.reloadKey != widget.reloadKey) _fetch();
  }

  Future<void> _fetch() async {
    final ask = ++_ask;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.load();
      if (!mounted || ask != _ask) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || ask != _ask) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null) {
      return ReportProblem(error: error, onRetry: _fetch);
    }
    final data = _data;
    if (data == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSpace.s10),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Stack(
      children: [
        widget.builder(context, data),
        if (_loading)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 2),
          ),
      ],
    );
  }
}

/// The message in place of a report that could not be had.
class ReportProblem extends StatelessWidget {
  const ReportProblem({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final tooOld = error is BoxTooOld;
    final noHours = error is HoursNeedNewerBox;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: DsPanel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  tooOld ? Icons.system_update_alt : Icons.error_outline,
                  size: 36,
                  color: tooOld ? AppColors.textWarning : AppColors.textError,
                ),
                const SizedBox(height: AppSpace.s3),
                Text(
                  noHours
                      ? l10n.rpHoursBoxTooOldTitle
                      : tooOld
                      ? l10n.rpBoxTooOldTitle
                      : l10n.rpLoadFailed,
                  textAlign: TextAlign.center,
                  style: AppStyle.labelMd.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  noHours
                      ? l10n.rpHoursBoxTooOldBody
                      : tooOld
                      ? l10n.rpBoxTooOldBody
                      : apiErrorMessage(error),
                  textAlign: TextAlign.center,
                  style: AppStyle.paraSm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (!tooOld && onRetry != null) ...[
                  const SizedBox(height: AppSpace.s4),
                  DsButton(
                    label: l10n.reportRefresh,
                    icon: Icons.refresh,
                    onPressed: onRetry,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A vertical stack of report blocks with the report's own spacing.
class RpBody extends StatelessWidget {
  const RpBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpace.s4),
          children[i],
        ],
      ],
    );
  }
}

/// Two panels side by side on a wide screen, one under the other on a narrow.
class RpTwo extends StatelessWidget {
  const RpTwo({super.key, required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 900) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              left,
              const SizedBox(height: AppSpace.s4),
              right,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            const SizedBox(width: AppSpace.s4),
            Expanded(child: right),
          ],
        );
      },
    );
  }
}

class RpKpiGrid extends StatelessWidget {
  const RpKpiGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.s3,
      runSpacing: AppSpace.s3,
      children: children,
    );
  }
}

/// «Выручка» и «Получено денег» рядом, одной выделенной карточкой (Расул,
/// 24 дек 2026): закрывая смену, кафе сверяет ящик со второй цифрой, и искать
/// её среди десятка других не должно. Кабинет рисует ту же пару (MoneyPair).
class RpMoneyPair extends StatelessWidget {
  const RpMoneyPair({super.key, required this.revenue, required this.received});

  final RpKpi revenue;
  final RpKpi received;

  @override
  Widget build(BuildContext context) {
    return Container(
      // Ровно две карточки сетки с зазором между ними.
      width: 220 * 2 + AppSpace.s3,
      decoration: BoxDecoration(
        color: AppColors.backgroundTertiary,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        border: Border.all(color: AppColors.primary500, width: 1.5),
        boxShadow: AppShadow.xs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: revenue),
          Expanded(child: received),
        ],
      ),
    );
  }
}

/// A figure card: label, value, and either a hint or the change against the
/// previous period of the same length.
class RpKpi extends StatelessWidget {
  const RpKpi({
    super.key,
    required this.label,
    required this.value,
    this.hint,
    this.cur,
    this.prev,
    this.invert = false,
    this.tone = DsTone.neutral,
    this.inPair = false,
  });

  final String label;
  final String value;
  final String? hint;

  /// Половина [RpMoneyPair]: рамка у пары общая, а цифра крупнее.
  final bool inPair;

  /// This period's and the previous period's figure; with both, the card
  /// shows the change in per cent.
  final num? cur;
  final num? prev;

  /// A rise is bad news here (discounts, write-offs, couriers' cut).
  final bool invert;

  final DsTone tone;

  @override
  Widget build(BuildContext context) {
    Widget? delta;
    final c = cur, p = prev;
    if (c != null && p != null && p != 0) {
      final pct = (c - p) / p.abs() * 100;
      final up = pct >= 0;
      final good = invert ? !up : up;
      delta = Text(
        '${up ? '▲' : '▼'} ${pct.abs().toStringAsFixed(pct.abs() < 10 ? 1 : 0)}%',
        style: AppStyle.labelXs.copyWith(
          color: pct == 0
              ? AppColors.textTertiary
              : good
              ? AppColors.textSuccess
              : AppColors.textError,
        ),
      );
    }
    return Container(
      width: inPair ? null : 220,
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: inPair
          ? null
          : BoxDecoration(
              color: AppColors.backgroundTertiary,
              borderRadius: BorderRadius.circular(AppRadius.r12),
              border: Border.all(color: AppColors.borderDefault),
              boxShadow: AppShadow.xs,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: (inPair ? AppStyle.h3Semibold : AppStyle.h4Semibold)
                .copyWith(
                  color: tone == DsTone.brand
                      ? AppColors.textBrand
                      : tone == DsTone.error
                      ? AppColors.textError
                      : AppColors.textPrimary,
                ),
          ),
          if (delta != null || hint != null) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                if (delta != null) delta,
                if (delta != null && hint != null) const SizedBox(width: 6),
                if (hint != null)
                  Flexible(
                    child: Text(
                      hint!,
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A titled white panel.
class RpPanel extends StatelessWidget {
  const RpPanel({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DsPanel(
      title: title,
      subtitle: subtitle,
      trailing: trailing,
      child: child,
    );
  }
}

class RpEmpty extends StatelessWidget {
  const RpEmpty(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
      child: Text(
        text,
        style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
      ),
    );
  }
}

/// One row of a [RpBarList].
class RpBar {
  const RpBar({
    required this.label,
    required this.value,
    this.sub,
    this.color,
    this.children = const [],
    this.onOpen,
  });

  final String label;
  final double value;

  /// A small figure beside the label — how many orders, how many pieces.
  final String? sub;
  final Color? color;

  /// Rows that live inside this one — the categories of a folder. A row with
  /// children is a folder: its own figures are theirs added up, and it opens
  /// on a tap. On paper there is nothing to unfold, so they are simply
  /// printed under it, indented.
  final List<RpBar> children;

  /// Where the arrow at the end of the row leads, when it leads anywhere.
  final VoidCallback? onOpen;
}

/// Horizontal bars, longest first as given: a share of a whole.
///
/// A row with [RpBar.children] is a folder: it shows its own total and
/// unfolds on a tap into the rows inside it. A row with [RpBar.onOpen] ends
/// in an arrow that leads somewhere — the dishes of that category.
class RpBarList extends StatefulWidget {
  const RpBarList({
    super.key,
    required this.rows,
    this.format = rpMoney,
    this.empty,
  });

  final List<RpBar> rows;
  final String Function(num) format;
  final String? empty;

  @override
  State<RpBarList> createState() => _RpBarListState();
}

class _RpBarListState extends State<RpBarList> {
  /// Which folders are open, by their place in [RpBarList.rows]. Folders
  /// start closed: the point of them is a short list to read at a glance.
  final _open = <int>{};

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final format = widget.format;
    if (rows.isEmpty) return RpEmpty(widget.empty ?? l10nOf(context).rpNoData);
    final total = rows.fold<double>(0, (s, r) => s + r.value.abs());
    final max = rows.fold<double>(0, (m, r) => r.value > m ? r.value : m);
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          _bar(
            rows[i],
            total: total,
            max: max,
            format: format,
            folded: rows[i].children.isEmpty
                ? null
                : () => setState(
                    () => _open.contains(i) ? _open.remove(i) : _open.add(i),
                  ),
            isOpen: _open.contains(i),
          ),
          // The categories of an open folder, set in from its own bar and
          // measured against it rather than against the whole report: inside
          // a folder the question is which of these is the big one.
          if (_open.contains(i))
            Padding(
              padding: const EdgeInsets.only(left: AppSpace.s5),
              child: Column(
                children: [
                  for (final c in rows[i].children)
                    _bar(
                      c,
                      total: rows[i].value.abs(),
                      max: rows[i].children.fold<double>(
                        0,
                        (m, r) => r.value > m ? r.value : m,
                      ),
                      format: format,
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _bar(
    RpBar r, {
    required double total,
    required double max,
    required String Function(num) format,
    VoidCallback? folded,
    bool isOpen = false,
  }) {
    final bar = Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (folded != null)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpace.s1),
                  child: Icon(
                    isOpen ? Icons.expand_more : Icons.chevron_right,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
              Expanded(
                child: Text(
                  r.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.labelSm.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (r.sub != null)
                Padding(
                  padding: const EdgeInsets.only(left: AppSpace.s2),
                  child: Text(
                    r.sub!,
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
              const SizedBox(width: AppSpace.s3),
              Text(
                format(r.value),
                style: AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
              ),
              SizedBox(
                width: 52,
                child: Text(
                  total == 0
                      ? ''
                      : '${(r.value / total * 100).toStringAsFixed(0)}%',
                  textAlign: TextAlign.right,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
              // Says the row leads somewhere. A folder has its own
              // chevron at the front, which turns as it opens.
              if (r.onOpen != null)
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppColors.textTertiary,
                ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.r4),
            child: LinearProgressIndicator(
              value: max <= 0 ? 0 : (r.value / max).clamp(0, 1),
              minHeight: 8,
              backgroundColor: AppColors.backgroundSecondary,
              valueColor: AlwaysStoppedAnimation(
                r.color ?? AppColors.accentBrand,
              ),
            ),
          ),
        ],
      ),
    );
    // The whole row is the target, not just the little chevron: a finger on
    // a till is not a mouse pointer.
    if (folded == null && r.onOpen == null) return bar;
    return InkWell(
      onTap: folded ?? r.onOpen,
      borderRadius: BorderRadius.circular(AppRadius.r8),
      child: bar,
    );
  }
}

/// One column of [RpColumns].
class RpColumn {
  const RpColumn({required this.label, required this.value});

  final String label;
  final double value;
}

/// Vertical bars along a time axis — days, hours, weekdays — each with its
/// own figure above it.
class RpColumns extends StatelessWidget {
  const RpColumns({
    super.key,
    required this.data,
    this.height = 140,
    this.figure,
  });

  final List<RpColumn> data;
  final double height;

  /// What is printed over a bar; whole manats by default, since a column at
  /// thirty days is narrow.
  final String Function(double)? figure;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty || data.every((d) => d.value == 0)) {
      return RpEmpty(l10nOf(context).rpNoData);
    }
    final max = data.fold<double>(0, (m, d) => d.value > m ? d.value : m);
    // Past about twenty columns every label does not fit; every other one does.
    final every = data.length > 20 ? 2 : 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height + 18,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final d in data)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 18,
                        child: d.value == 0
                            ? null
                            : Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    figure?.call(d.value) ??
                                        d.value.round().toString(),
                                    maxLines: 1,
                                    style: AppStyle.paraXs.copyWith(
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Container(
                          height: d.value <= 0 || max <= 0
                              ? 2
                              : (d.value / max * height).clamp(4, height),
                          decoration: BoxDecoration(
                            color: d.value <= 0
                                ? AppColors.borderDefault
                                : AppColors.accentBrand,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(AppRadius.r4),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Container(height: 1, color: AppColors.borderDefault),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < data.length; i++)
              Expanded(
                child: Text(
                  i % every == 0 ? data[i].label : '',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// A column of [RpTable].
class RpCol {
  const RpCol(this.label, {this.numeric = false, this.flex = 2});

  final String label;
  final bool numeric;
  final int flex;
}

/// A plain table: a header, rows, and an optional totals line. Shows the
/// first [limit] rows and a button for the rest — a journal of five hundred
/// lines is not drawn all at once on a till.
class RpTable extends StatefulWidget {
  const RpTable({
    super.key,
    required this.columns,
    required this.rows,
    this.totals,
    this.empty,
    this.limit = 100,
  });

  final List<RpCol> columns;

  /// Each cell is a [String] or a ready [Widget].
  final List<List<Object?>> rows;

  /// One cell per column, null for blank.
  final List<String?>? totals;
  final String? empty;
  final int limit;

  @override
  State<RpTable> createState() => _RpTableState();
}

class _RpTableState extends State<RpTable> {
  late int _shown = widget.limit;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    if (widget.rows.isEmpty) return RpEmpty(widget.empty ?? l10n.rpNoData);
    final rows = widget.rows.take(_shown).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _line(
          [for (final c in widget.columns) c.label],
          AppStyle.labelXs.copyWith(color: AppColors.textTertiary),
          header: true,
        ),
        for (final r in rows)
          _line(r, AppStyle.paraSm.copyWith(color: AppColors.textPrimary)),
        if (widget.totals != null)
          _line(
            widget.totals!,
            AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
            header: true,
          ),
        // Рядом с «ещё сто» — «все»: Расул (17 дек 2026) смотрит блюда
        // целиком, вместе с теми, у кого доля в десятые доли процента.
        if (widget.rows.length > _shown)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s3),
            child: Center(
              child: Wrap(
                spacing: AppSpace.s2,
                children: [
                  DsButton(
                    label: l10n.rpShowMore(widget.rows.length - _shown),
                    onPressed: () => setState(() => _shown += widget.limit),
                  ),
                  DsButton(
                    label: l10n.rpShowAll(widget.rows.length),
                    variant: DsButtonVariant.ghost,
                    onPressed: () =>
                        setState(() => _shown = widget.rows.length),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _line(List<Object?> cells, TextStyle style, {bool header = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        color: header ? AppColors.backgroundDefault : null,
        border: const Border(bottom: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < widget.columns.length; i++)
            Expanded(
              flex: widget.columns[i].flex,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: _cell(
                  i < cells.length ? cells[i] : null,
                  style,
                  widget.columns[i].numeric,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(Object? v, TextStyle style, bool numeric) {
    if (v is Widget) {
      return Align(
        alignment: numeric ? Alignment.centerRight : Alignment.centerLeft,
        child: v,
      );
    }
    return Text(
      v == null ? '' : '$v',
      textAlign: numeric ? TextAlign.right : TextAlign.left,
      style: style,
    );
  }
}

/// A cell of two lines: the thing, and a quieter word about it.
class RpTwoLine extends StatelessWidget {
  const RpTwoLine(this.main, this.sub, {super.key, this.bold = false});

  final String main;
  final String? sub;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          main,
          style: (bold ? AppStyle.labelSm : AppStyle.paraSm).copyWith(
            color: AppColors.textPrimary,
          ),
        ),
        if (sub != null && sub!.isNotEmpty)
          Text(
            sub!,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
      ],
    );
  }
}

/// A figure in bold, or in red when it is a loss.
class RpStrong extends StatelessWidget {
  const RpStrong(this.text, {super.key, this.error = false});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.right,
      style: AppStyle.labelSm.copyWith(
        color: error ? AppColors.textError : AppColors.textPrimary,
      ),
    );
  }
}

/// Sum of one numeric field over rows.
double rpSum(List<ReportJson> rows, String key) =>
    rows.fold<double>(0, (s, r) => s + r.n(key));

/// Строка «название — значение»: из таких собран отчёт кассы за смену.
///
/// Живёт здесь, а не в самом отчёте, потому что печать на A4 обходит общие
/// кирпичи: своей строкой отчёт был бы на листе пустым заголовком.
class RpLine extends StatelessWidget {
  const RpLine(
    this.label,
    this.value, {
    super.key,
    this.strong = false,
    this.indent = false,
    this.color,
  });

  final String label;
  final String value;

  /// Итоговая строка: выделена и на экране, и на бумаге.
  final bool strong;

  /// Подпункт предыдущей строки.
  final bool indent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final base = strong ? AppStyle.labelSm : AppStyle.paraSm;
    final style = base.copyWith(
      color:
          color ?? (indent ? AppColors.textSecondary : AppColors.textPrimary),
    );
    return Padding(
      padding: EdgeInsets.only(
        left: indent ? AppSpace.s4 : 0,
        top: strong ? AppSpace.s2 : 2,
        bottom: 2,
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
