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
  List<StockCountSummary> _counts = const [];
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
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final counts = await widget.api.counts();
      if (!mounted) return;
      setState(() {
        _counts = counts;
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

    return DsFullScreen(
      title: l10n.countsHistoryTitle,
      subtitle: l10n.countsHistorySubtitle,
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
                      itemCount: _counts.length,
                      itemBuilder: (_, i) => _card(_counts[i], lang, l10n),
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
                        if (!c.isPosted) ...[
                          const SizedBox(width: AppSpace.s2),
                          Text(
                            l10n.countsHistoryDraft,
                            style: AppStyle.paraXs.copyWith(
                              color: AppColors.textWarning,
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      [
                        '${c.typedLines} ${l10n.countsHistoryLines}',
                        if (c.differences > 0)
                          '${c.differences} ${l10n.countsHistoryDiff}'
                        else if (c.isPosted)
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
