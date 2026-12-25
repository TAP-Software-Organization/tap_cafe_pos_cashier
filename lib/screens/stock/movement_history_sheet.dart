import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/stock_movement.dart';
import '../../providers/language_provider.dart';
import '../../services/stock_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/side_scroll.dart';
import '../../widgets/ds/ds.dart';
import 'history_filters.dart';
import 'receiving_sheet.dart' show unitLabelOf;

/// One ingredient's life: when it came, what it went into, what was thrown
/// away (card #116 on the box).
///
/// The balance on the previous screen is a sum over exactly these rows, so a
/// person who disbelieves the sum can read the rows it was made of. That is
/// the whole point: «there should be four kilos and there is one» becomes a
/// list with a date against it, and usually a name.
///
/// Dated by when a movement happened rather than when it was written down: a
/// delivery entered in the evening belongs to the morning it arrived, and a
/// box that was offline all day must not file a week's work under one minute.
class MovementHistorySheet extends StatefulWidget {
  const MovementHistorySheet({
    super.key,
    required this.api,
    required this.productId,
    required this.productName,
    required this.unit,
    this.onHand,
  });

  final StockApiService api;
  final String productId;
  final String productName;
  final String unit;

  /// What the balances screen says is there now. Shown beside the period's
  /// arithmetic, because the two together are the whole answer.
  final double? onHand;

  @override
  State<MovementHistorySheet> createState() => _MovementHistorySheetState();
}

/// How far back to look. A week covers «what happened this week», a month is
/// what a stocktake argues over, and everything is for the rare long hunt.
class _MovementHistorySheetState extends State<MovementHistorySheet> {
  /// One screen of rows. More arrive by asking, rather than by scrolling: a
  /// till on a slow box should not fetch a year because a finger slipped.
  static const _pageSize = 50;

  /// The nine the ledger stores, in the order a cafe meets them.
  static const _reasons = [
    'PURCHASE',
    'SALE',
    'SALE_RETURN',
    'PRODUCTION_IN',
    'PRODUCTION_OUT',
    'WASTE',
    'TRANSFER_IN',
    'TRANSFER_OUT',
    'COUNT_ADJ',
  ];

  StockRange _period = const StockRange(StockPeriod.month);
  String? _reason;

  StockHistory? _page;
  final List<StockMovement> _rows = [];
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  DateTime? get _from => _period.start;
  DateTime? get _to => _period.end;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await widget.api.movements(
        productId: widget.productId,
        reason: _reason,
        from: _from,
        to: _to,
        take: _pageSize,
      );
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

  Future<void> _more() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await widget.api.movements(
        productId: widget.productId,
        reason: _reason,
        from: _from,
        to: _to,
        take: _pageSize,
        skip: _rows.length,
      );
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

  void _setPeriod(StockRange p) {
    if (p.period == _period.period &&
        p.from == _period.from &&
        p.to == _period.to) {
      return;
    }
    setState(() => _period = p);
    _load();
  }

