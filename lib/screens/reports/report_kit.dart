import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_json.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';

/// The pieces every report of the «Отчёты» tab is drawn from — the till's
/// copy of the cabinet's `components/reports/kit.tsx`: KPI cards, titled
/// panels, bar rows, day columns and a plain table.

String rpMoney(num v) => Money.format(v);

/// Сумма для печатного листа: всегда два знака — `12.00 m`.
///
/// Экран нулевые копейки прячет ([rpMoney]), бумага — нет: лист читают как
/// чек, и колонка сумм на нём стоит ровно. Всё, что печать забирает из
/// дерева ([RpPaperOnly], [RpKpi], [RpLine], [RpTable], [RpBarList],
/// [RpColumns]), считает суммы этой функцией.
String rpPaperMoney(num v) => '${v.toStringAsFixed(2)} ${Money.currency}';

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

/// «Идёт загрузка» отчёта — наружу, для плиток вкладки. Пока бокс отвечает
/// заново, на экране стоят прежние цифры, а подпись периода уже новая:
/// «Печать» в эти секунды положила бы на лист старые цифры под новым
/// периодом, поэтому вкладка её на это время выключает.
///
/// Считает загрузчики, которые сейчас ждут бокс; слушателей зовёт после
/// кадра — загрузчик сообщает о себе из initState и didUpdateWidget.
class ReportBusy extends ChangeNotifier implements ValueListenable<bool> {
  int _waiting = 0;
  bool _gone = false;

  /// Хотя бы один отчёт на экране ещё ждёт ответа.
  @override
  bool get value => _waiting > 0;

  void _add(int by) {
    final was = value;
    _waiting += by;
    if (_waiting < 0) _waiting = 0;
    if (was == value) return;
    scheduleMicrotask(() {
      if (!_gone) notifyListeners();
    });
  }

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }
}

/// Кладёт [ReportBusy] над отчётом: загрузчики под ним сообщают о себе.
class ReportBusyScope extends InheritedWidget {
  const ReportBusyScope({super.key, required this.busy, required super.child});

  final ReportBusy busy;

  static ReportBusy? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ReportBusyScope>()?.busy;

  @override
  bool updateShouldNotify(ReportBusyScope old) => old.busy != busy;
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

  /// Кому сказано, что этот загрузчик ждёт бокс; null — никому.
  ReportBusy? _told;

  /// «Жду бокс» / «дождался» — вкладке, если она слушает. Один раз на
  /// каждое состояние, сколько бы запросов ни перекрылось.
  void _tell(bool waiting) {
    if (waiting == (_told != null)) return;
    if (waiting) {
      _told = ReportBusyScope.maybeOf(context)?.._add(1);
    } else {
      _told?._add(-1);
      _told = null;
    }
  }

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

  @override
  void dispose() {
    _tell(false);
    super.dispose();
  }

  Future<void> _fetch() async {
    final ask = ++_ask;
    _tell(true);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.load();
      if (!mounted || ask != _ask) return;
      _tell(false);
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || ask != _ask) return;
      _tell(false);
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
      // Высоту, которую отчёту дали, получает и он сам: последняя карточка
      // тянется до низа экрана.
      fit: StackFit.passthrough,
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
          child: GlassSurface(
            blur: false,
            padding: const EdgeInsets.all(AppSpace.g8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassGlyph.of(
                  tooOld ? Icons.system_update_alt : Icons.error_outline,
                  size: 36,
                  color: tooOld ? AppColors.waitInk : AppColors.tintInk,
                ),
                const SizedBox(height: AppSpace.g5),
                Text(
                  noHours
                      ? l10n.rpHoursBoxTooOldTitle
                      : tooOld
                      ? l10n.rpBoxTooOldTitle
                      : l10n.rpLoadFailed,
                  textAlign: TextAlign.center,
                  style: AppStyle.sum.copyWith(color: AppColors.ink),
                ),
                const SizedBox(height: AppSpace.g3),
                Text(
                  noHours
                      ? l10n.rpHoursBoxTooOldBody
                      : tooOld
                      ? l10n.rpBoxTooOldBody
                      : apiErrorMessage(error),
                  textAlign: TextAlign.center,
                  style: AppStyle.label.copyWith(color: AppColors.ink2),
                ),
                if (!tooOld && onRetry != null) ...[
                  const SizedBox(height: AppSpace.g6),
                  GlassPill(
                    label: l10n.reportRefresh,
                    icon: Icons.refresh,
                    tone: GlassPillTone.strong,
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
          if (i > 0) const SizedBox(height: AppSpace.g4),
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
        // Тело отчёта на кассе 1024×768 — около 640 px: две карточки рядом
        // ещё читаются, уже — нет.
        if (c.maxWidth < 600) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              left,
              const SizedBox(height: AppSpace.g4),
              right,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            const SizedBox(width: AppSpace.g4),
            Expanded(child: right),
          ],
        );
      },
    );
  }
}

