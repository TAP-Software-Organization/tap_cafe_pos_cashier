import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/receiving.dart';
import '../../providers/language_provider.dart';
import '../../services/stock_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_form_screen.dart';
import 'history_filters.dart';
import 'receiving_sheet.dart' show unitLabelOf;

/// Проведённые инвентаризации (Расул, 15 дек 2026).
///
/// Пересчёт — единственное место в системе, где человек своей рукой правит
/// то, что говорит книга: всё остальное считается из движений. Поэтому
/// список нужен не как отчёт, а как доказательство — когда считали, какое
/// место, сколько строк разошлось и кто считал.
///
/// Следствия пересчёта видно и в истории движений, строками с причиной
/// «пересчёт». Но там они разрознены: не видно, что это один лист от
/// пятнадцатого декабря с двенадцатью расхождениями, а не двенадцать
/// отдельных событий.
class CountsHistorySheet extends StatefulWidget {
  const CountsHistorySheet({super.key, required this.api});

  final StockApiService api;

  @override
  State<CountsHistorySheet> createState() => _CountsHistorySheetState();
}

class _CountsHistorySheetState extends State<CountsHistorySheet> {
  static const _pageSize = 50;

  StockRange _period = const StockRange(StockPeriod.quarter);
  StoragePlaceOption? _place;
  List<StoragePlaceOption> _places = const [];

  List<StockCountSummary> _counts = const [];
  bool _hasMore = false;
  bool _loadingMore = false;
  String? _error;
  bool _loading = true;

