import 'package:flutter/material.dart';

import '../../../utils/tokens.dart';
import '../../../widgets/glass_section_scaffold.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/models.dart';
import '../../../providers/language_provider.dart';
import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../utils/menu_id_registry.dart';
import '../../../utils/money.dart';
import '../../../services/stock_api_service.dart';
import '../../../models/stock_catalog.dart';
import '../../../widgets/ds/ds.dart';
import '../../stock/catalog_sheet.dart';

class ModificatorRow extends StatefulWidget {
  final Modificator? modificator;
  final bool isCreating;
  final VoidCallback? onSaved;
  final VoidCallback? onCancel;
  final VoidCallback? onDelete;

  /// В скольких блюдах стоит дополнение. Null — не считали.
  final int? dishCount;

  /// Правка открылась или закрылась — вкладка по этому знает, что смена
  /// отбора слева унесла бы несохранённое.
  final ValueChanged<bool>? onEditingChanged;

  const ModificatorRow({
    super.key,
    this.modificator,
    this.isCreating = false,
    this.onSaved,
    this.onCancel,
    this.onDelete,
    this.dishCount,
    this.onEditingChanged,
  });

  @override
  State<ModificatorRow> createState() => ModificatorRowState();
}

class ModificatorRowState extends State<ModificatorRow>
    with AutomaticKeepAliveClientMixin {
  // Читается ещё до своего initState: примесь спрашивает wantKeepAlive.
  late bool _isEditing = widget.isCreating;

  /// Открытая правка переживает прокрутку списка: строку, ушедшую за край,
  /// список иначе разобрал бы вместе с набранным.
  @override
  bool get wantKeepAlive => _isEditing;

  bool get isEditing => _isEditing;
  bool _reportedEditing = false;

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    updateKeepAlive();
    if (_isEditing != _reportedEditing && !widget.isCreating) {
      _reportedEditing = _isEditing;
      widget.onEditingChanged?.call(_isEditing);
    }
  }

  bool _isSaving = false;
  late TextEditingController _nameTmController;
  late TextEditingController _nameRuController;
  late TextEditingController _nameEnController;
  late TextEditingController _priceController;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.isCreating;
    _nameTmController = TextEditingController(
      text: widget.modificator?.nameTm ?? '',
    );
    _nameRuController = TextEditingController(
      text: widget.modificator?.nameRu ?? '',
    );
    _nameEnController = TextEditingController(
      text: widget.modificator?.nameEn ?? '',
    );
    _priceController = TextEditingController(
      text: widget.modificator?.price.toStringAsFixed(2) ?? '',
    );
  }

  @override
  void dispose() {
    _nameTmController.dispose();
    _nameRuController.dispose();
    _nameEnController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;

    final nameTm = _nameTmController.text.trim();
    final nameRu = _nameRuController.text.trim();
    final nameEn = _nameEnController.text.trim();
    final price = double.tryParse(_priceController.text) ?? 0.0;

    if (nameTm.isEmpty && nameRu.isEmpty && nameEn.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).pleaseEnterName)),
      );
      return;
    }

    if (widget.isCreating) {
      setState(() => _isSaving = true);
      final bloc = context.read<MenuControlBloc>();
      bloc.add(
        MenuControlCreateExtra(
          nameTm: nameTm,
          nameRu: nameRu,
          nameEn: nameEn,
          priceDelta: price,
        ),
      );

      await bloc.stream.firstWhere((state) => !state.isCreating);
      if (!mounted) return;
      setState(() => _isSaving = false);

      if (bloc.state.error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(bloc.state.error!)));
        return;
      }

      widget.onSaved?.call();
      return;
    }

    final modificator = widget.modificator;
    if (modificator == null) return;

    setState(() => _isSaving = true);
    final bloc = context.read<MenuControlBloc>();
    bloc.add(
      MenuControlUpdateExtra(
        extraId: modificator.id,
        nameTm: nameTm,
        nameRu: nameRu,
        nameEn: nameEn,
        priceDelta: price,
        isActive: modificator.isActive,
      ),
    );

    await bloc.stream.firstWhere((state) => !state.isUpdating);
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (bloc.state.error == null) {
        _isEditing = false;
      }
    });

    if (bloc.state.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(bloc.state.error!)));
      return;
    }

    widget.onSaved?.call();
  }

  void _handleCancel() {
    if (widget.isCreating) {
      widget.onCancel?.call();
    } else {
      setState(() {
        _isEditing = false;
        _nameTmController.text = widget.modificator?.nameTm ?? '';
        _nameRuController.text = widget.modificator?.nameRu ?? '';
        _nameEnController.text = widget.modificator?.nameEn ?? '';
        _priceController.text =
            widget.modificator?.price.toStringAsFixed(2) ?? '';
      });
    }
  }

  void _handleDelete() {
    if (widget.modificator == null) return;

    showConfirmDialog(
      context: context,
      title: l10nOfRead(context).deleteModificator,
      message: l10nOfRead(context).deleteModificatorConfirm(
        widget.modificator!.getNameForLang(LanguageProvider.instance.lang),
      ),
      cancelLabel: l10nOfRead(context).cancel,
      confirmLabel: l10nOfRead(context).delete,
      confirmIsDestructive: true,
      onConfirm: () => widget.onDelete?.call(),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final lang = LanguageProvider.instance.lang;
    return Container(
      constraints: const BoxConstraints(minHeight: 66),
      padding: EdgeInsets.symmetric(
        horizontal: 6,
        vertical: _isEditing ? 12 : 8,
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.hair, width: 1)),
      ),
      child: _isEditing
          ? _buildExpandedForm(context)
          : _buildCollapsedRow(context, lang),
    );
  }

  /// Строка макета GlassMenu: название и серая вторая строка, цена,
  /// таблетка «Изменить»; техкарта и удаление — под «⋯».
  Widget _buildCollapsedRow(BuildContext context, String lang) {
    final l10n = l10nOf(context);
    final extra = widget.modificator!;
    final dishes = widget.dishCount;
    return Row(
      children: [
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                extra.getNameForLang(lang),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppStyle.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              if (dishes != null && dishes > 0)
                Text(
                  l10n.secGlassMenuInDishes(dishes),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink2,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          Money.format(extra.price),
          maxLines: 1,
          softWrap: false,
          style: AppStyle.sum.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(width: 12),
        GlassRowEditPill(
          label: l10n.edit,
          onPressed: () => setState(() => _isEditing = true),
        ),
        const SizedBox(width: 6),
        // Доп — такая же еда, как блюдо: двойной сыр уходит с полки и стоит
        // денег. Техкарту ему заводили только в кабинете, а зовут за неё
        // кассу (Расул, 16 дек 2026).
        GlassRowMore(
          tooltip: l10n.glassMore,
          items: [
            (l10n.catalogTechCard, _openTechCard, false),
            (l10n.delete, _handleDelete, true),
          ],
        ),
      ],
    );
  }

  /// Техкарта допа: что уходит с полки на одну порцию.
  ///
  /// Позиции склада тянутся здесь, а не держатся заранее: карту допа
  /// открывают редко, а список на полторы сотни строк в каждой строке меню
  /// висел бы впустую.
  Future<void> _openTechCard() async {
    final api = StockApiService();
    final id = MenuIdRegistry.instance.extraIds.uuidFor(widget.modificator!.id);
    if (id == null) return;
    List<CatalogProduct> choices = const [];
    try {
      choices = await api.catalogProducts();
    } catch (_) {
      // Склада нет или он молчит — карту всё равно показываем: строки в ней
      // назовутся по имени из самой карты.
    }
    if (!mounted) return;
    await showDsDrawer<Object?>(
      context: context,
      builder: (_) => RecipeSheet(
        api: api,
        choices: choices,
        ownerKind: 'EXTRA',
        ownerId: id,
        title: widget.modificator!.getNameForLang(
          LanguageProvider.instance.lang,
        ),
      ),
    );
  }

  Widget _buildExpandedForm(BuildContext context) {
    final l10n = l10nOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DsField(
                label: l10n.turkmenName,
                controller: _nameTmController,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DsField(
                label: l10n.russianName,
                controller: _nameRuController,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DsField(
                label: l10n.englishName,
                controller: _nameEnController,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SizedBox(
              width: 160,
              child: DsField(
                label: '${l10n.price}, ${Money.currency}',
                controller: _priceController,
                hintText: '0.00',
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.deny(RegExp(r'[^0-9.]')),
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}$')),
                ],
              ),
            ),
            const Spacer(),
            GlassPill(
              label: l10n.cancel,
              tone: GlassPillTone.strong,
              height: AppLayout.control,
              blur: false,
              onPressed: _handleCancel,
            ),
            const SizedBox(width: 8),
            // Чёрная, не красная: красным на экране остаётся одна плитка справа.
            GlassPill(
              label: widget.isCreating ? l10n.addExtra : l10n.save,
              tone: GlassPillTone.selected,
              height: AppLayout.control,
              blur: false,
              onPressed: _isSaving ? null : _handleSave,
            ),
          ],
        ),
      ],
    );
  }
}