  void _setReason(String? r) {
    if (r == _reason) return;
    setState(() => _reason = r);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = context.watch<LanguageProvider>().lang;

    return DsDrawerSheet(
      title: widget.productName,
      subtitle: l10n.stockHistorySubtitle,
      width: 680,
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _periodChips(l10n),
          const SizedBox(height: AppSpace.s3),
          _reasonChips(l10n),
          const SizedBox(height: AppSpace.s4),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(AppSpace.s8),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            _totals(l10n),
            const SizedBox(height: AppSpace.s4),
            if (_error != null) ...[
              Text(
                _error!,
                style: AppStyle.paraXs.copyWith(color: AppColors.textError),
              ),
              const SizedBox(height: AppSpace.s4),
            ],
            if (_rows.isEmpty)
              DsEmptyState(
                icon: Icons.history,
                title: l10n.stockHistoryEmpty,
                message: l10n.stockHistoryEmptyHint,
              )
            else ...[
              for (final m in _rows) ...[
                _row(m, lang, l10n),
                const SizedBox(height: AppSpace.s2),
              ],
              _footer(l10n),
            ],
          ],
        ],
      ),
    );
  }

  /// Chips in a scrolling row rather than a Wrap: nine reasons will not fit
  /// across a drawer, and a chip given the drawer's width stretches to it.
  Widget _chipRow(List<Widget> chips) => SideScroll(
    builder: (context, controller) => SingleChildScrollView(
      controller: controller,
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            chips[i],
            if (i < chips.length - 1) const SizedBox(width: AppSpace.s2),
          ],
        ],
      ),
    ),
  );

  Widget _periodChips(AppLocalizations l10n) => stockPeriodChips(
    l10n: l10n,
    context: context,
    selected: _period,
    onPick: _setPeriod,
  );

  Widget _reasonChips(AppLocalizations l10n) => _chipRow([
    DsChoiceChip(
      label: l10n.stockHistoryAllReasons,
      selected: _reason == null,
      onTap: () => _setReason(null),
    ),
    for (final r in _reasons)
      DsChoiceChip(
        label: reasonWord(l10n, r),
        selected: _reason == r,
        onTap: () => _setReason(r),
      ),
  ]);

  /// In, out, thrown away — over the whole period the box was asked about,
  /// not over the rows that happen to be on screen.
  Widget _totals(AppLocalizations l10n) {
    final t = _page?.totals;
    if (t == null) return const SizedBox.shrink();
    final unit = unitLabelOf(l10n, widget.unit);
    return DsPanel(
      padding: const EdgeInsets.all(AppSpace.s4),
      child: Wrap(
        spacing: AppSpace.s6,
        runSpacing: AppSpace.s3,
        children: [
          _figure(
            l10n.stockHistoryIn,
            '+${_short(t.inward)} $unit',
            AppColors.textSuccess,
          ),
          _figure(
            l10n.stockHistoryOut,
            '−${_short(t.outward)} $unit',
            AppColors.textPrimary,
          ),
          _figure(
            l10n.stockHistoryWasted,
            t.waste == 0
                ? '0 $unit'
                : '${_short(t.waste)} $unit · ${Money.format(t.wasteValue)}',
            t.waste == 0 ? AppColors.textTertiary : AppColors.textError,
          ),
          if (widget.onHand != null)
            _figure(
              l10n.stockHistoryNowHolding,
              '${_short(widget.onHand!)} $unit',
              widget.onHand! < 0 ? AppColors.textError : AppColors.textPrimary,
            ),
        ],
      ),
    );
  }

  Widget _figure(String label, String value, Color colour) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
      ),
      const SizedBox(height: 2),
      Text(value, style: AppStyle.labelMd.copyWith(color: colour)),
    ],
  );

  /// Язык кассы для дат; null (язык по умолчанию), если для него у intl
  /// нет названий месяцев — тогда дата остаётся как была.
  static String? _dateLocale(BuildContext context) {
    final tag = Localizations.localeOf(context).languageCode;
    return DateFormat.localeExists(tag) ? tag : null;
  }

  /// One movement: when, why, where, how much, and who was signed in.
  Widget _row(StockMovement m, String lang, AppLocalizations l10n) {
    final took = m.qtyDelta < 0;
    final place = m.placeName(lang);
    return DsRow(
      padding: const EdgeInsets.all(AppSpace.s4),
      children: [
        SizedBox(
          width: 108,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                // Месяц — на языке кассы, а не по-английски.
                DateFormat('d MMM', _dateLocale(context)).format(m.occurredAt),
                style: AppStyle.labelSm,
              ),
              Text(
                DateFormat('HH:mm').format(m.occurredAt),
                style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
              ),
            ],
          ),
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
                    child: Text(
                      movementWord(l10n, m.reason, m.qtyDelta),
                      style: AppStyle.labelSm,
                    ),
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
              // Where it sat and whose hands it passed through. Both are
              // often the answer on their own.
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
          '${took ? '−' : '+'}${_short(m.qtyDelta.abs())} ${unitLabelOf(l10n, m.unit)}',
          style: AppStyle.labelMd.copyWith(
            color: took ? AppColors.textError : AppColors.textSuccess,
          ),
        ),
      ],
    );
  }

  Widget _footer(AppLocalizations l10n) {
    final total = _page?.total ?? _rows.length;
    if (_rows.length >= total) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpace.s2),
        child: Text(
          l10n.stockHistoryShowing(_rows.length, total),
          style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.stockHistoryShowing(_rows.length, total),
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(height: AppSpace.s2),
          DsButton(
            label: _loadingMore ? '…' : l10n.stockHistoryMore,
            onPressed: _loadingMore ? null : _more,
          ),
        ],
      ),
    );
  }

  static String _short(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}

/// Why stock moved, in the cafe's own words rather than the ledger's.
String reasonWord(AppLocalizations l10n, String reason) => switch (reason) {
  'PURCHASE' => l10n.moveReasonPurchase,
  'SALE' => l10n.moveReasonSale,
  'SALE_RETURN' => l10n.moveReasonSaleReturn,
  'PRODUCTION_IN' => l10n.moveReasonProductionIn,
  'PRODUCTION_OUT' => l10n.moveReasonProductionOut,
  'WASTE' => l10n.moveReasonWaste,
  'TRANSFER_IN' => l10n.moveReasonTransferIn,
  'TRANSFER_OUT' => l10n.moveReasonTransferOut,
  _ => l10n.moveReasonCountAdj,
};

/// То же слово для самого движения. Отмена прихода или списания — та же
/// причина с обратным знаком: приход не уносит товар, а списание не приносит.
String movementWord(AppLocalizations l10n, String reason, num qtyDelta) =>
    switch (reason) {
      'PURCHASE' when qtyDelta < 0 => l10n.moveReasonPurchaseCancelled,
      'WASTE' when qtyDelta > 0 => l10n.moveReasonWasteCancelled,
      _ => reasonWord(l10n, reason),
    };

/// Why it was thrown away.
String wasteWord(AppLocalizations l10n, String reason) => switch (reason) {
  'EXPIRED' => l10n.wasteExpired,
  'BROKEN' => l10n.wasteBroken,
  'SPOILED' => l10n.wasteSpoiled,
  _ => l10n.wasteOther,
};
