import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../utils/search_match.dart';
import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/receiving.dart';
import '../../models/stock_catalog.dart';
import '../../providers/language_provider.dart';
import '../../services/stock_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/ds/ds.dart';
import 'receiving_sheet.dart' show unitLabelOf;

/// Naming an ingredient, from the till (card #134).
///
/// The catalogue used to be the browser's alone, and the person who needs it
/// most — the admin of a branch, standing in the kitchen with a delivery that
/// brought something new — does not have a browser open. The row this writes
/// is the same synced row the cafe admin writes, so neither side is the
/// authority and both see the same shelf.
class ProductSheet extends StatefulWidget {
  const ProductSheet({
    super.key,
    required this.api,
    this.product,
    this.categories = const <CatalogCategory>[],
    this.places = const <StoragePlaceOption>[],
  });

  final StockApiService api;

  /// Null when naming something new.
  final CatalogProduct? product;

  /// The groups the branch sorts its catalogue into. Empty is a cafe that has
  /// named none — then there is nothing to choose and the field stays away.
  final List<CatalogCategory> categories;

  /// Места хранения филиала. Пусто — кафе ни одного не завело, и поля нет:
  /// спрашивать «где живёт» там, где мест не существует, незачем.
  final List<StoragePlaceOption> places;

  @override
  State<ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends State<ProductSheet> {
  late final TextEditingController _nameEn;
  late final TextEditingController _nameRu;
  late final TextEditingController _nameTm;
  late final TextEditingController _minQty;
  late final TextEditingController _plannedYield;

  /// What it is held and counted in. Fixed once movements exist — changing it
  /// would reinterpret every number already written against it.
  late String _unit;

  /// Which group it belongs to. Empty string is «the rest»: a place in the
  /// list rather than a row of the directory, so it is not a group id.
  late String _categoryId;

  /// Whether the group was chosen here. Untouched, the field is left out of
  /// what is saved and the box keeps the group the row already has — which is
  /// what protects a product whose group is switched off from losing it.
  bool _categoryPicked = false;

  /// Где позиция живёт. Пустая строка — «Без места»: не id, а ответ.
  late String _storagePlaceId;

  /// Выбрали ли дом здесь. Не трогали — ключ в запрос не уходит, и бокс
  /// оставляет тот, что был: старая касса шлёт карточку целиком и про дома
  /// не знает, а молча обнулять чужую работу нельзя.
  bool _placePicked = false;

  bool _busy = false;
  String? _error;

  bool get _isNew => widget.product == null;

  /// A switched-off group is not offered: it is out of use, and the products
  /// already in it are shown under «the rest» until it is switched back on.
  List<CatalogCategory> get _liveCategories =>
      widget.categories.where((c) => c.isActive).toList();

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameEn = TextEditingController(text: p?.nameEn ?? '');
    _nameRu = TextEditingController(text: p?.nameRu ?? '');
    _nameTm = TextEditingController(text: p?.nameTm ?? '');
    _minQty = TextEditingController(text: _plain(p?.minQty));
    _plannedYield = TextEditingController(text: _plain(p?.plannedYield));
    _unit = p?.baseUnit ?? 'G';
    // A group that has been switched off reads as «the rest», the same way
    // the list below shows it — the row keeps its id until somebody picks
    // another group, so switching the group back on puts the shelf back.
    final live = widget.categories.where((c) => c.isActive).map((c) => c.id);
    _categoryId = live.contains(p?.categoryId) ? p!.categoryId! : '';
    final homes = widget.places.map((e) => e.id);
    _storagePlaceId = homes.contains(p?.storagePlaceId)
        ? p!.storagePlaceId!
        : '';
  }

  @override
  void dispose() {
    _nameEn.dispose();
    _nameRu.dispose();
    _nameTm.dispose();
    _minQty.dispose();
    _plannedYield.dispose();
    super.dispose();
  }

  static String _plain(double? v) {
    if (v == null || v == 0) return '';
    return v == v.roundToDouble() ? v.round().toString() : v.toString();
  }

  double? _number(TextEditingController c) {
    final text = c.text.trim().replaceAll(',', '.');
    if (text.isEmpty) return null;
    final value = double.tryParse(text);
    return value == null || value <= 0 ? null : value;
  }