/// Ячейки в ряд, а что не вошло — следующим рядом той же сетки.
class _RpCellRows extends StatelessWidget {
  const _RpCellRows({required this.children, this.minCell = 168});

  final List<Widget> children;

  /// Уже этого ячейка в ряд не ставится — уходит в следующий.
  final double minCell;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, c) {
        final n = children.length;
        final fit = c.maxWidth.isFinite ? (c.maxWidth / minCell).floor() : n;
        final perRow = fit.clamp(1, n);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var from = 0; from < n; from += perRow)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = from; i < from + perRow; i++)
                    Expanded(
                      child: i < n ? children[i] : const SizedBox.shrink(),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

/// Полоса цифр отчёта: одна стеклянная карточка, в ней ячейки «подпись —
/// значение». На макетах это строка под крупными итогами.
class RpKpiGrid extends StatelessWidget {
  const RpKpiGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      blur: false,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.g3,
        vertical: AppSpace.g2,
      ),
      child: _RpCellRows(children: children),
    );
  }
}

Color _toneColor(DsTone tone) => switch (tone) {
  DsTone.error => AppColors.tintInk,
  DsTone.success => AppColors.ok,
  // Красный на экране один — у главного действия; «главная цифра» отчёта
  // выделена размером и чёрным.
  _ => AppColors.ink,
};

/// «▲ 24%» против прошлого периода той же длины; null, когда сравнить не с
/// чем.
Widget? rpDelta(num? cur, num? prev, {bool invert = false}) {
  final c = cur, p = prev;
  if (c == null || p == null || p == 0) return null;
  final pct = (c - p) / p.abs() * 100;
  final up = pct >= 0;
  final good = invert ? !up : up;
  final color = pct == 0
      ? AppColors.ink3
      : good
      ? AppColors.ok
      : AppColors.tintInk;
  // Стрелка — значком: в Nunito треугольников нет, и на кассе без запасного
  // шрифта вместо них стоял бы пустой квадрат.
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      GlassGlyph.of(
        up ? Icons.arrow_drop_up : Icons.arrow_drop_down,
        size: 18,
        color: color,
      ),
      Text(
        '${pct.abs().toStringAsFixed(pct.abs() < 10 ? 1 : 0)}%',
        style: AppStyle.caption.copyWith(
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    ],
  );
}

class _RpCell extends StatelessWidget {
  const _RpCell({
    required this.label,
    required this.value,
    this.sub,
    this.hint,
    this.delta,
    this.color = AppColors.ink,
  });

