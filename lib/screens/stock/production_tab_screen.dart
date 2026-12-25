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

  /// Группы, которые кассир раскрыл. На обеих половинах склада одни и те же:
  /// полка одна, и раскрытое на «Остатках» остаётся раскрытым в
  /// «Справочнике» — иначе глазу пришлось бы заново учить список. Живёт
  /// только пока экран открыт: вернулся в склад — всё снова свёрнуто (Расул,
  /// 24 дек 2026).
  final Set<String> _opened = <String>{};

  /// Поиск и «показать только…» отвечают строками, а не заголовками: то, что
  /// нашлось, не прячется под свёрнутой группой.
  bool get _narrowed =>
      _search.text.trim().isNotEmpty ||
      (_view == _StockView.balances &&
          (_onlyNegative || _filter != _BalanceFilter.all));

  bool _isFolded(String key) => !_narrowed && !_opened.contains(key);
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
    final done = await showDsDrawer<bool>(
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(l10n, canManage),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _view == _StockView.catalog
                ? _catalogList(l10n, canManage)
                : _view == _StockView.balances
                ? _balancesList(l10n)
                : (items == null ||
                      items
                          .where((i) => _hit(i.nameEn, i.nameRu, i.nameTm))
                          .isEmpty)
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
                    itemCount: items
                        .where((i) => _hit(i.nameEn, i.nameRu, i.nameTm))
                        .length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpace.s3),
                    itemBuilder: (_, i) {
                      final found = items
                          .where((x) => _hit(x.nameEn, x.nameRu, x.nameTm))
                          .toList();
                      return _ProducibleCard(
                        item: found[i],
                        onTap: () => _open(found[i]),
                      );
                    },
                  ),
          ),
        ),
        _actionBar(l10n, canMove: canMove, canManage: canManage),
      ],
    );
  }

  /// Что сейчас видно на «Остатках»: тот же поиск и фильтр, что у списка.
  List<StockBalance> _shownBalances() => _balances
      .where((b) => _hit(b.nameEn, b.nameRu, b.nameTm))
      .where(
        (b) => switch (_filter) {
          _BalanceFilter.all => true,
          _BalanceFilter.low => b.low && b.onHand > 0,
          _BalanceFilter.out => b.onHand <= 0,
        },
      )
      .toList();

  /// Всё, что отвечает «на что я смотрю», — в один ряд: половина склада,
  /// поиск, фильтр, порядок (Расул, 12 Dec 2026: «касса не компактная» —
  /// раньше это были три-четыре ряда над списком). Порядок — выпадающим
  /// списком, итог уехал в нижнюю полосу. На узком экране — два ряда.
  Widget _header(AppLocalizations l10n, bool canManage) {
    final balances = _view == _StockView.balances;
    final view = DsSegment<_StockView>(
      compact: true,
      value: _view,
      onChanged: (v) => setState(() => _view = v),
      items: [
        DsSegmentItem(value: _StockView.balances, label: l10n.stockBalances),
        DsSegmentItem(value: _StockView.batches, label: l10n.stockSemiFinished),
        DsSegmentItem(value: _StockView.catalog, label: l10n.stockCatalog),
      ],
    );
    final search = DsSearchField(
      controller: _search,
      hintText: l10n.stockSearchHint,
      onChanged: (_) => setState(() {}),
      width: double.infinity,
    );
    final Widget? filter = balances
        ? DsSegment<_BalanceFilter>(
            compact: true,
            value: _filter,
            onChanged: (v) => setState(() => _filter = v),
            items: [
              DsSegmentItem(
                value: _BalanceFilter.all,
                label: l10n.stockFilterAll,
              ),
              DsSegmentItem(
                value: _BalanceFilter.low,
                label: l10n.stockFilterLow,
              ),
              DsSegmentItem(
                value: _BalanceFilter.out,
                label: l10n.stockFilterOut,
              ),
            ],
          )
        : null;
    final Widget? sort = balances ? _sortMenu(l10n) : null;
    // Naming an ingredient is the branch admin's key, not the cashier's
    // (card #134), and it belongs to the catalogue half.
    final Widget? add = canManage && _view == _StockView.catalog
        ? DsButton.primary(
            label: l10n.catalogNewProduct,
            icon: Icons.add,
            size: DsButtonSize.sm,
            onPressed: () => _editProduct(),
          )
        : null;
    const gap = SizedBox(width: AppSpace.s2);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        AppSpace.s3,
        AppSpace.s4,
        0,
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth >= 960) {
            return Row(
              children: [
                view,
                gap,
                Expanded(child: search),
                if (filter != null) ...[gap, filter],
                if (sort != null) ...[gap, sort],
                if (add != null) ...[gap, add],
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Flexible(child: view),
                  const Spacer(),
                  if (sort != null) sort,
                  if (add != null) add,
                ],
              ),
              const SizedBox(height: AppSpace.s2),
              Row(
                children: [
                  Expanded(child: search),
                  if (filter != null) ...[gap, Flexible(child: filter)],
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  /// Порядок «Остатков» — одной кнопкой со списком вместо трёх пилюль.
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
            leadingIcon: Icon(s == _sort ? Icons.check : null, size: 18),
            onPressed: () => setState(() => _sort = s),
            child: Text(label(s)),
          ),
      ],
      builder: (context, menu, _) => DsButton(
        label: label(_sort),
        icon: Icons.sort,
        trailingIcon: Icons.expand_more,
        size: DsButtonSize.sm,
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }

  /// Everything that *does* something, in one strip under the list.
  ///
  /// Moving goods is one key and naming them is another (card #134): a
  /// cashier takes the delivery, the branch admin says what a new ingredient
  /// is called and keeps the three directories. Somebody with neither key
  /// gets no strip at all rather than an empty grey band.
  Widget _actionBar(
    AppLocalizations l10n, {
    required bool canMove,
    required bool canManage,
  }) {
    final buttons = <Widget>[
      if (canMove) ...[
        DsButton(
          size: DsButtonSize.sm,
          label: l10n.receivingTitle,
          icon: Icons.local_shipping_outlined,
          onPressed: _receive,
        ),
        DsButton(
          size: DsButtonSize.sm,
          label: l10n.stockWriteOffTitle,
          icon: Icons.delete_outline,
          onPressed: () => _move(StockMove.writeOff),
        ),
        // Перемещать можно только когда есть куда: одно место хранения —
        // кнопка, которая всегда отвечает «некуда».
        if (_places.length > 1)
          DsButton(
            size: DsButtonSize.sm,
            label: l10n.stockTransferTitle,
            icon: Icons.swap_horiz,
            onPressed: () => _move(StockMove.transfer),
          ),
        DsButton(
          size: DsButtonSize.sm,
          label: l10n.countOpen,
          icon: Icons.fact_check_outlined,
          onPressed: _stocktake,
        ),
      ],
      // Справочники: назвать группу — такое же решение, как назвать место
      // хранения, и к отдельной позиции ни одно из них не относится.
      if (canManage) ...[
        DsButton(
          size: DsButtonSize.sm,
          label: l10n.catalogGroups,
          icon: Icons.folder_outlined,
          onPressed: () => _editDirectory(DirectoryKind.categories),
        ),
        DsButton(
          size: DsButtonSize.sm,
          label: l10n.catalogSuppliers,
          icon: Icons.local_shipping_outlined,
          onPressed: () => _editDirectory(DirectoryKind.suppliers),
        ),
        DsButton(
          size: DsButtonSize.sm,
          label: l10n.catalogPlaces,
          icon: Icons.warehouse_outlined,
          onPressed: () => _editDirectory(DirectoryKind.places),
        ),
      ],
    ];
    // Итог «Остатков» живёт здесь, справа, — над списком ему места больше нет.
    final balances = _view == _StockView.balances;
    if (buttons.isEmpty && !balances) return const SizedBox.shrink();
    final shown = balances ? _shownBalances() : const <StockBalance>[];
    final total = shown.fold<double>(0, (sum, b) => sum + b.value);
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.borderDefault)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s2,
      ),
      // Одна полоса: кнопки, которые не влезли, уезжают вбок, а не во второй
      // ряд — список над ней остаётся высоким.
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (i, b) in buttons.indexed) ...[
                    if (i > 0) const SizedBox(width: AppSpace.s2),
                    b,
                  ],
                ],
              ),
            ),
          ),
          if (balances) ...[
            const SizedBox(width: AppSpace.s3),
            Text(
              l10n.stockShownTotal(shown.length, Money.format(total)),
              style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  /// Everything the branch has named: what it is counted in, what it costs,
  /// and whether a tech card makes a batch of it.
  ///
  /// Read by anyone who may look at the shelf; only `stock.manage` opens a
  /// row, which is why the rows are flat and quiet for everyone else.
  Widget _catalogList(AppLocalizations l10n, bool canManage) {
    final lang = context.watch<LanguageProvider>().lang;
    final retired = _catalog.where((p) => !p.isActive).length;
    final shown = _catalog
        .where((p) => _showRetired || p.isActive)
        .where((p) => _hit(p.nameEn, p.nameRu, p.nameTm))
        .toList();

    if (shown.isEmpty) {
      return DsEmptyState(
        icon: Icons.inventory_2_outlined,
        title: l10n.catalogEmpty,
        message: l10n.catalogEmptyHint,
        action: canManage
            ? DsButton.primary(
                label: l10n.catalogNewProduct,
                icon: Icons.add,
                onPressed: () => _editProduct(),
              )
            : null,
      );
    }

    final entries = _catalogEntries(l10n, lang, shown);

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpace.s4),
      itemCount: entries.length + (retired == 0 ? 0 : 1),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s2),
      itemBuilder: (_, rawIndex) {
        if (retired != 0 && rawIndex == entries.length) {
          return DsRow(
            onTap: () => setState(() => _showRetired = !_showRetired),
            padding: const EdgeInsets.all(AppSpace.s4),
            children: [
              const Icon(
                Icons.inventory_outlined,
                size: 18,
                color: AppColors.textTertiary,
              ),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Text(
                  _showRetired ? l10n.catalogRetired : l10n.catalogShowRetired,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
              Text(
                '$retired',
                style: AppStyle.paraXs.copyWith(color: AppColors.textFaint),
              ),
            ],
          );
        }
        final entry = entries[rawIndex];
        if (entry is _CatalogHeading) {
          return _heading(entry);
        }
        final p = entry as CatalogProduct;
        return DsRow(
          onTap: canManage ? () => _editProduct(p) : null,
          padding: const EdgeInsets.all(AppSpace.s4),
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          p.name(lang),
                          style: AppStyle.labelSm.copyWith(
                            color: p.isActive
                                ? AppColors.textPrimary
                                : AppColors.textTertiary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // A batch is a product with a recipe; the badge says so
                      // rather than making the cook open the row to find out.
                      if (p.isSemiFinished) ...[
                        const SizedBox(width: AppSpace.s2),
                        DsBadge(label: l10n.catalogBatch, tone: DsTone.brand),
                      ],
                      if (!p.isActive) ...[
                        const SizedBox(width: AppSpace.s2),
                        DsBadge(
                          label: l10n.catalogRetired,
                          tone: DsTone.neutral,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  // Место в строке не пишем: над ней стоит его заголовок, и
                  // повторять его у каждой позиции значит засорять подпись
                  // тем, что и так видно.
                  Text(
                    '${_qty(p.onHand)} ${unitLabel(l10n, p.baseUnit)}'
                    '${p.avgCost == 0 ? '' : ' · ${Money.format(p.avgCost)}/${unitLabel(l10n, p.baseUnit)}'}'
                    // Во скольких блюдах позиция стоит — в той же строке,
                    // что остаток и цена: её читают, когда решают, нужна ли
                    // позиция вообще, и «нигде не стоит» здесь так же важно,
                    // как «в двадцати блюдах».
                    ' · ${l10n.catalogUsageCount(p.usedIn.dishes)}',
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            if (canManage) ...[
              DsButton(
                label: l10n.catalogTechCard,
                size: DsButtonSize.sm,
                onPressed: () => _editRecipe(p),
              ),
              const SizedBox(width: AppSpace.s2),
              const Icon(
                Icons.chevron_right,
                size: 18,
                color: AppColors.textTertiary,
              ),
            ],
          ],
        );
      },
    );
  }

  /// The catalogue laid out by group: each group in the cafe's own order with
  /// its rows under its name, and «the rest» at the end.
  ///
  /// «The rest» is a place, not a row of the directory: everything with no
  /// group lands there, and so does everything whose group has been switched
  /// off — which is what makes switching one off safe. Its heading is left
  /// away when it is the only one, because a cafe that has named no groups
  /// has nothing to divide and the word would stand over the whole list.
  List<Object> _catalogEntries(
    AppLocalizations l10n,
    String lang,
    List<CatalogProduct> shown,
  ) => _grouped(
    l10n,
    lang,
    shown,
    (p) => p.categoryId,
    placeOf: (p) => p.storagePlaceId,
  );

  /// The same division for «Остатки». The balance row itself carries no group
  /// — it comes down from a route that predates them — so the group is taken
  /// from the catalogue row with the same id, which this screen has already
  /// loaded. Nothing to ask the box for, and a box that answers no groups at
  /// all leaves the shelf exactly as it was.
  List<Object> _balanceEntries(
    AppLocalizations l10n,
    String lang,
    List<StockBalance> shown,
  ) {
    final group = {
      for (final p in _catalog)
        if (p.categoryId != null) p.id: p.categoryId!,
    };
    final home = _home;
    return _grouped(
      l10n,
      lang,
      shown,
      (b) => group[b.id],
      placeOf: (b) => home[b.id],
    );
  }

  /// Две оси полки: сначала место хранения, внутри — группа справочника.
  ///
  /// Кафе думает о складе так же: сперва «кухня или бар», потом «мясное или
  /// молочное». Одной осью на семистах позициях не обойтись, а двумя
  /// списками сразу — тем более.
  ///
  /// Место, которого кафе не назвало, ждёт под «Без места», группа — под
  /// «Остальными». Ни то, ни другое не ошибка: заголовок появляется только
  /// когда есть от чего отделять, и пока ни у одной позиции места нет,
  /// внешней оси просто не существует — список выглядит ровно как раньше.
  List<Object> _grouped<T>(
    AppLocalizations l10n,
    String lang,
    List<T> shown,
    String? Function(T) categoryOf, {
    String? Function(T)? placeOf,
  }) {
    if (placeOf == null) return _byGroup(l10n, lang, shown, categoryOf, '');

    final knownPlaces = {for (final p in _places) p.id};
    final buckets = <String, List<T>>{};
    for (final row in shown) {
      final id = placeOf(row);
      final key = id != null && knownPlaces.contains(id) ? id : '';
      buckets.putIfAbsent(key, () => <T>[]).add(row);
    }
    // Ни одного дома — внешней оси нет: делить нечего, и лишний заголовок
    // над всем списком был бы просто словом.
    if (buckets.length == 1 && buckets.containsKey('')) {
      return _byGroup(l10n, lang, shown, categoryOf, '');
    }

    final entries = <Object>[];
    void place(String key, String title, List<T> rows) {
      final mark = 'place:$key';
      entries.add(_CatalogHeading(mark, title, rows.length, isPlace: true));
      if (_isFolded(mark)) return;
      entries.addAll(_byGroup(l10n, lang, rows, categoryOf, '$key/'));
    }

    for (final p in _places) {
      final rows = buckets[p.id];
      if (rows == null || rows.isEmpty) continue;
      place(p.id, p.name(lang), rows);
    }
    final homeless = buckets[''];
    if (homeless != null && homeless.isNotEmpty) {
      place('', l10n.stockPlaceNone, homeless);
    }
    return entries;
  }

  /// Одна пачка строк, разложенная по группам справочника. `prefix` держит
  /// ключи свёрнутого врозь: одна и та же группа под двумя местами
  /// складывается порознь, иначе «мясное» на кухне прятало бы «мясное» в
  /// баре.
  List<Object> _byGroup<T>(
    AppLocalizations l10n,
    String lang,
    List<T> shown,
    String? Function(T) categoryOf,
    String prefix,
  ) {
    final live = _categories.where((c) => c.isActive).toList();
    final known = {for (final c in live) c.id};
    final buckets = <String, List<T>>{};
    for (final row in shown) {
      final id = categoryOf(row);
      final key = id != null && known.contains(id) ? id : '';
      buckets.putIfAbsent(key, () => <T>[]).add(row);
    }

    final entries = <Object>[];
    for (final c in live) {
      final items = buckets[c.id];
      if (items == null || items.isEmpty) continue;
      final mark = '$prefix${c.id}';
      entries.add(_CatalogHeading(mark, c.name(lang), items.length));
      // Свёрнутая группа отдаёт только заголовок: число над ним и есть
      // ответ, сколько в ней позиций.
      if (!_isFolded(mark)) entries.addAll(items as Iterable<Object>);
    }
    final rest = buckets[''];
    if (rest != null && rest.isNotEmpty) {
      // Заголовок «Остальные» нужен только когда есть от чего отделять. Без
      // групп сворачивать нечего, и список остаётся плоским, как был.
      final lone = entries.isEmpty;
      final mark = '$prefix-rest';
      if (!lone) {
        entries.add(_CatalogHeading(mark, l10n.catalogGroupRest, rest.length));
      }
      if (lone || !_isFolded(mark)) {
        entries.addAll(rest as Iterable<Object>);
      }
    }
    return entries;
  }

  /// Дом каждой позиции, по её id. Строка остатка места не несёт — ручка
  /// остатков старше домов, — и берёт его отсюда, из карточки с тем же id.
  Map<String, String?> get _home => {
    for (final p in _catalog) p.id: p.storagePlaceId,
  };

  /// A group's name over the rows it holds, and how many they are: the cafe
  /// reads its shelf by the label, not by scrolling for the turn. One widget
  /// for both halves of the tab, so «Остатки» and «Номенклатура» are divided
  /// the same way and the eye does not have to re-learn the list.
  Widget _heading(_CatalogHeading h) {
    final folded = _isFolded(h.key);
    // Место — внешняя ось: крупнее, чернее и с воздухом над собой. Группа
    // живёт под ним с отступом, чтобы было видно, что она внутри, а не рядом.
    return InkWell(
      onTap: () => setState(() {
        if (!_opened.remove(h.key)) _opened.add(h.key);
      }),
      child: Padding(
        padding: EdgeInsets.only(
          top: h.isPlace ? AppSpace.s4 : AppSpace.s2,
          bottom: AppSpace.s2,
          left: h.isPlace ? AppSpace.s1 : AppSpace.s5,
          right: AppSpace.s1,
        ),
        child: Row(
          children: [
            Icon(
              folded ? Icons.chevron_right : Icons.expand_more,
              size: h.isPlace ? 20 : 18,
              color: h.isPlace
                  ? AppColors.textSecondary
                  : AppColors.textTertiary,
            ),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              child: Text(
                h.isPlace ? h.title : h.title.toUpperCase(),
                style: h.isPlace
                    ? AppStyle.labelMd.copyWith(color: AppColors.textPrimary)
                    : AppStyle.labelXs.copyWith(color: AppColors.textSecondary),
              ),
            ),
            Text(
              '${h.count}',
              style: AppStyle.paraXs.copyWith(
                color: h.isPlace ? AppColors.textTertiary : AppColors.textFaint,
              ),
            ),
          ],
        ),
      ),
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
    final shown = (_onlyNegative ? negative : _balances)
        .where((b) => _hit(b.nameEn, b.nameRu, b.nameTm))
        .where(
          (b) => switch (_filter) {
            _BalanceFilter.all => true,
            _BalanceFilter.low => b.low && b.onHand > 0,
            _BalanceFilter.out => b.onHand <= 0,
          },
        )
        .toList();
    // По названию — как всегда, по местам и группам. Другой порядок — одним
    // списком: группы разорвали бы «что кончается первым».
    final List<Object> entries = switch (_sort) {
      _BalanceSort.name => _balanceEntries(l10n, lang, shown),
      _BalanceSort.qty => List<StockBalance>.of(
        shown,
      )..sort((a, b) => a.onHand.compareTo(b.onHand)),
      _BalanceSort.value => List<StockBalance>.of(
        shown,
      )..sort((a, b) => b.value.compareTo(a.value)),
    };
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpace.s4),
      itemCount: entries.length + (negative.isEmpty ? 0 : 1),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s2),
      itemBuilder: (_, rawIndex) {
        if (negative.isNotEmpty && rawIndex == 0) {
          return DsRow(
            onTap: () => setState(() => _onlyNegative = !_onlyNegative),
            padding: const EdgeInsets.all(AppSpace.s4),
            children: [
              const Icon(
                Icons.error_outline,
                size: 18,
                color: AppColors.textError,
              ),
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
        final entry = entries[rawIndex - (negative.isEmpty ? 0 : 1)];
        if (entry is _CatalogHeading) return _heading(entry);
        final b = entry as StockBalance;
        return DsRow(
          // The row is the question «why is this number what it is», and the
          // ledger is the answer; one tap is the whole distance between them.
          onTap: () => _history(b),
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
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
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
                color: b.onHand < 0
                    ? AppColors.textError
                    : AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: AppSpace.s2),
            // Списать или перенести эту позицию — не ища её второй раз.
            if (context.read<AuthProvider>().user?.canMoveStock ?? false)
              PopupMenuButton<StockMove>(
                tooltip: l10n.stockQuickActions,
                icon: const Icon(
                  Icons.more_vert,
                  size: 18,
                  color: AppColors.textTertiary,
                ),
                onSelected: (move) => _move(move, b),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: StockMove.writeOff,
                    child: Text(l10n.stockWriteOffTitle),
                  ),
                  if (_places.length > 1)
                    PopupMenuItem(
                      value: StockMove.transfer,
                      child: Text(l10n.stockTransferTitle),
                    ),
                ],
              )
            else
              const Icon(
                Icons.history,
                size: 18,
                color: AppColors.textTertiary,
              ),
          ],
        );
      },
    );
  }
}

enum _BalanceFilter { all, low, out }

enum _BalanceSort { name, qty, value }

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

/// A group's name standing over the rows it holds.
class _CatalogHeading {
  const _CatalogHeading(
    this.key,
    this.title,
    this.count, {
    this.isPlace = false,
  });

  /// What the folded set remembers. A place is `place:<id>`, a group is
  /// `<place>/<category>` — the same group under two places folds apart.
  final String key;
  final String title;
  final int count;

  /// Внешняя ось: место хранения. Рисуется крупнее группы, и группы живут
  /// под ним с отступом.
  final bool isPlace;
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