  Future<void> _save() async {
    final l10n = l10nOfRead(context);
    final en = _nameEn.text.trim();
    final ru = _nameRu.text.trim();
    final tm = _nameTm.text.trim();
    // One name in any language is a product; none is a row nobody can find.
    // The base name falls back the way a dish's does.
    final base = en.isNotEmpty ? en : (ru.isNotEmpty ? ru : tm);
    if (base.isEmpty) {
      setState(() => _error = l10n.catalogNameRequired);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    final body = <String, dynamic>{
      'nameEn': base,
      if (ru.isNotEmpty) 'nameRu': ru,
      if (tm.isNotEmpty) 'nameTm': tm,
      'baseUnit': _unit,
      // Null clears the group; the key left out keeps it. A new product is
      // always explicit — nothing to keep, and «the rest» is a real answer.
      if (_categoryPicked || _isNew)
        'categoryId': _categoryId.isEmpty ? null : _categoryId,
      // То же и с домом: null убирает, пропущенный ключ оставляет.
      if (_placePicked || _isNew)
        'storagePlaceId': _storagePlaceId.isEmpty ? null : _storagePlaceId,
      if (_number(_minQty) != null) 'minQty': _number(_minQty),
      if (_number(_plannedYield) != null)
        'plannedYield': _number(_plannedYield),
    };
    try {
      if (_isNew) {
        await widget.api.createProduct(body);
      } else {
        await widget.api.updateProduct(widget.product!.id, body);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e';
      });
    }
  }

  /// Retire it rather than delete it: every movement ever written points at
  /// this row, and deleting it would take the branch's own history with it.
  Future<void> _retire() async {
    final l10n = l10nOfRead(context);
    showConfirmDialog(
      context: context,
      title: l10n.catalogRetire,
      message: l10n.catalogRetireConfirm(
        widget.product!.name(LanguageProvider.instance.lang),
      ),
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.catalogRetire,
      confirmIsDestructive: true,
      onConfirm: () async {
        if (!mounted) return;
        setState(() => _busy = true);
        try {
          await widget.api.retireProduct(widget.product!.id);
          if (!mounted) return;
          Navigator.of(context).pop(true);
        } catch (e) {
          if (!mounted) return;
          setState(() {
            _busy = false;
            _error = '$e';
          });
        }
      },
    );
  }

