import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';

import '../../../blocs/menu_control/menu_control.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/models.dart';
import '../../../providers/language_provider.dart';
import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../widgets/buttons.dart';
import '../../../utils/money.dart';
import '../../../widgets/dish_photo_placeholder.dart';
import '../../../utils/photo_decode.dart';
import '../../../models/stock_catalog.dart';
import '../../../services/stock_api_service.dart';
import '../../../services/settings_api_service.dart';
import '../../stock/catalog_sheet.dart';
import '../../../widgets/ds/ds.dart';

class AddExtraDrawer extends StatefulWidget {
  final String productName;
  final String productPrice;
  final String? productImageUrl;
  final List<Modificator> initialSelected;
  final List<Modificator> allModificators;
  final void Function(List<Modificator> selected) onSave;
  final VoidCallback onCancel;

  /// Склад и настройки филиала — для техкарты дополнения; подменяются в
  /// тестах, как и у карточки блюда.
  final StockApiService? stock;
  final SettingsApiService? settings;

  const AddExtraDrawer({
    required this.productName,
    required this.productPrice,
    this.productImageUrl,
    required this.initialSelected,
    required this.allModificators,
    required this.onSave,
    required this.onCancel,
    this.stock,
    this.settings,
  });

  @override
  State<AddExtraDrawer> createState() => AddExtraDrawerState();
}

class AddExtraDrawerState extends State<AddExtraDrawer> {
  late Set<int> _selectedIds;
  late List<Modificator> _allModificators;
  late TextEditingController _newNameTmController;
  late TextEditingController _newNameRuController;
  late TextEditingController _newNameEnController;
  late TextEditingController _newPriceController;
  bool _isCreatingExtra = false;
  bool _showNewExtraForm = false;

  /// Техкарта нового дополнения: что одна порция снимает с полки.
  ///
  /// Шот сиропа, кусок сыра, вторая котлета — за каждым стоят продукты, и
  /// проданное без карты не списывается никогда. Правило то же и там же, что
  /// у блюда: обязательна, где филиал ведёт склад (Расул, 21 дек 2026).
  late final StockApiService _stock = widget.stock ?? StockApiService();
  late final SettingsApiService _settings =
      widget.settings ?? SettingsApiService();
  List<Map<String, Object?>> _recipe = const [];
  List<CatalogProduct> _ingredients = const [];
  bool _stockOn = false;
  String? _recipeError;

  Future<void> _loadStock() async {
    try {
      final settings = await _settings.fetch();
      if (!mounted) return;
      setState(() => _stockOn = settings.stockEnabled);
    } catch (_) {
      // Не ответил — остаёмся при «склада нет»: решение тогда за коробкой.
    }
    try {
      final catalog = await _stock.catalogProducts();
      if (!mounted) return;
      setState(() => _ingredients = catalog.where((p) => p.isActive).toList());
    } catch (_) {
      // Полка пуста — панель так и скажет.
    }
  }

