import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../utils/search_match.dart';
import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/app_permissions.dart';
import '../../models/producible.dart';
import '../../models/receiving.dart';
import '../../models/stock_catalog.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../services/stock_api_service.dart';
import '../../services/data_changes.dart';
import 'catalog_sheet.dart';
import 'directory_sheet.dart';
import 'movement_history_sheet.dart';
import 'receiving_sheet.dart';
import 'stock_move_sheet.dart';
import 'stocktake_sheet.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_section_scaffold.dart';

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

  /// Which third of the tab is showing: what is held, what can be made, or
  /// the catalogue the other two are written in terms of.
  _StockView _view = _StockView.balances;

  /// The catalogue, loaded with the rest. Empty for anyone who may look at
  /// the shelf but not keep it — the box answers 403 and the tab says so.
  List<CatalogProduct> _catalog = const [];

  /// The groups the branch sorts that catalogue into, in its own order. A
  /// cafe that has named none sees the plain list it always saw.
  List<CatalogCategory> _categories = const [];

  /// Retired products are out of the way until somebody asks for them.
  bool _showRetired = false;

  /// Narrowed to what is in the minus, after the cashier tapped the warning.
  bool _onlyNegative = false;

  /// Поиск по всем трём половинам склада, на любом языке названия (Расул,
  /// 11 Dec 2026: «нет поиска в списке ингредиентов»).
  final TextEditingController _search = TextEditingController();

  /// «Остатки»: что показать и в каком порядке.
  _BalanceFilter _filter = _BalanceFilter.all;
  _BalanceSort _sort = _BalanceSort.name;

  bool _hit(String en, String? ru, String? tm) {
    return searchHit(_search.text.trim(), [en, ru, tm]);
  }

  /// Лупа в шапке карточки открыла строку поиска.
  bool _searching = false;

  /// Что выбрано слева: место хранения (null — «Все») и группа (null —
  /// первая в списке). На обеих половинах склада одно и то же: полка одна,
  /// и выбранное на «Остатках» остаётся выбранным в «Справочнике».
  String? _placeKey;
  String? _groupKey;
  String? _error;
  bool _loading = false;

  /// Остатки меняет всякая запись склада, в том числе сделанная в панели
  /// поверх этого экрана: списали — и число под рукой уже другое.
  late final Listenable _fresh = DataChanges.instance.on(const [
    DataTopic.stock,
    DataTopic.products,
    DataTopic.places,
  ]);

  @override
  void initState() {
    super.initState();
    _fresh.addListener(_load);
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
        // Retired rows come down too: a product taken out of use still has to
        // be findable to be put back.
        _api.catalogProducts(includeInactive: true),
        // Switched-off groups as well, so a product still pointing at one is
        // shown under «the rest» rather than under a name nobody can see.
        //
        // Their absence is not an error, which is why this one answer is
        // allowed to fail: a box still on the previous release has no such
        // route at all, and a 404 there must leave the shelf readable exactly
        // as it was before groups existed — not blank the whole tab.
        _api
            .catalogCategories(includeInactive: true)
            .catchError((Object _) => const <CatalogCategory>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _items = results[0] as List<Producible>;
        _balances = results[1] as List<StockBalance>;
        _places = (results[2] as ReceivingOptions).places;
        _catalog = results[3] as List<CatalogProduct>;
        _categories = results[4] as List<CatalogCategory>;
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

  Future<void> _move(StockMove move, [StockBalance? product]) async {
    // Экраном, а не боковой панелью — как на макете GlassWriteOff.
    final done = await showDsFullScreen<bool>(
      context: context,
      builder: (_) => StockMoveSheet(
        api: _api,
        move: move,
        balances: _balances,
        places: _places,
        product: product,
      ),
    );
    if (done == true && mounted) {
      await _load();
      if (!mounted) return;
      final l10n = l10nOfRead(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            move == StockMove.writeOff
                ? l10n.stockWrittenOff
                : l10n.stockTransferred,
          ),
        ),
      );
    }
  }

  /// What happened to one ingredient, read back out of the ledger.
  ///
  /// The number on the row is a sum over exactly these movements, so this is
  /// where a person goes when they disbelieve it. Nothing is written here, so
  /// the list behind does not need reloading afterwards.
  Future<void> _history(StockBalance b) async {
    final lang = context.read<LanguageProvider>().lang;
    await showDsDrawer<void>(
      context: context,
      builder: (_) => MovementHistorySheet(
        api: _api,
        productId: b.id,
        productName: b.name(lang),
        unit: b.unit,
        onHand: b.onHand,
      ),
    );
  }

  /// Walking round with a sheet. Nothing is frozen while it is open: the
  /// kitchen goes on selling, and those sales belong to the next count.
  Future<void> _stocktake() async {
    final done = await showDsFullScreen<bool>(
      context: context,
      builder: (_) => StocktakeSheet(api: _api, places: _places),
    );
    if (done == true && mounted) {
      await _load();
      if (!mounted) return;
      final l10n = l10nOfRead(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.countDone)));
    }
  }

  Future<void> _receive() async {
    // Во весь экран, а не боковой панелью: приход — это весь склад построчно,
    // и кассир сверяет его с бумагой в руке.
    final taken = await showDsFullScreen<bool>(
      context: context,
      builder: (_) => ReceivingSheet(api: _api),
    );
    if (taken == true && mounted) {
      await _load();
      if (!mounted) return;
      final l10n = l10nOfRead(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.receivingDone)));
    }
  }

  /// Naming an ingredient, or renaming one. The catalogue is reloaded whole
  /// afterwards: a new row changes what receiving and the tech cards offer.
  Future<void> _editProduct([CatalogProduct? product]) async {
    final saved = await showDsDrawer<bool>(
      context: context,
      builder: (_) => ProductSheet(
        api: _api,
        product: product,
        categories: _categories,
        places: _places,
      ),
    );
    if (saved == true && mounted) await _load();
  }

  /// A tech card turns an ingredient into a batch — the kitchen can make it,
  /// and making it is what takes its ingredients off the shelf.
  Future<void> _editRecipe(CatalogProduct product) async {
    final saved = await showDsDrawer<bool>(
      context: context,
      builder: (_) => RecipeSheet(
        api: _api,
        product: product,
        choices: _catalog.where((p) => p.isActive).toList(),
      ),
    );
    if (saved == true && mounted) await _load();
  }

  /// Who delivers, and where it is kept. Both are part of keeping the
  /// catalogue, and both change what the receiving sheet can offer.
  Future<void> _editDirectory(DirectoryKind kind) async {
    await showDsDrawer<bool>(
      context: context,
      builder: (_) => DirectorySheet(api: _api, kind: kind),
    );
    // Перечитываем всегда, а не по ответу шторки (Расул, 17 дек 2026: «создать
    // новую группу, потом зайти на редактирование ингредиента и нажать
    // „Поменять группу“ — эта группа не появляется»).
    //
    // Шторка говорила «я изменила» только через свой крестик. Закрытая тапом
    // по затемнению или кнопкой «назад», она уходила молча — и экран
    // показывал список групп и поставщиков, каким он был при входе на
    // вкладку, пока кафе не перезаходило в приложение.
    if (mounted) await _load();
  }

  @override
  void dispose() {
    _fresh.removeListener(_load);
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final items = _items;

    if (_loading && items == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final user = context.watch<AuthProvider>().user;
    final canMove = user?.canMoveStock ?? false;
    final canManage = user?.canManageStock ?? false;

    if (_error != null) {
      return DsEmptyState(
        icon: Icons.error_outline,
        title: l10n.productionLoadFailed,
        message: _error,
        action: DsButton(label: l10n.retry, onPressed: _load),
      );
    }

    // Раскладка макета GlassStock: половины склада — вкладками над
    // карточками; слева места и группы со счётчиками, справа строки
    // выбранной группы; всё, что что-то делает, — плитками в правой колонке.
    return GlassSectionScaffold(
      tabs: _viewTabs(l10n),
      actions: _actionTiles(l10n, canMove: canMove, canManage: canManage),
      child: switch (_view) {
        _StockView.balances => _balancesPane(l10n, canMove),
        _StockView.catalog => _catalogPane(l10n, canManage),
        _StockView.batches => _batchesPane(l10n, items ?? const []),
      },
    );
  }

  /// Поля списка внутри карточки: шапка карточки уже дала воздух сверху.
  static const EdgeInsets _listPadding = EdgeInsets.fromLTRB(12, 0, 12, 12);

  /// Половины склада: что лежит, что можно сделать, и справочник, в словах
  /// которого написаны первые две.
  Widget _viewTabs(AppLocalizations l10n) => DsSegment<_StockView>(
    value: _view,
    onChanged: (v) => setState(() => _view = v),
    items: [
      DsSegmentItem(value: _StockView.balances, label: l10n.stockBalances),
      DsSegmentItem(value: _StockView.batches, label: l10n.stockSemiFinished),
      DsSegmentItem(value: _StockView.catalog, label: l10n.stockCatalog),
    ],
  );

  /// Лупа в шапке карточки: открывает и прячет строку поиска.
  Widget _searchButton(AppLocalizations l10n) => GlassIconButton(
    icon: Icons.search,
    tooltip: l10n.stockSearchHint,
    size: AppLayout.touchMin,
    level: GlassLevel.strong,
    selected: _searching,
    blur: false,
    onPressed: () => setState(() {
      _searching = !_searching;
      if (!_searching) _search.clear();
    }),
  );

  /// Строка поиска под шапкой карточки — пока её открыли лупой.
  Widget _searchRow(AppLocalizations l10n) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
    child: DsSearchField(
      controller: _search,
      hintText: l10n.stockSearchHint,
      onChanged: (_) => setState(() {}),
      width: double.infinity,
    ),
  );

  /// Шапка правой карточки: что открыто, серым — сколько этого, справа —
  /// фильтр и кнопки. На экране уже 1200 фильтр встаёт второй строкой.
  Widget _paneHeader(
    AppLocalizations l10n, {
    required String title,
    required String subtitle,
    Widget? filter,
    List<Widget> buttons = const [],
  }) {
    final narrow = GlassLayout.of(context).narrow;
    final trailing = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (filter != null && !narrow) ...[
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: filter,
          ),
          const SizedBox(width: AppSpace.g3),
        ],
        for (final (i, b) in buttons.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpace.g2),
          b,
        ],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassSectionHeader(
          title: title,
          subtitle: subtitle,
          trailing: trailing,
        ),
        if (filter != null && narrow)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: SizedBox(height: AppLayout.touchMin, child: filter),
          ),
        if (_searching) _searchRow(l10n),
      ],
    );
  }

  /// Одна карточка без списка слева — когда делить не на что.
  Widget _single(Widget header, Widget list) => GlassCard(
    padding: EdgeInsets.zero,
    clip: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Expanded(
          child: RefreshIndicator(onRefresh: _load, child: list),
        ),
      ],
    ),
  );

  /// Две оси полки: место хранения — вкладками над списком групп, группа —
  /// строкой списка. Кафе думает о складе так же: сперва «кухня или бар»,
  /// потом «мясное или молочное».
  ///
  /// Место, которого кафе не назвало, ждёт под «Без места», группа — под
  /// «Остальными». Пока ни у одной позиции места нет, вкладок мест нет; пока
  /// нет ни одной группы, нет и списка слева — карточка одна, как раньше.
  _Shelf<T> _shelf<T>(
    AppLocalizations l10n,
    String lang,
    List<T> rows, {
    required String? Function(T) categoryOf,
    required String? Function(T) placeOf,
    required bool Function(T) alertOf,
    bool withAll = false,
  }) {
    final knownPlaces = {for (final p in _places) p.id};
    String placeKey(T row) {
      final id = placeOf(row);
      return id != null && knownPlaces.contains(id) ? id : '';
    }

    final placed = rows.any((r) => placeKey(r) != '');
    final places = <(String, String)>[
      if (placed) ...[
        for (final p in _places)
          if (rows.any((r) => placeKey(r) == p.id)) (p.id, p.name(lang)),
        if (rows.any((r) => placeKey(r) == '')) ('', l10n.stockPlaceNone),
      ],
    ];
    final place = places.any((p) => p.$1 == _placeKey) ? _placeKey : null;
    final inPlace = place == null
        ? rows
        : rows.where((r) => placeKey(r) == place).toList();

    final live = _categories.where((c) => c.isActive).toList();
    final known = {for (final c in live) c.id};
    final buckets = <String, List<T>>{};
    for (final row in inPlace) {
      final id = categoryOf(row);
      final key = id != null && known.contains(id) ? id : '';
      buckets.putIfAbsent(key, () => <T>[]).add(row);
    }
    final groups = <_ShelfGroup<T>>[
      for (final c in live)
        if (buckets[c.id]?.isNotEmpty ?? false)
          _ShelfGroup(c.id, c.name(lang), buckets[c.id]!),
    ];
    final rest = buckets[''];
    // «Остальные» — отдельной строкой, только когда есть от чего отделять.
    final lone = groups.isEmpty;
    if (rest != null && rest.isNotEmpty) {
      groups.add(_ShelfGroup('', l10n.catalogGroupRest, rest));
    }
    // С общей строкой «Все» ([withAll]) ничего не выбрано — значит весь
    // склад, и так экран открывается; без неё выбрана первая группа.
    final selected =
        groups.where((g) => g.key == _groupKey).firstOrNull ??
        (withAll ? null : groups.firstOrNull);
    return _Shelf(
      places: places,
      place: place,
      groups: groups,
      selected: selected,
      flat: lone && places.isEmpty,
      all: inPlace,
      alertOf: alertOf,
      hasAll: withAll,
    );
  }

  /// Левая карточка: места вкладками, группы строками со счётчиками;
  /// выбранная группа — чёрная. Жёлтая точка с числом — сколько позиций
  /// группы заканчивается или кончилось.
  Widget _master<T>(AppLocalizations l10n, _Shelf<T> shelf) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (shelf.places.isNotEmpty) ...[
        GlassTabs<String?>(
          value: shelf.place,
          height: AppLayout.touchMin,
          blur: false,
          moreLabel: l10n.glassMore,
          // Поля — общие для вкладок (16, на узком 12): с полями 10 «Все»
          // сжималась в кружок, и ряд читался тесным. Что не вошло, уходит
          // под «Ещё».
          onChanged: (v) => setState(() => _placeKey = v),
          tabs: [
            GlassTab(value: null, label: l10n.stockFilterAll),
            for (final (id, name) in shelf.places)
              GlassTab(value: id, label: name),
          ],
        ),
        const SizedBox(height: AppSpace.g3),
      ],
      Expanded(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // «Все» — как в инвентаризации: сортировка, отбор и итог по
            // всему складу, а не по одной группе.
            if (shelf.hasAll)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: GlassMasterRow(
                  key: const ValueKey('shelf_all'),
                  label: l10n.stockFilterAll,
                  selected: shelf.selected == null,
                  count: '${shelf.all.length}',
                  alert: switch (shelf.all.where(shelf.alertOf).length) {
                    0 => null,
                    final n => '$n',
                  },
                  onTap: () => setState(() => _groupKey = null),
                ),
              ),
            for (final g in shelf.groups)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: GlassMasterRow(
                  label: g.title,
                  selected: identical(g, shelf.selected),
                  count: '${g.rows.length}',
                  alert: switch (g.rows.where(shelf.alertOf).length) {
                    0 => null,
                    final n => '$n',
                  },
                  onTap: () => setState(() => _groupKey = g.key),
                ),
              ),
          ],
        ),
      ),
    ],
  );

  /// Карточки половины склада: со списком групп слева или одной карточкой.
  Widget _panes<T>(
    AppLocalizations l10n,
    _Shelf<T> shelf,
    Widget header,
    Widget list,
  ) {
    if (shelf.flat) return _single(header, list);
    return GlassMasterDetail(
      master: _master(l10n, shelf),
      detail: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          Expanded(
            child: RefreshIndicator(onRefresh: _load, child: list),
          ),
        ],
      ),
    );
  }

  /// Название над строками: выбранная группа, а пока ищут — «Поиск».
  String _paneTitle(AppLocalizations l10n, _Shelf<Object?> shelf, String fall) {
    if (_search.text.trim().isNotEmpty) return l10n.stockSearchHint;
    if (shelf.flat) return fall;
    return shelf.selected?.title ?? fall;
  }

  /// Место, если оно выбрано, — первым словом серой подписи.
  String _placePrefix(_Shelf<Object?> shelf) {
    final name = shelf.places
        .where((p) => p.$1 == shelf.place)
        .map((p) => p.$2)
        .firstOrNull;
    return shelf.place == null || name == null ? '' : '$name · ';
  }

  /// Строка списка в карточке: волосок сверху, высота под палец.
  Widget _row({
    required List<Widget> children,
    VoidCallback? onTap,
    Key? key,
  }) => InkWell(
    key: key,
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 62),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.hair, width: 1)),
      ),
      child: Row(children: children),
    ),
  );

  /// Название и серая вторая строка — левая часть любой строки склада.
  Widget _rowTitle(
    String title,
    String subtitle, {
    Color color = AppColors.ink,
    Color subColor = AppColors.ink2,
    List<Widget> chips = const [],
  }) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppStyle.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            for (final chip in chips) ...[
              const SizedBox(width: AppSpace.g3),
              chip,
            ],
          ],
        ),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppStyle.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: subColor,
          ),
        ),
      ],
    ),
  );

  static const Widget _chevron = Padding(
    padding: EdgeInsets.symmetric(horizontal: 12),
    child: GlassGlyph(GlassIcons.chevR, size: 18, color: AppColors.ink2),
  );

  // ---------------------------------------------------------------- остатки

  /// What the branch holds. The first thing a cashier wants from this tab,
  /// which is why it is the half that opens.
  Widget _balancesPane(AppLocalizations l10n, bool canMove) {
    final lang = context.watch<LanguageProvider>().lang;
    final group = {
      for (final p in _catalog)
        if (p.categoryId != null) p.id: p.categoryId!,
    };
    final home = _home;
    final shelf = _shelf<StockBalance>(
      l10n,
      lang,
      _balances,
      categoryOf: (b) => group[b.id],
      placeOf: (b) => home[b.id],
      alertOf: (b) => b.low || b.onHand <= 0,
      withAll: true,
    );
    // Below zero means the kitchen used something the books never saw arrive
    // — nearly always a batch somebody cooked without recording it. Worth a
    // line at the top, because the cafe otherwise wonders where a dish went.
    final negative = _balances.where((b) => b.onHand < 0).toList();
    final query = _search.text.trim().isNotEmpty;
    // Пока ищут или смотрят «в минусе» — по всей полке, а не по группе.
    final source = _onlyNegative
        ? negative
        : query || shelf.flat
        ? shelf.all
        // «Все» — весь склад (выбранное место), группа — только она.
        : (shelf.selected?.rows ?? shelf.all);
    final shown = source
        .where((b) => _hit(b.nameEn, b.nameRu, b.nameTm))
        .where(
          (b) => switch (_filter) {
            _BalanceFilter.all => true,
            _BalanceFilter.low => b.low && b.onHand > 0,
            _BalanceFilter.out => b.onHand <= 0,
          },
        )
        .toList();
    switch (_sort) {
      case _BalanceSort.name:
        break;
      case _BalanceSort.qty:
        shown.sort((a, b) => a.onHand.compareTo(b.onHand));
      case _BalanceSort.value:
        shown.sort((a, b) => b.value.compareTo(a.value));
    }
    final total = shown.fold<double>(0, (sum, b) => sum + b.value);

    final header = _paneHeader(
      l10n,
      title: _paneTitle(l10n, shelf, l10n.stockBalances),
      subtitle:
          '${_placePrefix(shelf)}'
          '${l10n.stockShownTotal(shown.length, Money.format(total))}',
      filter: GlassTabs<_BalanceFilter>(
        value: _filter,
        height: AppLayout.touchMin,
        blur: false,
        moreLabel: l10n.glassMore,
        onChanged: (v) => setState(() => _filter = v),
        tabs: [
          GlassTab(value: _BalanceFilter.all, label: l10n.stockFilterAll),
          GlassTab(value: _BalanceFilter.low, label: l10n.stockFilterLow),
          GlassTab(value: _BalanceFilter.out, label: l10n.stockFilterOut),
        ],
      ),
      buttons: [_sortMenu(l10n), _searchButton(l10n)],
    );

    final Widget list;
    if (_balances.isEmpty) {
      list = DsEmptyState(
        icon: Icons.inventory_2_outlined,
        title: l10n.stockNothingHeld,
        message: l10n.stockNothingHeldHint,
      );
    } else {
      list = ListView(
        padding: _listPadding,
        children: [
          if (negative.isNotEmpty)
            _row(
              onTap: () => setState(() => _onlyNegative = !_onlyNegative),
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 6, right: 10),
                  child: GlassGlyph(
                    GlassIcons.alert,
                    size: 18,
                    color: AppColors.tintInk,
                  ),
                ),
                Expanded(
                  child: Text(
                    l10n.stockBelowZero(negative.length),
                    style: AppStyle.label.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.tintInk,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.g3),
                Text(
                  _onlyNegative ? l10n.stockShowAll : l10n.stockShowThem,
                  style: AppStyle.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink2,
                  ),
                ),
                const SizedBox(width: 6),
              ],
            ),
          // «Все» по названию — под заголовками групп, которые можно
          // свернуть. Поиск, отбор и сортировка по числу отвечают строками
          // без заголовков: найденное не прячется под свёрнутой группой, а
          // «меньше всего» — это по всему складу, а не внутри группы.
          if (_grouped(shelf, query)) ...[
            for (final g in shelf.groups) ...[
              _ShelfHeading(
                key: ValueKey('shelf_heading_${g.key}'),
                title: g.title,
                count: g.rows.length,
                folded: _isFolded(g.key),
                onTap: () => setState(() {
                  if (!_folded.remove(g.key)) _folded.add(g.key);
                }),
              ),
              if (!_isFolded(g.key))
                for (final b in g.rows) _balanceRow(l10n, lang, b, canMove),
            ],
          ] else
            for (final b in shown) _balanceRow(l10n, lang, b, canMove),
        ],
      );
    }
    return _panes(l10n, shelf, header, list);
  }

  /// Группы, которые кассир свернул в общем списке «Все». Живёт только
  /// пока экран открыт: вернулся в склад — всё снова раскрыто.
  final Set<String> _folded = <String>{};

  bool _isFolded(String key) => _folded.contains(key);

  /// Идёт ли общий список «Все» под заголовками групп — на любой половине
  /// склада: групп больше одной и ничего не ищут.
  bool _groupedShelf<T>(_Shelf<T> shelf, bool query) =>
      shelf.hasAll &&
      shelf.selected == null &&
      !shelf.flat &&
      shelf.groups.length > 1 &&
      !query;

  /// Идёт ли список «Остатков» под заголовками групп: только в строке
  /// «Все», в порядке по названию и пока ничего не ищут и не отбирают.
  bool _grouped(_Shelf<StockBalance> shelf, bool query) =>
      _groupedShelf(shelf, query) &&
      !_onlyNegative &&
      _filter == _BalanceFilter.all &&
      _sort == _BalanceSort.name;

  /// Строка макета GlassStock: название, серым «На сумму …», состояние
  /// таблеткой, количество крупно. Касание — журнал движений позиции.
  Widget _balanceRow(
    AppLocalizations l10n,
    String lang,
    StockBalance b,
    bool canMove,
  ) {
    final out = b.onHand <= 0;
    return _row(
      key: ValueKey('balance_${b.id}'),
      // The row is the question «why is this number what it is», and the
      // ledger is the answer; one tap is the whole distance between them.
      onTap: () => _history(b),
      children: [
        const SizedBox(width: 6),
        _rowTitle(b.name(lang), '${l10n.stockValue} ${Money.format(b.value)}'),
        if (out) ...[
          const SizedBox(width: AppSpace.g3),
          GlassChip(label: l10n.stockFilterOut, kind: GlassChipKind.tint),
        ] else if (b.low) ...[
          const SizedBox(width: AppSpace.g3),
          GlassChip(label: l10n.stockLow, kind: GlassChipKind.wait),
        ],
        const SizedBox(width: AppSpace.g5),
        Text(
          '${_qty(b.onHand)} ${unitLabel(l10n, b.unit)}',
          maxLines: 1,
          softWrap: false,
          style: AppStyle.sum.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            // Кончилось или ушло в минус — красным, как на макете.
            color: out ? AppColors.tintInk : AppColors.ink,
          ),
        ),
        // Списать или перенести эту позицию — не ища её второй раз. На
        // макете в строке только стрелка; действия позиции стоят под «⋯».
        if (canMove)
          GlassRowMore(
            tooltip: l10n.stockQuickActions,
            items: [
              (
                l10n.stockWriteOffTitle,
                () => _move(StockMove.writeOff, b),
                false,
              ),
              if (_places.length > 1)
                (
                  l10n.stockTransferTitle,
                  () => _move(StockMove.transfer, b),
                  false,
                ),
            ],
          )
        else
          _chevron,
      ],
    );
  }

  /// Порядок «Остатков» — кнопкой со списком.
  Widget _sortMenu(AppLocalizations l10n) {
    String label(_BalanceSort s) => switch (s) {
      _BalanceSort.name => l10n.stockSortName,
      _BalanceSort.qty => l10n.stockSortQty,
      _BalanceSort.value => l10n.stockSortValue,
    };
    return MenuAnchor(
      menuChildren: [
        for (final s in _BalanceSort.values)
          MenuItemButton(
            leadingIcon: s == _sort
                ? const GlassGlyph(GlassIcons.check, size: 18)
                : const SizedBox(width: 18),
            onPressed: () => setState(() => _sort = s),
            child: Text(label(s)),
          ),
      ],
      // Какой порядок выбран, видно галочкой в списке и подсказкой.
      builder: (context, menu, _) => GlassIconButton(
        icon: Icons.swap_vert,
        tooltip: label(_sort),
        size: AppLayout.touchMin,
        level: GlassLevel.strong,
        blur: false,
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }

  // -------------------------------------------------------------- заготовки

  Widget _batchesPane(AppLocalizations l10n, List<Producible> items) {
    final lang = context.watch<LanguageProvider>().lang;
    final found = items
        .where((i) => _hit(i.nameEn, i.nameRu, i.nameTm))
        .toList();
    final header = _paneHeader(
      l10n,
      title: l10n.stockSemiFinished,
      subtitle: l10n.items(found.length),
      buttons: [_searchButton(l10n)],
    );
    // Nothing to make is not an error: the cafe has not written a recipe for
    // a semi-finished good yet, and the admin is where that is done.
    final Widget list = found.isEmpty
        ? DsEmptyState(
            icon: Icons.soup_kitchen_outlined,
            title: l10n.productionNothingToMake,
            message: l10n.productionNothingToMakeHint,
          )
        : ListView(
            padding: _listPadding,
            children: [
              for (final item in found)
                _row(
                  onTap: () => _open(item),
                  children: [
                    const SizedBox(width: 6),
                    _rowTitle(
                      item.name(lang),
                      '${l10n.stockOnHand}: ${_qty(item.onHand)} '
                      '${unitLabel(l10n, item.unit)}',
                      // Red means «sold more than was made», not «we are out
                      // of it». Nothing on the shelf is ordinary — a batch
                      // that has not been boiled yet reads zero.
                      subColor: item.onHand < 0
                          ? AppColors.tintInk
                          : AppColors.ink2,
                    ),
                    _chevron,
                  ],
                ),
            ],
          );
    return _single(header, list);
  }

  // ------------------------------------------------------------- справочник

  /// Everything the branch has named: what it is counted in, what it costs,
  /// and whether a tech card makes a batch of it.
  ///
  /// Read by anyone who may look at the shelf; only `stock.manage` opens a
  /// row, which is why the rows are flat and quiet for everyone else.
  Widget _catalogPane(AppLocalizations l10n, bool canManage) {
    final lang = context.watch<LanguageProvider>().lang;
    final retired = _catalog.where((p) => !p.isActive).length;
    final visible = _catalog.where((p) => _showRetired || p.isActive).toList();
    final shelf = _shelf<CatalogProduct>(
      l10n,
      lang,
      visible,
      categoryOf: (p) => p.categoryId,
      placeOf: (p) => p.storagePlaceId,
      alertOf: (_) => false,
      // «Все» — и здесь: полка одна, и выбранное на «Остатках» остаётся
      // выбранным в «Справочнике».
      withAll: true,
    );
    final query = _search.text.trim().isNotEmpty;
    final shown =
        (query || shelf.flat ? shelf.all : (shelf.selected?.rows ?? shelf.all))
            .where((p) => _hit(p.nameEn, p.nameRu, p.nameTm))
            .toList();

    final header = _paneHeader(
      l10n,
      title: _paneTitle(l10n, shelf, l10n.stockCatalog),
      subtitle: '${_placePrefix(shelf)}${l10n.items(shown.length)}',
      buttons: [
        // Naming an ingredient is the branch admin's key, not the cashier's
        // (card #134), and it belongs to the catalogue half.
        if (canManage)
          GlassRowEditPill(
            label: l10n.catalogNewProduct,
            icon: Icons.add,
            onPressed: () => _editProduct(),
          ),
        _searchButton(l10n),
      ],
    );

    final Widget list;
    if (visible.isEmpty && retired == 0) {
      list = DsEmptyState(
        icon: Icons.inventory_2_outlined,
        title: l10n.catalogEmpty,
        message: l10n.catalogEmptyHint,
      );
    } else {
      list = ListView(
        padding: _listPadding,
        children: [
          // «Все» — под заголовками групп, которые сворачиваются (те же,
          // что на «Остатках»); поиск отвечает строками без заголовков.
          if (_groupedShelf(shelf, query)) ...[
            for (final g in shelf.groups) ...[
              _ShelfHeading(
                key: ValueKey('shelf_heading_${g.key}'),
                title: g.title,
                count: g.rows.length,
                folded: _isFolded(g.key),
                onTap: () => setState(() {
                  if (!_folded.remove(g.key)) _folded.add(g.key);
                }),
              ),
              if (!_isFolded(g.key))
                for (final p in g.rows) _catalogRow(l10n, lang, p, canManage),
            ],
          ] else
            for (final p in shown) _catalogRow(l10n, lang, p, canManage),
          // Retired products are out of the way until somebody asks for them.
          if (retired != 0)
            _row(
              onTap: () => setState(() => _showRetired = !_showRetired),
              children: [
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _showRetired
                        ? l10n.catalogRetired
                        : l10n.catalogShowRetired,
                    style: AppStyle.label.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink2,
                    ),
                  ),
                ),
                Text(
                  '$retired',
                  style: AppStyle.label.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink3,
                  ),
                ),
                const SizedBox(width: 12),
              ],
            ),
        ],
      );
    }
    return _panes(l10n, shelf, header, list);
  }

  Widget _catalogRow(
    AppLocalizations l10n,
    String lang,
    CatalogProduct p,
    bool canManage,
  ) {
    final unit = unitLabel(l10n, p.baseUnit);
    return _row(
      key: ValueKey('catalog_${p.id}_${p.isActive}'),
      onTap: canManage ? () => _editProduct(p) : null,
      children: [
        const SizedBox(width: 6),
        _rowTitle(
          p.name(lang),
          // Во скольких блюдах позиция стоит — в той же строке, что остаток
          // и цена: её читают, когда решают, нужна ли позиция вообще.
          '${_qty(p.onHand)} $unit'
          '${p.avgCost == 0 ? '' : ' · ${Money.format(p.avgCost)}/$unit'}'
          ' · ${l10n.catalogUsageCount(p.usedIn.dishes)}',
          color: p.isActive ? AppColors.ink : AppColors.ink2,
          chips: [
            // A batch is a product with a recipe; the badge says so rather
            // than making the cook open the row to find out.
            if (p.isSemiFinished)
              GlassChip(label: l10n.catalogBatch, kind: GlassChipKind.time),
            if (!p.isActive) GlassChip(label: l10n.catalogRetired),
          ],
        ),
        if (canManage) ...[
          const SizedBox(width: AppSpace.g3),
          GlassRowEditPill(
            label: l10n.catalogTechCard,
            icon: null,
            onPressed: () => _editRecipe(p),
          ),
          _chevron,
        ],
      ],
    );
  }

  /// Everything that *does* something — плитками в правой колонке.
  ///
  /// Moving goods is one key and naming them is another (card #134): a
  /// cashier takes the delivery, the branch admin says what a new ingredient
  /// is called and keeps the three directories. Somebody with neither key
  /// gets no column at all rather than an empty one.
  ///
  /// Колонка одна и та же на всех трёх половинах склада: плитка, которая
  /// прыгает при переключении, хуже плитки на своём месте.
  List<Widget> _actionTiles(
    AppLocalizations l10n, {
    required bool canMove,
    required bool canManage,
  }) {
    return [
      if (canMove) ...[
        // Главное действие склада — единственное красное на экране.
        GlassSectionAction(
          label: l10n.receivingTitle,
          icon: Icons.south,
          tone: GlassTileTone.primary,
          onPressed: _receive,
        ),
        GlassSectionAction(
          label: l10n.stockWriteOffTitle,
          icon: Icons.delete_outline,
          onPressed: () => _move(StockMove.writeOff),
        ),
        // Перемещать можно только когда есть куда: одно место хранения —
        // кнопка, которая всегда отвечает «некуда».
        if (_places.length > 1)
          GlassSectionAction(
            label: l10n.stockTransferTitle,
            icon: Icons.sync_alt,
            onPressed: () => _move(StockMove.transfer),
          ),
        // «Инвентаризация» на плитке 96 px не входит и в 13 px; на узком
        // экране плитка зовётся короче, полное слово — в подсказке.
        GlassSectionAction(
          label: GlassLayout.of(context).narrow
              ? l10n.secGlassStockCountShort
              : l10n.countOpen,
          tooltip: l10n.countOpen,
          icon: Icons.format_list_bulleted,
          onPressed: _stocktake,
        ),
      ],
      // Справочники: назвать группу — такое же решение, как назвать место
      // хранения, и к отдельной позиции ни одно из них не относится.
      if (canManage) ...[
        GlassSectionAction(
          label: l10n.catalogGroups,
          icon: Icons.folder_outlined,
          onPressed: () => _editDirectory(DirectoryKind.categories),
        ),
        GlassSectionAction(
          label: l10n.catalogSuppliers,
          icon: Icons.local_shipping_outlined,
          onPressed: () => _editDirectory(DirectoryKind.suppliers),
        ),
        GlassSectionAction(
          label: l10n.catalogPlaces,
          icon: Icons.inventory_2_outlined,
          onPressed: () => _editDirectory(DirectoryKind.places),
        ),
      ],
    ];
  }

  /// Дом каждой позиции, по её id. Строка остатка места не несёт — ручка
  /// остатков старше домов, — и берёт его отсюда, из карточки с тем же id.
  Map<String, String?> get _home => {
    for (final p in _catalog) p.id: p.storagePlaceId,
  };
}