  /// Убрать позицию совсем (Расул, 17 дек 2026: «чтобы этого ингредиента
  /// вообще не было видно»).
  ///
  /// Рядом с архивом, а не вместо него: архив — для позиции, которой кафе
  /// пользовалось, и её историю трогать нельзя. Удаление — для заведённой по
  /// ошибке: такая нигде не числится, и бокс пускает только такие. Если
  /// позиция где-то стоит, он отказывает и говорит где — это и показываем.
  Future<void> _deleteForever() async {
    final l10n = l10nOfRead(context);
    showConfirmDialog(
      context: context,
      title: l10n.catalogDeleteForever,
      message: l10n.catalogDeleteForeverConfirm(
        widget.product!.name(LanguageProvider.instance.lang),
      ),
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.catalogDeleteForever,
      confirmIsDestructive: true,
      onConfirm: () async {
        if (!mounted) return;
        setState(() => _busy = true);
        try {
          await widget.api.deleteProductForever(widget.product!.id);
          if (!mounted) return;
          Navigator.of(context).pop(true);
        } catch (e) {
          if (!mounted) return;
          setState(() {
            _busy = false;
            _error = '$e';
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final product = widget.product;

    return DsDrawerSheet(
      title: _isNew ? l10n.catalogNewProduct : l10n.catalogEditProduct,
      subtitle: _isNew
          ? l10n.catalogNewProductHint
          : product!.name(context.watch<LanguageProvider>().lang),
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          DsField(
            label: l10n.turkmenName,
            controller: _nameTm,
            hintText: 'Tüwi',
            enabled: !_busy,
          ),
          const SizedBox(height: AppSpace.s3),
          DsField(
            label: l10n.russianName,
            controller: _nameRu,
            hintText: 'Рис',
            enabled: !_busy,
          ),
          const SizedBox(height: AppSpace.s3),
          DsField(
            label: l10n.englishName,
            controller: _nameEn,
            hintText: 'Rice',
            enabled: !_busy,
          ),
          const SizedBox(height: AppSpace.s4),

          Text(
            l10n.catalogCountedIn,
            style: AppStyle.labelXs.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          // Grams, millilitres or pieces — the three the ledger knows. A
          // product that has moved keeps its unit: every number already
          // written against it means something only in that unit.
          DsSegment<String>(
            value: _unit,
            onChanged: (v) => setState(() => _unit = v),
            items: [
              DsSegmentItem(value: 'G', label: l10n.unitG),
              DsSegmentItem(value: 'ML', label: l10n.unitMl),
              DsSegmentItem(value: 'PCS', label: l10n.unitPcs),
            ],
          ),
          if (product != null && product.onHand != 0) ...[
            const SizedBox(height: 6),
            Text(
              l10n.catalogUnitLocked,
              style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
            ),
          ],
          const SizedBox(height: AppSpace.s4),

          // Which shelf of the catalogue it belongs on. Left away entirely
          // for a cafe with no groups: a field whose only answer is «the
          // rest» asks a question that has not been posed yet.
          if (_liveCategories.isNotEmpty) ...[
            DsPickerField<String>(
              label: l10n.catalogGroup,
              hint: l10n.catalogGroupRest,
              selected: _categoryId,
              enabled: !_busy,
              onSelected: (v) => setState(() {
                _categoryId = v;
                _categoryPicked = true;
              }),
              options: [
                // «The rest» first, because it is the answer for anything
                // nobody has sorted yet — and the way back out of a group.
                DsPickerOption(value: '', label: l10n.catalogGroupRest),
                for (final c in _liveCategories)
                  DsPickerOption(
                    value: c.id,
                    label: c.name(context.watch<LanguageProvider>().lang),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
          ],

          // Где кафе её держит. Склад делится по местам, и позиция без дома
          // ждёт в конце под «Без места» — это ответ, а не ошибка.
          if (widget.places.isNotEmpty) ...[
            DsPickerField<String>(
              label: l10n.catalogPlace,
              hint: l10n.stockPlaceNone,
              selected: _storagePlaceId,
              enabled: !_busy,
              onSelected: (v) => setState(() {
                _storagePlaceId = v;
                _placePicked = true;
              }),
              options: [
                DsPickerOption(value: '', label: l10n.stockPlaceNone),
                for (final e in widget.places)
                  DsPickerOption(
                    value: e.id,
                    label: e.name(context.watch<LanguageProvider>().lang),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
          ],

          DsField(
            label: '${l10n.catalogMinQty}, ${unitLabelOf(l10n, _unit)}',
            controller: _minQty,
            hintText: l10n.catalogMinQtyHint,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            enabled: !_busy,
          ),
          const SizedBox(height: AppSpace.s4),
          // Only a batch has a yield, but filling it in is what tells the
          // production screen how much one run is expected to make.
          DsField(
            label: '${l10n.catalogPlannedYield}, ${unitLabelOf(l10n, _unit)}',
            controller: _plannedYield,
            hintText: l10n.catalogPlannedYieldHint,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            enabled: !_busy,
          ),

          if (product != null) ...[
            const SizedBox(height: AppSpace.s4),
            DsRow(
              padding: const EdgeInsets.all(AppSpace.s3),
              children: [
                Expanded(
                  child: Text(
                    '${l10n.stockOnHand}: ${_short(product.onHand)} ${unitLabelOf(l10n, product.baseUnit)}',
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
                Text(
                  '${Money.format(product.avgCost)} / ${unitLabelOf(l10n, product.baseUnit)}',
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s2),
            // Сколько блюд на этой позиции висит — прямо здесь, потому что
            // именно отсюда её выводят и меняют ей единицу.
            DsRow(
              onTap: () => showDsDrawer<void>(
                context: context,
                builder: (_) =>
                    ProductUsageSheet(api: widget.api, product: product),
              ),
              padding: const EdgeInsets.all(AppSpace.s3),
              children: [
                Expanded(
                  child: Text(l10n.catalogUsage, style: AppStyle.labelSm),
                ),
                Text(
                  l10n.catalogUsageCount(product.usedIn.dishes),
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                const GlassGlyph.of(
                  Icons.chevron_right,
                  size: 18,
                  color: AppColors.textTertiary,
                ),
              ],
            ),
          ],

          if (_error != null) ...[
            const SizedBox(height: AppSpace.s3),
            Text(
              _error!,
              style: AppStyle.paraXs.copyWith(color: AppColors.textError),
            ),
          ],

          const SizedBox(height: AppSpace.s5),
          DsButton.primary(
            label: _isNew ? l10n.catalogAdd : l10n.save,
            expand: true,
            busy: _busy,
            onPressed: _busy ? null : _save,
          ),
          if (product != null && product.isActive) ...[
            const SizedBox(height: AppSpace.s2),
            DsButton(
              label: l10n.catalogRetire,
              variant: DsButtonVariant.danger,
              expand: true,
              onPressed: _busy ? null : _retire,
            ),
          ],
          if (product != null) ...[
            const SizedBox(height: AppSpace.s2),
            DsButton(
              label: l10n.catalogDeleteForever,
              variant: DsButtonVariant.danger,
              expand: true,
              onPressed: _busy ? null : _deleteForever,
            ),
            const SizedBox(height: AppSpace.s1),
            Text(
              l10n.catalogDeleteForeverHint,
              style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
}

/// A tech card for a batch: what one run of it takes off the shelf.
///
/// The same card the cafe admin writes for a dish, hanging off a product
/// instead — which is all a semi-finished good is. «3 kg of bones and half a
/// kilo of onion make 10 kg of broth» is the same sentence as a plov recipe,
/// so it is the same editor.
class RecipeSheet extends StatefulWidget {
  const RecipeSheet({
    super.key,
    required this.api,
    required this.choices,
    this.product,
    this.ownerKind,
    this.ownerId,
    this.title,
    this.startFrom = const <Map<String, Object?>>[],
  }) : assert(
         product != null || ownerKind != null,
         'A card hangs off something: a product, or an owner named outright',
       );

  final StockApiService api;

  /// The semi-finished good this card belongs to, when it is one.
  final CatalogProduct? product;

  /// Named outright for anything that is not a product — a dish, a portion,
  /// an add-on. With [ownerId] null the owner does not exist yet: the sheet
  /// then saves nothing and hands the lines back, which is how a dish gets a
  /// card in the same breath as being created.
  final String? ownerKind;
  final String? ownerId;

  /// What the sheet is called when it is not a product's own card.
  final String? title;

  /// Lines to start from when there is nothing to load.
  final List<Map<String, Object?>> startFrom;

  String get _kind => ownerKind ?? 'PRODUCT';
  String? get _id => ownerId ?? product?.id;

  /// What a line may name. The product itself is left out — a batch that
  /// contains itself is a loop, and the box refuses longer rings too.
  final List<CatalogProduct> choices;

  @override
  State<RecipeSheet> createState() => _RecipeSheetState();
}

class _RecipeSheetState extends State<RecipeSheet> {
  final List<_LineDraft> _lines = [];
  final TextEditingController _search = TextEditingController();
  bool _picking = false;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final line in _lines) {
      line.dispose();
    }
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    // Nothing to load for an owner that does not exist yet: a dish being
    // created has no card on the box to fetch, only whatever was picked here
    // a moment ago.
    final id = widget._id;
    if (id == null) {
      setState(() {
        _lines
          ..clear()
          ..addAll(
            widget.startFrom.map(
              (l) => _LineDraft(
                productId: l['productId']! as String,
                gross: (l['grossQty'] as num?)?.toDouble() ?? 0,
              ),
            ),
          );
        _loading = false;
      });
      return;
    }
    try {
      final recipe = await widget.api.recipe(widget._kind, id);
      if (!mounted) return;
      setState(() {
        _lines
          ..clear()
          ..addAll(
            recipe.lines.map(
              (l) => _LineDraft(productId: l.productId, gross: l.grossQty),
            ),
          );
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

  /// Во что карта обходится по нынешним ценам склада.
  ///
  /// Пустая карта стоит ноль, но «ноль» и «неизвестно» — разные вещи: у
  /// позиции без прихода с ценой средней цены нет, и такая строка в сумму
  /// не попадает. Поэтому у блюда из одних неоценённых продуктов цены нет
  /// вовсе, а не ноль манатов.
  double? get _cost {
    double sum = 0;
    var known = false;
    for (final line in _lines) {
      final product = _productOf(line.productId);
      if (product == null || product.avgCost <= 0) continue;
      final gross = line.grossValue;
      if (gross == null || gross <= 0) continue;
      known = true;
      sum += product.avgCost * gross;
    }
    return known ? sum : null;
  }

  String _money(double v) => Money.amount(v);

  CatalogProduct? _productOf(String id) {
    for (final p in widget.choices) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> _save() async {
    final l10n = l10nOfRead(context);
    for (final line in _lines) {
      if ((line.grossValue ?? 0) <= 0) {
        setState(() => _error = l10n.catalogLineNeedsQty);
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final lines = [
      for (final line in _lines)
        {'productId': line.productId, 'grossQty': line.grossValue},
    ];
    final id = widget._id;
    if (id == null) {
      // The owner is not born yet, so there is nothing to save against.
      // Hand the lines back and let whoever opened this carry them.
      Navigator.of(context).pop(lines);
      return;
    }
    try {
      await widget.api.setRecipe(
        ownerKind: widget._kind,
        ownerId: id,
        lines: lines,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = context.watch<LanguageProvider>().lang;
    final needle = _search.text.trim();
    final taken = _lines.map((l) => l.productId).toSet();
    final choices = widget.choices
        // A batch may not contain itself; a dish has no such twin.
        .where((p) => p.id != widget.product?.id && !taken.contains(p.id))
        .where((p) => searchHit(needle, [p.nameEn, p.nameRu, p.nameTm]))
        .toList();

    return DsDrawerSheet(
      title: l10n.catalogTechCard,
      // Себестоимость — у заголовка карты, потому что это и есть её итог:
      // «сколько уходит с полки» складывается в деньги (Расул, 16 дек 2026).
      // Считается здесь же, по средним ценам позиций, и меняется, пока
      // правишь строки, — ждать сохранения, чтобы увидеть цену, незачем.
      subtitle: [
        widget.title ?? widget.product?.name(lang),
        if (_cost != null) '${l10n.catalogCardCost}: ${_money(_cost!)}',
      ].whereType<String>().join(' · '),
      onClose: () => Navigator.of(context).pop(false),
      child: _loading
          ? const Padding(
              padding: EdgeInsets.all(AppSpace.s6),
              child: Center(child: CircularProgressIndicator()),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_lines.isEmpty)
                  Text(
                    // A product with no card is an ingredient; a dish with
                    // no card is simply undescribed — one sentence cannot
                    // stand for both.
                    widget._kind == 'PRODUCT'
                        ? l10n.catalogNoLines
                        : l10n.dishTechCardEmpty,
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                for (var i = 0; i < _lines.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s3),
                    child: _lineCard(l10n, lang, i),
                  ),

                const SizedBox(height: AppSpace.s2),
                if (_picking) ...[
                  DsSearchField(
                    controller: _search,
                    hintText: l10n.receivingSearch,
                    width: double.infinity,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpace.s2),
                  // Весь склад, но в своём окне (Расул, 15 дек 2026): список
                  // стоит посреди формы, и полторы сотни строк подряд увели бы
                  // «Сохранить» за край панели. Мало позиций — окно по ним и
                  // сожмётся, много — крутится само.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: choices.length,
                      itemBuilder: (_, i) {
                        final p = choices[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpace.s2),
                          child: DsRow(
                            onTap: () => setState(() {
                              _lines.add(_LineDraft(productId: p.id));
                              _picking = false;
                              _search.clear();
                            }),
                            padding: const EdgeInsets.all(AppSpace.s3),
                            children: [
                              Expanded(
                                child: Text(
                                  p.name(lang),
                                  style: AppStyle.labelSm,
                                ),
                              ),
                              Text(
                                '${_short(p.onHand)} ${unitLabelOf(l10n, p.baseUnit)}',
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
                ] else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: DsButton(
                      label: l10n.catalogAddLine,
                      icon: Icons.add,
                      size: DsButtonSize.sm,
                      onPressed: _busy
                          ? null
                          : () => setState(() => _picking = true),
                    ),
                  ),

                const SizedBox(height: AppSpace.s3),
                Text(
                  l10n.catalogPortionHint,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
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
                DsButton.primary(
                  label: l10n.save,
                  expand: true,
                  busy: _busy,
                  onPressed: _busy ? null : _save,
                ),
              ],
            ),
    );
  }

  Widget _lineCard(AppLocalizations l10n, String lang, int i) {
    final line = _lines[i];
    final product = _productOf(line.productId);
    final unit = unitLabelOf(l10n, product?.baseUnit ?? 'G');
    return Container(
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: AppColors.backgroundDefault,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  product?.name(lang) ?? line.productId,
                  style: AppStyle.labelSm,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DsIconButton(
                icon: Icons.close,
                size: 28,
                iconSize: 16,
                onPressed: _busy
                    ? null
                    : () => setState(() => _lines.removeAt(i).dispose()),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          DsField(
            label: '${l10n.catalogPerPortion}, $unit',
            controller: line.gross,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            enabled: !_busy,
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
    );
  }
}

/// One line of the tech card while it is being typed into.
class _LineDraft {
  _LineDraft({required this.productId, double? gross})
    : gross = TextEditingController(text: _plain(gross));

  final String productId;
  final TextEditingController gross;

  double? get grossValue => _parse(gross.text);

  static double? _parse(String raw) {
    final text = raw.trim().replaceAll(',', '.');
    if (text.isEmpty) return null;
    return double.tryParse(text);
  }

  static String _plain(double? v) {
    if (v == null || v == 0) return '';
    return v == v.roundToDouble() ? v.round().toString() : v.toString();
  }

  void dispose() {
    gross.dispose();
  }
}

/// Quantities carry six decimals in the database and none of them on screen.
String _short(double v) =>
    v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(2);

/// Где одна позиция склада стоит: блюда, добавки, комбо и заготовки.
///
/// Справочник отвечает «сколько», эта панель — «где именно». Нужна она в двух
/// разговорах, и оба короткие: «эту позицию ещё кладут?» и «что сломается,
/// если я её выведу». Ответ на оба раньше добывался открыванием техкарт
/// подряд.
class ProductUsageSheet extends StatefulWidget {
  const ProductUsageSheet({
    super.key,
    required this.api,
    required this.product,
  });

  final StockApiService api;
  final CatalogProduct product;

  @override
  State<ProductUsageSheet> createState() => _ProductUsageSheetState();
}

class _ProductUsageSheetState extends State<ProductUsageSheet> {
  List<ProductUse> _uses = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final uses = await widget.api.productUsage(widget.product.id);
      if (!mounted) return;
      setState(() {
        _uses = uses;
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

  /// Блюдо и его размер — одно и то же блюдо, поэтому они в одном разделе.
  List<ProductUse> _of(List<String> kinds) =>
      _uses.where((u) => kinds.contains(u.ownerKind)).toList();

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = context.watch<LanguageProvider>().lang;

    final sections = <(String, List<ProductUse>)>[
      (l10n.catalogUsageDishes, _of(['DISH', 'DISH_SIZE'])),
      (l10n.catalogUsageExtras, _of(['EXTRA'])),
      (l10n.catalogUsageCombos, _of(['COMBO_OPTION'])),
      (l10n.catalogUsageBatches, _of(['PRODUCT'])),
    ].where((s) => s.$2.isNotEmpty).toList();

    return DsDrawerSheet(
      title: l10n.catalogUsage,
      subtitle: widget.product.name(lang),
      onClose: () => Navigator.of(context).pop(),
      child: _loading
          ? const Padding(
              padding: EdgeInsets.all(AppSpace.s6),
              child: Center(child: CircularProgressIndicator()),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_error != null)
                  Text(
                    _error!,
                    style: AppStyle.paraXs.copyWith(color: AppColors.textError),
                  )
                else if (sections.isEmpty)
                  Text(
                    l10n.catalogUsageEmpty,
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                for (final (title, uses) in sections) ...[
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpace.s3,
                      bottom: AppSpace.s2,
                    ),
                    child: Text(
                      '$title · ${uses.length}',
                      style: AppStyle.labelXs.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  for (final use in uses)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s2),
                      child: _useRow(l10n, lang, use),
                    ),
                ],
              ],
            ),
    );
  }

  Widget _useRow(AppLocalizations l10n, String lang, ProductUse use) {
    // Подпись есть у размера порции и у блюда внутри комбо: без неё две
    // строки одного блюда выглядели бы повтором.
    final note = use.note;
    return DsRow(
      padding: const EdgeInsets.all(AppSpace.s3),
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                use.name(lang),
                style: AppStyle.labelSm.copyWith(
                  color: use.isActive
                      ? AppColors.textPrimary
                      : AppColors.textTertiary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (note != null && note.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  note,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: AppSpace.s2),
        Text(
          '${_short(use.grossQty)} ${unitLabelOf(l10n, widget.product.baseUnit)}',
          style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
        ),
      ],
    );
  }
}