  /// Раскрытый лист: его строки подтягиваются отдельно, по нажатию.
  String? _openId;
  StockCount? _open;
  bool _openLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
    _loadPlaces();
  }

  /// Склады тянутся отдельно: без них история уже работает.
  Future<void> _loadPlaces() async {
    try {
      final options = await widget.api.receivingOptions();
      if (!mounted) return;
      setState(() => _places = options.places);
    } catch (_) {
      // Фильтра по складу просто не будет.
    }
  }

  Future<List<StockCountSummary>> _ask({int skip = 0}) => widget.api.counts(
    storagePlaceId: _place?.id,
    from: _period.start,
    to: _period.end,
    take: _pageSize,
    skip: skip,
  );

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final counts = await _ask();
      if (!mounted) return;
      setState(() {
        _counts = counts;
        _hasMore = counts.length == _pageSize;
        _openId = null;
        _open = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e'.replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _more() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final next = await _ask(skip: _counts.length);
      if (!mounted) return;
      setState(() {
        _counts = [..._counts, ...next];
        _hasMore = next.length == _pageSize;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e'.replaceFirst('Exception: ', '');
        _loadingMore = false;
      });
    }
  }

  void _pick(VoidCallback change) {
    setState(change);
    _load();
  }

  /// Строки листа тянутся только когда его открыли: пятьдесят пересчётов по
  /// полторы сотни строк разом никому не нужны.
  Future<void> _toggle(StockCountSummary count) async {
    if (_openId == count.id) {
      setState(() {
        _openId = null;
        _open = null;
      });
      return;
    }
    setState(() {
      _openId = count.id;
      _open = null;
      _openLoading = true;
      _error = null;
    });
    try {
      final full = await widget.api.count(count.id);
      if (!mounted || _openId != count.id) return;
      setState(() {
        _open = full;
        _openLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _openLoading = false;
        _error = '$e'.replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = context.watch<LanguageProvider>().lang;

    return GlassFormScreen(
      title: l10n.countsHistoryTitle,
      subtitle: l10n.countsHistorySubtitle,
      backLabel: l10n.countTitle,
      backTileLabel: l10n.secGlassBackToCount,
      onClose: () => Navigator.of(context).pop(),
      // Лист с раскрытыми строками длиннее экрана, поэтому крутит его сам
      // список, а не панель: строятся только видимые карточки.
      scrollable: false,
      child: _loading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpace.s8),
                child: CircularProgressIndicator(),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                stockPeriodChips(
                  l10n: l10n,
                  context: context,
                  selected: _period,
                  onPick: (p) => _pick(() => _period = p),
                ),
                if (_places.length > 1) ...[
                  const SizedBox(height: AppSpace.s2),
                  stockPickerChips<StoragePlaceOption>(
                    allLabel: l10n.countsHistoryAllPlaces,
                    values: _places,
                    labelOf: (v) => v.name(lang),
                    selected: _place,
                    onPick: (v) => _pick(() => _place = v),
                  ),
                ],
                const SizedBox(height: AppSpace.s3),
                // Бокс постарше фильтров не знает: список он отдал целиком,
                // и человек должен понимать, почему чипы ничего не меняют.
                if (widget.api.filtersUnsupported) ...[
                  Text(
                    l10n.stockFiltersBoxTooOld,
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textWarning,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s3),
                ],
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: AppStyle.paraXs.copyWith(color: AppColors.textError),
                  ),
                  const SizedBox(height: AppSpace.s3),
                ],
                if (_counts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s5),
                    child: Text(
                      l10n.countsHistoryEmpty,
                      style: AppStyle.paraSm.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      itemCount: _counts.length + (_hasMore ? 1 : 0),
                      itemBuilder: (_, i) => i == _counts.length
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpace.s3,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  DsButton(
                                    label: l10n.stockHistoryMore,
                                    variant: DsButtonVariant.ghost,
                                    size: DsButtonSize.sm,
                                    onPressed: _loadingMore ? null : _more,
                                  ),
                                ],
                              ),
                            )
                          : _card(_counts[i], lang, l10n),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _card(StockCountSummary c, String lang, AppLocalizations l10n) {
    final open = _openId == c.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          DsRow(
            onTap: () => _toggle(c),
            padding: const EdgeInsets.all(AppSpace.s3),
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(_when(c.countedAt), style: AppStyle.labelSm),
                        const SizedBox(width: AppSpace.s2),
                        Text(
                          c.place(lang) ?? l10n.countWholeBranch,
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      [
                        '${c.typedLines} ${l10n.countsHistoryLines}',
                        if (c.differences > 0)
                          '${c.differences} ${l10n.countsHistoryDiff}'
                        else
                          l10n.countsHistoryAgreed,
                        if (c.countedBy != null)
                          '${l10n.countsHistoryWho}: ${c.countedBy}',
                      ].join(' · '),
                      style: AppStyle.paraXs.copyWith(
                        color: c.differences > 0
                            ? AppColors.textError
                            : AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                open ? Icons.expand_less : Icons.expand_more,
                color: AppColors.textTertiary,
              ),
            ],
          ),
          if (open) ...[
            const SizedBox(height: AppSpace.s2),
            if (_openLoading)
              const Padding(
                padding: EdgeInsets.all(AppSpace.s4),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_open != null)
              ..._lines(_open!, lang, l10n),
            const SizedBox(height: AppSpace.s3),
          ],
        ],
      ),
    );
  }

  /// Только то, что вписали: лист предлагает весь склад, а считали руками
  /// десяток позиций — пустые строки в доказательстве не нужны.
  List<Widget> _lines(StockCount count, String lang, AppLocalizations l10n) {
    final typed = count.lines.where((l) => l.countedQty != null).toList();
    if (typed.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(left: AppSpace.s3),
          child: Text(
            l10n.countNothingTyped,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        ),
      ];
    }
    return [
      for (final line in typed)
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpace.s3,
            bottom: AppSpace.s2,
          ),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(line.name(lang), style: AppStyle.paraSm),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  '${_short(line.expectedQty)} → ${_short(line.countedQty!)}'
                  ' ${unitLabelOf(l10n, line.unit)}',
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  _diff(line),
                  textAlign: TextAlign.right,
                  style: AppStyle.labelSm.copyWith(
                    color: _diffValue(line) == 0
                        ? AppColors.textTertiary
                        : AppColors.textError,
                  ),
                ),
              ),
              if (line.reason != null) ...[
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: Text(
                    _reasonLabel(l10n, line.reason!),
                    textAlign: TextAlign.right,
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
    ];
  }

  /// Расхождение проведённого листа берётся таким, каким его записали: шелф с
  /// тех пор ушёл вперёд, и считать разницу заново значило бы соврать.
  double _diffValue(CountLine line) =>
      line.diffQty ?? ((line.countedQty ?? 0) - line.expectedQty);

  String _diff(CountLine line) {
    final v = _diffValue(line);
    return v > 0 ? '+${_short(v)}' : _short(v);
  }

  String _reasonLabel(AppLocalizations l10n, String reason) => switch (reason) {
    'MISPOSTED' => l10n.countReasonMisposted,
    'SHRINKAGE' => l10n.countReasonShrinkage,
    'SPOILED' => l10n.wasteSpoiled,
    'BROKEN' => l10n.wasteBroken,
    _ => l10n.wasteOther,
  };

  String _when(DateTime at) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(at.day)}.${two(at.month)} ${two(at.hour)}:${two(at.minute)}';
  }

  String _short(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}
