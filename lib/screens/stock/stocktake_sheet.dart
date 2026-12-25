import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../utils/search_match.dart';
import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/receiving.dart';
import '../../printing/paper.dart';
import '../../printing/paper_preview.dart';
import '../../printing/stock_docs.dart';
import '../../models/stock_catalog.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/setup_provider.dart';
import '../../services/stock_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_form_screen.dart';
import '../../widgets/glass_section_scaffold.dart';
import 'counts_history_sheet.dart';
import 'receiving_sheet.dart' show unitLabelOf;

/// Walking round with a sheet (card #115).
///
/// The sheet shows what the books expect, because a counter who has no idea
/// what to expect writes down what they hope. It is still the counted number
/// that wins: the difference is worked out by the box, at the moment the
/// count was opened, and goes into the ledger once with a reason.
///
/// Nothing is frozen while this is open. The kitchen goes on selling, and
/// those sales belong to the next count.
class StocktakeSheet extends StatefulWidget {
  const StocktakeSheet({super.key, required this.api, required this.places});

  final StockApiService api;
  final List<StoragePlaceOption> places;

  @override
  State<StocktakeSheet> createState() => _StocktakeSheetState();
}

class _StocktakeSheetState extends State<StocktakeSheet> {
  final _search = TextEditingController();
  final Map<String, TextEditingController> _counted = {};
  final Map<String, String> _reason = {};

  StockCount? _count;
  String? _placeId;

  /// Группы склада и к какой группе какая позиция относится. Пересчёт идёт по
  /// строкам пересчёта, а группа живёт у позиции каталога, поэтому связка
  /// подтягивается рядом — одним запросом на открытие.
  List<CatalogCategory> _categories = const [];
  Map<String, String?> _groupOf = const {};

  /// Выбранная группа: null — все, '' — без группы.
  String? _group;
  String? _error;
  bool _loading = true;
  bool _busy = false;

