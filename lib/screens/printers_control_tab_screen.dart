import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../services/api_service.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../widgets/buttons.dart';
import '../widgets/confirm_dialog.dart';

class PrintersControlTabScreen extends StatefulWidget {
  const PrintersControlTabScreen({super.key});

  @override
  State<PrintersControlTabScreen> createState() =>
      _PrintersControlTabScreenState();
}

class _PrintersControlTabScreenState extends State<PrintersControlTabScreen> {
  List<Printer> _printers = [];
  bool _isLoading = true;
  bool _isCreatingNew = false;

  @override
  void initState() {
    super.initState();
    _loadPrinters();
  }

  Future<void> _loadPrinters() async {
    setState(() => _isLoading = true);
    try {
      final list = await ApiService().getPrinters();
      if (mounted) {
        setState(() {
          _printers = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10nOf(context).errorLoadingPrinters(e.toString()))));
      }
    }
  }

  void _addNew() {
    setState(() => _isCreatingNew = true);
  }

  void _cancelCreate() {
    setState(() => _isCreatingNew = false);
  }

  void _onSaved() {
    _loadPrinters();
    setState(() => _isCreatingNew = false);
  }

  void _onDelete(int id) async {
    try {
      await ApiService().deletePrinter(id);
      _loadPrinters();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10nOf(context).errorDeletingPrinter(e.toString()))));
      }
    }
  }

  Future<void> _onDeleteAll() async {
    if (_printers.isEmpty) return;
    final confirmed = await showConfirmDialog(
      context: context,
      title: l10nOfRead(context).deletePrinter,
      message: l10nOfRead(context).deleteAllPrintersConfirm(_printers.length),
      cancelLabel: l10nOfRead(context).cancel,
      confirmLabel: l10nOfRead(context).delete,
      confirmIsDestructive: true,
    );
    if (confirmed != true || !mounted) return;
    for (final p in _printers) {
      if (p.id != null) {
        try {
          await ApiService().deletePrinter(p.id!);
        } catch (_) {}
      }
    }
    if (mounted) _loadPrinters();
  }

  @override
  Widget build(BuildContext context) {
    final itemCount = _printers.length + (_isCreatingNew ? 1 : 0);
    final selectedPrinter = context.watch<SelectedPrinterProvider>();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: AppColors.white,
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 17,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                      color: AppColors.backgroundSecondary,
                    ),
                    child: Row(
                      children: [
                        Text(l10nOf(context).printers, style: AppStyle.h3Semibold),
                        const SizedBox(width: 20),
                        Container(
                          width: 1,
                          height: 24,
                          color: AppColors.borderDefault,
                        ),
                        const SizedBox(width: 20),
                        Text('$itemCount devices', style: AppStyle.b1Medium),
                        const SizedBox(width: 20),
                        Container(
                          width: 1,
                          height: 24,
                          color: AppColors.borderDefault,
                        ),
                        const SizedBox(width: 20),
                        Text(l10nOf(context).activePrinter, style: AppStyle.b1Medium),
                        const SizedBox(width: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 0,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int?>(
                              value: _printers.isEmpty
                                  ? null
                                  : selectedPrinter.selectedPrinterId,
                              isExpanded: false,
                              hint: Text(l10nOf(context).none),
                              borderRadius: BorderRadius.circular(14),
                              elevation: 3,

                              items: [
                                DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text(l10nOf(context).none),
                                ),
                                ..._printers
                                    .where((p) => p.id != null)
                                    .map(
                                      (p) => DropdownMenuItem<int?>(
                                        value: p.id,
                                        child: Text('${p.name}  ${p.ip}'),
                                      ),
                                    ),
                              ],
                              onChanged: (int? id) {
                                selectedPrinter.setSelectedPrinterId(id);
                              },
                            ),
                          ),
                        ),
                        const Spacer(),
                        BistroButton.primary(
                          onPressed: _addNew,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          boxShadow: [],
                          text: l10nOf(context).addPrinter,
                          style: AppStyle.b2Semibold,
                        ),
                        // const SizedBox(width: 12),
                        // BistroButton(
                        //   onPressed: _printers.isEmpty ? () {} : _onDeleteAll,
                        //   color: _printers.isEmpty
                        //       ? AppColors.backgroundDefault
                        //       : AppColors.backgroundErrorSoft,
                        //   text: 'Delete All',
                        //   padding: const EdgeInsets.symmetric(
                        //     vertical: 8,
                        //     horizontal: 16,
                        //   ),
                        //   style: AppStyle.b2Semibold.copyWith(
                        //     color: _printers.isEmpty
                        //         ? AppColors.textTertiary
                        //         : AppColors.textError,
                        //   ),
                        // ),
                      ],
                    ),
                  ),
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_printers.isEmpty && !_isCreatingNew)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: Text(
                          l10nOf(context).noPrintersYet,
                          style: AppStyle.h5Regular.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                    )
                  else
                    ...List.generate(
                      _printers.length + (_isCreatingNew ? 1 : 0),
                      (index) => index == 0 && _isCreatingNew
                          ? _PrinterRow(
                              key: const ValueKey('new'),
                              isCreating: true,
                              onSaved: _onSaved,
                              onCancel: _cancelCreate,
                            )
                          : _PrinterRow(
                              key: ValueKey(
                                _printers[index - (_isCreatingNew ? 1 : 0)].id,
                              ),
                              printer:
                                  _printers[index - (_isCreatingNew ? 1 : 0)],
                              onSaved: _onSaved,
                              onDelete: () => _onDelete(
                                _printers[index - (_isCreatingNew ? 1 : 0)].id!,
                              ),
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
}

class _PrinterRow extends StatefulWidget {
  final Printer? printer;
  final bool isCreating;
  final VoidCallback? onSaved;
  final VoidCallback? onCancel;
  final VoidCallback? onDelete;

  const _PrinterRow({
    super.key,
    this.printer,
    this.isCreating = false,
    this.onSaved,
    this.onCancel,
    this.onDelete,
  });

  @override
  State<_PrinterRow> createState() => _PrinterRowState();
}

class _PrinterRowState extends State<_PrinterRow> {
  bool _isEditing = false;
  late TextEditingController _nameController;
  late TextEditingController _ipController;
  late bool _isKitchen;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.isCreating;
    _nameController = TextEditingController(text: widget.printer?.name ?? '');
    _ipController = TextEditingController(text: widget.printer?.ip ?? '');
    _isKitchen = widget.printer?.isKitchen ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ipController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final name = _nameController.text.trim();
    final ip = _ipController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOf(context).pleaseEnterPrinterName)),
      );
      return;
    }
    if (ip.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOf(context).pleaseEnterIpAddress)),
      );
      return;
    }
    try {
      if (widget.isCreating) {
        await ApiService().createPrinter({
          'name': name,
          'ip': ip,
          'isKitchen': _isKitchen,
        });
      } else if (widget.printer != null && widget.printer!.id != null) {
        await ApiService().updatePrinter(widget.printer!.id!, {
          'name': name,
          'ip': ip,
          'isKitchen': _isKitchen,
        });
      }
      widget.onSaved?.call();
      if (mounted && !widget.isCreating) {
        setState(() => _isEditing = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10nOf(context).errorSaving(e.toString()))));
      }
    }
  }

  void _handleCancel() {
    if (widget.isCreating) {
      widget.onCancel?.call();
    } else {
      setState(() {
        _isEditing = false;
        _nameController.text = widget.printer?.name ?? '';
        _ipController.text = widget.printer?.ip ?? '';
        _isKitchen = widget.printer?.isKitchen ?? true;
      });
    }
  }

  void _handleDelete() {
    if (widget.printer == null || widget.printer!.id == null) return;
    showConfirmDialog(
      context: context,
      title: l10nOfRead(context).deletePrinter,
      message: l10nOfRead(context).deletePrinterConfirm(widget.printer!.name),
      cancelLabel: l10nOfRead(context).cancel,
      confirmLabel: l10nOfRead(context).delete,
      confirmIsDestructive: true,
      onConfirm: () => widget.onDelete?.call(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.borderDefault, width: 1),
        ),
      ),
      child: _isEditing
          ? _buildExpandedForm(context)
          : _buildCollapsedRow(context),
    );
  }

  Widget _buildCollapsedRow(BuildContext context) {
    return Row(
      children: [
        Text(widget.printer?.name ?? '', style: AppStyle.h5Medium),
        const SizedBox(width: 16),
        Container(width: 1, height: 24, color: AppColors.borderDefault),
        const SizedBox(width: 16),
        Text(
          widget.printer?.ip ?? '',
          style: AppStyle.h5Medium.copyWith(color: AppColors.textTertiary),
        ),
        const SizedBox(width: 16),
        Container(width: 1, height: 24, color: AppColors.borderDefault),
        const SizedBox(width: 16),
        Text(
          widget.printer?.isKitchen == true ? l10nOf(context).kitchen : l10nOf(context).receipt,
          style: AppStyle.h5Medium,
        ),
        const SizedBox(width: 16),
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
          color: AppColors.backgroundErrorSoft,
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          style: AppStyle.b1Semibold.copyWith(color: AppColors.textError),
        ),
      ],
    );
  }

  Widget _buildExpandedForm(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            SizedBox(
              width: 222,
              child: TextField(
                controller: _nameController,
                autofocus: widget.isCreating,
                decoration: InputDecoration(
                  hintText: l10nOf(context).name,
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
            const SizedBox(width: 16),
            Container(width: 1, height: 24, color: AppColors.borderDefault),
            const SizedBox(width: 16),
            SizedBox(
              width: 222,

              child: TextField(
                controller: _ipController,
                decoration: InputDecoration(
                  hintText: l10nOf(context).ipAddress,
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
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(width: 1, height: 24, color: AppColors.borderDefault),
            const SizedBox(width: 16),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Switch(
                  value: _isKitchen,
                  trackOutlineColor: MaterialStateProperty.all(
                    Colors.transparent,
                  ),
                  thumbIcon: MaterialStateProperty.all(
                    Icon(Icons.circle, color: AppColors.white),
                  ),
                  inactiveTrackColor: AppColors.backgroundDefault,
                  inactiveThumbColor: AppColors.white,
                  onChanged: (v) => setState(() => _isKitchen = v),
                  activeTrackColor: AppColors.success500,
                ),
                const SizedBox(width: 8),

                Text(l10nOf(context).kitchen, style: AppStyle.b2Medium),
              ],
            ),
            Spacer(),
            BistroButton.primary(
              onPressed: _handleSave,
              text: widget.isCreating ? l10nOf(context).addPrinter : l10nOf(context).save,
              style: AppStyle.b1Semibold,
              boxShadow: [],
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            const SizedBox(width: 10),
            BistroButton(
              onPressed: _handleCancel,
              text: l10nOf(context).cancel,
              style: AppStyle.b1Semibold,
              color: AppColors.backgroundDefault,
              boxShadow: [],
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
          ],
        ),
      ],
    );
  }
}
