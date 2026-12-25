import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../utils/search_match.dart';
import '../../blocs/blocs.dart';
import '../../config/api_config.dart';
import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../services/menu_control_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/menu_id_registry.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/dish_photo_placeholder.dart';
import '../../models/stock_catalog.dart';
import '../../services/settings_api_service.dart';
import '../../services/stock_api_service.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_section_scaffold.dart';
import '../stock/catalog_sheet.dart';
import 'categories/add_extra_drawer.dart';
import '../../utils/photo_decode.dart';

/// Opens the editor for [product], or for a dish about to be created in
/// [categoryId].
Future<void> openDishEditor(
  BuildContext context, {
  Product? product,
  required int categoryId,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => DishEditScreen(product: product, categoryId: categoryId),
    ),
  );
}

/// Everything about one dish, on a screen of its own.
///
/// It used to be a card that opened inside the category list: three name
/// fields, the ingredients, the extras, the portions, the station and every
/// category the cafe has, all stacked in the space of a row. On a menu with
/// thirty categories the chips alone filled the screen, and the dish being
/// edited sat somewhere above the fold.
///
/// Here the same fields are grouped into panels a person can look at one at a
/// time, and the categories are the ones this dish is in — the rest live
/// behind a search panel, which is where a list of thirty belongs.
class DishEditScreen extends StatefulWidget {
  const DishEditScreen({
    super.key,
    this.product,
    required this.categoryId,
    this.settings,
  });

  /// Откуда экран узнаёт, ведёт ли филиал склад. Подменяется в тестах.
  final SettingsApiService? settings;

  /// The dish being edited, or null when it is being created.
  final Product? product;

  /// The category the editor was opened from: where a new dish lands, and the
  /// one «remove from category» takes an existing dish out of.
  final int categoryId;

  bool get isCreating => product == null;

  @override
  State<DishEditScreen> createState() => _DishEditScreenState();
}

class _DishEditScreenState extends State<DishEditScreen> {
  /// Раздел блюда, открытый справа.
  _DishSection _section = _DishSection.main;

  late final TextEditingController _nameTm;
  late final TextEditingController _nameRu;
  late final TextEditingController _nameEn;

  /// Турецкий. Колонка была с самого начала, а ввести его было негде
  /// (Расул, 21 дек 2026).
  late final TextEditingController _nameTr;
  late final TextEditingController _price;
  late final TextEditingController _prepMinutes;

  /// One line of free text per language — what is in the dish.
  late final TextEditingController _ingredientsTm;
  late final TextEditingController _ingredientsRu;
  late final TextEditingController _ingredientsEn;

  /// Поиск в панели категорий. Живёт со экраном, а не с панелью: панель
  /// продолжает перерисовываться, пока уезжает, и контроллер, выброшенный
  /// сразу после закрытия, падает на первом же кадре анимации.
  final TextEditingController _categorySearch = TextEditingController();

  List<Modificator> _extras = [];

  /// The sizes being edited, one draft row each. Kept as drafts rather than
  /// as [DishVariant]s because a half-typed name and a half-typed price are
  /// a normal state of a row, and neither is a portion yet.
  final List<_VariantDraft> _variants = [];

  late Set<int> _categoryIds;

  String? _pendingImageUrl;
  String? _pendingImageId;

  /// Which station this dish prints at. Required: a dish with no station is
  /// one the kitchen never sees — the ticket has nowhere to print and the
  /// order still advances, with nothing on paper.
  String? _stationId;

  /// More stations the whole line prints at (card #176): the grill fries the
  /// patty, the cold kitchen builds the salad. Null while the box has not
  /// shown it knows the field — a box from before #176 refuses it — and then
  /// the panel offers nothing and the save leaves it out.
  List<String>? _extraStationIds;

  /// What this dish takes off the shelf. A new dish may not be saved without
  /// it — the box refuses one, because a dish that sells and never deducts
  /// makes the shelf drift from the day it is added.
  List<Map<String, Object?>> _recipe = const [];
  String? _recipeError;

  /// Названия позиций техкарты, как их отдал бокс. Нужны потому, что
  /// `_ingredients` — это действующая полка, а в карте может стоять
  /// выведенная позиция: без этой подстраховки её строка осталась бы
  /// безымянной именно там, где состав и читают.
  Map<String, CatalogRecipeLine> _recipeLines = const {};
  late final StockApiService _stock = StockApiService();
  late final SettingsApiService _settings =
      widget.settings ?? SettingsApiService();
  List<CatalogProduct> _ingredients = const [];

  /// Ведёт ли филиал склад.
  ///
  /// Техкарта обязательна только там, где его ведут: правило стало условным
  /// миграцией `stock_is_optional`, и оба бэкенда спрашивают
  /// `branches.stock_enabled`, прежде чем требовать карту. Экран этого не
  /// знал и требовал её у всех — а у филиала без склада каталог пуст, кнопка
  /// «Техкарта» серая, и завести блюдо было нельзя вообще никак.
  ///
  /// Ложь, пока бокс не ответил: экран не запрещает того, чего не знает.
  /// Филиал, который склад и правда ведёт, остановит сам бокс — и скажет,
  /// почему.
  bool _stockOn = false;

  /// Техкарту пишет тот, у кого склад (Расул, 11 Dec 2026: администратор
  /// склад не видит). Без прав склада панели техкарты нет.
  bool get _stockAccess {
    try {
      return context.read<AuthProvider>().user?.canManageStock ?? false;
    } on ProviderNotFoundException {
      // Экран без сессии (виджет-тесты): как до правила — решает склад филиала.
      return true;
    }
  }

  bool _stationSynced = false;
  String? _stationError;

  bool _uploading = false;
  bool _saving = false;

  /// Whether leaving would throw work away. Set by every field and every
  /// chip, so the back button can ask before it loses a typed name.
  bool _dirty = false;

