import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../utils/search_match.dart';
import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/receiving.dart';
import '../../printing/paper.dart';
import '../../printing/paper_preview.dart';
import '../../printing/stock_docs.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/setup_provider.dart';
import '../../services/stock_api_service.dart';
import '../../services/data_changes.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_form_screen.dart';
import '../../widgets/glass_section_scaffold.dart';
import 'invoices_history_sheet.dart';

/// A delivery arriving at the back door, typed in while the driver waits.
///
/// Built as the sheet of paper it replaces: every product the cafe holds, in
/// one list, and the cashier fills in a quantity and a price only against
/// what actually came. No pickers, no second sheet to open per line — the
/// cashier is holding a box.
///
/// This is where a product first gets a price. Until something priced comes
/// in, average cost is zero and every dish made of it reads as free, so the
/// invoice is not paperwork — it is the input to the whole cost side.
class ReceivingSheet extends StatefulWidget {
  const ReceivingSheet({super.key, required this.api});

  final StockApiService api;

  @override
  State<ReceivingSheet> createState() => _ReceivingSheetState();
}

class _ReceivingSheetState extends State<ReceivingSheet> {
  final _search = TextEditingController();
  final _number = TextEditingController();
  final Map<String, TextEditingController> _qty = {};
  final Map<String, TextEditingController> _price = {};

  /// The unit each line is typed in: a purchase unit's id, or '' for the
  /// product's own base unit. Starts at what the cafe usually buys it by.
  final Map<String, String> _unitOf = {};

  ReceivingOptions? _options;
  String? _supplierId;
  String? _error;
  bool _loading = true;
  bool _busy = false;

  /// Поставщика и место хранения заводят в справочнике, не уходя с прихода, —
  /// и тогда список должен их знать, когда приход снова перед глазами
  /// (Расул, 21 дек 2026: «новый поставщик не сразу появлялся»).
  late final Listenable _fresh = DataChanges.instance.on(const [
    DataTopic.suppliers,
    DataTopic.places,
    DataTopic.products,
  ]);