  final String label;
  final String value;
  final String? sub;
  final String? hint;
  final Widget? delta;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.g5,
        vertical: AppSpace.g3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            sub == null ? label : '$label · $sub',
            style: AppStyle.caption.copyWith(color: AppColors.ink2),
          ),
          const SizedBox(height: 2),
          Text(value, style: AppStyle.sum.copyWith(color: color)),
          if (delta != null || hint != null) ...[
            const SizedBox(height: 2),
            Row(
              children: [
                if (delta != null) delta!,
                if (delta != null && hint != null) const SizedBox(width: 6),
                if (hint != null)
                  Flexible(
                    child: Text(
                      hint!,
                      style: AppStyle.caption.copyWith(color: AppColors.ink3),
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

/// A figure: label, value, and either a hint or the change against the
/// previous period of the same length. Lives in a [RpKpiGrid].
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
  });

  final String label;
  final String value;
  final String? hint;

  /// This period's and the previous period's figure; with both, the card
  /// shows the change in per cent.
  final num? cur;
  final num? prev;

  /// A rise is bad news here (discounts, write-offs, couriers' cut).
  final bool invert;

  final DsTone tone;

  @override
  Widget build(BuildContext context) {
    return _RpCell(
      label: label,
      value: value,
      hint: hint,
      delta: rpDelta(cur, prev, invert: invert),
      color: _toneColor(tone),
    );
  }
}

/// Крупный итог отчёта — «Выручка», «Получено денег». На бумагу не идёт:
/// лист собирается из [RpKpi], которые лежат рядом в [RpPaperOnly].
class RpHero extends StatelessWidget {
  const RpHero({
    super.key,
    required this.label,
    required this.value,
    this.hint,
    this.delta,
    this.color = AppColors.ink,
    this.compact = false,
  });

  final String label;
  final String value;
  final String? hint;
  final Widget? delta;
  final Color color;

  /// Цифра 40 вместо 56 и поля теснее: лист, на котором под итогами ещё
  /// много всего («Общий отчёт»).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final small = compact || GlassLayout.of(context).narrow;
    final figure = small
        ? AppStyle.tableNumber.copyWith(fontWeight: FontWeight.w800)
        : AppStyle.amount;
    return GlassSurface(
      blur: false,
      padding: compact
          ? const EdgeInsets.fromLTRB(20, 10, 20, 10)
          : const EdgeInsets.fromLTRB(22, 14, 22, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppStyle.body.copyWith(color: AppColors.ink2),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: figure.copyWith(color: color),
            ),
          ),
          if (delta != null || hint != null)
            Row(
              children: [
                if (delta != null) delta!,
                if (delta != null && hint != null) const SizedBox(width: 6),
                if (hint != null)
                  Flexible(
                    child: Text(
                      hint!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.caption.copyWith(color: AppColors.ink2),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Ячейка [RpStrip].
class RpStripCell {
  const RpStripCell({
    required this.label,
    required this.value,
    this.sub,
    this.hint,
    this.delta,
    this.color = AppColors.ink,
    this.op,
  });

  final String label;
  final String value;

  /// Тихое слово после подписи: «3 счёта».
  final String? sub;
  final String? hint;
  final Widget? delta;
  final Color color;

  /// Знак перед ячейкой, когда полоса читается как равенство: «+», «−», «=».
  final String? op;
}

/// Полоса цифр, которая на бумагу не идёт (см. [RpHero]). Со знаками между
/// ячейками читается как равенство: «оплачено + долги − возвраты = получено».
class RpStrip extends StatelessWidget {
  const RpStrip({
    super.key,
    required this.cells,
    this.title,
    this.minCell = 168,
  });

  final List<RpStripCell> cells;

  /// Наименьшая ширина ячейки: сколько их встаёт в ряд.
  final double minCell;

  /// Слово перед ячейками: «Касса».
  final String? title;

  @override
  Widget build(BuildContext context) {
    Widget cell(RpStripCell c) => _RpCell(
      label: c.label,
      value: c.value,
      sub: c.sub,
      hint: c.hint,
      delta: c.delta,
      color: c.color,
    );
    final formula = cells.any((c) => c.op != null);
    final head = title == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(
              left: AppSpace.g5,
              right: AppSpace.g2,
            ),
            child: Text(
              title!,
              style: AppStyle.body.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          );
    return GlassSurface(
      blur: false,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.g3,
        vertical: AppSpace.g2,
      ),
      child: Row(
        children: [
          ?head,
          if (!formula)
            Expanded(
              child: _RpCellRows(
                minCell: minCell,
                children: [for (final c in cells) cell(c)],
              ),
            )
          else
            for (final c in cells) ...[
              if (c.op != null)
                Text(
                  c.op!,
                  style: AppStyle.sum.copyWith(color: AppColors.ink3),
                ),
              Expanded(child: cell(c)),
            ],
        ],
      ),
    );
  }
}

/// То, что нужно только листу: виджеты лежат в дереве, печать их находит,
/// а на экране их нет.
///
/// Печать собирает лист из [RpKpi], [RpPanel], [RpLine] в том порядке, в
/// каком они стоят в дереве. Экран «Стекла» раскладывает те же цифры иначе
/// (крупные итоги, полосы), и чтобы лист остался прежним, прежний набор
/// кладётся сюда.
class RpPaperOnly extends StatelessWidget {
  const RpPaperOnly({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Offstage(child: ExcludeSemantics(child: child));
  }
}

/// Заголовок и подпись периода для листа, когда на экране открыт не сам
/// отчёт, а его часть со своим листом — блюда одной категории. Печать ищет
/// этот виджет в отчёте и, если нашла, берёт заголовок отсюда.
class RpPaperHead extends StatelessWidget {
  const RpPaperHead({
    super.key,
    required this.title,
    required this.period,
    required this.child,
  });

  final String title;
  final String period;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// A titled glass panel.
class RpPanel extends StatelessWidget {
  const RpPanel({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.bare = false,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  /// Без карточки и без заголовка: панель стоит во вкладке [RpTabs], и её
  /// название уже написано на вкладке. На бумаге заголовок остаётся.
  final bool bare;

  @override
  Widget build(BuildContext context) {
    final sub = subtitle == null
        ? null
        : Text(
            subtitle!,
            style: AppStyle.caption.copyWith(color: AppColors.ink3),
          );
    if (bare) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (sub != null || trailing != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.g3),
              child: Row(
                children: [
                  Expanded(child: sub ?? const SizedBox.shrink()),
                  if (trailing != null) trailing!,
                ],
              ),
            ),
          child,
        ],
      );
    }
    return GlassSurface(
      blur: false,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: AppStyle.body.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    if (sub != null) ...[const SizedBox(height: 2), sub],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppSpace.g5),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: AppSpace.g4),
          child,
        ],
      ),
    );
  }
}

/// Одна вкладка [RpTabs].
class RpTabItem {
  const RpTabItem({required this.label, required this.child});

  final String label;
  final Widget child;
}

/// Несколько панелей отчёта в одной карточке, по вкладкам.
///
/// На экране видна одна, в дереве лежат все — печать по-прежнему забирает
/// каждую, и в том порядке, в каком они перечислены в [tabs]. [order] —
/// порядок самих вкладок, если он на экране другой; первая в нём открыта.
class RpTabs extends StatefulWidget {
  const RpTabs({super.key, required this.tabs, this.order});

  final List<RpTabItem> tabs;
  final List<int>? order;

  @override
  State<RpTabs> createState() => _RpTabsState();
}

class _RpTabsState extends State<RpTabs> {
  late String _label = _first;

  String get _first {
    final order = widget.order;
    return widget.tabs[order == null || order.isEmpty ? 0 : order.first].label;
  }

  @override
  Widget build(BuildContext context) {
    final tabs = widget.tabs;
    final order = widget.order ?? [for (var i = 0; i < tabs.length; i++) i];
    // Вкладка помнится по названию: отчёт перечитали — открыта та же.
    final current = tabs.any((t) => t.label == _label) ? _label : _first;
    return GlassSurface(
      blur: false,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          GlassTabs<String>(
            value: current,
            blur: false,
            moreLabel: l10nOf(context).glassMore,
            onChanged: (v) => setState(() => _label = v),
            tabs: [
              for (final i in order)
                GlassTab(value: tabs[i].label, label: tabs[i].label),
            ],
          ),
          const SizedBox(height: AppSpace.g5),
          for (final t in tabs)
            Offstage(
              offstage: t.label != current,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: t.child,
              ),
            ),
        ],
      ),
    );
  }
}

