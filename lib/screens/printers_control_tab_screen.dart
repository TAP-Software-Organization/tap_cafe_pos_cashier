import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../providers/providers.dart';
import '../models/models.dart';
import '../services/printers_api_service.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../widgets/confirm_dialog.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';

class PrintersControlTabScreen extends StatefulWidget {
  const PrintersControlTabScreen({super.key});

  @override
  State<PrintersControlTabScreen> createState() =>
      _PrintersControlTabScreenState();
}

class _PrintersControlTabScreenState extends State<PrintersControlTabScreen> {
  final PrintersApiService _api = PrintersApiService();

  List<Printer> _printers = [];
  bool _isLoading = true;
  bool _isCreatingNew = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPrinters();
  }

  Future<void> _loadPrinters() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final printers = await _api.fetchAll();
      if (!mounted) return;
      setState(() {
        _printers = printers;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _addNew() => setState(() => _isCreatingNew = true);

  void _cancelCreate() => setState(() => _isCreatingNew = false);

  Future<void> _save(Printer printer) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (printer.id == null) {
        await _api.create(printer);
      } else {
        await _api.update(printer.id!, printer);
      }
      if (!mounted) return;
      setState(() => _isCreatingNew = false);
      await _loadPrinters();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _onDelete(Printer printer) async {
    final l10n = l10nOfRead(context);
    final confirmed = await showConfirmDialog(
      context: context,
      title: l10n.deletePrinter,
      message: l10n.deletePrinterConfirm(printer.name),
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.delete,
      confirmIsDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await _api.delete(printer.id!);
      await _loadPrinters();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final itemCount = _printers.length + (_isCreatingNew ? 1 : 0);
    // Listing needs menu.view, changing needs menu.manage. Without it the
    // buttons would be there only to return 403.
    final canManage =
        context.watch<AuthProvider>().user?.canManageMenu ?? false;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpace.s6),
      child: DsPanel(
        title: l10n.printers,
        subtitle: l10n.navSubPrinters,
        trailing: canManage
            ? DsButton.primary(
                label: l10n.addPrinter,
                icon: Icons.add,
                onPressed: _addNew,
              )
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(AppSpace.s8),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              DsEmptyState(
                icon: Icons.cloud_off_outlined,
                title: l10n.errorLabel(_error!),
                action: DsButton(label: l10n.retry, onPressed: _loadPrinters),
              )
            else if (_printers.isEmpty && !_isCreatingNew)
              DsEmptyState(
                icon: Icons.print_disabled_outlined,
                title: l10n.noPrintersYet,
                action: canManage
                    ? DsButton.primary(
                        label: l10n.addPrinter,
                        icon: Icons.add,
                        onPressed: _addNew,
                      )
                    : null,
              )
            else
              for (var index = 0; index < itemCount; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s2),
                  child: index == 0 && _isCreatingNew
                      ? _PrinterRow(
                          key: const ValueKey('new'),
                          isCreating: true,
                          canManage: canManage,
                          onSave: _save,
                          onCancel: _cancelCreate,
                        )
                      : _PrinterRow(
                          key: ValueKey(
                            _printers[index - (_isCreatingNew ? 1 : 0)].id,
                          ),
                          printer: _printers[index - (_isCreatingNew ? 1 : 0)],
                          canManage: canManage,
                          onSave: _save,
                          onDelete: () => _onDelete(
                            _printers[index - (_isCreatingNew ? 1 : 0)],
                          ),
                        ),
                ),
          ],
        ),
      ),
    );
  }
}

class _PrinterRow extends StatefulWidget {
  const _PrinterRow({
    super.key,
    this.printer,
    this.isCreating = false,
    this.canManage = true,
    required this.onSave,
    this.onCancel,
    this.onDelete,
  });

  final Printer? printer;
  final bool isCreating;
  final bool canManage;
  final ValueChanged<Printer> onSave;
  final VoidCallback? onCancel;
  final VoidCallback? onDelete;

  @override
  State<_PrinterRow> createState() => _PrinterRowState();
}