  String? get _imageUrl => _pendingImageUrl ?? widget.product?.imageUrl;

  /// The shelf this card may name. Fetched once: a dish editor that asks
  /// the box on every rebuild would ask it dozens of times.
  Future<void> _loadIngredients() async {
    try {
      final catalog = await _stock.catalogProducts();
      if (!mounted) return;
      setState(() => _ingredients = catalog.where((p) => p.isActive).toList());
    } catch (_) {
      // The card section says the shelf is empty either way, which is the
      // same thing a cafe that has not set up stock would see.
    }
  }

  /// Ведёт ли филиал склад. Спрашивается один раз, вместе с остальным.
  Future<void> _loadStockMode() async {
    try {
      final settings = await _settings.fetch();
      if (!mounted) return;
      setState(() => _stockOn = settings.stockEnabled);
    } catch (_) {
      // Не ответил — остаёмся при «склада нет»: решение тогда за боксом.
    }
  }

  /// The card an existing dish already has, so the panel can say how many
  /// lines it holds instead of «not described yet» for every dish alike.
  ///
  /// The sheet reads the card itself when it opens — this is only so the
  /// panel tells the truth before anybody opens it, which is also where a
  /// dish from before the rule shows up as having none.
  Future<void> _loadRecipe() async {
    final id = widget.isCreating || widget.product == null
        ? null
        : MenuIdRegistry.instance.productIds.uuidFor(widget.product!.id);
    if (id == null) return;
    try {
      final recipe = await _stock.recipe('DISH', id);
      if (!mounted) return;
      setState(() {
        _recipe = recipe.lines
            .map(
              (l) => <String, Object?>{
                'productId': l.productId,
                'grossQty': l.grossQty,
              },
            )
            .toList();
        _recipeLines = {for (final l in recipe.lines) l.productId: l};
      });
    } catch (_) {
      // Left empty, which is what the panel already says when nothing is
      // known. Shouting about a card that could not be read would be worse
      // than a count that appears a moment later.
    }
  }

  @override
  void initState() {
    super.initState();
    _loadStockMode();
    _loadIngredients();
    _loadRecipe();
    final p = widget.product;
    _nameTm = TextEditingController(text: p?.nameTm ?? '');
    _nameRu = TextEditingController(text: p?.nameRu ?? '');
    _nameEn = TextEditingController(text: p?.nameEn ?? '');
    _nameTr = TextEditingController(text: p?.nameTr ?? '');
    // A dish saved before the three language fields existed has only `name`.
    if (p != null &&
        p.nameTm == null &&
        p.nameRu == null &&
        p.nameEn == null &&
        p.name.isNotEmpty) {
      _nameEn.text = p.name;
    }
    final dish = _dish;
    _ingredientsTm = TextEditingController(text: dish?.ingredientsTm ?? '');
    _ingredientsRu = TextEditingController(text: dish?.ingredientsRu ?? '');
    _ingredientsEn = TextEditingController(text: dish?.ingredientsEn ?? '');
    _price = TextEditingController(text: p?.price.toStringAsFixed(2) ?? '');
    // Пусто означает «не замеряли», а не ноль: у блюда без оценки поле
    // остаётся пустым, и на витрине время не показывается вовсе.
    _prepMinutes = TextEditingController(
      text: dish?.prepMinutes?.toString() ?? '',
    );
    _extras = List<Modificator>.from(p?.modificators ?? const []);
    _variants.addAll(
      (p?.variants ?? const []).map(
        (v) => _VariantDraft(
          nameEn: v.nameEn,
          nameRu: v.nameRu,
          nameTm: v.nameTm,
          priceDelta: v.priceDelta,
        ),
      ),
    );
    _categoryIds = {widget.categoryId};
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Both of these read the bloc, which is not available from initState.
    if (!_stationSynced) {
      _stationSynced = true;
      final dish = _dishFromBloc();
      _stationId = dish?.kitchenStationId;
      // A new dish asks what the box answered for the others: a box that
      // knows the field puts it on every dish, an empty list included.
      _extraStationIds =
          dish?.extraStationIds?.toList() ??
          (widget.isCreating &&
                  context.read<MenuControlBloc>().state.dishes.any(
                    (d) => d.extraStationIds != null,
                  )
              ? <String>[]
              : null);
      if (!widget.isCreating) _categoryIds = _categoryIdsForProduct();
    }
  }

  @override
  void dispose() {
    _nameTm.dispose();
    _nameRu.dispose();
    _nameEn.dispose();
    _nameTr.dispose();
    _ingredientsTm.dispose();
    _ingredientsRu.dispose();
    _ingredientsEn.dispose();
    _price.dispose();
    _prepMinutes.dispose();
    _categorySearch.dispose();
    for (final draft in _variants) {
      draft.dispose();
    }
    super.dispose();
  }

  // ---------------------------------------------------------------- reading

  /// The dish behind this row, when it is an existing one.
  MenuDish? get _dish {
    final uuid = MenuIdRegistry.instance.productUuidFor(
      widget.product?.id ?? -1,
    );
    return uuid == null ? null : MenuIdRegistry.instance.dishesById[uuid];
  }

  MenuDish? _dishFromBloc() {
    final uuid = MenuIdRegistry.instance.productUuidFor(
      widget.product?.id ?? -1,
    );
    if (uuid == null) return null;
    for (final dish in context.read<MenuControlBloc>().state.dishes) {
      if (dish.id == uuid) return dish;
    }
    return null;
  }

  Set<int> _categoryIdsForProduct() {
    final dishUuid = MenuIdRegistry.instance.productIds.uuidFor(
      widget.product!.id,
    );
    if (dishUuid == null) return {widget.categoryId};

    for (final dish in context.read<MenuControlBloc>().state.dishes) {
      if (dish.id != dishUuid) continue;
      final ids = dish.categoryIds
          .map((uuid) => MenuIdRegistry.instance.categoryIds.idFor(uuid))
          .toSet();
      if (ids.isNotEmpty) return ids;
    }
    return {widget.categoryId};
  }

