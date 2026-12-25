import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/printer.dart' show PrinterAddress;
import '../../models/printer_status.dart';
import '../../models/receipt_printer.dart';
import '../../services/receipt_printers_api_service.dart';
import '../../services/till_printer_choice.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/ds/ds.dart';

/// «Принтеры касс»: у каждой кассы филиала свой принтер чеков.
///
/// Сверху — «Принтер этой кассы»: выбор живёт на устройстве, и сделать его
/// может любой, кто открыл раздел. Ниже — сам список, его правит только тот,
/// у кого есть право на настройки ([canManage]).
///
/// Старый бокс списка не знает (404) — тогда панели нет совсем, и касса
/// печатает счета на принтере филиала, как раньше.
/// Уже этой ширины строка принтера кассы убирает колонку адреса под
/// название.
const double _compactBelow = 700;

class TillPrintersPanel extends StatefulWidget {
  const TillPrintersPanel({
    super.key,
    required this.canManage,
    this.onSupportKnown,
    this.api,
    this.choice,
  });

  final bool canManage;

  /// Сообщает экрану, знает ли бокс принтеры касс — тогда принтер чеков
  /// филиала подписывается как «по умолчанию».
  final ValueChanged<bool>? onSupportKnown;

  /// Для тестов.
  final ReceiptPrintersApiService? api;
  final TillPrinterChoice? choice;

  @override
  State<TillPrintersPanel> createState() => _TillPrintersPanelState();
}

class _TillPrintersPanelState extends State<TillPrintersPanel> {
  late final ReceiptPrintersApiService _api =
      widget.api ?? ReceiptPrintersApiService();
  late final TillPrinterChoice _choice =
      widget.choice ?? TillPrinterChoice.instance;