class RpEmpty extends StatelessWidget {
  const RpEmpty(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.g5),
      child: Text(text, style: AppStyle.label.copyWith(color: AppColors.ink3)),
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

/// Цвет полоски. Красный бренда на экране один — у главного действия,
/// поэтому «цвет по умолчанию» и красные из прежней палитры здесь бирюзовые,
/// как на макетах; остальные цвета различают строки и остаются.
Color _barColor(Color? c) {
  if (c == null ||
      c == AppColors.primary500 ||
      c == AppColors.error500 ||
      c == AppColors.accentBrand) {
    return AppColors.time;
  }
  if (c == AppColors.success600) return AppColors.ok;
  return c;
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
    this.format = rpPaperMoney,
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
    final tappable = folded != null || r.onOpen != null;
    final label = Text(
      r.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppStyle.body.copyWith(color: AppColors.ink),
    );
    final sub = r.sub == null
        ? null
        : Text(
            r.sub!,
            maxLines: 1,
            style: AppStyle.caption.copyWith(color: AppColors.ink3),
          );
    final value = Text(
      format(r.value),
      maxLines: 1,
      style: AppStyle.body.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w800,
      ),
    );
    final share = Text(
      total == 0 ? '' : '${(r.value / total * 100).toStringAsFixed(0)}%',
      textAlign: TextAlign.right,
      maxLines: 1,
      style: AppStyle.caption.copyWith(color: AppColors.ink3),
    );
    final track = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: LinearProgressIndicator(
        value: max <= 0 ? 0 : (r.value / max).clamp(0, 1),
        minHeight: 10,
        backgroundColor: AppColors.soft2,
        valueColor: AlwaysStoppedAnimation(_barColor(r.color)),
      ),
    );
    final lead = folded == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(right: AppSpace.s1),
            child: GlassGlyph.of(
              isOpen ? Icons.expand_more : Icons.chevron_right,
              size: 20,
              color: AppColors.ink2,
            ),
          );
    // Says the row leads somewhere. A folder has its own chevron at the
    // front, which turns as it opens.
    final arrow = r.onOpen == null
        ? null
        : const Padding(
            padding: EdgeInsets.only(left: AppSpace.s1),
            child: GlassGlyph.of(
              Icons.chevron_right,
              size: 20,
              color: AppColors.ink3,
            ),
          );

    final bar = LayoutBuilder(
      builder: (context, c) {
        // В широкой карточке строка одна, как на макете: название, полоска,
        // штуки, сумма. В узкой полоска уходит под подпись.
        if (c.maxWidth >= 400) {
          return ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: tappable ? AppLayout.touchMin : 36,
            ),
            child: Row(
              children: [
                ?lead,
                Expanded(flex: 5, child: label),
                const SizedBox(width: AppSpace.g5),
                Expanded(flex: 6, child: track),
                const SizedBox(width: AppSpace.g5),
                SizedBox(
                  width: 56,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(fit: BoxFit.scaleDown, child: sub),
                  ),
                ),
                SizedBox(
                  width: 100,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(fit: BoxFit.scaleDown, child: value),
                  ),
                ),
                SizedBox(
                  width: 44,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: share,
                  ),
                ),
                ?arrow,
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.g2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ?lead,
                  // Штуки и сумма — своей шириной, без уменьшения: мельче
                  // 13 px текста на кассе нет. Сжимается название.
                  Expanded(child: label),
                  if (sub != null)
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpace.s2),
                      child: sub,
                    ),
                  const SizedBox(width: AppSpace.s2),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 110),
                    child: FittedBox(fit: BoxFit.scaleDown, child: value),
                  ),
                  SizedBox(
                    width: 40,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: share,
                    ),
                  ),
                  ?arrow,
                ],
              ),
              const SizedBox(height: 6),
              track,
            ],
          ),
        );
      },
    );
    // The whole row is the target, not just the little chevron: a finger on
    // a till is not a mouse pointer.
    if (!tappable) return bar;
    return InkWell(
      onTap: folded ?? r.onOpen,
      borderRadius: BorderRadius.circular(AppRadius.chip),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppLayout.touchMin),
        child: Center(child: bar),
      ),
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
    return LayoutBuilder(
      builder: (context, box) {
        // Столбик уже 34 px не делаем — число над ним перестаёт читаться и
        // наезжает на соседнее. Двадцать четыре часа на экране 1024 поэтому
        // листаются вбок.
        const narrowest = 34.0;
        if (box.maxWidth.isFinite && box.maxWidth / data.length < narrowest) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: data.length * narrowest,
              child: _chart(BoxConstraints(maxWidth: data.length * narrowest)),
            ),
          );
        }
        return _chart(box);
      },
    );
  }

  Widget _chart(BoxConstraints c) {
    final max = data.fold<double>(0, (m, d) => d.value > m ? d.value : m);
    final style = AppStyle.caption.copyWith(color: AppColors.ink2);
    // Подпись оси — в две строки у смен («08.12» и час под ним).
    final twoLines = data.any((d) => d.label.contains('\n'));
    final longest = data.fold<int>(0, (m, d) {
      final n = d.label
          .split('\n')
          .fold<int>(0, (a, l) => l.length > a ? l.length : a);
      return n > m ? n : m;
    });
    return Builder(
      builder: (context) {
        // Подписи не мельчим: на столбик уже подписи ставим её через один,
        // через два — сколько нужно, чтобы соседние не слиплись.
        final column = c.maxWidth.isFinite ? c.maxWidth / data.length : 40.0;
        final need = longest * 8.0 + 8;
        final every = (need / column).ceil().clamp(1, data.length);
        final gap = column > 28 ? 4.0 : 2.0;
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
                                        style: style.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: gap),
                            // Один день в периоде — столбик, а не плита во
                            // всю карточку.
                            child: Center(
                              heightFactor: 1,
                              child: Container(
                                constraints: const BoxConstraints(maxWidth: 72),
                                height: d.value <= 0 || max <= 0
                                    ? 2
                                    : (d.value / max * height).clamp(4, height),
                                decoration: BoxDecoration(
                                  color: d.value <= 0
                                      ? AppColors.soft2
                                      : d.value == max
                                      ? AppColors.ink
                                      : AppColors.time,
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(column > 28 ? 8 : 4),
                                  ),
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
            Container(height: 1, color: AppColors.hair),
            const SizedBox(height: 6),
            SizedBox(
              height: twoLines ? 34 : 17,
              child: Row(
                children: [
                  for (var i = 0; i < data.length; i++)
                    Expanded(
                      child: i % every != 0
                          ? const SizedBox.shrink()
                          : OverflowBox(
                              minWidth: 0,
                              maxWidth: need > column ? need : column,
                              alignment: Alignment.topCenter,
                              child: Text(
                                data[i].label,
                                textAlign: TextAlign.center,
                                maxLines: twoLines ? 2 : 1,
                                softWrap: false,
                                overflow: TextOverflow.clip,
                                style: style,
                              ),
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

/// Текст строки таблицы: 13 px, полужирный. Тело отчёта на кассе — 880 px,
/// на экране 1024 — 640, и девять колонок с суммами при 14 px переносят
/// «m» на вторую строку.
TextStyle get _rpTableText =>
    AppStyle.caption.copyWith(fontWeight: FontWeight.w700);

/// A column of [RpTable].
class RpCol {
  const RpCol(this.label, {this.numeric = false, this.flex = 2, this.width});

  final String label;
  final bool numeric;
  final int flex;

  /// Ширина колонки на экране, когда она не должна тянуться: значок в
  /// кружке. Бумага делит лист по [flex], как и раньше.
  final double? width;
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

/// Стрелки «→» в шрифте кассы нет — на экране вместо неё тире. Данные
/// виджетов не трогаем: бумага печатает их как раньше.
String rpScreenText(String text) => text.replaceAll('→', '–');

class _RpTableState extends State<RpTable> {
  late int _shown = widget.limit;

  /// Прокрутка вбок, когда колонкам не хватает ширины.
  final _sideways = ScrollController();

  static const double _cellPad = 4;

  @override
  void dispose() {
    _sideways.dispose();
    super.dispose();
  }

  /// Сколько места просит текст ячейки одной строкой. Оценка по числу
  /// знаков: 13 px Nunito — около 7,6 px на цифру, жирным — 8.
  static double _need(Object? v) => switch (v) {
    String s => s.length * 7.6,
    RpStrong s => s.text.length * 8.0,
    RpTwoLine t =>
      (t.main.length > (t.sub?.length ?? 0) ? t.main.length : t.sub!.length) *
          7.6,
    Text t => (t.data?.length ?? 0) * 7.6,
    _ => 0,
  };

  /// Наименьшая ширина каждой колонки: деньги — одной строкой целиком,
  /// заголовок — без разрыва посреди слова.
  List<double> _minWidths(List<List<Object?>> rows) {
    final out = <double>[];
    for (var i = 0; i < widget.columns.length; i++) {
      final c = widget.columns[i];
      if (c.width != null) {
        out.add(c.width!);
        continue;
      }
      final word = c.label
          .split(RegExp(r'[\s/]+'))
          .fold<int>(0, (m, w) => w.length > m ? w.length : m);
      var min = word * 7.6;
      if (c.numeric) {
        for (final r in rows) {
          final need = _need(i < r.length ? r[i] : null);
          if (need > min) min = need;
        }
        final totals = widget.totals;
        if (totals != null && i < totals.length) {
          final need = (totals[i]?.length ?? 0) * 8.0;
          if (need > min) min = need;
        }
        if (min < 44) min = 44;
      } else if (c.label.isEmpty) {
        // Колонка без названия — кнопки строки: «Остановить», «Выплата».
        min = c.flex * 64;
      } else if (min < c.flex * 40) {
        min = c.flex * 40;
      }
      out.add(min + _cellPad * 2 + 4);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    if (widget.rows.isEmpty) return RpEmpty(widget.empty ?? l10n.rpNoData);
    final rows = widget.rows.take(_shown).toList();
    final min = _minWidths(rows);
    final total = min.fold<double>(0, (a, b) => a + b);

    Widget lines(List<double> widths, {required bool pinned}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _line(
          [for (final c in widget.columns) c.label],
          AppStyle.caption.copyWith(color: AppColors.ink2),
          widths,
          last: false,
          header: true,
          pinned: pinned,
        ),
        for (var i = 0; i < rows.length; i++)
          _line(
            rows[i],
            _rpTableText.copyWith(color: AppColors.ink),
            widths,
            last: i == rows.length - 1 && widget.totals == null,
            pinned: pinned,
          ),
        if (widget.totals != null)
          _line(
            widget.totals!,
            _rpTableText.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
            ),
            widths,
            last: true,
            pinned: pinned,
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            if (!c.maxWidth.isFinite || total <= c.maxWidth) {
              // Колонки входят: лишнее место делится по весам колонок.
              final spare = c.maxWidth.isFinite ? c.maxWidth - total : 0.0;
              var flex = 0;
              for (final col in widget.columns) {
                if (col.width == null) flex += col.flex;
              }
              return lines([
                for (var i = 0; i < min.length; i++)
                  widget.columns[i].width != null || flex == 0
                      ? min[i]
                      : min[i] + spare * widget.columns[i].flex / flex,
              ], pinned: false);
            }
            // Не входят: таблица листается вбок, первая колонка стоит на
            // месте — видно, чья это строка. Суммы не ужимаются и не
            // переносятся.
            return Scrollbar(
              controller: _sideways,
              thumbVisibility: true,
              child: SingleChildScrollView(
                key: const ValueKey('rp-table-sideways'),
                controller: _sideways,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(bottom: AppSpace.g5),
                child: SizedBox(width: total, child: lines(min, pinned: true)),
              ),
            );
          },
        ),
        // Рядом с «ещё сто» — «все»: Расул (17 дек 2026) смотрит блюда
        // целиком, вместе с теми, у кого доля в десятые доли процента.
        if (widget.rows.length > _shown)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.g5),
            child: Center(
              child: Wrap(
                spacing: AppSpace.g3,
                runSpacing: AppSpace.g3,
                children: [
                  GlassPill(
                    label: l10n.rpShowMore(widget.rows.length - _shown),
                    tone: GlassPillTone.strong,
                    blur: false,
                    onPressed: () => setState(() => _shown += widget.limit),
                  ),
                  GlassPill(
                    label: l10n.rpShowAll(widget.rows.length),
                    tone: GlassPillTone.flat,
                    blur: false,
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

  Widget _line(
    List<Object?> cells,
    TextStyle style,
    List<double> widths, {
    required bool last,
    required bool pinned,
    bool header = false,
  }) {
    Widget cell(int i) => SizedBox(
      width: widths[i],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _cellPad, vertical: 10),
        child: _cell(
          i < cells.length ? cells[i] : null,
          style,
          widget.columns[i].numeric,
          header: header,
        ),
      ),
    );
    final border = BoxDecoration(
      border: last
          ? null
          : const Border(bottom: BorderSide(color: AppColors.hair)),
    );
    if (!pinned) {
      return DecoratedBox(
        decoration: border,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (var i = 0; i < widths.length; i++) cell(i)],
        ),
      );
    }
    // Закреплённые ячейки едут вместе с прокруткой и потому стоят на месте.
    // В ряду они последние (ряд собран справа налево), чтобы рисоваться
    // поверх уезжающих под них колонок. Закреплена первая колонка; если она
    // — значок своей ширины (класс ABC), то и следующая, с названием.
    final keep = widget.columns.first.width != null && widths.length > 2
        ? 2
        : 1;
    Widget fixed(int i) => AnimatedBuilder(
      animation: _sideways,
      builder: (context, child) {
        final at = _sideways.hasClients ? _sideways.offset : 0.0;
        return Transform.translate(
          offset: Offset(at < 0 ? 0 : at, 0),
          child: child,
        );
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.solid,
          border: i == keep - 1
              ? const Border(right: BorderSide(color: AppColors.hair))
              : null,
        ),
        child: cell(i),
      ),
    );
    return DecoratedBox(
      decoration: border,
      child: IntrinsicHeight(
        child: Row(
          textDirection: TextDirection.rtl,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = widths.length - 1; i >= keep; i--)
              Directionality(textDirection: TextDirection.ltr, child: cell(i)),
            for (var i = keep - 1; i >= 0; i--)
              Directionality(textDirection: TextDirection.ltr, child: fixed(i)),
          ],
        ),
      ),
    );
  }

  Widget _cell(
    Object? v,
    TextStyle style,
    bool numeric, {
    bool header = false,
  }) {
    // Ячейка-текст со стрелкой: на экране тире, в виджете — как было.
    if (v is Text && (v.data?.contains('→') ?? false)) {
      v = Text(
        rpScreenText(v.data!),
        style: v.style,
        maxLines: v.maxLines,
        overflow: v.overflow,
        textAlign: v.textAlign,
      );
    }
    if (v is Widget) {
      // По верху: в строке, где соседняя ячейка в две строки, число стоит
      // на первой, вровень с остальными.
      return Align(
        alignment: numeric ? Alignment.topRight : Alignment.topLeft,
        child: v,
      );
    }
    final text = v == null ? '' : rpScreenText('$v');
    if (header) {
      // Заголовок переносится только по словам и не длиннее двух строк.
      return Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: numeric ? TextAlign.right : TextAlign.left,
        style: style,
      );
    }
    if (numeric) {
      // Число и сумма — всегда одной строкой: «m» на второй строке читается
      // как другая цифра.
      return Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        textAlign: TextAlign.right,
        style: style,
      );
    }
    return Text(text, textAlign: TextAlign.left, style: style);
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
          rpScreenText(main),
          style: _rpTableText.copyWith(
            color: AppColors.ink,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
          ),
        ),
        if (sub != null && sub!.isNotEmpty)
          Text(
            rpScreenText(sub!),
            style: AppStyle.caption.copyWith(color: AppColors.ink3),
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
      maxLines: 1,
      softWrap: false,
      style: _rpTableText.copyWith(
        fontWeight: FontWeight.w800,
        color: error ? AppColors.tintInk : AppColors.ink,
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
    return _RpLineRow(
      label: label,
      value: value,
      strong: strong,
      indent: indent,
      color: color,
    );
  }
}

/// Строка того же вида, что [RpLine], но только для экрана: печать её не
/// забирает, и лист остаётся таким, каким был.
class RpScreenLine extends StatelessWidget {
  const RpScreenLine(
    this.label,
    this.value, {
    super.key,
    this.strong = false,
    this.indent = false,
    this.color,
  });

  final String label;
  final String value;
  final bool strong;
  final bool indent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return _RpLineRow(
      label: label,
      value: value,
      strong: strong,
      indent: indent,
      color: color,
    );
  }
}

class _RpLineRow extends StatelessWidget {
  const _RpLineRow({
    required this.label,
    required this.value,
    required this.strong,
    required this.indent,
    required this.color,
  });

  final String label;
  final String value;
  final bool strong;
  final bool indent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.label.copyWith(
      fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
      color: color ?? (indent ? AppColors.ink2 : AppColors.ink),
    );
    return Padding(
      padding: EdgeInsets.only(
        left: indent ? AppSpace.s4 : 0,
        top: strong ? AppSpace.g4 : 4,
        bottom: 4,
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