  TextEditingController _ingredientsForLang() {
    switch (LanguageProvider.instance.lang) {
      case 'tm':
        return _ingredientsTm;
      case 'en':
        return _ingredientsEn;
      default:
        return _ingredientsRu;
    }
  }

  String? _trimmedOrNull(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  /// Minutes as typed, or null when the box is empty — which is how a wrong
  /// estimate gets cleared rather than frozen at its old value.
  int? get _prepMinutesOrNull {
    final text = _prepMinutes.text.trim();
    if (text.isEmpty) return null;
    final parsed = int.tryParse(text);
    return parsed != null && parsed > 0 ? parsed : null;
  }

  bool get _hasName =>
      _nameTm.text.trim().isNotEmpty ||
      _nameRu.text.trim().isNotEmpty ||
      _nameEn.text.trim().isNotEmpty ||
      _nameTr.text.trim().isNotEmpty;

  /// The portions as they would be saved. A row with nothing typed in any
  /// language is not a portion — it is a row somebody started and left, and
  /// sending it would put a nameless size on the menu.
  ///
  /// The base name falls back the way a dish's own does: a cafe that writes
  /// only Russian still has something every screen can read.
  List<DishVariant> _buildVariants() {
    final out = <DishVariant>[];
    for (final draft in _variants) {
      final en = draft.nameEn.text.trim();
      final ru = draft.nameRu.text.trim();
      final tm = draft.nameTm.text.trim();
      final base = en.isNotEmpty ? en : (ru.isNotEmpty ? ru : tm);
      if (base.isEmpty) continue;
      out.add(
        DishVariant(
          id: '',
          nameEn: base,
          nameRu: ru.isEmpty ? null : ru,
          nameTm: tm.isEmpty ? null : tm,
          priceDelta:
              double.tryParse(
                draft.priceDelta.text.trim().replaceAll(',', '.'),
              ) ??
              0,
          sortOrder: out.length,
        ),
      );
    }
    return out;
  }

  void _touch() => setState(() => _dirty = true);

  // ---------------------------------------------------------------- writing

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final xFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (xFile == null || !mounted) return;

    setState(() => _uploading = true);
    try {
      final result = await MenuControlApiService().uploadImage(
        folder: 'dishes',
        filePath: xFile.path,
      );
      if (!mounted) return;
      setState(() {
        _pendingImageId = result.id;
        _pendingImageUrl = result.imageUrl;
        _uploading = false;
        _dirty = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _save() async {
    if (_saving) return;

    final nameTm = _nameTm.text.trim();
    final nameRu = _nameRu.text.trim();
    final nameEn = _nameEn.text.trim();
    final nameTr = _nameTr.text.trim();
    final price = double.tryParse(_price.text) ?? 0.0;

    if (!_hasName) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).pleaseEnterName)),
      );
      return;
    }

    // Every dish prints somewhere; the server refuses one that does not, and
    // saying so under the chips beats a 400 in a snackbar.
    final stations = context.read<MenuControlBloc>().state.stations;
    if (stations.isNotEmpty && _stationId == null) {
      setState(() {
        _stationError = l10nOfRead(context).pleaseSelectStation;
        // Ошибку показывает раздел, в котором её исправляют.
        _section = _DishSection.main;
      });
      return;
    }

    // Новому блюду нужна техкарта — но только там, где филиал ведёт склад.
    // Сказать об этом под разделом лучше, чем позволить боксу ответить 400
    // в снекбар; требовать карту у филиала без склада — хуже и того, и
    // другого: завести блюдо становится нельзя совсем.
    if (widget.isCreating && _stockOn && !_stockAccess) {
      setState(() {
        _recipeError = l10nOfRead(context).dishNeedsStockPerson;
        _section = _DishSection.main;
      });
      return;
    }
    if (widget.isCreating && _stockOn && _recipe.isEmpty) {
      setState(() {
        _recipeError = l10nOfRead(context).dishNeedsTechCard;
        _section = _DishSection.techCard;
      });
      return;
    }

    final primaryName = nameEn.isNotEmpty
        ? nameEn
        : (nameRu.isNotEmpty ? nameRu : nameTm);
    final imageUrl = _pendingImageUrl ?? widget.product?.imageUrl;
    final bloc = context.read<MenuControlBloc>();

    setState(() => _saving = true);

    if (widget.isCreating) {
      bloc.add(
        MenuControlCreateProduct(
          product: Product(
            id: 0,
            name: primaryName,
            price: price,
            imageUrl: imageUrl,
            nameTm: nameTm.isEmpty ? null : nameTm,
            nameRu: nameRu.isEmpty ? null : nameRu,
            nameEn: nameEn.isEmpty ? null : nameEn,
            nameTr: nameTr.isEmpty ? null : nameTr,
            modificators: _extras,
            variants: _buildVariants(),
          ),
          categoryId: widget.categoryId,
          imageId: _pendingImageId,
          ingredientsTm: _trimmedOrNull(_ingredientsTm),
          ingredientsRu: _trimmedOrNull(_ingredientsRu),
          ingredientsEn: _trimmedOrNull(_ingredientsEn),
          kitchenStationId: _stationId,
          setKitchenStation: _stationId != null,
          extraStationIds: _extraStationIds
              ?.where((id) => id != _stationId)
              .toList(),
          prepMinutes: _prepMinutesOrNull,
          setPrepMinutes: true,
          recipe: _recipe,
        ),
      );
      await bloc.stream.firstWhere((state) => !state.isCreating);
    } else {
      bloc.add(
        MenuControlUpdateProduct(
          productId: widget.product!.id,
          product: widget.product!.copyWith(
            name: primaryName,
            price: price,
            imageUrl: imageUrl,
            nameTm: nameTm.isEmpty ? null : nameTm,
            nameRu: nameRu.isEmpty ? null : nameRu,
            nameEn: nameEn.isEmpty ? null : nameEn,
            nameTr: nameTr.isEmpty ? null : nameTr,
            modificators: _extras,
            variants: _buildVariants(),
          ),
          categoryId: widget.categoryId,
          imageId: _pendingImageId,
          categoryIds: _categoryIds.toList(),
          ingredientsTm: _trimmedOrNull(_ingredientsTm),
          ingredientsRu: _trimmedOrNull(_ingredientsRu),
          ingredientsEn: _trimmedOrNull(_ingredientsEn),
          kitchenStationId: _stationId,
          setKitchenStation: _stationId != null,
          extraStationIds: _extraStationIds
              ?.where((id) => id != _stationId)
              .toList(),
          prepMinutes: _prepMinutesOrNull,
          setPrepMinutes: true,
        ),
      );
      await bloc.stream.firstWhere((state) => !state.isUpdating);
    }

