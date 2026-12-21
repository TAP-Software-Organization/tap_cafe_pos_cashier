import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../utils/search_match.dart';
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
import 'write_offs_sheet.dart';

/// The two things a cafe does to stock that are not selling it.
enum StockMove {
  /// Something is gone and nobody sold it.
  writeOff,

  /// It is still here, just somewhere else.
  transfer,
}

/// One sheet for both, because they ask almost the same questions: which
/// product, how much, and then one thing each — why, or where to.
///
/// Keeping them apart would mean two screens that look identical and drift
/// apart; keeping them together means the cashier learns one.
class StockMoveSheet extends StatefulWidget {
  const StockMoveSheet({
    super.key,
    required this.api,
    required this.move,
    required this.balances,
    required this.places,
    this.product,
  });

  final StockApiService api;
  final StockMove move;
  final List<StockBalance> balances;
  final List<StoragePlaceOption> places;

  /// Opened from a balance row: that product is already chosen.
  final StockBalance? product;

  @override
  State<StockMoveSheet> createState() => _StockMoveSheetState();
}

class _StockMoveSheetState extends State<StockMoveSheet> {
  final _search = TextEditingController();
  final _qty = TextEditingController();
  final _note = TextEditingController();

  late StockBalance? _product = widget.product;
  String _reason = 'SPOILED';
  String? _fromId;
  String? _toId;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final places = widget.places;
    if (places.isNotEmpty) {
      _fromId = places
          .firstWhere((p) => p.isDefault, orElse: () => places.first)
          .id;
      _toId = places
          .firstWhere((p) => p.id != _fromId, orElse: () => places.first)
          .id;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _qty.dispose();
    _note.dispose();
    super.dispose();
  }

  bool get _isWriteOff => widget.move == StockMove.writeOff;

  /// Прошлые списания. Ничего не пишет: начатое списание остаётся как было.
  Future<void> _history() async {
    await showDsFullScreen<void>(
      context: context,
      builder: (_) => WriteOffsSheet(api: widget.api),
    );
  }

