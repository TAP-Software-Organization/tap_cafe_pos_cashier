import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/producible.dart';
import '../../models/receiving.dart';
import '../../providers/language_provider.dart';
import '../../services/stock_api_service.dart';
import 'receiving_sheet.dart';
import 'stock_move_sheet.dart';
import 'stocktake_sheet.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';

/// Where the cook says what they made.
///
/// Ingredients leave stock when the batch is made, not when a dish is sold:
/// broth boiled in the morning and sold as soup all day leaves the stock of
/// bones wrong until the last bowl, and a pot made but not sold is counted
/// nowhere at all (card #130).
///
/// Not a screen for the middle of service. It is used in the morning and
/// between the peaks, so it is built to be quick rather than clever: pick,
/// confirm the number, done.
class ProductionTabScreen extends StatefulWidget {
  const ProductionTabScreen({super.key, StockApiService? api}) : _api = api;

  final StockApiService? _api;

  @override
  State<ProductionTabScreen> createState() => _ProductionTabScreenState();
}

class _ProductionTabScreenState extends State<ProductionTabScreen> {
  late final StockApiService _api = widget._api ?? StockApiService();
  List<Producible>? _items;
  List<StockBalance> _balances = const [];
  List<StoragePlaceOption> _places = const [];
  /// Which half of the tab is showing: what is held, or what can be made.
  bool _showBalances = true;