    if (!mounted) return;
    setState(() => _saving = false);

    final error = bloc.state.error;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    // Saved: the list behind this screen is already rebuilding off the bloc,
    // so there is nothing left here to look at.
    Navigator.of(context).pop();
  }

  Future<void> _removeFromCategory() async {
    if (widget.product == null || _saving) return;
    if (_categoryIds.length <= 1) return;
    if (!_categoryIds.contains(widget.categoryId)) return;

    final remaining = _categoryIds
        .where((id) => id != widget.categoryId)
        .toList();
    if (remaining.isEmpty) return;

    final l10n = l10nOfRead(context);
    String categoryName = '';
    for (final category in context.read<MenuControlBloc>().state.categories) {
      if (category.id == widget.categoryId) {
        categoryName = category.getNameForLang(LanguageProvider.instance.lang);
        break;
      }
    }

    showConfirmDialog(
      context: context,
      title: l10n.removeFromCategory,
      message: categoryName.isEmpty
          ? l10n.removeFromCategoryConfirmPlain
          : l10n.removeFromCategoryConfirm(categoryName),
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.remove,
      confirmIsDestructive: true,
      onConfirm: () async {
        if (!mounted) return;
        setState(() => _saving = true);
        final bloc = context.read<MenuControlBloc>();
        bloc.add(
          MenuControlUpdateProduct(
            productId: widget.product!.id,
            product: widget.product!,
            categoryId: widget.categoryId,
            categoryIds: remaining,
          ),
        );
        await bloc.stream.firstWhere((state) => !state.isUpdating);
        if (!mounted) return;
        setState(() => _saving = false);
        if (bloc.state.error != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(bloc.state.error!)));
          return;
        }
        Navigator.of(context).pop();
      },
    );
  }

  /// Leaving. Nothing is sent until Save, so a typed name is worth one
  /// question — and a screen that was only looked at closes without one.
  void _leave() {
    // Пока блюдо уходит на бокс, уходить некуда: кнопка возврата остаётся
    // на месте, но не отвечает.
    if (_saving) return;
    if (!_dirty) {
      Navigator.of(context).pop();
      return;
    }
    final l10n = l10nOfRead(context);
    showConfirmDialog(
      context: context,
      title: l10n.discardChangesTitle,
      message: l10n.discardChangesMessage,
      cancelLabel: l10n.keepEditing,
      confirmLabel: l10n.discardChanges,
      confirmIsDestructive: true,
      onConfirm: () {
        if (mounted) Navigator.of(context).pop();
      },
    );
  }

  Future<void> _openExtras() async {
    final allModificators = context.read<MenuControlBloc>().state.extras;
    final l10n = l10nOfRead(context);
    final productName = _nameEn.text.trim().isNotEmpty
        ? _nameEn.text.trim()
        : (_nameRu.text.trim().isNotEmpty
              ? _nameRu.text.trim()
              : (_nameTm.text.trim().isNotEmpty
                    ? _nameTm.text.trim()
                    : l10n.product));
    final image = _imageUrl != null && !_imageUrl!.startsWith('http')
        ? '${ApiConfig.baseUrl}$_imageUrl'
        : _imageUrl;

    await showDsDrawer<void>(
      context: context,
      builder: (sheetContext) => SizedBox(
        width: 374,
        height: double.infinity,
        child: AddExtraDrawer(
          productName: productName,
          productPrice: _price.text.trim(),
          productImageUrl: image,
          initialSelected: List<Modificator>.from(_extras),
          allModificators: allModificators,
          onSave: (selected) {
            if (!mounted) return;
            setState(() {
              _extras = selected;
              _dirty = true;
            });
          },
          onCancel: () => Navigator.of(sheetContext).pop(),
        ),
      ),
    );
  }

  /// The categories this dish is in, chosen from a panel with a search box.
  ///
  /// Every category as a chip was the old way, and a menu with thirty of them
  /// turned the editor into a wall of grey. Here the chips are the answer, not
  /// the question.
  Future<void> _openCategoryPicker() async {
    _categorySearch.clear();
    // Строки и блок берём здесь, из контекста экрана: панель живёт в своём
    // маршруте над оверлеем, и подписываться на провайдеры оттуда нельзя.
    final l10n = l10nOfRead(context);
    final bloc = context.read<MenuControlBloc>();

    await showDsDrawer<void>(
      context: context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final needle = _categorySearch.text.trim();
          final categories = bloc.state.categories
              .where((c) => c.id != kNewCategoryId)
              .where(
                (c) =>
                    searchHit(needle, [c.name, c.nameRu, c.nameTm, c.nameEn]),
              )
              .toList();

          return DsDrawerSheet(
            title: l10n.categories,
            subtitle: l10n.dishWhereShownHint,
            onClose: () => Navigator.of(sheetContext).pop(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                DsSearchField(
                  controller: _categorySearch,
                  width: double.infinity,
                  hintText: l10n.searchCategoryHint,
                  onChanged: (_) => setSheetState(() {}),
                ),
                const SizedBox(height: AppSpace.s3),
                if (categories.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
                    child: Text(
                      l10n.promoPickerNothing,
                      textAlign: TextAlign.center,
                      style: AppStyle.paraSm.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                for (final category in categories)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s2),
                    child: _categoryPickerRow(category, setSheetState),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _categoryPickerRow(Category category, StateSetter setSheetState) {
    final selected = _categoryIds.contains(category.id);
    // The last one cannot be taken off here: a dish has to live somewhere,
    // and the screen says so rather than silently ignoring the tap.
    final locked = selected && _categoryIds.length == 1;

    return DsRow(
      onTap: locked
          ? null
          : () {
              setState(() {
                selected
                    ? _categoryIds.remove(category.id)
                    : _categoryIds.add(category.id);
                _dirty = true;
              });
              setSheetState(() {});
            },
      children: [
        Icon(
          selected ? Icons.check_box : Icons.check_box_outline_blank,
          size: 20,
          color: selected
              ? AppColors.textBrand
              : (locked ? AppColors.textDisabled : AppColors.textFaint),
        ),
        const SizedBox(width: AppSpace.s3),
        Expanded(
          child: Text(
            category.getNameForLang(LanguageProvider.instance.lang),
            style: AppStyle.labelSm.copyWith(
              color: locked ? AppColors.textTertiary : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  // ----------------------------------------------------------------- layout

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: GlassBackground(
        child: Scaffold(
          // Фон-сияние рисует GlassBackground вокруг экрана.
          backgroundColor: Colors.transparent,
          body: SafeArea(
            // Раскладка макета GlassDishEdit: полоса с возвратом «Меню»,
            // панели блюда, а «Сохранить», «Отмена» и «Убрать из категории»
            // — плитками в правой колонке; возврат — ещё и плиткой внизу.
            child: Column(
              children: [
                _header(l10n),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppLayout.screenPad,
                      0,
                      AppLayout.screenPad,
                      AppLayout.screenPad,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _body(l10n)),
                        const SizedBox(width: AppLayout.screenPad),
                        SizedBox(
                          width: GlassLayout.of(context).actionTileWideWidth,
                          child: _actions(l10n),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Правая колонка: всё, что раньше стояло кнопками в шапке, с теми же
  /// условиями. Пока блюдо сохраняется, ни одна плитка не нажимается.
  Widget _actions(AppLocalizations l10n) {
    final canRemoveFromCategory =
        !widget.isCreating &&
        _categoryIds.length > 1 &&
        _categoryIds.contains(widget.categoryId);

    return GlassActionColumn(
      bottom: GlassSectionAction(
        label: l10n.secGlassBackToMenu,
        icon: Icons.arrow_back,
        onPressed: _saving ? null : _leave,
      ),
      children: [
        // Единственное красное на экране. Без названия сохранять нечего.
        GlassSectionAction(
          label: widget.isCreating ? l10n.addDish : l10n.save,
          icon: Icons.check,
          tone: GlassTileTone.primary,
          onPressed: _hasName && !_saving ? _save : null,
        ),
        GlassSectionAction(
          label: l10n.cancel,
          icon: Icons.close,
          onPressed: _saving ? null : _leave,
        ),
        if (canRemoveFromCategory)
          GlassSectionAction(
            label: l10n.removeFromCategory,
            icon: Icons.delete_outline,
            tone: GlassTileTone.danger,
            onPressed: _saving ? null : _removeFromCategory,
          ),
      ],
    );
  }

  /// Разделы блюда, которые сейчас есть: техкарты нет у филиала без
  /// склада и у того, кому склад не открыт.
  List<_DishSection> get _sections => [
    _DishSection.main,
    _DishSection.price,
    _DishSection.extras,
    // Филиалу без склада техкарта не нужна и писать её не из чего:
    // каталога ингредиентов у него нет.
    if (_stockOn && _stockAccess) _DishSection.techCard,
    _DishSection.where,
  ];

  String _sectionLabel(AppLocalizations l10n, _DishSection section) =>
      switch (section) {
        _DishSection.main => l10n.secGlassDishMain,
        _DishSection.price => l10n.secGlassDishPrice,
        _DishSection.extras => l10n.dishExtrasSection,
        _DishSection.techCard => l10n.dishTechCard,
        _DishSection.where => l10n.dishWhereShown,
      };

  /// Серое число у раздела: цена, сколько добавок, строк техкарты,
  /// категорий.
  String? _sectionCount(_DishSection section) {
    switch (section) {
      case _DishSection.main:
        return null;
      case _DishSection.price:
        final price = double.tryParse(_price.text.trim());
        return price == null ? null : Money.amount(price);
      case _DishSection.extras:
        return _extras.isEmpty ? null : '${_extras.length}';
      case _DishSection.techCard:
        return _recipe.isEmpty ? null : '${_recipe.length}';
      case _DishSection.where:
        return _categoryIds.isEmpty ? null : '${_categoryIds.length}';
    }
  }

  /// Макет GlassDishEdit: слева разделы блюда (выбранный — чёрный), справа
  /// карточка выбранного раздела.
  Widget _body(AppLocalizations l10n) {
    final sections = _sections;
    final selected = sections.contains(_section) ? _section : sections.first;
    final panels = switch (selected) {
      _DishSection.main => [
        _identityPanel(l10n),
        _stationPanel(l10n),
        if (_stockOn && !_stockAccess && _recipeError != null)
          Text(
            _recipeError!,
            style: AppStyle.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.tintInk,
            ),
          ),
      ],
      _DishSection.price => [_pricePanel(l10n), _portionsPanel(l10n)],
      _DishSection.extras => [_extrasPanel(l10n)],
      _DishSection.techCard => [_techCardPanel(l10n)],
      _DishSection.where => [_categoriesPanel(l10n)],
    };

    return GlassMasterDetail(
      masterWidth: GlassLayout.of(context).narrow ? 200 : 244,
      master: ListView(
        padding: EdgeInsets.zero,
        children: [
          for (final section in sections)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: GlassMasterRow(
                label: _sectionLabel(l10n, section),
                selected: section == selected,
                count: _sectionCount(section),
                onTap: () => setState(() => _section = section),
              ),
            ),
        ],
      ),
      detail: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.g7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, panel) in panels.indexed) ...[
              if (i > 0)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpace.g7),
                  child: GlassHair(),
                ),
              panel,
            ],
          ],
        ),
      ),
    );
  }

  Widget _header(AppLocalizations l10n) {
    final name = widget.product?.getNameForLang(LanguageProvider.instance.lang);

    return GlassTopBar(
      title: widget.isCreating ? l10n.newDish : l10n.editDish,
      subtitle: name != null && name.isNotEmpty ? name : null,
      backLabel: l10n.menu,
      // Всегда: исчезни кнопка на время сохранения — заголовок прыгал бы.
      onBack: _leave,
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.screenPad),
      // Пока блюдо уходит на бокс, это видно в полосе: плитка «Сохранить»
      // крутилки не несёт.
      actions: [
        if (_saving)
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
      ],
    );
  }

  Widget _identityPanel(AppLocalizations l10n) {
    final narrow = GlassLayout.of(context).narrow;
    Widget name(String label, TextEditingController box, String hint) =>
        Expanded(
          child: DsField(
            label: label,
            controller: box,
            hintText: hint,
            onChanged: (_) => _touch(),
          ),
        );
    return DishEditPanel(
      title: l10n.dishPhotoAndName,
      // У блюда с фото кнопка меняет снимок, а не добавляет второй —
      // подпись должна говорить то же самое.
      subtitle: _imageUrl == null
          ? l10n.dishPhotoHint
          : l10n.dishPhotoChangeHint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _photoTile(narrow ? 120 : 164),
              const SizedBox(width: AppSpace.g7),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        name(l10n.turkmenName, _nameTm, 'Çorba'),
                        const SizedBox(width: AppSpace.g5),
                        name(l10n.russianName, _nameRu, 'Суп'),
                      ],
                    ),
                    const SizedBox(height: AppSpace.g5),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        name(l10n.turkishName, _nameTr, 'Çorba'),
                        const SizedBox(width: AppSpace.g5),
                        name(l10n.englishName, _nameEn, 'Soup'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.g7),
          // Ingredients, in the language the console is set to. The other two
          // languages keep whatever they had — a cook filling in the Russian
          // list should not blank the Turkmen one.
          DsField(
            label: l10n.dishIngredientsSection,
            controller: _ingredientsForLang(),
            hintText: l10n.ingredientsHint,
            maxLength: 500,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => _touch(),
          ),
        ],
      ),
    );
  }

  /// Плитка фото макета: серый градиент или снимок во всю плитку, в углу
  /// белый кружок — касание открывает выбор снимка.
  Widget _photoTile(double size) {
    final radius = BorderRadius.circular(AppRadius.tile);
    return GestureDetector(
      onTap: _uploading ? null : _pickImage,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: radius,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.photoTop, AppColors.photoBottom],
                  ),
                ),
                // Обрезанным по плитке, как его увидит гость на карточке,
                // а не вписанным целиком в пустой квадрат.
                child: _imageUrl == null || _uploading
                    ? null
                    : CachedNetworkImage(
                        imageUrl: '${ApiConfig.baseUrl}${_imageUrl!}',
                        memCacheWidth: photoDecodeWidth(context, size),
                        fit: BoxFit.cover,
                        placeholder: (_, __) => _photoMissing(),
                        errorWidget: (_, __, ___) => _photoMissing(),
                      ),
              ),
            ),
            if (_uploading)
              const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              Positioned(
                right: 8,
                bottom: 8,
                child: Container(
                  width: AppLayout.touchMin,
                  height: AppLayout.touchMin,
                  decoration: const BoxDecoration(
                    color: AppColors.solid,
                    shape: BoxShape.circle,
                    boxShadow: AppShadow.railItem,
                  ),
                  child: Center(
                    child: GlassGlyph(
                      _imageUrl == null ? GlassIcons.plus : GlassIcons.edit,
                      size: 20,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// A photo this dish does have, which has not arrived. A camera here would
  /// say there is none and invite a second upload over the first.
  Widget _photoMissing() => const Center(child: ZakazetMark());

  Widget _pricePanel(AppLocalizations l10n) {
    return DishEditPanel(
      title: l10n.dishPriceSection,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: DishNumberField(
              label: '${l10n.price}, ${Money.currency}',
              controller: _price,
              hintText: '0.00',
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.deny(RegExp(r'[^0-9.]')),
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}$')),
              ],
              onChanged: (_) => _touch(),
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          Expanded(
            // Сколько минут готовится. Пустое поле — «не замеряли», и это не
            // то же самое, что ноль: на витрине у такого блюда времени нет
            // вообще, а не «~0 мин».
            child: DishNumberField(
              label: '${l10n.prepTimeHint}, ${l10n.minutesShort}',
              controller: _prepMinutes,
              hintText: '15',
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              onChanged: (_) => _touch(),
            ),
          ),
        ],
      ),
    );
  }

  /// What this dish takes off the shelf.
  ///
  /// Required for a new dish, and said here rather than by the box answering
  /// 400: a dish that sells and never deducts makes the shelf drift from the
  /// day it is added, and nobody finds out until a stocktake.
  ///
  /// For a dish that already exists the sheet saves itself — the card has an
  /// owner to hang off. For one being created there is nothing to save
  /// against yet, so the sheet hands the lines back and they ride along with
  /// the dish.
  /// Из чего блюдо сделано, словами и в порядке строк карты.
  ///
  /// Кассир этот состав видит в «Меню», стоит нажать на блюдо, — а тот, кто
  /// блюдо правит, до сих пор видел одно число и открывал панель, чтобы
  /// прочитать то же самое.
  List<String> _compositionNames(String lang) {
    final shelf = {for (final p in _ingredients) p.id: p};
    final names = <String>[];
    for (final line in _recipe) {
      final id = line['productId'];
      if (id is! String) continue;
      final name = shelf[id]?.name(lang) ?? _recipeLines[id]?.name(lang) ?? '';
      if (name.isNotEmpty) names.add(name);
    }
    return names;
  }

  Widget _techCardPanel(AppLocalizations l10n) {
    final empty = _ingredients.isEmpty;
    final count = _recipe.length;
    final composition = _compositionNames(LanguageProvider.instance.lang);

    return DishEditPanel(
      title: l10n.dishTechCard,
      subtitle: empty
          ? l10n.dishTechCardNoShelf
          : count == 0
          ? l10n.dishTechCardEmpty
          : l10n.dishTechCardLines(count),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (composition.isNotEmpty) ...[
            Text(
              composition.join(', '),
              style: AppStyle.label.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink2,
              ),
            ),
            const SizedBox(height: AppSpace.s3),
          ],
          if (_recipeError != null) ...[
            Text(
              _recipeError!,
              style: AppStyle.label.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.tintInk,
              ),
            ),
            const SizedBox(height: AppSpace.s3),
          ],
          GlassRowEditPill(
            label: l10n.dishTechCard,
            onPressed: empty ? null : _editTechCard,
          ),
        ],
      ),
    );
  }

  Future<void> _editTechCard() async {
    // A dish that already exists has an id the card can hang off; one being
    // created does not, and the sheet hands its lines back instead.
    final existing = widget.isCreating || widget.product == null
        ? null
        : MenuIdRegistry.instance.productIds.uuidFor(widget.product!.id);
    final result = await showDsDrawer<Object?>(
      context: context,
      builder: (_) => RecipeSheet(
        api: _stock,
        choices: _ingredients,
        ownerKind: 'DISH',
        ownerId: existing,
        title: _nameRu.text.trim().isEmpty
            ? _nameEn.text.trim()
            : _nameRu.text.trim(),
        startFrom: _recipe,
      ),
    );
    if (!mounted || result == null) return;
    if (result is List) {
      setState(() {
        _recipe = result.cast<Map<String, Object?>>();
        _recipeError = null;
      });
    } else if (result == true) {
      setState(() => _recipeError = null);
    }
  }

  /// Where this dish is made, and so where its ticket prints. One choice, and
  /// it has to be made: a dish with no station is one the kitchen never sees.
  Widget _stationPanel(AppLocalizations l10n) {
    final stations = context.watch<MenuControlBloc>().state.stations;

    return DishEditPanel(
      title: l10n.kitchenStation,
      subtitle: stations.isEmpty
          ? l10n.noStationsConfigured
          : l10n.kitchenStationHint,
      child: stations.isEmpty
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_stationError != null) ...[
                  Text(
                    _stationError!,
                    style: AppStyle.label.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.tintInk,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s2),
                ],
                Wrap(
                  spacing: AppSpace.s2,
                  runSpacing: AppSpace.s2,
                  children: [
                    for (final station in stations)
                      DsTagChip(
                        label: station.name,
                        // A station that is switched off keeps its dishes but
                        // prints nothing, so say so rather than looking identical.
                        caption: station.isActive ? null : l10n.printerDisabled,
                        selected: _stationId == station.id,
                        onTap: () => setState(() {
                          _stationId = station.id;
                          // The main station is never also an extra one.
                          _extraStationIds?.remove(station.id);
                          _stationError = null;
                          _dirty = true;
                        }),
                      ),
                  ],
                ),
                if (_extraStationIds != null && stations.length > 1) ...[
                  const SizedBox(height: AppSpace.s4),
                  Text(
                    l10n.alsoPrintsAt,
                    style: AppStyle.body.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s1),
                  Text(
                    l10n.alsoPrintsAtHint,
                    style: AppStyle.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink2,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s2),
                  Wrap(
                    spacing: AppSpace.s2,
                    runSpacing: AppSpace.s2,
                    children: [
                      for (final station in stations)
                        if (station.id != null && station.id != _stationId)
                          DsTagChip(
                            label: station.name,
                            caption: station.isActive
                                ? null
                                : l10n.printerDisabled,
                            selected: _extraStationIds!.contains(station.id),
                            onTap: () => setState(() {
                              if (!_extraStationIds!.remove(station.id)) {
                                _extraStationIds!.add(station.id!);
                              }
                              _dirty = true;
                            }),
                          ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }

  Widget _categoriesPanel(AppLocalizations l10n) {
    final lang = LanguageProvider.instance.lang;
    final all = context.watch<MenuControlBloc>().state.categories;
    final chosen = all
        .where((c) => c.id != kNewCategoryId && _categoryIds.contains(c.id))
        .toList();

    return DishEditPanel(
      title: l10n.dishWhereShown,
      subtitle: l10n.dishWhereShownHint,
      child: Wrap(
        spacing: AppSpace.s2,
        runSpacing: AppSpace.s2,
        children: [
          for (final category in chosen)
            DsTagChip(
              label: category.getNameForLang(lang),
              selected: true,
              showCheck: false,
              // The last category keeps no ×: a dish is always somewhere.
              onRemove: widget.isCreating || _categoryIds.length <= 1
                  ? null
                  : () => setState(() {
                      _categoryIds.remove(category.id);
                      _dirty = true;
                    }),
            ),
          // A new dish lands in the category it was added from; the rest are
          // picked once it exists, which is also when the server takes them.
          if (!widget.isCreating)
            GlassRowEditPill(
              label: l10n.addAction,
              icon: Icons.add,
              onPressed: _openCategoryPicker,
            ),
        ],
      ),
    );
  }

  /// The sizes this dish is sold in, one card each: a name and what the size
  /// adds to the dish's price.
  ///
  /// A delta, not a price of its own — so putting the dish up by two puts
  /// every size up by two, which is what a cafe means when it raises a price.
  /// Leave the list empty and the dish is sold one way, exactly as before.
  Widget _portionsPanel(AppLocalizations l10n) {
    return DishEditPanel(
      title: l10n.dishPortionsSection,
      subtitle: l10n.dishPortionsHint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _variants.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s3),
              child: _portionCard(l10n, i),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: GlassRowEditPill(
              label: l10n.addPortion,
              icon: Icons.add,
              onPressed: () => setState(() {
                _variants.add(_VariantDraft());
                _dirty = true;
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _portionCard(AppLocalizations l10n, int i) {
    final draft = _variants[i];
    return Container(
      padding: const EdgeInsets.all(AppSpace.s3),
      // Порция обведена волоском, а не залита серым: серое поле набора на
      // серой плашке не читалось бы.
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.hair),
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${l10n.portionLabel} ${i + 1}',
                  style: AppStyle.label.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink2,
                  ),
                ),
              ),
              // Зона нажатия 44 px, сам крестик — обычный значок строки.
              GlassIconButton(
                key: ValueKey('portion_delete_$i'),
                icon: Icons.close,
                size: AppLayout.touchMin,
                iconSize: 18,
                level: GlassLevel.strong,
                blur: false,
                tooltip: l10n.delete,
                onPressed: () => setState(() {
                  _variants.removeAt(i).dispose();
                  _dirty = true;
                }),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          Row(
            children: [
              Expanded(
                child: DsField(
                  label: 'TM',
                  controller: draft.nameTm,
                  hintText: l10n.portionNameHint,
                  maxLength: 120,
                  onChanged: (_) => _touch(),
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: DsField(
                  label: 'RU',
                  controller: draft.nameRu,
                  hintText: l10n.portionNameHint,
                  maxLength: 120,
                  onChanged: (_) => _touch(),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          Row(
            children: [
              Expanded(
                child: DsField(
                  label: 'EN',
                  controller: draft.nameEn,
                  hintText: l10n.portionNameHint,
                  maxLength: 120,
                  onChanged: (_) => _touch(),
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: DishNumberField(
                  label: '${l10n.portionDeltaHint}, ${Money.currency}',
                  controller: draft.priceDelta,
                  hintText: '0.00',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  onChanged: (_) => _touch(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _extrasPanel(AppLocalizations l10n) {
    final lang = LanguageProvider.instance.lang;
    return DishEditPanel(
      title: l10n.dishExtrasSection,
      child: Wrap(
        spacing: AppSpace.s2,
        runSpacing: AppSpace.s2,
        children: [
          for (final mod in _extras)
            DsTagChip(
              label: mod.getNameForLang(lang),
              caption: Money.format(mod.price),
              onRemove: () => setState(() {
                _extras.remove(mod);
                _dirty = true;
              }),
            ),
          GlassRowEditPill(
            label: l10n.addAction,
            icon: Icons.add,
            onPressed: _openExtras,
          ),
        ],
      ),
    );
  }
}

/// Разделы правки блюда — список слева на макете GlassDishEdit.
enum _DishSection { main, price, extras, techCard, where }

/// Часть раздела: заголовок, серая подпись рядом и содержимое под ними. Без
/// своей карточки — стекло даёт карточка раздела.
class DishEditPanel extends StatelessWidget {
  const DishEditPanel({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: AppSpace.g5,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              title,
              style: AppStyle.sum.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty)
              Text(
                subtitle!,
                style: AppStyle.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink2,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.g6),
        child,
      ],
    );
  }
}

/// Серое поле набора числа — цена, минуты, надбавка порции: подпись сверху,
/// значение 16/700 в мягкой коробке 56 px без рамки; то, в которое пишут,
/// обведено чёрным. Тот же вид, что у полей набора в «Настройках» и
/// «Приходе».
class DishNumberField extends StatelessWidget {
  const DishNumberField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder edge(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.inner),
      borderSide: BorderSide(color: color, width: width),
    );
    final idle = edge(Colors.transparent, 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppStyle.label.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.ink2,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 56,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            onChanged: onChanged,
            cursorColor: AppColors.brand,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: AppStyle.body.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink3,
              ),
              filled: true,
              fillColor: AppColors.soft,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 17,
              ),
              border: idle,
              enabledBorder: idle,
              disabledBorder: idle,
              focusedBorder: edge(AppColors.selected, 2),
            ),
          ),
        ),
      ],
    );
  }
}

/// One row of the portions editor while it is being typed into.
///
/// A portion is not saved until it has a name, so a half-filled row is a
/// pair of controllers rather than a [DishVariant] with an empty name.
class _VariantDraft {
  _VariantDraft({
    String nameEn = '',
    String? nameRu,
    String? nameTm,
    double? priceDelta,
  }) : nameEn = TextEditingController(text: nameEn),
       nameRu = TextEditingController(text: nameRu ?? ''),
       nameTm = TextEditingController(text: nameTm ?? ''),
       priceDelta = TextEditingController(
         text: priceDelta == null || priceDelta == 0
             ? ''
             : priceDelta.toStringAsFixed(2),
       );

  final TextEditingController nameEn;
  final TextEditingController nameRu;
  final TextEditingController nameTm;
  final TextEditingController priceDelta;

  void dispose() {
    nameEn.dispose();
    nameRu.dispose();
    nameTm.dispose();
    priceDelta.dispose();
  }
}