enum _BalanceFilter { all, low, out }

enum _BalanceSort { name, qty, value }

/// Полка, разложенная для экрана: места, группы выбранного места и то, что
/// сейчас открыто.
class _Shelf<T> {
  const _Shelf({
    required this.places,
    required this.place,
    required this.groups,
    required this.selected,
    required this.flat,
    required this.all,
    required this.alertOf,
    this.hasAll = false,
  });

  /// Первой строкой слева стоит «Все» — весь склад (выбранное место);
  /// [selected] тогда null.
  final bool hasAll;

  /// Места, в которых что-то лежит: id и название. Пусто — оси мест нет.
  final List<(String, String)> places;

  /// Выбранное место; null — «Все».
  final String? place;
  final List<_ShelfGroup<T>> groups;
  final _ShelfGroup<T>? selected;

  /// Ни мест, ни групп: список слева не нужен.
  final bool flat;

  /// Всё, что лежит в выбранном месте.
  final List<T> all;
  final bool Function(T) alertOf;
}

/// Заголовок группы в общем списке «Все»: название, сколько позиций и
/// стрелка — касание сворачивает и разворачивает группу.
class _ShelfHeading extends StatelessWidget {
  const _ShelfHeading({
    super.key,
    required this.title,
    required this.count,
    required this.folded,
    required this.onTap,
  });

  final String title;
  final int count;
  final bool folded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: !folded,
    child: InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppLayout.touchMin),
        padding: const EdgeInsets.fromLTRB(6, 10, 12, 4),
        child: Row(
          children: [
            GlassGlyph(
              folded ? GlassIcons.chevR : GlassIcons.chevD,
              size: 18,
              color: AppColors.ink2,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppStyle.label.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(
              '$count',
              style: AppStyle.label.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.ink3,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ShelfGroup<T> {
  const _ShelfGroup(this.key, this.title, this.rows);

  /// Id группы справочника; пусто — «Остальные».
  final String key;
  final String title;
  final List<T> rows;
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

/// Which third of the stock tab is showing.
enum _StockView {
  /// What is on the shelf right now.
  balances,

  /// What the kitchen can make, and the button that records a batch.
  batches,

  /// The names behind the other two: ingredients, batches, their tech cards.
  catalog,
}