  /// The reasons a shelf and a book disagree, in the order a cafe meets them.
  static const _reasons = [
    'MISPOSTED',
    'SHRINKAGE',
    'SPOILED',
    'BROKEN',
    'OTHER',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void dispose() {
    _search.dispose();
    for (final c in _counted.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _open({String? placeId}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final count = await widget.api.startCount(storagePlaceId: placeId);
      // Группы — не ради самого пересчёта, поэтому их отказ его не ломает:
      // без них останется один поиск.
      List<CatalogCategory> categories = const [];
      Map<String, String?> groupOf = const {};
      try {
        final results = await Future.wait([
          widget.api.catalogCategories(),
          widget.api.catalogProducts(),
        ]);
        categories = results[0] as List<CatalogCategory>;
        groupOf = {
          for (final p in results[1] as List<CatalogProduct>)
            p.id: p.categoryId,
        };
      } catch (_) {
        // Склад считают и без деления на группы.
      }
      if (!mounted) return;
      setState(() {
        _count = count;
        _placeId = placeId;
        _categories = categories;
        _groupOf = groupOf;
        _loading = false;
      });
      _restore(count);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e'.replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  /// Возвращает в поля то, что уже вписали в этот лист.
  ///
  /// Склад считают ночью, после закрытия смены, и считают долго — полторы
  /// сотни позиций руками. Касса за это время может закрыться или
  /// перезапуститься; бокс хранит незаконченный лист и отдаёт его обратно,
  /// поэтому человек возвращается к своим числам, а не начинает заново.
  void _restore(StockCount count) {
    for (final line in count.lines) {
      if (line.countedQty != null) {
        _field(line.productId).text = _short(line.countedQty!);
      }
      if (line.reason != null) _reason[line.productId] = line.reason!;
    }
    if (mounted) setState(() {});
  }

  TextEditingController _field(String productId) => _counted.putIfAbsent(
    productId,
    () => TextEditingController()..addListener(_recount),
  );

  void _recount() => setState(() {});

  double? _typed(String productId) {
    final raw = _counted[productId]?.text.trim().replaceAll(',', '.') ?? '';
    if (raw.isEmpty) return null;
    return double.tryParse(raw);
  }

  /// Lines somebody has written a number against.
  List<CountLine> get _filled => (_count?.lines ?? const <CountLine>[])
      .where((l) => _typed(l.productId) != null)
      .toList();

  /// Lines where the shelf and the books disagree — the ones that need a
  /// reason before this can be posted.
  List<CountLine> get _differing =>
      _filled.where((l) => _typed(l.productId) != l.expectedQty).toList();

  Future<void> _post() async {
    final l10n = l10nOfRead(context);
    final count = _count;
    if (count == null) return;
    final filled = _filled;
    if (filled.isEmpty) {
      setState(() => _error = l10n.countNothingTyped);
      return;
    }
    for (final line in _differing) {
      if (_reason[line.productId] == null) {
        setState(
          () => _error = l10n.countReasonNeeded(
            line.name(LanguageProvider.instance.lang),
          ),
        );
        return;
      }
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.saveCount(count.id, [
        for (final line in filled)
          {
            'productId': line.productId,
            'countedQty': _typed(line.productId),
            if (_reason[line.productId] != null)
              'reason': _reason[line.productId],
          },
      ]);
      await widget.api.postCount(count.id);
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
    final lines = (_count?.lines ?? const <CountLine>[])
        .where((l) => searchHit(needle, [l.nameEn, l.nameRu, l.nameTm]))
        .where((l) => _inGroup(l.productId))
        .toList();

    // Только те группы, в которых на этой полке что-то есть: пустая кнопка
    // «Напитки» на складе кухни — мусор. Выключенная группа и чужой id идут
    // в «Остальные», как в каталоге.
    final present = {
      for (final l in _count?.lines ?? const <CountLine>[])
        _liveGroup(l.productId),
    };
    final groups = _categories
        .where((c) => c.isActive && present.contains(c.id))
        .toList();
    final hasUngrouped = present.contains(null) && groups.isNotEmpty;

    // Pinned, not at the end of the sheet. A stocktake lists everything the
    // branch holds, so the count that has to be posted is a whole catalogue
    // away from the button that posts it — and the number of lines that
    // differ is what the counter is watching while they walk round.
    final footer = _loading
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null) ...[
                // Beside the button that was refused. A missing reason on
                // line forty is otherwise explained on line forty.
                Text(
                  _error!,
                  style: AppStyle.paraXs.copyWith(color: AppColors.textError),
                ),
                const SizedBox(height: AppSpace.s3),
              ],
              GlassFormTotal(
                label: l10n.countDifferences,
                value: '${_differing.length}',
              ),
            ],
          );

    // Во весь экран, а не боковой полосой: пересчёт — это лист на сотни
    // строк, у каждой своё поле (Расул, 15 дек 2026). В полосе шириной 640
    // он читался через щёлку, пока рядом простаивал весь экран планшета.
    //
    // Раскладка макета GlassStocktake: лист в карточке, действия — плитками
    // справа, число расхождений прижато к низу листа.
    return GlassFormScreen(
      title: l10n.countTitle,
      subtitle: l10n.countSubtitle,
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
        // Единственное красное на экране. Пока лист грузится или уходит на
        // бокс, проводить нечего.
        GlassSectionAction(
          label: l10n.countPost,
          icon: Icons.check,
          tone: GlassTileTone.primary,
          onPressed: _busy || _loading ? null : _post,
        ),
        // Ведомость печатают до пересчёта, а не после: с ней и идут к
        // полкам (Расул, 21 дек 2026).
        GlassSectionAction(
          label: l10n.countPrintSheet,
          icon: Icons.print_outlined,
          onPressed: _busy || _loading || (_count?.lines.isEmpty ?? true)
              ? null
              : _printSheet,
        ),
        // Прошлые пересчёты — рядом с самой инвентаризацией, а не отдельной
        // кнопкой на складе (Расул, 15 дек 2026): «когда последний раз
        // считали бар» спрашивают, уже стоя над листом.
        GlassSectionAction(
          label: l10n.countsHistoryOpen,
          icon: Icons.history,
          onPressed: _busy ? null : _history,
        ),
      ],
      footer: footer,
      // Пересчёт идёт по всему складу: список ленивый, крутит себя сам.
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
                if (widget.places.length > 1) ...[
                  Text(l10n.countPlace, style: AppStyle.labelSm),
                  const SizedBox(height: AppSpace.s2),
                  Wrap(
                    spacing: AppSpace.s2,
                    runSpacing: AppSpace.s2,
                    children: [
                      // Counting one place at a time is how a cafe actually
                      // does it: the bar at midnight, the store room on Monday.
                      _placeChip(l10n.countWholeBranch, null),
                      for (final p in widget.places)
                        _placeChip(p.name(lang), p.id),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s4),
                ],
                DsSearchField(
                  controller: _search,
                  hintText: l10n.receivingSearch,
                  width: double.infinity,
                  onChanged: (_) => setState(() {}),
                ),
                if (groups.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s3),
                  Wrap(
                    spacing: AppSpace.s2,
                    runSpacing: AppSpace.s2,
                    children: [
                      _groupChip(l10n.stockFilterAll, null),
                      for (final c in groups) _groupChip(c.name(lang), c.id),
                      if (hasUngrouped) _groupChip(l10n.catalogGroupRest, ''),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpace.s3),
                if (lines.isNotEmpty)
                  Expanded(
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      itemCount: lines.length,
                      itemBuilder: (_, i) => _row(lines[i], lang, l10n),
                    ),
                  ),
                if (lines.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s5),
                    child: Text(
                      l10n.receivingNoProducts,
                      style: AppStyle.paraSm.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  /// Ведомость на бумаге: с ней идут к полкам.
  ///
  /// Печатаем весь склад, а не то, что осталось в поиске: на полке стоит и
  /// то, что кассир сейчас не искал, и ненайденная позиция — это как раз
  /// недостача, которую ищут.
  /// Ведомость на бумаге: с ней идут к полкам.
  ///
  /// Печатаем весь склад, а не то, что осталось в поиске: на полке стоит и
  /// то, что кассир сейчас не искал, и ненайденная позиция — это как раз
  /// недостача, которую ищут. Зато категории выбирают: по складу ходят
  /// полками, и считают обычно часть, а не всё разом (Расул, 21 дек 2026).
  Future<void> _printSheet() async {
    final lines = _count?.lines ?? const <CountLine>[];
    if (lines.isEmpty) return;
    final l10n = l10nOfRead(context);
    final lang = context.read<LanguageProvider>().lang;
    // Склад называем так же, как он подписан на экране: кладовщик сверяет
    // лист с тем, что видел, а не с внутренним именем позиции.
    final String place =
        widget.places
            .where((p) => p.id == _placeId)
            .map((p) => p.name(lang))
            .firstOrNull ??
        '';
    final who = context.read<AuthProvider>().user?.username;
    final String cafe = context.read<SetupProvider>().branchName ?? '';

    // Разбор по категориям делаем один раз, до предпросмотра: он не меняется
    // от того, какие категории отметили, а меняется только, что печатать.
    final byGroup = <String?, List<CountLine>>{};
    for (final line in lines) {
      byGroup.putIfAbsent(_liveGroup(line.productId), () => []).add(line);
    }
    final order = <(String? id, String title)>[
      for (final c in _categories)
        if (c.isActive && byGroup.containsKey(c.id)) (c.id, c.name(lang)),
      // Позиции без категории идут последними, под своей подписью: они не
      // «прочее на полке», а то, чему категорию ещё не назначили.
      if (byGroup.containsKey(null)) (null, l10n.catalogGroupRest),
    ];

    final paper = await Paper.load();
    if (!mounted) return;

    // Остатки на листе или нет — решают здесь, у принтера: считать с ними
    // быстрее, без них честнее (Расул, 21 дек 2026).
    var withExpected = true;
    // Сперва отмечены все: чаще печатают склад целиком, а снять лишнее
    // быстрее, чем отметить всё нужное.
    final chosen = <String?>{for (final (id, _) in order) id};

    await showPaperPreview(
      context,
      title: l10n.countPrintSheet,
      fileName: 'inventarizaciya.pdf',
      options: StatefulBuilder(
        builder: (context, setLocal) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Checkbox(
                  value: withExpected,
                  onChanged: (v) => setLocal(() => withExpected = v ?? true),
                ),
                Expanded(
                  child: Text(
                    l10n.countPrintWithExpected,
                    style: AppStyle.paraSm,
                  ),
                ),
              ],
            ),
            if (order.length > 1) ...[
              const SizedBox(height: AppSpace.s2),
              Text(l10n.countPrintCategories, style: AppStyle.labelSm),
              const SizedBox(height: AppSpace.s2),
              Wrap(
                spacing: AppSpace.s2,
                runSpacing: AppSpace.s2,
                children: [
                  for (final (id, title) in order)
                    FilterChip(
                      label: Text(
                        '$title · ${byGroup[id]?.length ?? 0}',
                        style: AppStyle.paraSm,
                      ),
                      selected: chosen.contains(id),
                      onSelected: (on) => setLocal(() {
                        // Последнюю снять нельзя: лист без единой позиции —
                        // это чистая бумага, и кассир узнал бы об этом уже
                        // из принтера.
                        if (!on && chosen.length == 1) return;
                        on ? chosen.add(id) : chosen.remove(id);
                      }),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
      document: () => stocktakeSheetPdf(
        paper: paper,
        cafe: cafe,
        place: place,
        groups: [
          for (final (id, title) in order)
            if (chosen.contains(id))
              StocktakeGroup(
                // Единственная категория своего заголовка не просит: он уже
                // стоит в шапке рядом со складом.
                title: order.length > 1 ? title : '',
                lines: byGroup[id] ?? const [],
              ),
        ],
        language: lang,
        unitLabel: (code) => unitLabelOf(l10n, code),
        withExpected: withExpected,
        printedBy: who,
      ),
    );
  }

  /// Проведённые пересчёты. Ничего не пишет, поэтому лист под ней остаётся
  /// как был — человек смотрел прошлое и вернулся считать дальше.
  Future<void> _history() async {
    await showDsFullScreen<void>(
      context: context,
      builder: (_) => CountsHistorySheet(api: widget.api),
    );
  }

  /// Группа позиции, если она жива; иначе null — «Остальные».
  String? _liveGroup(String productId) {
    final own = _groupOf[productId];
    if (own == null) return null;
    final alive = _categories.any((c) => c.isActive && c.id == own);
    return alive ? own : null;
  }

  /// Попадает ли позиция в выбранную группу. null — все, '' — остальные.
  bool _inGroup(String productId) {
    if (_group == null) return true;
    final own = _liveGroup(productId);
    return _group!.isEmpty ? own == null : own == _group;
  }

  // Выбранное — чёрное: красное на экране одно, и это «Провести».
  Widget _groupChip(String label, String? id) => GlassChoicePill(
    label: label,
    selected: _group == id,
    // Выбранная группа, как и раньше, на нажатие не отвечает.
    onPressed: _group == id ? () {} : () => setState(() => _group = id),
  );

  Widget _placeChip(String label, String? id) => GlassChoicePill(
    label: label,
    selected: _placeId == id,
    onPressed: _busy ? null : () => _open(placeId: id),
  );

  /// One product: what the books say, what was found, and — only when those
  /// two disagree — why.
  Widget _row(CountLine line, String lang, AppLocalizations l10n) {
    final typed = _typed(line.productId);
    final differs = typed != null && typed != line.expectedQty;
    final unit = unitLabelOf(l10n, line.unit);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(line.name(lang), style: AppStyle.labelSm),
                    Text(
                      '${l10n.countExpected}: ${_short(line.expectedQty)} $unit',
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                flex: 2,
                child: DsField(
                  label: '${l10n.countFound}, $unit',
                  controller: _field(line.productId),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  enabled: !_busy,
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              SizedBox(
                width: 84,
                child: Text(
                  differs ? _signed(typed - line.expectedQty) : '',
                  textAlign: TextAlign.right,
                  style: AppStyle.labelSm.copyWith(
                    color: differs && typed < line.expectedQty
                        ? AppColors.textError
                        : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (differs) ...[
            const SizedBox(height: AppSpace.s2),
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                // Выбранная причина — чёрная; второе нажатие её снимает.
                for (final r in _reasons)
                  GlassChoicePill(
                    label: _reasonLabel(l10n, r),
                    selected: _reason[line.productId] == r,
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            if (_reason[line.productId] == r) {
                              _reason.remove(line.productId);
                            } else {
                              _reason[line.productId] = r;
                            }
                          }),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _reasonLabel(AppLocalizations l10n, String reason) => switch (reason) {
    'MISPOSTED' => l10n.countReasonMisposted,
    'SHRINKAGE' => l10n.countReasonShrinkage,
    'SPOILED' => l10n.wasteSpoiled,
    'BROKEN' => l10n.wasteBroken,
    _ => l10n.wasteOther,
  };

  String _short(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  String _signed(double v) => v > 0 ? '+${_short(v)}' : _short(v);
}
