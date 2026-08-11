import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/models.dart';
import '../../../providers/language_provider.dart';
import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../widgets/buttons.dart';
import '../../../widgets/confirm_dialog.dart';

class ModificatorRow extends StatefulWidget {
  final Modificator? modificator;
  final bool isCreating;
  final VoidCallback? onSaved;
  final VoidCallback? onCancel;
  final VoidCallback? onDelete;

  const ModificatorRow({
    super.key,
    this.modificator,
    this.isCreating = false,
    this.onSaved,
    this.onCancel,
    this.onDelete,
  });

  @override
  State<ModificatorRow> createState() => ModificatorRowState();
}

class ModificatorRowState extends State<ModificatorRow> {
  bool _isEditing = false;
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
    final lang = LanguageProvider.instance.lang;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.borderDefault, width: 1),
        ),
      ),
      child: _isEditing
          ? _buildExpandedForm(context)
          : _buildCollapsedRow(context, lang),
    );
  }

  Widget _buildCollapsedRow(BuildContext context, String lang) {
    return Row(
      children: [
        Container(width: 1, height: 24, color: AppColors.borderDefault),
        SizedBox(width: 16),
        Text(
          widget.modificator != null
              ? widget.modificator!.getNameForLang(lang)
              : '',
          style: AppStyle.h5Medium,
        ),
        SizedBox(width: 16),
        Container(width: 1, height: 24, color: AppColors.borderDefault),
        SizedBox(width: 16),
        Text(
          '${widget.modificator!.price.toStringAsFixed(2)} TMT',
          style: AppStyle.h5Medium,
        ),
        SizedBox(width: 16),
        Container(width: 1, height: 24, color: AppColors.borderDefault),
        Spacer(),
        BistroButton(
          onPressed: () => setState(() => _isEditing = true),
          text: l10nOf(context).edit,
          style: AppStyle.b1Semibold,
          color: AppColors.backgroundDefault,
          boxShadow: [],
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        ),
        const SizedBox(width: 12),
        BistroButton(
          onPressed: _handleDelete,
          text: l10nOf(context).delete,

          style: AppStyle.b1Semibold.copyWith(color: AppColors.textError),
          color: AppColors.backgroundErrorSoft,
          boxShadow: [],
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        ),
      ],
    );
  }

  Widget _buildExpandedForm(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameTmController,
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
                        borderSide: BorderSide(color: AppColors.borderSubtle),
                      ),
                    ),
                    style: AppStyle.b2Medium,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _nameRuController,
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
                        borderSide: BorderSide(color: AppColors.borderSubtle),
                      ),
                    ),
                    style: AppStyle.b2Medium,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _nameEnController,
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
                        borderSide: BorderSide(color: AppColors.borderSubtle),
                      ),
                    ),
                    style: AppStyle.b2Medium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                SizedBox(
                  width: 160,
                  child: TextField(
                    controller: _priceController,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'[^0-9.]')),
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}$'),
                      ),
                    ],
                    keyboardType: TextInputType.number,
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
                        borderSide: BorderSide(color: AppColors.borderSubtle),
                      ),
                      suffixIcon: Padding(
                        padding: const EdgeInsets.only(right: 12, top: 10),
                        child: Text(
                          '.man',
                          style: AppStyle.b2Medium.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                    ),
                    style: AppStyle.b2Medium,
                  ),
                ),

                Spacer(),
                BistroButton.primary(
                  onPressed: _isSaving ? () {} : () => _handleSave(),
                  text: widget.isCreating
                      ? l10nOf(context).addExtra
                      : l10nOf(context).save,
                  style: AppStyle.b1Semibold,
                  boxShadow: [],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                ),
                const SizedBox(width: 10),
                BistroButton(
                  onPressed: _handleCancel,
                  text: l10nOf(context).cancel,
                  style: AppStyle.b1Semibold,
                  color: AppColors.backgroundDefault,
                  boxShadow: [],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