  /// Null — бокс списка не знает или ещё не ответил.
  List<ReceiptPrinter>? _printers;
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    _choice.addListener(_onChoice);
    _load();
  }

  @override
  void dispose() {
    _choice.removeListener(_onChoice);
    super.dispose();
  }

  void _onChoice() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    List<ReceiptPrinter>? printers;
    try {
      await _choice.load();
    } catch (_) {
      // Без настроек устройства выбор просто не сохранится.
    }
    try {
      printers = await _api.fetchAll();
    } catch (_) {
      // Не дозвонились — раздел не показываем, счёт печатается как раньше.
      printers = null;
    }
    if (!mounted) return;
    if (printers != null) await _choice.remember(printers);
    if (!mounted) return;
    setState(() => _printers = printers);
    widget.onSupportKnown?.call(printers != null);
  }

  Future<void> _save(ReceiptPrinter printer) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (printer.id == null) {
        await _api.create(printer);
      } else {
        await _api.update(printer.id!, printer);
      }
      if (!mounted) return;
      setState(() => _isCreating = false);
      await _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(_reason(e))));
      rethrow;
    }
  }

  Future<void> _delete(ReceiptPrinter printer) async {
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
      await _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(_reason(e))));
    }
  }

  static String _reason(Object error) =>
      error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');

  @override
  Widget build(BuildContext context) {
    final printers = _printers;
    if (printers == null) return const SizedBox.shrink();
    final l10n = l10nOf(context);

    const branchDefault = '';
    final options = [
      DsPickerOption<String>(
        value: branchDefault,
        label: l10n.branchDefaultPrinter,
      ),
      for (final p in printers)
        if (p.id != null)
          DsPickerOption<String>(
            value: p.id!,
            label: p.name,
            caption: p.address.isEmpty ? null : p.address,
            badge: p.isActive
                ? null
                : DsBadge(label: l10n.printerOff, tone: DsTone.neutral),
          ),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s5),
      child: DsPanel(
        title: l10n.tillPrintersTitle,
        subtitle: l10n.tillPrintersSubtitle,
        trailing: widget.canManage
            ? DsButton.primary(
                label: l10n.addTillPrinter,
                icon: Icons.add,
                onPressed: _isCreating
                    ? null
                    : () => setState(() => _isCreating = true),
              )
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Первым — то, ради чего сюда приходит кассир.
            DsPickerField<String>(
              key: const ValueKey('this-till-printer'),
              label: l10n.thisTillPrinter,
              hint: l10n.branchDefaultPrinter,
              options: options,
              selected: _choice.selectedId ?? branchDefault,
              onSelected: (id) =>
                  _choice.select(id == branchDefault ? null : id),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.thisTillPrinterHint,
              style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
            ),
            const SizedBox(height: AppSpace.s4),
            if (_isCreating)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s2),
                child: _TillPrinterRow(
                  key: const ValueKey('new-till-printer'),
                  isCreating: true,
                  canManage: true,
                  onSave: _save,
                  onCancel: () => setState(() => _isCreating = false),
                ),
              ),
            if (printers.isEmpty && !_isCreating)
              Text(
                l10n.noTillPrintersYet,
                style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
              ),
            for (final printer in printers)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s2),
                child: _TillPrinterRow(
                  key: ValueKey(printer.id),
                  printer: printer,
                  isThisTill: printer.id == _choice.selectedId,
                  canManage: widget.canManage,
                  api: _api,
                  onSave: _save,
                  onDelete: () => _delete(printer),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Что сказал принтер на «Тест», словами раздела «Принтеры».
(String, DsTone) tillPrinterStatusLabel(
  PrinterStatus status,
  AppLocalizations l10n,
) {
  if (!status.reachable) return (l10n.printerFaultUnreachable, DsTone.error);
  switch (status.fault) {
    case 'out of paper':
      return (l10n.printerFaultPaperOut, DsTone.error);
    case 'cover open':
      return (l10n.printerFaultCoverOpen, DsTone.error);
    case 'offline':
      return (l10n.printerFaultOffline, DsTone.error);
  }
  if (!status.statusKnown) return (l10n.printerStatusUnknown, DsTone.neutral);
  if (status.paperLow) return (l10n.printerPaperLow, DsTone.warning);
  return (l10n.printerReady, DsTone.success);
}

class _TillPrinterRow extends StatefulWidget {
  const _TillPrinterRow({
    super.key,
    this.printer,
    this.isCreating = false,
    this.isThisTill = false,
    required this.canManage,
    this.api,
    required this.onSave,
    this.onCancel,
    this.onDelete,
  });

  final ReceiptPrinter? printer;
  final bool isCreating;
  final bool isThisTill;
  final bool canManage;
  final ReceiptPrintersApiService? api;
  final Future<void> Function(ReceiptPrinter) onSave;
  final VoidCallback? onCancel;
  final VoidCallback? onDelete;

  @override
  State<_TillPrinterRow> createState() => _TillPrinterRowState();
}

class _TillPrinterRowState extends State<_TillPrinterRow> {
  late bool _isEditing = widget.isCreating;
  bool _isSaving = false;
  bool _isTesting = false;
  PrinterStatus? _status;
  String? _testError;
  String? _nameError;
  String? _ipError;
  String? _portError;

  late final TextEditingController _name = TextEditingController();
  late final TextEditingController _ip = TextEditingController();
  late final TextEditingController _port = TextEditingController();
  late String _model;
  late int _paperWidth;
  late String _language;
  late bool _isCourier;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    final p = widget.printer ?? const ReceiptPrinter(name: '');
    _name.text = p.name;
    _ip.text = p.printerIp;
    _port.text = '${p.printerPort}';
    _model = p.printerModel;
    _paperWidth = p.paperWidth;
    _language = p.language;
    _isCourier = p.isCourier;
    _isActive = p.isActive;
    _nameError = null;
    _ipError = null;
    _portError = null;
  }

  @override
  void dispose() {
    _name.dispose();
    _ip.dispose();
    _port.dispose();
    super.dispose();
  }

  bool _validate() {
    final l10n = l10nOfRead(context);
    final ip = _ip.text.trim();
    setState(() {
      _nameError = _name.text.trim().isEmpty
          ? l10n.pleaseEnterPrinterName
          : null;
      _ipError = ip.isNotEmpty && !PrinterAddress.isValidIp(ip)
          ? l10n.invalidIpAddress
          : null;
      _portError = PrinterAddress.isValidPort(_port.text)
          ? null
          : l10n.invalidPort;
    });
    return _nameError == null && _ipError == null && _portError == null;
  }

  Future<void> _handleSave() async {
    if (_isSaving || !_validate()) return;
    setState(() => _isSaving = true);
    try {
      await widget.onSave(
        ReceiptPrinter(
          id: widget.printer?.id,
          name: _name.text.trim(),
          printerIp: _ip.text.trim(),
          printerPort: int.parse(_port.text.trim()),
          printerModel: _model,
          paperWidth: _paperWidth,
          language: _language,
          isCourier: _isCourier,
          isActive: _isActive,
        ),
      );
      if (mounted && !widget.isCreating) {
        setState(() {
          _isEditing = false;
          _status = null;
          _testError = null;
        });
      }
    } catch (_) {
      // Причину уже показал экран; набранное остаётся.
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _handleCancel() {
    if (widget.isCreating) {
      widget.onCancel?.call();
      return;
    }
    setState(() {
      _isEditing = false;
      _reset();
    });
  }

  Future<void> _handleTest() async {
    if (_isTesting || widget.printer?.id == null) return;
    setState(() {
      _isTesting = true;
      _testError = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final l10n = l10nOfRead(context);
    try {
      final status = await (widget.api ?? ReceiptPrintersApiService()).test(
        widget.printer!.id!,
        print: true,
      );
      if (mounted) setState(() => _status = status);
      if (status.printed == true) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.testPagePrinted)));
      } else if (status.printed == false && status.printError != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.testPageNotPrinted(status.printError!))),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _status = null;
          _testError = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
        });
      }
    } finally {
      if (mounted) setState(() => _isTesting = false);
    }
  }

  static String _languageLabel(String code) =>
      code == 'tm' ? 'TK' : code.toUpperCase();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.backgroundTertiary,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        border: Border.all(
          color: widget.isThisTill
              ? AppColors.borderBrand
              : AppColors.borderDefault,
        ),
      ),
      child: _isEditing ? _buildForm(context) : _buildRow(context),
    );
  }

  Widget _buildRow(BuildContext context) {
    final l10n = l10nOf(context);
    final p = widget.printer!;
    final status = _status;
    final (label, tone) = _testError != null
        ? (_testError!, DsTone.error)
        : status != null
        ? tillPrinterStatusLabel(status, l10n)
        : !p.isActive
        ? (l10n.printerOff, DsTone.neutral)
        : p.hasPrinter
        ? (l10n.printerOnline, DsTone.success)
        : (l10n.printerNoIp, DsTone.warning);

    // В узкой карточке (раздел настроек на экране 1024) отдельной колонке
    // адреса места нет: бейджи и кнопки выталкивали её за край. Тогда адрес
    // встаёт в строку под названием — те же сведения, на строку ниже.
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < _compactBelow;
        // Пометки строки: «эта касса», «курьер» и состояние.
        final marks = <Widget>[
          if (widget.isThisTill)
            DsBadge(label: l10n.thisTillBadge, tone: DsTone.brand),
          if (p.isCourier) DsBadge(label: l10n.courierBadge, tone: DsTone.info),
          DsBadge(label: label, tone: tone, showDot: true),
        ];
        return Row(
          children: [
            DsIconTile(
              icon: Icons.point_of_sale_outlined,
              tone: p.isActive ? DsTone.brand : DsTone.neutral,
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    p.name,
                    style: AppStyle.labelSm.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    [
                      _languageLabel(p.language),
                      l10n.paperWidthMm(p.paperWidth),
                      if (p.printerModel == 'zywell') 'Zywell',
                      if (compact) p.address.isEmpty ? '—' : p.address,
                    ].join(' · '),
                    maxLines: compact ? 1 : null,
                    overflow: compact ? TextOverflow.ellipsis : null,
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                  if (compact)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: AppSpace.s2,
                        runSpacing: 4,
                        children: marks,
                      ),
                    ),
                ],
              ),
            ),
            if (!compact)
              Expanded(
                flex: 3,
                child: Text(
                  p.address.isEmpty ? '—' : p.address,
                  style: AppStyle.paraSm.copyWith(
                    color: AppColors.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            // В широкой строке пометки стоят перед кнопками; в узкой они
            // ушли под название.
            if (!compact)
              for (final (i, mark) in marks.indexed) ...[
                if (i > 0) const SizedBox(width: AppSpace.s2),
                mark,
              ],
            if (p.hasPrinter) ...[
              const SizedBox(width: AppSpace.s3),
              DsButton(
                label: l10n.testPrinter,
                size: DsButtonSize.sm,
                onPressed: _isTesting ? null : _handleTest,
              ),
            ],
            const SizedBox(width: AppSpace.s3),
            DsButton(
              label: l10n.edit,
              size: DsButtonSize.sm,
              onPressed: widget.canManage
                  ? () => setState(() => _isEditing = true)
                  : null,
            ),
            const SizedBox(width: AppSpace.s2),
            GlassIconButton(
              icon: Icons.delete_outline,
              tooltip: widget.canManage ? l10n.delete : l10n.needsSettingsRight,
              size: AppLayout.touchMin,
              level: GlassLevel.strong,
              color: widget.canManage ? AppColors.tintInk : AppColors.ink3,
              blur: false,
              onPressed: widget.canManage ? widget.onDelete : null,
            ),
          ],
        );
      },
    );
  }

  Widget _switch(String label, bool value, ValueChanged<bool> onChanged) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      DsSwitch(
        value: value,
        semanticLabel: label,
        onChanged: _isSaving ? null : onChanged,
      ),
      const SizedBox(width: AppSpace.s2),
      Text(
        label,
        style: AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
      ),
    ],
  );

  Widget _caption(String text) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s4, bottom: 6),
    child: Text(
      text,
      style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
    ),
  );

  Widget _buildForm(BuildContext context) {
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
                label: l10n.name,
                controller: _name,
                hintText: l10n.tillPrinterNameHint,
                maxLength: 50,
                enabled: !_isSaving,
                errorText: _nameError,
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              flex: 4,
              child: DsField(
                label: l10n.ipAddress,
                controller: _ip,
                hintText: '192.168.0.100',
                keyboardType: TextInputType.number,
                enabled: !_isSaving,
                errorText: _ipError,
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              flex: 2,
              child: DsField(
                label: l10n.printerPort,
                controller: _port,
                hintText: '${ReceiptPrinter.defaultPort}',
                keyboardType: TextInputType.number,
                enabled: !_isSaving,
                errorText: _portError,
              ),
            ),
          ],
        ),
        _caption(l10n.printerModel),
        DsSegment<String>(
          value: _model,
          onChanged: (v) {
            if (!_isSaving) setState(() => _model = v);
          },
          items: const [
            DsSegmentItem(value: 'xprinter', label: 'Xprinter'),
            DsSegmentItem(value: 'zywell', label: 'Zywell'),
          ],
        ),
        _caption(l10n.paperWidth),
        DsSegment<int>(
          value: _paperWidth,
          onChanged: (v) {
            if (!_isSaving) setState(() => _paperWidth = v);
          },
          items: [
            DsSegmentItem(value: 80, label: l10n.paperWidthMm(80)),
            DsSegmentItem(value: 58, label: l10n.paperWidthMm(58)),
          ],
        ),
        _caption(l10n.printerLanguage),
        DsSegment<String>(
          value: _language,
          onChanged: (v) {
            if (!_isSaving) setState(() => _language = v);
          },
          items: const [
            DsSegmentItem(value: 'tm', label: 'TK'),
            DsSegmentItem(value: 'ru', label: 'RU'),
            DsSegmentItem(value: 'en', label: 'EN'),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Wrap(
          spacing: AppSpace.s6,
          runSpacing: AppSpace.s2,
          children: [
            _switch(
              l10n.courierReceiptSwitch,
              _isCourier,
              (v) => setState(() => _isCourier = v),
            ),
            _switch(
              l10n.printerActive,
              _isActive,
              (v) => setState(() => _isActive = v),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          l10n.courierReceiptHint,
          style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
        ),
        const SizedBox(height: AppSpace.s4),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            DsButton(
              label: l10n.cancel,
              onPressed: _isSaving ? null : _handleCancel,
            ),
            const SizedBox(width: AppSpace.s2),
            DsButton.primary(
              label: widget.isCreating ? l10n.addPrinter : l10n.save,
              onPressed: _isSaving ? null : _handleSave,
            ),
          ],
        ),
      ],
    );
  }
}