  /// Narrowed to what is in the minus, after the cashier tapped the warning.
  bool _onlyNegative = false;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Three questions, one round trip each, asked together: the screen is
      // useless with any of them missing.
      final results = await Future.wait([
        _api.producibles(),
        _api.balances(),
        _api.receivingOptions(),
      ]);
      if (!mounted) return;
      setState(() {
        _items = results[0] as List<Producible>;
        _balances = results[1] as List<StockBalance>;
        _places = (results[2] as ReceivingOptions).places;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _open(Producible item) async {
    final saved = await showDsDrawer<bool>(
      context: context,
      builder: (_) => _ProductionSheet(item: item, api: _api),
    );
    if (saved == true && mounted) {
      await _load();
      if (!mounted) return;
      final l10n = l10nOfRead(context);
      final lang = context.read<LanguageProvider>().lang;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.productionSaved(item.name(lang)))),
      );
    }
  }

  Future<void> _move(StockMove move) async {
    final done = await showDsDrawer<bool>(
      context: context,
      builder: (_) => StockMoveSheet(
        api: _api,
        move: move,
        balances: _balances,
        places: _places,
      ),
    );
    if (done == true && mounted) {
      await _load();
      if (!mounted) return;
      final l10n = l10nOfRead(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            move == StockMove.writeOff ? l10n.stockWrittenOff : l10n.stockTransferred,
          ),
        ),
      );
    }
  }

  /// Walking round with a sheet. Nothing is frozen while it is open: the
  /// kitchen goes on selling, and those sales belong to the next count.
  Future<void> _stocktake() async {
    final done = await showDsDrawer<bool>(
      context: context,
      builder: (_) => StocktakeSheet(api: _api, places: _places),
    );
    if (done == true && mounted) {
      await _load();
      if (!mounted) return;
      final l10n = l10nOfRead(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.countDone)));
    }
  }

  Future<void> _receive() async {
    final taken = await showDsDrawer<bool>(
      context: context,
      builder: (_) => ReceivingSheet(api: _api),
    );
    if (taken == true && mounted) {
      await _load();
      if (!mounted) return;
      final l10n = l10nOfRead(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.receivingDone)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final items = _items;

    if (_loading && items == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return DsEmptyState(
        icon: Icons.error_outline,
        title: l10n.productionLoadFailed,
        message: _error,
        action: DsButton(label: l10n.retry, onPressed: _load),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s4, AppSpace.s4, AppSpace.s4, 0),
          child: Wrap(
            spacing: AppSpace.s2,
            runSpacing: AppSpace.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DsSegment<bool>(
                value: _showBalances,
                onChanged: (v) => setState(() => _showBalances = v),
                items: [
                  DsSegmentItem(value: true, label: l10n.stockBalances),
                  DsSegmentItem(value: false, label: l10n.stockSemiFinished),
                ],
              ),
              DsButton(
                label: l10n.receivingTitle,
                icon: Icons.local_shipping_outlined,
                onPressed: _receive,
              ),
              DsButton(
                label: l10n.stockWriteOffTitle,
                icon: Icons.delete_outline,
                onPressed: () => _move(StockMove.writeOff),
              ),
              if (_places.length > 1)
                DsButton(
                  label: l10n.stockTransferTitle,
                  icon: Icons.swap_horiz,
                  onPressed: () => _move(StockMove.transfer),
                ),
              DsButton(
                label: l10n.countOpen,
                icon: Icons.fact_check_outlined,
                onPressed: _stocktake,
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _showBalances
                ? _balancesList(l10n)
                : (items == null || items.isEmpty)
                // Nothing to make is not an error: the cafe has not written a
                // recipe for a semi-finished good yet, and the admin is where
                // that is done.
                ? DsEmptyState(
                    icon: Icons.soup_kitchen_outlined,
                    title: l10n.productionNothingToMake,
                    message: l10n.productionNothingToMakeHint,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s3),
                    itemBuilder: (_, i) => _ProducibleCard(
                      item: items[i],
                      onTap: () => _open(items[i]),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  /// What the branch holds. The first thing a cashier wants from this tab,
  /// which is why it is the half that opens.
  Widget _balancesList(AppLocalizations l10n) {
    if (_balances.isEmpty) {
      return DsEmptyState(
        icon: Icons.inventory_2_outlined,
        title: l10n.stockNothingHeld,
        message: l10n.stockNothingHeldHint,
      );
    }
    final lang = context.watch<LanguageProvider>().lang;
    // Below zero means the kitchen used something the books never saw arrive
    // — nearly always a batch somebody cooked without recording it. Worth a
    // line at the top, because the cafe otherwise wonders where a dish went.
    final negative = _balances.where((b) => b.onHand < 0).toList();
    final shown = _onlyNegative ? negative : _balances;
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpace.s4),
      itemCount: shown.length + (negative.isEmpty ? 0 : 1),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s2),
      itemBuilder: (_, rawIndex) {
        if (negative.isNotEmpty && rawIndex == 0) {
          return DsRow(
            onTap: () => setState(() => _onlyNegative = !_onlyNegative),
            padding: const EdgeInsets.all(AppSpace.s4),
            children: [
              const Icon(Icons.error_outline, size: 18, color: AppColors.textError),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Text(
                  l10n.stockBelowZero(negative.length),
                  style: AppStyle.labelSm.copyWith(color: AppColors.textError),
                ),
              ),
              Text(
                _onlyNegative ? l10n.stockShowAll : l10n.stockShowThem,
                style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
              ),
            ],
          );
        }
        final b = shown[rawIndex - (negative.isEmpty ? 0 : 1)];
        return DsRow(
          padding: const EdgeInsets.all(AppSpace.s4),
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(b.name(lang), style: AppStyle.labelMd),
                  const SizedBox(height: AppSpace.s1),
                  Text(
                    '${l10n.stockValue}: ${Money.format(b.value)}',
                    style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
                  ),
                ],
              ),
            ),
            if (b.low) ...[
              DsBadge(label: l10n.stockLow, tone: DsTone.warning),
              const SizedBox(width: AppSpace.s3),
            ],
            Text(
              '${_qty(b.onHand)} ${unitLabel(l10n, b.unit)}',
              style: AppStyle.labelMd.copyWith(
                // Below zero means something was sold or used that the books
                // never saw arrive; it is worth seeing rather than hiding.
                color: b.onHand < 0 ? AppColors.textError : AppColors.textPrimary,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProducibleCard extends StatelessWidget {
  const _ProducibleCard({required this.item, required this.onTap});

  final Producible item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = context.watch<LanguageProvider>().lang;
    // Red means «sold more than was made», not «we are out of it». Nothing on
    // the shelf is ordinary — a batch that has not been boiled yet reads zero
    // — and colouring it like a fault teaches the cook to ignore the colour.
    final short = item.onHand < 0;
    return DsRow(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpace.s4),
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.name(lang), style: AppStyle.labelMd),
              const SizedBox(height: AppSpace.s1),
              Text(
                '${l10n.stockOnHand}: ${_qty(item.onHand)} ${unitLabel(l10n, item.unit)}',
                style: AppStyle.paraXs.copyWith(
                  // A negative balance means a batch was sold but never
                  // recorded; saying so quietly is the whole point of it.
                  color: short ? AppColors.textError : AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right, color: AppColors.textTertiary),
      ],
    );
  }
}

/// Pick the batches, confirm what came out, done.
class _ProductionSheet extends StatefulWidget {
  const _ProductionSheet({required this.item, required this.api});

  final Producible item;
  final StockApiService api;

  @override
  State<_ProductionSheet> createState() => _ProductionSheetState();
}

class _ProductionSheetState extends State<_ProductionSheet> {
  final _output = TextEditingController();
  int _batches = 1;
  bool _busy = false;
  String? _error;
  /// Whether the cook has typed over the planned number.
  bool _edited = false;

  @override
  void initState() {
    super.initState();
    _output.text = _planned();
    _output.addListener(() => _edited = true);
  }

  @override
  void dispose() {
    _output.dispose();
    super.dispose();
  }

  String _planned() {
    final yield_ = widget.item.plannedYield;
    if (yield_ == null || yield_ <= 0) return '';
    return _qty(yield_ * _batches);
  }

  void _setBatches(int n) {
    setState(() {
      _batches = n;
      // The planned number follows the batches until the cook overrides it;
      // after that it is theirs and must not be rewritten underneath them.
      if (!_edited) _output.text = _planned();
    });
  }

  Future<void> _save() async {
    final qty = double.tryParse(_output.text.trim().replaceAll(',', '.'));
    // Read, not watch: this runs from a tap, and watching a provider outside
    // build throws — which the button swallowed as "nothing happened".
    final l10n = l10nOfRead(context);
    if (qty == null || qty <= 0) {
      setState(() => _error = l10n.productionOutputRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.produce(
        productId: widget.item.id,
        batches: _batches,
        outputQty: qty,
      );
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
    final item = widget.item;

    return DsDrawerSheet(
      title: item.name(lang),
      subtitle: l10n.productionTitle,
      onClose: () => Navigator.of(context).pop(false),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.productionBatches, style: AppStyle.labelSm),
          const SizedBox(height: AppSpace.s2),
          Row(
            children: [
              for (final n in const [1, 2, 3, 4])
                Padding(
                  padding: const EdgeInsets.only(right: AppSpace.s2),
                  child: _batches == n
                      ? DsButton.primary(
                          label: '$n',
                          onPressed: _busy ? null : () => _setBatches(n),
                        )
                      : DsButton(
                          label: '$n',
                          onPressed: _busy ? null : () => _setBatches(n),
                        ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.s4),
          DsField(
            label: '${l10n.productionOutput}, ${unitLabel(l10n, item.unit)}',
            controller: _output,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            enabled: !_busy,
            hintText: l10n.productionOutputHint,
          ),
          const SizedBox(height: AppSpace.s4),
          Text(l10n.productionWillTake, style: AppStyle.labelSm),
          const SizedBox(height: AppSpace.s2),
          for (final line in item.recipe)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s1),
              child: Row(
                children: [
                  Expanded(
                    child: Text(line.name(lang), style: AppStyle.paraSm),
                  ),
                  Text(
                    '${_qty(line.grossQty * _batches)} ${unitLabel(l10n, line.unit)}',
                    style: AppStyle.labelSm,
                  ),
                ],
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.s3),
            Text(
              _error!,
              style: AppStyle.paraXs.copyWith(color: AppColors.textError),
            ),
          ],
          const SizedBox(height: AppSpace.s5),
          DsButton(
            label: l10n.productionSave,
            expand: true,
            busy: _busy,
            onPressed: _busy ? null : _save,
          ),
        ],
      ),
    );
  }
}

/// Trailing zeros help nobody on a kitchen screen.
String _qty(double v) {
  if (v == v.roundToDouble()) return v.toStringAsFixed(0);
  return v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
}

/// The unit as the cafe says it, not as the database spells it.
String unitLabel(AppLocalizations l10n, String unit) => switch (unit) {
  'ML' => l10n.unitMl,
  'PCS' => l10n.unitPcs,
  _ => l10n.unitG,
};