class _PrinterRowState extends State<_PrinterRow> {
  bool _isEditing = false;
  late TextEditingController _nameController;
  late TextEditingController _ipController;
  late TextEditingController _portController;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.isCreating;
    _nameController = TextEditingController(text: widget.printer?.name ?? '');
    _ipController = TextEditingController(
      text: widget.printer?.printerIp ?? '',
    );
    _portController = TextEditingController(
      text: '${widget.printer?.printerPort ?? Printer.defaultPort}',
    );
    _isActive = widget.printer?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  void _handleSave() {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = l10nOfRead(context);
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.pleaseEnterPrinterName)),
      );
      return;
    }

    // A station with no printer is allowed — it just has nowhere to send
    // tickets yet, and the row says so.
    final port =
        int.tryParse(_portController.text.trim()) ?? Printer.defaultPort;

    widget.onSave(
      Printer(
        id: widget.printer?.id,
        name: name,
        printerIp: _ipController.text.trim(),
        printerPort: port,
        isActive: _isActive,
      ),
    );
    if (!widget.isCreating) setState(() => _isEditing = false);
  }

  void _handleCancel() {
    if (widget.isCreating) {
      widget.onCancel?.call();
      return;
    }
    setState(() {
      _isEditing = false;
      _nameController.text = widget.printer?.name ?? '';
      _ipController.text = widget.printer?.printerIp ?? '';
      _portController.text =
          '${widget.printer?.printerPort ?? Printer.defaultPort}';
      _isActive = widget.printer?.isActive ?? true;
    });
  }

  void _handleDelete() => widget.onDelete?.call();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.backgroundTertiary,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: _isEditing
          ? _buildExpandedForm(context)
          : _buildCollapsedRow(context),
    );
  }

  Widget _buildCollapsedRow(BuildContext context) {
    final l10n = l10nOf(context);
    final printer = widget.printer!;

    // Three states worth telling apart: ready, no printer wired up yet, and
    // switched off. "Switched off" wins — a disabled station will not print
    // whatever its address says.
    final (label, tone) = !printer.isActive
        ? (l10n.printerDisabled, DsTone.neutral)
        : printer.hasPrinter
        ? (l10n.printerOnline, DsTone.success)
        : (l10n.printerNoIp, DsTone.warning);

    return Row(
      children: [
        DsIconTile(
          icon: Icons.print_outlined,
          tone: printer.isActive ? DsTone.brand : DsTone.neutral,
        ),
        const SizedBox(width: AppSpace.s3),
        Expanded(
          flex: 3,
          child: Text(
            printer.name,
            style: AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            printer.address.isEmpty ? '—' : printer.address,
            style: AppStyle.paraSm.copyWith(
              color: AppColors.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        DsBadge(label: label, tone: tone, showDot: true),
        if (widget.canManage) ...[
          const SizedBox(width: AppSpace.s3),
          DsButton(
            label: l10n.edit,
            size: DsButtonSize.sm,
            onPressed: () => setState(() => _isEditing = true),
          ),
          const SizedBox(width: AppSpace.s2),
          DsIconButton(
            icon: Icons.delete_outline,
            tooltip: l10n.delete,
            color: AppColors.textError,
            onPressed: _handleDelete,
          ),
        ],
      ],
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
              flex: 4,
              child: DsField(
                label: l10n.stationName,
                controller: _nameController,
                hintText: l10n.name,
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              flex: 4,
              child: DsField(
                label: l10n.ipAddress,
                controller: _ipController,
                hintText: '192.168.0.100',
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              flex: 2,
              child: DsField(
                label: l10n.printerPort,
                controller: _portController,
                hintText: '${Printer.defaultPort}',
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: AppSpace.s4),
            Padding(
              padding: const EdgeInsets.only(top: 22),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DsSwitch(
                    value: _isActive,
                    semanticLabel: l10n.stationActive,
                    onChanged: (v) => setState(() => _isActive = v),
                  ),
                  const SizedBox(width: AppSpace.s2),
                  Text(
                    l10n.stationActive,
                    style: AppStyle.labelSm.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            DsButton(label: l10n.cancel, onPressed: _handleCancel),
            const SizedBox(width: AppSpace.s2),
            DsButton.primary(
              label: widget.isCreating ? l10n.addPrinter : l10n.save,
              onPressed: _handleSave,
            ),
          ],
        ),
      ],
    );
  }
}