  Future<void> _save() async {
    final l10n = l10nOfRead(context);
    final product = _product;
    final qty = double.tryParse(_qty.text.trim().replaceAll(',', '.')) ?? 0;
    if (product == null) {
      setState(() => _error = l10n.stockMovePickProduct);
      return;
    }
    if (qty <= 0) {
      setState(() => _error = l10n.stockMoveQtyRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_isWriteOff) {
        await widget.api.writeOff(
          productId: product.id,
          quantity: qty,
          reason: _reason,
          note: _note.text,
        );
      } else {
        await widget.api.transfer(
          productId: product.id,
          quantity: qty,
          fromPlaceId: _fromId!,
          toPlaceId: _toId!,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e'.replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = context.watch<LanguageProvider>().lang;
    final needle = _search.text.trim();
    // Весь склад, а не первые строки: у кафе полторы сотни позиций, и
    // обрезанный список прятал всё, что ниже восьмой (Расул, 15 дек 2026).
    // Список крутится сам и строит только видимые строки, как в приёмке.
    final shown = _product == null
        ? widget.balances
              .where((b) => searchHit(needle, [b.nameEn, b.nameRu, b.nameTm]))
              .toList()
        : const <StockBalance>[];

    // Pinned, like the other two stock sheets. A write-off grows a reason
    // picker and a note under the quantity, a transfer grows two place
    // pickers, and on a short drawer either is enough to push the button
    // under the fold.
    final footer = Column(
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
        DsButton.primary(
          label: _isWriteOff ? l10n.stockWriteOffPost : l10n.stockTransferPost,
          expand: true,
          busy: _busy,
          onPressed: _busy ? null : _save,
        ),
      ],
    );

    return DsDrawerSheet(
      title: _isWriteOff ? l10n.stockWriteOffTitle : l10n.stockTransferTitle,
      subtitle: _isWriteOff
          ? l10n.stockWriteOffSubtitle
          : l10n.stockTransferSubtitle,
      onClose: () => Navigator.of(context).pop(false),
      // Прошлые списания — здесь, в шапке самого списания, как прошлые
      // приходы у прихода и прошлые пересчёты у инвентаризации (Расул,
      // 21 дек 2026). Списывая, смотрят, не списали ли это уже вчера.
      // Перемещению такая кнопка ни к чему: это не списание.
      headTrailing: _isWriteOff
          ? DsButton(
              size: DsButtonSize.sm,
              label: l10n.stockWriteOffsOpen,
              icon: Icons.history,
              onPressed: _busy ? null : _history,
            )
          : null,
      footer: footer,
      // На шаге выбора список во весь склад и крутит себя сам — строятся
      // только видимые строки. Дальше это короткая форма, её крутит панель.
      scrollable: _product != null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_product == null) ...[
            DsSearchField(
              controller: _search,
              hintText: l10n.receivingSearch,
              width: double.infinity,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpace.s3),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: shown.length,
                itemBuilder: (_, i) {
                  final b = shown[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s2),
                    child: DsRow(
                      onTap: () => setState(() => _product = b),
                      padding: const EdgeInsets.all(AppSpace.s3),
                      children: [
                        Expanded(
                          child: Text(b.name(lang), style: AppStyle.labelSm),
                        ),
                        Text(
                          '${_short(b.onHand)} ${unitLabelOf(l10n, b.unit)}',
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ] else ...[
            DsRow(
              // Tapping the chosen product puts the list back: a cashier who
              // picked the wrong one should not have to close the sheet.
              onTap: _busy ? null : () => setState(() => _product = null),
              padding: const EdgeInsets.all(AppSpace.s3),
              children: [
                Expanded(
                  child: Text(_product!.name(lang), style: AppStyle.labelMd),
                ),
                Text(
                  '${_short(_product!.onHand)} ${unitLabelOf(l10n, _product!.unit)}',
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                const Icon(
                  Icons.close,
                  size: 18,
                  color: AppColors.textTertiary,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            DsField(
              label:
                  '${l10n.stockMoveQty}, ${unitLabelOf(l10n, _product!.unit)}',
              controller: _qty,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              enabled: !_busy,
            ),
            const SizedBox(height: AppSpace.s4),
            if (_isWriteOff)
              ..._reasonPicker(l10n)
            else
              ..._placePicker(l10n, lang),
          ],
        ],
      ),
    );
  }

  /// Why it went. Required: a write-off without one explains nothing.
  List<Widget> _reasonPicker(AppLocalizations l10n) {
    final reasons = {
      'SPOILED': l10n.wasteSpoiled,
      'EXPIRED': l10n.wasteExpired,
      'BROKEN': l10n.wasteBroken,
      'OTHER': l10n.wasteOther,
    };
    return [
      Text(l10n.stockWriteOffReason, style: AppStyle.labelSm),
      const SizedBox(height: AppSpace.s2),
      Wrap(
        spacing: AppSpace.s2,
        runSpacing: AppSpace.s2,
        children: [
          for (final entry in reasons.entries)
            _reason == entry.key
                ? DsButton.primary(
                    label: entry.value,
                    onPressed: _busy
                        ? null
                        : () => setState(() => _reason = entry.key),
                  )
                : DsButton(
                    label: entry.value,
                    onPressed: _busy
                        ? null
                        : () => setState(() => _reason = entry.key),
                  ),
        ],
      ),
      const SizedBox(height: AppSpace.s4),
      DsField(
        label: l10n.stockWriteOffNote,
        controller: _note,
        hintText: l10n.stockWriteOffNoteHint,
        enabled: !_busy,
      ),
    ];
  }

  /// From where, to where. Both within this branch.
  List<Widget> _placePicker(AppLocalizations l10n, String lang) => [
    Text(l10n.stockTransferFrom, style: AppStyle.labelSm),
    const SizedBox(height: AppSpace.s2),
    _places(lang, _fromId, (id) => setState(() => _fromId = id)),
    const SizedBox(height: AppSpace.s4),
    Text(l10n.stockTransferTo, style: AppStyle.labelSm),
    const SizedBox(height: AppSpace.s2),
    _places(lang, _toId, (id) => setState(() => _toId = id)),
  ];

  Widget _places(String lang, String? selected, void Function(String) onPick) =>
      Wrap(
        spacing: AppSpace.s2,
        runSpacing: AppSpace.s2,
        children: [
          for (final p in widget.places)
            selected == p.id
                ? DsButton.primary(
                    label: p.name(lang),
                    onPressed: _busy ? null : () => onPick(p.id),
                  )
                : DsButton(
                    label: p.name(lang),
                    onPressed: _busy ? null : () => onPick(p.id),
                  ),
        ],
      );

  String _short(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}