  Future<void> _editRecipe() async {
    final result = await showDsDrawer<Object?>(
      context: context,
      builder: (_) => RecipeSheet(
        api: _stock,
        choices: _ingredients,
        ownerKind: 'EXTRA',
        title: _newNameRuController.text.trim().isEmpty
            ? _newNameEnController.text.trim()
            : _newNameRuController.text.trim(),
        startFrom: _recipe,
      ),
    );
    if (!mounted || result == null) return;
    if (result is List) {
      setState(() {
        _recipe = result.cast<Map<String, Object?>>();
        _recipeError = null;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.initialSelected.map((e) => e.id).toSet();
    _allModificators = List<Modificator>.from(widget.allModificators);
    _newNameTmController = TextEditingController();
    _newNameRuController = TextEditingController();
    _newNameEnController = TextEditingController();
    _newPriceController = TextEditingController();
    _loadStock();
  }

  @override
  void dispose() {
    _newNameTmController.dispose();
    _newNameRuController.dispose();
    _newNameEnController.dispose();
    _newPriceController.dispose();
    super.dispose();
  }

  /// Creates the extra and ticks it, so the dish being edited gets it without
  /// a trip to the extras tab and back.
  Future<void> _submitNewExtra() async {
    if (_isCreatingExtra) return;

    final nameTm = _newNameTmController.text.trim();
    final nameRu = _newNameRuController.text.trim();
    final nameEn = _newNameEnController.text.trim();
    final price = double.tryParse(_newPriceController.text) ?? 0.0;
    if (nameTm.isEmpty && nameRu.isEmpty && nameEn.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).pleaseEnterName)),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final bloc = context.read<MenuControlBloc>();
    // Whatever is not in this set once the list comes back is what was just
    // created. The server mints the id, and that is the id every other screen
    // addresses the extra by — so it is read back rather than guessed at.
    final before = _allModificators.map((m) => m.id).toSet();

    // Там, где филиал ведёт склад, коробка дополнение без карты не заведёт —
    // и правильно делает. Сказать об этом здесь лучше, чем дать нажать и
    // показать отказ сервера.
    if (_stockOn && _recipe.isEmpty) {
      setState(() => _recipeError = l10nOfRead(context).extraNeedsTechCard);
      return;
    }

    setState(() => _isCreatingExtra = true);
    bloc.add(
      MenuControlCreateExtra(
        nameTm: nameTm,
        nameRu: nameRu,
        nameEn: nameEn,
        priceDelta: price,
        recipe: _recipe,
      ),
    );
    await bloc.stream.firstWhere((state) => !state.isCreating);
    if (!mounted) return;

    if (bloc.state.error != null) {
      setState(() => _isCreatingExtra = false);
      messenger.showSnackBar(SnackBar(content: Text(bloc.state.error!)));
      return;
    }

    final extras = bloc.state.extras;
    final created = extras
        .where((m) => !before.contains(m.id))
        .map((m) => m.id)
        .toSet();
    setState(() {
      _allModificators = List<Modificator>.from(extras);
      _selectedIds.addAll(created);
      _isCreatingExtra = false;
      _showNewExtraForm = false;
      _newNameTmController.clear();
      _newNameRuController.clear();
      _newNameEnController.clear();
      _newPriceController.clear();
      _recipe = const [];
      _recipeError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.instance.lang;
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 420,
        height: MediaQuery.of(context).size.height,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(24),
            bottomRight: Radius.circular(24),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(4, 0),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header: title + X
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 40,
                      padding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      alignment: Alignment.centerLeft,

                      decoration: BoxDecoration(
                        color: AppColors.backgroundDefault,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Text(
                        l10nOf(context).addingExtra,
                        style: AppStyle.b1Semibold,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  GestureDetector(
                    onTap: widget.onCancel,
                    child: Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        color: AppColors.backgroundDefault,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      alignment: Alignment.center,
                      child: SvgPicture.asset(
                        'assets/icons/X.svg',
                        width: 20,
                        height: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Product info: image, name, price
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              width: 51,
                              height: 51,
                              color: AppColors.backgroundDefault,
                              child: widget.productImageUrl != null
                                  ? CachedNetworkImage(
                                      imageUrl: widget.productImageUrl!,
                                      memCacheWidth: photoDecodeWidth(
                                        context,
                                        51,
                                      ),
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) =>
                                          const Center(child: ZakazetMark()),
                                      errorWidget: (_, __, ___) =>
                                          const Center(child: ZakazetMark()),
                                    )
                                  : const Center(child: ZakazetMark()),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.productName,
                                  style: AppStyle.b2Semibold,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${Money.amountOf(widget.productPrice)} ${Money.currency}',
                                  style: AppStyle.b1Semibold.copyWith(
                                    color: AppColors.textBrand,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 1,
                      width: double.infinity,
                      color: AppColors.backgroundDefault,
                    ),
                    // Add new extra button; when pressed show form
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      child: _showNewExtraForm
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: _newNameTmController,
                                  decoration: InputDecoration(
                                    hintText: l10nOf(context).turkmenName,
                                    hintStyle: AppStyle.b2Medium.copyWith(
                                      color: AppColors.textDisabled,
                                    ),
                                    fillColor: AppColors.backgroundSecondary,
                                    filled: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide(
                                        color: AppColors.borderSubtle,
                                      ),
                                    ),
                                  ),
                                  style: AppStyle.b2Medium,
                                ),
                                const SizedBox(height: 8),

                                TextField(
                                  controller: _newNameRuController,
                                  decoration: InputDecoration(
                                    hintText: l10nOf(context).russianName,
                                    hintStyle: AppStyle.b2Medium.copyWith(
                                      color: AppColors.textDisabled,
                                    ),
                                    fillColor: AppColors.backgroundSecondary,
                                    filled: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide(
                                        color: AppColors.borderSubtle,
                                      ),
                                    ),
                                  ),
                                  style: AppStyle.b2Medium,
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _newNameEnController,
                                  decoration: InputDecoration(
                                    hintText: l10nOf(context).englishName,
                                    hintStyle: AppStyle.b2Medium.copyWith(
                                      color: AppColors.textDisabled,
                                    ),
                                    fillColor: AppColors.backgroundSecondary,
                                    filled: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide(
                                        color: AppColors.borderSubtle,
                                      ),
                                    ),
                                  ),
                                  style: AppStyle.b2Medium,
                                ),
                                const SizedBox(height: 16),
                                TextField(
                                  controller: _newPriceController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.deny(
                                      RegExp(r'[^0-9.]'),
                                    ),
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'^\d*\.?\d{0,2}$'),
                                    ),
                                  ],
                                  decoration: InputDecoration(
                                    hintText: '0.00',
                                    hintStyle: AppStyle.b2Medium.copyWith(
                                      color: AppColors.textDisabled,
                                    ),
                                    fillColor: AppColors.backgroundSecondary,
                                    filled: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide(
                                        color: AppColors.borderSubtle,
                                      ),
                                    ),
                                    suffixIcon: Padding(
                                      padding: const EdgeInsets.only(
                                        right: 12,
                                        top: 10,
                                      ),
                                      child: Text(
                                        Money.currency,
                                        style: AppStyle.b2Medium,
                                      ),
                                    ),
                                  ),
                                  style: AppStyle.b2Medium,
                                ),
                                // Техкарта — там, где филиал ведёт склад:
                                // дополнение списывает так же, как блюдо.
                                if (_stockOn) ...[
                                  const SizedBox(height: 16),
                                  AppButton(
                                    onPressed: _ingredients.isEmpty
                                        ? () {}
                                        : _editRecipe,
                                    text: _recipe.isEmpty
                                        ? l10nOf(context).dishTechCard
                                        : l10nOf(
                                            context,
                                          ).dishTechCardLines(_recipe.length),
                                    color: AppColors.backgroundSecondary,
                                    style: AppStyle.b2Medium,
                                    boxShadow: const [],
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                  ),
                                  if (_recipeError != null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      _recipeError!,
                                      style: AppStyle.b3Regular.copyWith(
                                        color: AppColors.textError,
                                      ),
                                    ),
                                  ],
                                ],
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: AppButton(
                                        onPressed: _isCreatingExtra
                                            ? () {}
                                            : () {
                                                _newNameTmController.clear();
                                                _newNameRuController.clear();
                                                _newNameEnController.clear();
                                                _newPriceController.clear();
                                                setState(() {
                                                  _showNewExtraForm = false;
                                                });
                                              },
                                        text: l10nOf(context).cancel,
                                        color: AppColors.backgroundDefault,
                                        style: AppStyle.b2Medium,
                                        boxShadow: [],
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: AppButton.primary(
                                        onPressed: _isCreatingExtra
                                            ? () {}
                                            : _submitNewExtra,
                                        text: l10nOf(context).addExtra,
                                        style: AppStyle.b2Medium,
                                        boxShadow: [],
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            )
                          : GestureDetector(
                              onTap: () =>
                                  setState(() => _showNewExtraForm = true),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SvgPicture.asset(
                                    'assets/icons/PlusCircle.svg',
                                    width: 20,
                                    height: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    l10nOf(context).addNewExtra,
                                    style: AppStyle.b2Medium,
                                  ),
                                ],
                              ),
                            ),
                    ),
                    Container(
                      height: 1,
                      width: double.infinity,
                      color: AppColors.backgroundDefault,
                    ),
                    // List of extras with checkboxes
                    ...List.generate(_allModificators.length, (index) {
                      final mod = _allModificators[index];
                      final isSelected = _selectedIds.contains(mod.id);
                      return InkWell(
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              _selectedIds.remove(mod.id);
                            } else {
                              _selectedIds.add(mod.id);
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 16,
                            horizontal: 20,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: AppColors.borderDefault,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  mod.getNameForLang(lang),
                                  style: AppStyle.b2Medium,
                                ),
                              ),
                              Text(
                                Money.addition(mod.price),
                                style: AppStyle.b2Medium.copyWith(
                                  color: AppColors.textTertiary,
                                ),
                              ),
                              const SizedBox(width: 14),
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: Transform.scale(
                                  scale: 1.2,
                                  child: Checkbox(
                                    value: isSelected,
                                    onChanged: (v) {
                                      setState(() {
                                        if (v == true) {
                                          _selectedIds.add(mod.id);
                                        } else {
                                          _selectedIds.remove(mod.id);
                                        }
                                      });
                                    },

                                    activeColor: AppColors.textSuccess,
                                    side: BorderSide(
                                      color: AppColors.borderDefault,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      side: BorderSide(
                                        color: AppColors.borderDefault,
                                      ),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            // Footer: Cancel, Save Changes
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: AppButton(
                      height: 40,
                      onPressed: widget.onCancel,
                      text: l10nOf(context).cancel,
                      color: AppColors.backgroundDefault,
                      style: AppStyle.b1Semibold,
                      boxShadow: [],
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton.primary(
                      height: 40,

                      onPressed: () {
                        final selected = _allModificators
                            .where((m) => _selectedIds.contains(m.id))
                            .toList();
                        widget.onSave(selected);
                        widget.onCancel();
                      },
                      text: l10nOf(context).saveChanges,
                      style: AppStyle.b1Semibold,
                      boxShadow: [],
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