  @override
  void initState() {
    super.initState();
    _fresh.addListener(_load);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _fresh.removeListener(_load);
    _search.dispose();
    _number.dispose();
    for (final c in [..._qty.values, ..._price.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final options = await widget.api.receivingOptions();
      if (!mounted) return;
      setState(() {
        _options = options;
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

  TextEditingController _controller(
    Map<String, TextEditingController> box,
    String id,
  ) =>
      box.putIfAbsent(id, () => TextEditingController()..addListener(_recount));

  void _recount() => setState(() {});

  /// The unit a line is typed in. Null: the base unit, one to one.
  PurchaseUnit? _unit(StockProductOption p) {
    final id = _unitOf[p.id] ?? p.defaultUnit?.id ?? '';
    if (id.isEmpty) return null;
    for (final u in p.units) {
      if (u.id == id) return u;
    }
    return null;
  }

  double _number_(String raw) =>
      double.tryParse(raw.trim().replaceAll(',', '.')) ?? 0;

  /// Only the rows the cashier actually filled in.
  List<StockProductOption> get _filled {
    final products = _options?.products ?? const <StockProductOption>[];
    return products.where((p) => _number_(_qty[p.id]?.text ?? '') > 0).toList();
  }

  double get _total => _filled.fold(
    0,
    (sum, p) =>
        sum + _number_(_qty[p.id]!.text) * _number_(_price[p.id]?.text ?? ''),
  );

  /// Накладная на бумаге: её подписывают обе стороны, поэтому в ней стоят
  /// количество, цена и сумма каждой строки, а не один итог.
  Future<void> _printNote() async {
    final filled = _filled;
    if (filled.isEmpty) return;
    final lang = context.read<LanguageProvider>().lang;
    final String cafe = context.read<SetupProvider>().branchName ?? '';
    final who = context.read<AuthProvider>().user?.username;
    final l10n = l10nOfRead(context);
    final supplier = (_options?.suppliers ?? const [])
        .where((s) => s.id == _supplierId)
        .map((s) => s.name)
        .firstOrNull;

    final lines = [
      for (final p in filled)
        ReceivedLine(
          name: p.name(lang),
          // Единица та, в которой набирали: приняли «штуку» по 500 мл —
          // в накладной штука, иначе поставщик не узнает свою поставку.
          unit: _unit(p)?.code ?? unitLabelOf(l10n, p.baseUnit),
          qty: _number_(_qty[p.id]!.text),
          price: _number_(_price[p.id]?.text ?? ''),
        ),
    ];

    final paper = await Paper.load();
    if (!mounted) return;
    await showPaperPreview(
      context,
      title: l10n.receivingPrintNote,
      fileName: 'prihod.pdf',
      document: () => receivingNotePdf(
        paper: paper,
        cafe: cafe,
        lines: lines,
        supplier: supplier,
        number: _number.text,
        printedBy: who,
        locale: lang,
      ),
    );
  }

  Future<void> _post() async {
    final l10n = l10nOfRead(context);
    final filled = _filled;
    if (filled.isEmpty) {
      setState(() => _error = l10n.receivingNothingTyped);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.receive(
        supplierId: _supplierId,
        number: _number.text,
        lines: [for (final p in filled) _line(p)],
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

  /// One invoice line as the box takes it. кг / л the till made up has no id
  /// on the box, so it goes as grams (millilitres) and a price per one.
  Map<String, dynamic> _line(StockProductOption p) {
    final unit = _unit(p);
    final qty = _number_(_qty[p.id]!.text);
    final price = _number_(_price[p.id]?.text ?? '');
    if (unit != null && unit.isVirtual) {
      return {
        'productId': p.id,
        'quantity': qty * unit.factorToBase,
        'unitPrice': price / unit.factorToBase,
      };
    }
    return {
      'productId': p.id,
      'quantity': qty,
      if (unit != null) 'unitId': unit.id,
      'unitPrice': price,
    };
  }

  /// Прошлые накладные. Ничего не пишет, поэтому начатый приход остаётся
  /// как был — посмотрел прошлую цену и вбиваешь дальше.
  Future<void> _history() async {
    await showDsFullScreen<void>(
      context: context,
      builder: (_) => InvoicesHistorySheet(api: widget.api),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = context.watch<LanguageProvider>().lang;
    final options = _options;
    final needle = _search.text.trim();
    final shown = (options?.products ?? const <StockProductOption>[])
        .where((p) => searchHit(needle, [p.nameEn, p.nameRu, p.nameTm]))
        .toList();

    // Pinned to the bottom, not left at the end of the list. Every product
    // the cafe holds is on this sheet, so the driver's three lines sit
    // somewhere in a hundred rows — and the running total is the thing being
    // checked against the paper in the cashier's hand while they type.
    final footer = _loading
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null) ...[
                // Beside the total and the button that was refused, rather
                // than wherever the list happened to be scrolled to.
                Text(
                  _error!,
                  style: AppStyle.paraXs.copyWith(color: AppColors.textError),
                ),
                const SizedBox(height: AppSpace.s2),
              ],
              GlassFormTotal(
                label: l10n.receivingTotal,
                value: Money.format(_total),
              ),
            ],
          );

    // Раскладка макета GlassReceiving: лист накладной в карточке, всё, что
    // что-то делает, — плитками справа, итог прижат к низу листа.
    return GlassFormScreen(
      title: l10n.receivingTitle,
      subtitle: l10n.receivingSubtitle,
      backLabel: l10n.stockTab,
      backTileLabel: l10n.secGlassBackToStock,
      onClose: () => Navigator.of(context).pop(false),
      // Пока документ уходит на бокс, это видно в полосе: плитка в это время
      // не нажимается, а крутилки сама не несёт.
      headTrailing: _busy
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : null,
      actions: [
        // Единственное красное на экране. Пока приход уходит на бокс,
        // плитка не нажимается — второй раз его не отправить.
        GlassSectionAction(
          label: l10n.receivingPost,
          icon: Icons.check,
          tone: GlassTileTone.primary,
          onPressed: _busy || _loading ? null : _post,
        ),
        // Печатают то, что набрано, ещё до проведения: накладную сверяют с
        // поставщиком, пока он не уехал (Расул, 21 дек 2026). Пока ни одной
        // строки нет, печатать нечего.
        GlassSectionAction(
          label: l10n.receivingPrintNote,
          icon: Icons.print_outlined,
          onPressed: _busy || _filled.isEmpty ? null : _printNote,
        ),
        // Прошлые приходы — рядом с самим приходом, как у инвентаризации:
        // «почём брали в прошлый раз» спрашивают, уже вбивая накладную.
        GlassSectionAction(
          label: l10n.invoicesHistoryOpen,
          icon: Icons.history,
          onPressed: _busy ? null : _history,
        ),
      ],
      footer: footer,
      // Крутит себя сам: шапка уезжает вместе со списком, а строки строятся
      // только видимые. На складе Кристалла 718 позиций, у каждой два поля
      // ввода — полторы тысячи полей разом не построишь.
      scrollable: false,
      child: _loading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpace.s8),
                child: CircularProgressIndicator(),
              ),
            )
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DsField(
                        label: l10n.receivingNumber,
                        controller: _number,
                        hintText: l10n.receivingNumberHint,
                        enabled: !_busy,
                      ),
                      if ((options?.suppliers ?? const []).isNotEmpty) ...[
                        const SizedBox(height: AppSpace.s4),
                        Text(l10n.receivingSupplier, style: AppStyle.labelSm),
                        const SizedBox(height: AppSpace.s2),
                        Wrap(
                          spacing: AppSpace.s2,
                          runSpacing: AppSpace.s2,
                          children: [
                            // Выбранный поставщик — чёрный; второе
                            // нажатие снимает выбор.
                            for (final s in options!.suppliers)
                              GlassChoicePill(
                                label: s.name,
                                selected: _supplierId == s.id,
                                onPressed: _busy
                                    ? null
                                    : () => setState(
                                        () => _supplierId = _supplierId == s.id
                                            ? null
                                            : s.id,
                                      ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: AppSpace.s4),
                      DsSearchField(
                        controller: _search,
                        hintText: l10n.receivingSearch,
                        width: double.infinity,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: AppSpace.s3),
                    ],
                  ),
                ),
                if (shown.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpace.s5,
                      ),
                      child: Text(
                        l10n.receivingNoProducts,
                        style: AppStyle.paraSm.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                  )
                else
                  SliverList.builder(
                    itemCount: shown.length,
                    itemBuilder: (_, i) => _row(shown[i], lang, l10n),
                  ),
              ],
            ),
    );
  }

  /// One product: name, what it is bought by, how much came and at what price.
  Widget _row(StockProductOption p, String lang, AppLocalizations l10n) {
    final unit = _unit(p);
    final base = unitLabelOf(l10n, p.baseUnit);
    final factor = unit?.factorToBase ?? 1;
    final said = unit?.code ?? base;
    final lastEach = p.lastPricePerBase == null
        ? null
        : p.lastPricePerBase! * factor;
    final priceBox = _controller(_price, p.id);
    // Сколько пришло × по какой цене. В той единице, в которой набрано: два
    // мешка по десять — двадцать, а не сумма за грамм.
    final lineTotal =
        _number_(_controller(_qty, p.id).text) * _number_(priceBox.text);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(p.name(lang), style: AppStyle.labelSm),
                const SizedBox(height: 4),
                // What the quantity and the price are typed in. Says plainly
                // what one unit means on the shelf, so nobody types sacks
                // into a box that counts grams.
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    DsTagChip(
                      label: base,
                      selected: unit == null,
                      showCheck: false,
                      onTap: _busy
                          ? null
                          : () => setState(() => _unitOf[p.id] = ''),
                    ),
                    for (final u in p.units)
                      DsTagChip(
                        label: u.code,
                        caption: '${_short(u.factorToBase)} $base',
                        selected: unit?.id == u.id,
                        showCheck: false,
                        onTap: _busy
                            ? null
                            : () => setState(() => _unitOf[p.id] = u.id),
                      ),
                  ],
                ),
                // In the unit chosen above, so «2 мешка» sits next to what is
                // left and what it cost last time, not grams to divide in
                // one's head (Rasul, 5 Dec 2026). A box before 1.1.7 sends
                // neither, and the line stays empty.
                if (p.onHand != null || lastEach != null) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpace.s2,
                    children: [
                      if (p.onHand != null)
                        Text(
                          '${l10n.receivingInStock}: ${_short(p.onHand! / factor)} $said',
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      if (lastEach != null)
                        Text(
                          '${l10n.receivingLastPrice}: ${Money.format(lastEach)} / $said',
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      if (lastEach != null &&
                          priceBox.text.trim().isEmpty &&
                          !_busy)
                        InkWell(
                          onTap: () => priceBox.text = _price4(lastEach),
                          child: Text(
                            l10n.receivingUseLastPrice,
                            style: AppStyle.labelXs.copyWith(
                              color: AppColors.textBrand,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            flex: 2,
            child: DsField(
              label: l10n.receivingQty,
              controller: _controller(_qty, p.id),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              enabled: !_busy,
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            flex: 2,
            child: DsField(
              label: l10n.receivingPrice,
              controller: priceBox,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              enabled: !_busy,
            ),
          ),
          // Сколько стоит эта строка (Расул, 17 дек 2026: «написал, пришло 2
          // килограмма по 10 манат — рядом должна появиться общая сумма 20
          // манат»). Считать в уме, глядя на две колонки, приходилось на
          // каждой позиции накладной, а сверять её с бумагой — по итогу,
          // когда ошибка уже внутри.
          //
          // Не поле: это ответ, а не вопрос. Пусто, пока не заполнено и то,
          // и другое — нулём накладная не сходится ни с чем.
          const SizedBox(width: AppSpace.s2),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.receivingLineTotal,
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    lineTotal > 0 ? Money.format(lineTotal) : '—',
                    style: AppStyle.labelSm.copyWith(
                      color: lineTotal > 0
                          ? AppColors.textPrimary
                          : AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A price to type back in: per gram it is 0.0048, so two places are not enough.
  String _price4(double v) {
    final s = v.toStringAsFixed(4);
    return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
  }

  String _short(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}

/// The unit as the cafe says it.
String unitLabelOf(AppLocalizations l10n, String unit) => switch (unit) {
  'ML' => l10n.unitMl,
  'PCS' => l10n.unitPcs,
  _ => l10n.unitG,
};
