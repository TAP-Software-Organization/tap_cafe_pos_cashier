import 'dart:async';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../utils/glass_layout.dart';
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

  /// Строка, которую набирают цифровой панелью, и какое из двух её полей.
  String? _selectedId;
  bool _priceActive = false;

  /// Лупа открыла строку поиска.
  bool _searching = false;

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
    HardwareKeyboard.instance.addHandler(_onHardwareKey);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _fresh.removeListener(_load);
    HardwareKeyboard.instance.removeHandler(_onHardwareKey);
    _keyGap?.cancel();
    _search.dispose();
    _number.dispose();
    _qtyFocus.dispose();
    _priceFocus.dispose();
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

  StockProductOption? get _selected => (_options?.products ?? const [])
      .where((p) => p.id == _selectedId)
      .firstOrNull;

  /// Поле, в которое сейчас пишет цифровая панель.
  TextEditingController? get _activeBox {
    final p = _selected;
    if (p == null) return null;
    return _controller(_priceActive ? _price : _qty, p.id);
  }

  /// Фокус полей панели набора. Поля — настоящие: когда фокус в одном из
  /// них, клавиатура и сканер пишут туда как обычно.
  final _qtyFocus = FocusNode();
  final _priceFocus = FocusNode();

  /// Последним вводом была настоящая клавиатура (а не касание).
  bool _lastInputWasKey = false;

  /// То же, но на момент начала текущего касания: к обработчику нажатия
  /// [_lastInputWasKey] уже сброшен самим касанием.
  bool _typedBeforeTouch = false;

  void _onPointerDown(PointerDownEvent event) {
    // Палец — всегда «не клавиатура», что бы ни нажимали до него: фокус от
    // касания поднял бы системную клавиатуру Windows. Мышь рядом с
    // клавиатурой — тот же человек за столом, ей фокус можно.
    _typedBeforeTouch =
        event.kind != PointerDeviceKind.touch && _lastInputWasKey;
    _lastInputWasKey = false;
  }

  /// Знак с клавиатуры, который ждёт, не окажется ли он началом серии.
  String? _pendingKey;

  /// Идёт пауза после знака: следующий знак раньше её конца — серия.
  Timer? _keyGap;

  /// Быстрее человек не печатает: так сыплет знаки сканер штрихкодов. Его
  /// серия — не количество и не цена, в поле она не идёт.
  static const _scannerGap = Duration(milliseconds: 30);

  /// Длиннее число в накладной не бывает (с запасом); экранная панель
  /// длину не ограничивает, но на ней и серию не набрать.
  static const _maxHardwareLength = 12;

  void _typed(TextEditingController box, String ch) {
    if (_keyGap?.isActive ?? false) {
      // Знак пришёл вдогонку — это серия: отложенный не пишем, этот тоже,
      // и ждём тишины.
      _pendingKey = null;
      _keyGap!.cancel();
      _keyGap = Timer(_scannerGap, () {});
      return;
    }
    _pendingKey = ch;
    _keyGap = Timer(_scannerGap, () {
      final key = _pendingKey;
      _pendingKey = null;
      if (key == null || !mounted || _busy) return;
      // Поле могли сменить за эти 30 мс — пишем в то, что активно сейчас.
      final target = _activeBox;
      if (target != null) _write(target, key);
    });
  }

  void _write(TextEditingController box, String ch) {
    final text = box.text;
    if (text.length >= _maxHardwareLength) return;
    // Второй разделитель с клавиатуры не принимаем: с двумя число не
    // разбирается. (Экранная панель этого не проверяет.)
    final separator = ch == '.' || ch == ',';
    if (separator && (text.contains('.') || text.contains(','))) return;
    box.text = text + ch;
  }

  /// Выбор строки. Фокус в поле ставится только тому, кто печатает на
  /// настоящей клавиатуре и выбирает строку мышью (последний ввод был с
  /// клавиатуры), или у кого поле панели уже было в фокусе. Касание пальцем фокуса не даёт: на сенсорной кассе
  /// фокус в поле поднимает системную клавиатуру Windows, а набирают здесь
  /// цифровой панелью экрана. Подключённая клавиатура при этом всё равно
  /// пишет в активное поле — см. [_onHardwareKey].
  void _select(StockProductOption p, {bool price = false}) {
    final focus =
        _typedBeforeTouch || _qtyFocus.hasFocus || _priceFocus.hasFocus;
    setState(() {
      _selectedId = p.id;
      _priceActive = price;
    });
    if (!focus) return;
    // Панель набора для первой выбранной строки ещё не собрана — фокус
    // переводится после кадра.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _selectedId != p.id) return;
      (_priceActive ? _priceFocus : _qtyFocus).requestFocus();
    });
  }

  /// Настоящая клавиатура без фокуса в поле: нажатия уходят в активное поле
  /// панели набора — так же, как клавиши экранной панели. Когда фокус стоит
  /// в каком-то поле по-настоящему (поиск, номер накладной, само поле
  /// панели), это его дело — не вмешиваемся.
  bool _onHardwareKey(KeyEvent event) {
    if (event is KeyUpEvent) return false;
    _lastInputWasKey = true;
    if (!mounted || _busy) return false;
    // Поверх прихода открыто окно (поставщик, история) — клавиши его.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
    final box = _activeBox;
    if (box == null) return false;

    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused != null &&
        (focused.widget is EditableText ||
            focused.findAncestorWidgetOfExactType<EditableText>() != null)) {
      return false;
    }
    final keys = HardwareKeyboard.instance;
    if (keys.isControlPressed || keys.isMetaPressed || keys.isAltPressed) {
      return false;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _pendingKey = null;
      final text = box.text;
      if (text.isNotEmpty) {
        box.text = text.substring(0, text.length - 1);
      }
      return true;
    }
    final ch = event.character;
    if (ch == null || ch.length != 1) return false;
    final digit = ch.codeUnitAt(0) >= 0x30 && ch.codeUnitAt(0) <= 0x39;
    final separator = ch == '.' || ch == ',';
    if (!digit && !separator) {
      // Буква посреди серии сканера — тоже её часть.
      if (_keyGap?.isActive ?? false) _typed(box, ch);
      return false;
    }
    _typed(box, ch);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = context.watch<LanguageProvider>().lang;
    final g = GlassLayout.of(context);
    final options = _options;
    final needle = _search.text.trim();
    final shown = (options?.products ?? const <StockProductOption>[])
        .where((p) => searchHit(needle, [p.nameEn, p.nameRu, p.nameTm]))
        .toList();
    final suppliers = options?.suppliers ?? const [];
    final widths = (
      qty: g.narrow ? 84.0 : 112.0,
      price: g.narrow ? 92.0 : 124.0,
      sum: g.narrow ? 84.0 : 100.0,
    );

    // Раскладка макета GlassReceiving: слева лист накладной таблицей, рядом
    // карточка выбранной строки с цифровой панелью и итогом, всё, что что-то
    // делает, — плитками справа.
    final screen = GlassFormScreen(
      title: l10n.receivingTitle,
      subtitle: l10n.receivingSubtitle,
      backLabel: l10n.stockTab,
      backTileLabel: l10n.secGlassBackToStock,
      onClose: () => Navigator.of(context).pop(false),
      maxContentWidth: double.infinity,
      bodyPadding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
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
      side: _loading ? null : _panel(l10n, lang),
      // Крутит себя сам: шапка стоит, а строки строятся только видимые. На
      // складе Кристалла 718 позиций — разом их не построишь.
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
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: suppliers.isEmpty
                            ? const SizedBox.shrink()
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _caption(l10n.receivingSupplier),
                                  const SizedBox(height: 6),
                                  SizedBox(
                                    height: AppLayout.touchMin,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: suppliers.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(width: AppSpace.g2),
                                      // Выбранный поставщик — чёрный; второе
                                      // нажатие снимает выбор.
                                      itemBuilder: (_, i) {
                                        final s = suppliers[i];
                                        return GlassChoicePill(
                                          label: s.name,
                                          selected: _supplierId == s.id,
                                          onPressed: _busy
                                              ? null
                                              : () => setState(
                                                  () => _supplierId =
                                                      _supplierId == s.id
                                                      ? null
                                                      : s.id,
                                                ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(width: AppSpace.g5),
                      SizedBox(
                        width: g.narrow ? 132 : 150,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _caption(l10n.receivingNumber),
                            const SizedBox(height: 6),
                            SizedBox(
                              height: AppLayout.touchMin,
                              child: TextField(
                                key: const ValueKey('rcv_number'),
                                controller: _number,
                                enabled: !_busy,
                                cursorColor: AppColors.brand,
                                style: AppStyle.body.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                                decoration: InputDecoration(
                                  isDense: true,
                                  filled: true,
                                  fillColor: AppColors.solid,
                                  hintText: l10n.receivingNumberHint,
                                  hintStyle: AppStyle.caption.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ink3,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  border: _numberEdge(AppColors.hair, 1),
                                  enabledBorder: _numberEdge(AppColors.hair, 1),
                                  disabledBorder: _numberEdge(
                                    AppColors.hair,
                                    1,
                                  ),
                                  focusedBorder: _numberEdge(
                                    AppColors.selected,
                                    2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpace.g3),
                      GlassIconButton(
                        icon: Icons.search,
                        tooltip: l10n.receivingSearch,
                        size: AppLayout.touchMin,
                        level: GlassLevel.strong,
                        selected: _searching,
                        blur: false,
                        onPressed: () => setState(() {
                          _searching = !_searching;
                          if (!_searching) _search.clear();
                        }),
                      ),
                    ],
                  ),
                ),
                if (_searching)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                    child: DsSearchField(
                      controller: _search,
                      hintText: l10n.receivingSearch,
                      width: double.infinity,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                const SizedBox(height: AppSpace.g4),
                GlassFormTableHead(
                  cells: [
                    (l10n.product, null),
                    (l10n.receivingQty, widths.qty),
                    (l10n.receivingPrice, widths.price),
                    (l10n.receivingLineTotal, widths.sum),
                  ],
                ),
                Expanded(
                  child: shown.isEmpty
                      ? GlassSectionEmpty(l10n.receivingNoProducts)
                      : ListView.builder(
                          itemCount: shown.length,
                          itemBuilder: (_, i) =>
                              _row(shown[i], lang, l10n, widths),
                        ),
                ),
              ],
            ),
    );
    // Чем человек работает — пальцем или клавиатурой, — видно по последнему
    // вводу; от этого зависит, давать ли полю фокус (см. [_select]).
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      child: screen,
    );
  }

  OutlineInputBorder _numberEdge(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        borderSide: BorderSide(color: color, width: width),
      );

  Widget _caption(String text) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: AppStyle.caption.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.ink2,
    ),
  );

  /// What one unit means on the shelf and what it cost last time, in the unit
  /// the line is typed in — «2 мешка» sits next to what is left, not grams to
  /// divide in one's head (Rasul, 5 Dec 2026). A box before 1.1.7 sends
  /// neither, and the line stays empty.
  String _info(StockProductOption p, AppLocalizations l10n) {
    final unit = _unit(p);
    final factor = unit?.factorToBase ?? 1;
    final said = unit?.code ?? unitLabelOf(l10n, p.baseUnit);
    final lastEach = p.lastPricePerBase == null
        ? null
        : p.lastPricePerBase! * factor;
    return [
      if (p.onHand != null)
        '${l10n.receivingInStock}: ${_short(p.onHand! / factor)} $said',
      if (lastEach != null)
        '${l10n.receivingLastPrice}: ${Money.format(lastEach)} / $said',
    ].join(' · ');
  }

  /// One product: name, how much came, at what price, and what the line
  /// costs. Набирают не в строке, а цифровой панелью справа: касание строки
  /// выбирает её, касание ячейки — ещё и поле.
  Widget _row(
    StockProductOption p,
    String lang,
    AppLocalizations l10n,
    ({double qty, double price, double sum}) widths,
  ) {
    final unit = _unit(p);
    final said = unit?.code ?? unitLabelOf(l10n, p.baseUnit);
    final qtyBox = _controller(_qty, p.id);
    final priceBox = _controller(_price, p.id);
    final selected = p.id == _selectedId;
    // Сколько пришло × по какой цене. В той единице, в которой набрано: два
    // мешка по десять — двадцать, а не сумма за грамм.
    final lineTotal = _number_(qtyBox.text) * _number_(priceBox.text);
    return GlassFormTableRow(
      key: ValueKey('rcv_row_${p.id}'),
      selected: selected,
      onTap: _busy ? null : () => _select(p),
      children: [
        Expanded(
          child: GlassFormRowTitle(
            title: p.name(lang),
            subtitle: _info(p, l10n),
          ),
        ),
        const SizedBox(width: AppSpace.g5),
        GlassFormCell(
          width: widths.qty,
          value: qtyBox.text.trim(),
          unit: said,
          active: selected && !_priceActive,
          onTap: _busy ? null : () => _select(p),
        ),
        const SizedBox(width: AppSpace.g5),
        GlassFormCell(
          width: widths.price,
          value: priceBox.text.trim(),
          active: selected && _priceActive,
          onTap: _busy ? null : () => _select(p, price: true),
        ),
        const SizedBox(width: AppSpace.g5),
        // Сколько стоит эта строка (Расул, 17 дек 2026). Не поле: это ответ,
        // а не вопрос. Пусто, пока не заполнено и то, и другое — нулём
        // накладная не сходится ни с чем.
        SizedBox(
          width: widths.sum,
          child: Text(
            lineTotal > 0 ? Money.format(lineTotal) : '—',
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.fade,
            textAlign: TextAlign.right,
            style: AppStyle.body.copyWith(
              fontWeight: FontWeight.w800,
              color: lineTotal > 0 ? AppColors.ink : AppColors.ink3,
            ),
          ),
        ),
      ],
    );
  }

  /// Карточка выбранной строки: в чём считают, сколько и почём, цифровая
  /// панель, сумма строки и итог накладной.
  Widget _panel(AppLocalizations l10n, String lang) {
    final p = _selected;
    final unit = p == null ? null : _unit(p);
    final base = p == null ? '' : unitLabelOf(l10n, p.baseUnit);
    final factor = unit?.factorToBase ?? 1;
    final said = unit?.code ?? base;
    final lastEach = p?.lastPricePerBase == null
        ? null
        : p!.lastPricePerBase! * factor;
    final qtyBox = p == null ? null : _controller(_qty, p.id);
    final priceBox = p == null ? null : _controller(_price, p.id);
    final lineTotal = p == null
        ? 0.0
        : _number_(qtyBox!.text) * _number_(priceBox!.text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (p == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.g5),
            child: Text(
              l10n.secGlassPickRow,
              style: AppStyle.body.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink3,
              ),
            ),
          )
        else ...[
          Text(
            p.name(lang),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppStyle.sum.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          if (p.onHand != null)
            Text(
              '${l10n.receivingInStock}: ${_short(p.onHand! / factor)} $said',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink2,
              ),
            ),
          const SizedBox(height: AppSpace.g4),
          // What the quantity and the price are typed in. Says plainly what
          // one unit means on the shelf, so nobody types sacks into a box
          // that counts grams.
          SizedBox(
            height: AppLayout.touchMin,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                GlassPill(
                  label: base,
                  selected: unit == null,
                  tone: unit == null
                      ? GlassPillTone.selected
                      : GlassPillTone.strong,
                  height: AppLayout.touchMin,
                  horizontalPadding: AppSpace.g6,
                  blur: false,
                  onPressed: _busy
                      ? null
                      : () => setState(() => _unitOf[p.id] = ''),
                ),
                for (final u in p.units) ...[
                  const SizedBox(width: AppSpace.g2),
                  GlassPill(
                    label: u.code,
                    count: '${_short(u.factorToBase)} $base',
                    selected: unit?.id == u.id,
                    tone: unit?.id == u.id
                        ? GlassPillTone.selected
                        : GlassPillTone.strong,
                    height: AppLayout.touchMin,
                    horizontalPadding: AppSpace.g6,
                    blur: false,
                    onPressed: _busy
                        ? null
                        : () => setState(() => _unitOf[p.id] = u.id),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpace.g4),
          Row(
            children: [
              Expanded(
                child: GlassFormNumberField(
                  key: const ValueKey('rcv_qty'),
                  label: l10n.receivingQty,
                  controller: qtyBox!,
                  focusNode: _qtyFocus,
                  unit: said,
                  active: !_priceActive,
                  enabled: !_busy,
                  onTap: () => setState(() => _priceActive = false),
                ),
              ),
              const SizedBox(width: AppSpace.g3),
              Expanded(
                child: GlassFormNumberField(
                  key: const ValueKey('rcv_price'),
                  label: l10n.receivingPrice,
                  controller: priceBox!,
                  focusNode: _priceFocus,
                  active: _priceActive,
                  enabled: !_busy,
                  onTap: () => setState(() => _priceActive = true),
                ),
              ),
            ],
          ),
          if (lastEach != null) ...[
            const SizedBox(height: AppSpace.g3),
            SizedBox(
              height: AppLayout.touchMin,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${l10n.receivingLastPrice}: '
                      '${Money.format(lastEach)} / $said',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink2,
                      ),
                    ),
                  ),
                  if (priceBox.text.trim().isEmpty && !_busy)
                    GlassPill(
                      label: l10n.receivingUseLastPrice,
                      tone: GlassPillTone.strong,
                      height: AppLayout.touchMin,
                      horizontalPadding: AppSpace.g6,
                      blur: false,
                      onPressed: () => priceBox.text = _price4(lastEach),
                    ),
                ],
              ),
            ),
          ],
        ],
        const SizedBox(height: AppSpace.g4),
        Expanded(
          child: GlassFormNumpad(
            controller: _activeBox,
            enabled: !_busy,
            backspaceLabel: l10n.kbBackspace,
          ),
        ),
        const SizedBox(height: AppSpace.g3),
        const GlassHair(),
        const SizedBox(height: AppSpace.g3),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.receivingLineTotal,
                style: AppStyle.label.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink2,
                ),
              ),
            ),
            Text(
              lineTotal > 0 ? Money.format(lineTotal) : '—',
              style: AppStyle.label.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.ink2,
              ),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpace.g2),
          // Beside the total and the button that was refused, rather than
          // wherever the list happened to be scrolled to.
          Text(
            _error!,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppStyle.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.tintInk,
            ),
          ),
        ],
        const SizedBox(height: AppSpace.g2),
        // The running total is the thing being checked against the paper in
        // the cashier's hand while they type — always in sight.
        GlassFormTotal(label: l10n.receivingTotal, value: Money.format(_total)),
      ],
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
