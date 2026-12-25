import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/receiving.dart';
import '../../models/stock_movement.dart';
import '../../providers/language_provider.dart';
import '../../services/stock_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_form_screen.dart';
import 'history_filters.dart';
import 'movement_history_sheet.dart' show wasteWord;
import 'receiving_sheet.dart' show unitLabelOf;

/// Все списания кафе — одним списком (Расул, 18 дек 2026).
///
/// Журнал одной позиции отвечает на «куда делся рис». Этот экран отвечает на
/// другой вопрос, который задают в конце месяца: «что мы вообще выбрасываем».
/// Поэтому здесь период, причина и склад, а сумма считается по тому, во что
/// выброшенное обошлось кафе.
class WriteOffsSheet extends StatefulWidget {
  const WriteOffsSheet({super.key, required this.api});

  final StockApiService api;

  @override
  State<WriteOffsSheet> createState() => _WriteOffsSheetState();
}

class _WriteOffsSheetState extends State<WriteOffsSheet> {
  static const _pageSize = 50;

  /// Четыре слова, какими списание и записано.
  static const _reasons = ['SPOILED', 'EXPIRED', 'BROKEN', 'OTHER'];

  StockRange _period = const StockRange(StockPeriod.month);
  String? _reason;
  StoragePlaceOption? _place;

  List<StoragePlaceOption> _places = const [];
  StockHistory? _page;
  final List<StockMovement> _rows = [];
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _loadPlaces();
  }

  /// Склады подтягиваются отдельно: без них экран уже работает, и ошибка
  /// справочника не должна прятать сами списания.
  Future<void> _loadPlaces() async {
    try {
      final options = await widget.api.receivingOptions();
      if (!mounted) return;
      setState(() => _places = options.places);
    } catch (_) {
      // Фильтра по складу просто не будет.
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await _ask();
      if (!mounted) return;
      setState(() {
        _page = page;
        _rows
          ..clear()
          ..addAll(page.rows);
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

  Future<StockHistory> _ask({int skip = 0}) => widget.api.movements(
    reason: _reason == null ? 'WASTE' : null,
    wasteReason: _reason,
    storagePlaceId: _place?.id,
    from: _period.start,
    to: _period.end,
    take: _pageSize,
    skip: skip,
  );

  Future<void> _more() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await _ask(skip: _rows.length);
      if (!mounted) return;
      setState(() {
        _page = page;
        _rows.addAll(page.rows);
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

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = context.watch<LanguageProvider>().lang;

    return GlassFormScreen(
      title: l10n.writeOffsTitle,
      subtitle: l10n.writeOffsSubtitle,
      backLabel: l10n.back,
      backTileLabel: l10n.back,
      onClose: () => Navigator.of(context).pop(),
      scrollable: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          stockPeriodChips(
            l10n: l10n,
            context: context,
            selected: _period,
            onPick: (p) => _pick(() => _period = p),
          ),
          const SizedBox(height: AppSpace.s2),
          stockPickerChips<String>(
            allLabel: l10n.stockHistoryAllReasons,
            values: _reasons,
            labelOf: (r) => wasteWord(l10n, r),
            selected: _reason,
            onPick: (r) => _pick(() => _reason = r),
          ),
          if (_places.length > 1) ...[
            const SizedBox(height: AppSpace.s2),
            stockPickerChips<StoragePlaceOption>(
              allLabel: l10n.writeOffsAllPlaces,
              values: _places,
              labelOf: (p) => p.name(lang),
              selected: _place,
              onPick: (p) => _pick(() => _place = p),
            ),
          ],
          const SizedBox(height: AppSpace.s3),
          if (widget.api.filtersUnsupported) ...[
            Text(
              l10n.stockFiltersBoxTooOld,
              style: AppStyle.paraXs.copyWith(color: AppColors.textWarning),
            ),
            const SizedBox(height: AppSpace.s3),
          ],
          if (_loading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else ...[
            _totals(l10n),
            const SizedBox(height: AppSpace.s3),
            if (_error != null) ...[
              Text(
                _error!,
                style: AppStyle.paraXs.copyWith(color: AppColors.textError),
              ),
              const SizedBox(height: AppSpace.s3),
            ],
            if (_rows.isEmpty)
              DsEmptyState(
                icon: Icons.delete_outline,
                title: l10n.writeOffsEmpty,
                message: l10n.writeOffsEmptyHint,
              )
            else
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: _rows.length + 1,
                  itemBuilder: (_, i) => i == _rows.length
                      ? _footer(l10n)
                      : Padding(
                          padding: const EdgeInsets.only(bottom: AppSpace.s2),
                          child: _row(_rows[i], lang, l10n),
                        ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  /// Сколько выбросили за период и на какую сумму — то, ради чего сюда и
  /// приходят. Цифры считает коробка по всему периоду, а не по тем строкам,
  /// что поместились на экран.
  Widget _totals(AppLocalizations l10n) {
    final spent = _page?.wasteValue;
    if (spent == null) return const SizedBox.shrink();
    return DsPanel(
      padding: const EdgeInsets.all(AppSpace.s4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.writeOffsTotal,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  Money.format(spent),
                  style: AppStyle.labelMd.copyWith(
                    color: spent == 0
                        ? AppColors.textTertiary
                        : AppColors.textError,
                  ),
                ),
              ],
            ),
          ),
          Text(
            l10n.writeOffsCount(_page?.total ?? _rows.length),
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }

  Widget _row(StockMovement m, String lang, AppLocalizations l10n) {
    final place = m.placeName(lang);
    return DsRow(
      padding: const EdgeInsets.all(AppSpace.s4),
      children: [
        SizedBox(
          width: 108,
          child: Text(_when(m.occurredAt), style: AppStyle.paraXs),
        ),
        const SizedBox(width: AppSpace.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(m.productName(lang), style: AppStyle.labelSm),
                  ),
                  if (m.wasteReason != null) ...[
                    const SizedBox(width: AppSpace.s2),
                    DsBadge(
                      label: wasteWord(l10n, m.wasteReason!),
                      tone: DsTone.error,
                    ),
                  ],
                ],
              ),
              if (m.note != null && m.note!.isNotEmpty)
                Text(
                  m.note!,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              if (place != null || m.who != null)
                Text(
                  [place, m.who].whereType<String>().join(' · '),
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.s3),
        Text(
          '−${_short(m.qtyDelta.abs())} ${unitLabelOf(l10n, m.unit)}',
          style: AppStyle.labelSm.copyWith(color: AppColors.textError),
        ),
      ],
    );
  }

  Widget _footer(AppLocalizations l10n) {
    final total = _page?.total ?? _rows.length;
    if (_rows.length >= total) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
        child: Text(
          l10n.stockHistoryShowing(_rows.length, total),
          textAlign: TextAlign.center,
          style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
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
    );
  }

  static String _when(DateTime at) {
    final local = at.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(local.day)}.${two(local.month)} ${two(local.hour)}:${two(local.minute)}';
  }

  static String _short(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}
