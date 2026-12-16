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

/// Прошлые приходы (Расул, 16 дек 2026).
///
/// Накладная — бумага поставщика, превращённая в остаток и в цену: из неё
/// считается себестоимость каждого блюда. Когда себестоимость выглядит
/// дико — как багет по сто манатов за килограмм, — смотреть идут сюда: что
/// привезли, сколько и почём.
///
/// Цену правкой задним числом не чинят: движения иммутабельны. Накладная
/// здесь — доказательство, а не форма.
class InvoicesHistorySheet extends StatefulWidget {
  const InvoicesHistorySheet({super.key, required this.api});

  final StockApiService api;

  @override
  State<InvoicesHistorySheet> createState() => _InvoicesHistorySheetState();
}

class _InvoicesHistorySheetState extends State<InvoicesHistorySheet> {
  List<SupplyInvoiceSummary> _invoices = const [];
  String? _error;
  bool _loading = true;

  String? _openId;
  SupplyInvoiceFull? _open;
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
      final invoices = await widget.api.invoices();
      if (!mounted) return;
      setState(() {
        _invoices = invoices;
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

  /// Строки тянутся по нажатию: пятьдесят накладных целиком никому не нужны.
  Future<void> _toggle(SupplyInvoiceSummary invoice) async {
    if (_openId == invoice.id) {
      setState(() {
        _openId = null;
        _open = null;
      });
      return;
    }
    setState(() {
      _openId = invoice.id;
      _open = null;
      _openLoading = true;
      _error = null;
    });
    try {
      final full = await widget.api.invoice(invoice.id);
      if (!mounted || _openId != invoice.id) return;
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
      title: l10n.invoicesHistoryTitle,
      subtitle: l10n.invoicesHistorySubtitle,
      onClose: () => Navigator.of(context).pop(),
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
                if (_invoices.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s5),
                    child: Text(
                      l10n.invoicesHistoryEmpty,
                      style: AppStyle.paraSm.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      itemCount: _invoices.length,
                      itemBuilder: (_, i) => _card(_invoices[i], lang, l10n),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _card(SupplyInvoiceSummary v, String lang, AppLocalizations l10n) {
    final open = _openId == v.id;
    final gone = v.cancelled;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          DsRow(
            onTap: () => _toggle(v),
            padding: const EdgeInsets.all(AppSpace.s3),
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(_when(v.receivedAt), style: AppStyle.labelSm),
                        const SizedBox(width: AppSpace.s2),
                        Text(
                          v.supplier ?? l10n.invoicesHistoryNoSupplier,
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                        if (v.number != null) ...[
                          const SizedBox(width: AppSpace.s2),
                          Text(
                            '№ ${v.number}',
                            style: AppStyle.paraXs.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                        if (gone != null) ...[
                          const SizedBox(width: AppSpace.s2),
                          DsBadge(
                            label: l10n.invoicesHistoryCancelled,
                            tone: DsTone.error,
                          ),
                        ],
                      ],
                    ),
                    Text(
                      [
                        '${v.lines} ${l10n.countsHistoryLines}',
                        if (v.place(lang) != null) v.place(lang)!,
                        if (v.receivedBy != null)
                          '${l10n.invoicesHistoryWho}: ${v.receivedBy}',
                      ].join(' · '),
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                    if (gone != null)
                      Text(
                        [
                          if (gone.by != null)
                            '${l10n.invoicesHistoryCancelledBy}: ${gone.by}',
                          _when(gone.at),
                          if (gone.note != null) gone.note!,
                        ].join(' · '),
                        style: AppStyle.paraXs.copyWith(
                          color: AppColors.textError,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                _money(v.total),
                // Денег этих в складе больше нет: зачёркнуто, но видно.
                style: gone == null
                    ? AppStyle.labelSm
                    : AppStyle.labelSm.copyWith(
                        color: AppColors.textTertiary,
                        decoration: TextDecoration.lineThrough,
                      ),
              ),
              const SizedBox(width: AppSpace.s2),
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

  List<Widget> _lines(
    SupplyInvoiceFull invoice,
    String lang,
    AppLocalizations l10n,
  ) => [
    for (final line in invoice.lines)
      Padding(
        padding: const EdgeInsets.only(left: AppSpace.s3, bottom: AppSpace.s2),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(line.name(lang), style: AppStyle.paraSm),
            ),
            Expanded(
              flex: 3,
              child: Text(
                // В чём принимали — в том и показываем: мешок, а не
                // пятьдесят тысяч граммов. Пересчёт в граммы рядом, мелким:
                // по нему потом сходится остаток.
                '${_short(line.enteredQty)} ${line.enteredUnit ?? unitLabelOf(l10n, line.baseUnit)}'
                ' × ${_money(line.unitPrice)}',
                style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                '${_short(line.baseQty)} ${unitLabelOf(l10n, line.baseUnit)}',
                textAlign: TextAlign.right,
                style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
              ),
            ),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              child: Text(
                _money(line.lineTotal),
                textAlign: TextAlign.right,
                style: AppStyle.labelSm,
              ),
            ),
          ],
        ),
      ),
  ];

  String _when(DateTime at) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(at.day)}.${two(at.month)} ${two(at.hour)}:${two(at.minute)}';
  }

  String _money(double v) => v.toStringAsFixed(2);

  String _short(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}
