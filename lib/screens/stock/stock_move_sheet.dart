import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../utils/search_match.dart';
import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/receiving.dart';
import '../../providers/language_provider.dart';
import '../../services/stock_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_form_screen.dart';
import '../../widgets/glass_section_scaffold.dart';
import 'receiving_sheet.dart' show unitLabelOf;
import 'write_offs_sheet.dart';

/// The two things a cafe does to stock that are not selling it.
enum StockMove {
  /// Something is gone and nobody sold it.
  writeOff,

  /// It is still here, just somewhere else.
  transfer,
}

/// One screen for both, because they ask almost the same questions: which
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
    final g = GlassLayout.of(context);
    final needle = _search.text.trim();
    // Весь склад, а не первые строки: у кафе полторы сотни позиций, и
    // обрезанный список прятал всё, что ниже восьмой (Расул, 15 дек 2026).
    // Список крутится сам и строит только видимые строки, как в приёмке.
    final shown = widget.balances
        .where((b) => searchHit(needle, [b.nameEn, b.nameRu, b.nameTm]))
        .toList();
    final product = _product;
    final unit = product == null ? '' : unitLabelOf(l10n, product.unit);

    // Раскладка макета GlassWriteOff: экраном, а не боковой панелью. Слева
    // склад с поиском, посередине — что списывают и почему (или откуда и
    // куда переносят), рядом поле «Сколько» с цифровой панелью; провести —
    // красной плиткой справа.
    return GlassFormScreen(
      title: _isWriteOff ? l10n.stockWriteOffTitle : l10n.stockTransferTitle,
      subtitle: _isWriteOff
          ? l10n.stockWriteOffSubtitle
          : l10n.stockTransferSubtitle,
      backLabel: l10n.stockTab,
      backTileLabel: l10n.secGlassBackToStock,
      onClose: () => Navigator.of(context).pop(false),
      maxContentWidth: double.infinity,
      bodyPadding: const EdgeInsets.all(AppSpace.g7),
      scrollable: false,
      headTrailing: _busy
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : null,
      actions: [
        // Единственное красное на экране. Пока документ уходит на бокс,
        // плитка не нажимается — второй раз его не отправить.
        GlassSectionAction(
          label: _isWriteOff ? l10n.stockWriteOffPost : l10n.stockTransferPost,
          icon: _isWriteOff ? Icons.delete_outline : Icons.sync_alt,
          tone: GlassTileTone.primary,
          onPressed: _busy ? null : _save,
        ),
        // Прошлые списания — рядом с самим списанием, как прошлые приходы у
        // прихода и прошлые пересчёты у инвентаризации (Расул, 21 дек 2026).
        // Списывая, смотрят, не списали ли это уже вчера. Перемещению такая
        // плитка ни к чему: это не списание.
        if (_isWriteOff)
          GlassSectionAction(
            label: l10n.stockWriteOffsOpen,
            icon: Icons.format_list_bulleted,
            onPressed: _busy ? null : _history,
          ),
      ],
      masterWidth: g.narrow ? 240 : 320,
      master: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsSearchField(
            controller: _search,
            hintText: l10n.receivingSearch,
            width: double.infinity,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpace.g3),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: shown.length,
              itemBuilder: (_, i) {
                final b = shown[i];
                final selected = b.id == product?.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: GlassMasterRow(
                    label: b.name(lang),
                    selected: selected,
                    count: '${_short(b.onHand)} ${unitLabelOf(l10n, b.unit)}',
                    // Второе касание снимает выбор: кто выбрал не то, не
                    // должен закрывать экран.
                    onTap: () {
                      if (_busy) return;
                      setState(() {
                        _product = selected ? null : b;
                        // Количество набирали для прежней позиции: у новой
                        // оно своё. Причина и заметка остаются.
                        _qty.clear();
                      });
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: product == null
                ? _formHint(l10n)
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          product.name(lang),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppStyle.title.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${l10n.stockOnHand}: '
                          '${_short(product.onHand)} $unit',
                          style: AppStyle.label.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink2,
                          ),
                        ),
                        const SizedBox(height: AppSpace.g7),
                        if (_isWriteOff)
                          ..._reasonPicker(l10n)
                        else
                          ..._placePicker(l10n, lang),
                        if (_error != null) ...[
                          const SizedBox(height: AppSpace.g5),
                          _errorText(),
                        ],
                      ],
                    ),
                  ),
          ),
          const SizedBox(width: AppSpace.g7),
          SizedBox(
            width: g.narrow ? 264 : 348,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GlassFormNumberField(
                  key: const ValueKey('move_qty'),
                  label: product == null
                      ? l10n.stockMoveQty
                      : '${l10n.stockMoveQty}, $unit',
                  controller: _qty,
                  active: product != null,
                  enabled: !_busy && product != null,
                ),
                const SizedBox(height: AppSpace.g4),
                Expanded(
                  child: GlassFormNumpad(
                    controller: product == null ? null : _qty,
                    enabled: !_busy,
                    backspaceLabel: l10n.kbBackspace,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorText() => Text(
    _error!,
    style: AppStyle.label.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.tintInk,
    ),
  );

  /// Пока продукт не выбран: подсказка, а если «провести» уже нажимали —
  /// что именно не так.
  Widget _formHint(AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        l10n.secGlassPickRow,
        style: AppStyle.body.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.ink3,
        ),
      ),
      if (_error != null) ...[
        const SizedBox(height: AppSpace.g5),
        _errorText(),
      ],
    ],
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.g3),
    child: Text(
      text,
      style: AppStyle.caption.copyWith(
        fontWeight: FontWeight.w700,
        color: AppColors.ink2,
      ),
    ),
  );

  /// Why it went. Required: a write-off without one explains nothing.
  List<Widget> _reasonPicker(AppLocalizations l10n) {
    final reasons = {
      'SPOILED': l10n.wasteSpoiled,
      'EXPIRED': l10n.wasteExpired,
      'BROKEN': l10n.wasteBroken,
      'OTHER': l10n.wasteOther,
    }.entries.toList();
    // Крупные плитки два на два; выбранная — чёрная.
    Widget tile(MapEntry<String, String> entry) => Expanded(
      child: GlassSurface(
        level: _reason == entry.key ? GlassLevel.selected : GlassLevel.strong,
        radius: AppRadius.tile,
        height: 72,
        blur: false,
        alignment: Alignment.center,
        onTap: _busy ? null : () => setState(() => _reason = entry.key),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            entry.value,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: AppStyle.body.copyWith(
              fontWeight: FontWeight.w700,
              color: _reason == entry.key
                  ? AppColors.onSelected
                  : AppColors.ink,
            ),
          ),
        ),
      ),
    );
    return [
      _label(l10n.stockWriteOffReason),
      Row(
        children: [
          tile(reasons[0]),
          const SizedBox(width: AppSpace.g4),
          tile(reasons[1]),
        ],
      ),
      const SizedBox(height: AppSpace.g4),
      Row(
        children: [
          tile(reasons[2]),
          const SizedBox(width: AppSpace.g4),
          tile(reasons[3]),
        ],
      ),
      const SizedBox(height: AppSpace.g7),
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
    _label(l10n.stockTransferFrom),
    _places(lang, _fromId, (id) => setState(() => _fromId = id)),
    const SizedBox(height: AppSpace.g7),
    _label(l10n.stockTransferTo),
    _places(lang, _toId, (id) => setState(() => _toId = id)),
  ];

  // Выбранное место — чёрное: красное на экране одно, и это «Переместить».
  Widget _places(String lang, String? selected, void Function(String) onPick) =>
      Wrap(
        spacing: AppSpace.g3,
        runSpacing: AppSpace.g3,
        children: [
          for (final p in widget.places)
            GlassChoicePill(
              label: p.name(lang),
              selected: selected == p.id,
              onPressed: _busy ? null : () => onPick(p.id),
            ),
        ],
      );

  String _short(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}
