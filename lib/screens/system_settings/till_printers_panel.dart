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
import 'shared/settings_card.dart';

/// «Принтеры касс»: у каждой кассы филиала свой принтер чеков.
///
/// Сверху — «Принтер этой кассы»: выбор живёт на устройстве, и сделать его
/// может любой, кто открыл раздел. Ниже — сам список, его правит только тот,
/// у кого есть право на настройки ([canManage]).
///
/// Старый бокс списка не знает (404) — тогда панели нет совсем, и касса
/// печатает счета на принтере филиала, как раньше.
///
/// Вид — по макету `GlassSettings`: шапка части, строка выбора таблетками и
/// строки принтеров на волоске. Своей кнопки «добавить» у панели нет: её
/// зовёт плитка «Принтер кассы» в правой колонке раздела
/// ([TillPrintersPanelState.startCreating]).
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
  State<TillPrintersPanel> createState() => TillPrintersPanelState();
}

class TillPrintersPanelState extends State<TillPrintersPanel> {
  late final ReceiptPrintersApiService _api =
      widget.api ?? ReceiptPrintersApiService();
  late final TillPrinterChoice _choice =
      widget.choice ?? TillPrinterChoice.instance;

  /// Null — бокс списка не знает или ещё не ответил.
  List<ReceiptPrinter>? _printers;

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
      await _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(_reason(e))));
      rethrow;
    }
  }

  /// «Принтер этой кассы» — в два шага: одно касание таблетки уводило бы
  /// чеки кассы на другой принтер. Сперва вопрос, после смены — снэкбар.
  Future<void> _chooseThisTill(String? id, String name) async {
    final l10n = l10nOfRead(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showConfirmDialog(
      context: context,
      title: l10n.thisTillPrinter,
      message: l10n.secGlassTillPrinterAsk(name),
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.select,
    );
    if (confirmed != true || !mounted) return;
    await _choice.select(id);
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.secGlassTillPrinterSet(name))),
    );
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

  /// Знает ли бокс принтеры касс (список пришёл).
  bool get isSupported => _printers != null;

  /// Окно нового принтера кассы — по плитке «Принтер кассы».
  Future<void> startCreating() => showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _TillPrinterForm(onSave: _save),
  );

  @override
  Widget build(BuildContext context) {
    final printers = _printers;
    if (printers == null) return const SizedBox.shrink();
    final l10n = l10nOf(context);

    const branchDefault = '';
    final selected = _choice.selectedId ?? branchDefault;
    final options = <(String, String)>[
      for (final p in printers)
        if (p.id != null)
          (p.id!, p.isActive ? p.name : '${p.name} · ${l10n.printerOff}'),
      (branchDefault, l10n.branchDefaultPrinter),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SettingsGroupHead(
          title: l10n.tillPrintersTitle,
          hint: l10n.tillPrintersSubtitle,
        ),
        // Первым — то, ради чего сюда приходит кассир.
        Container(
          key: const ValueKey('this-till-printer'),
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.hair)),
          ),
          child: Tooltip(
            message: l10n.thisTillPrinterHint,
            child: LayoutBuilder(
              builder: (context, box) {
                final label = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const GlassGlyph(
                      GlassIcons.receipt,
                      size: 20,
                      color: AppColors.ink2,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      l10n.thisTillPrinter,
                      style: AppStyle.label.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink2,
                      ),
                    ),
                  ],
                );
                Widget pills({required bool fromRight}) =>
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: fromRight,
                      child: Row(
                        children: [
                          for (final (i, (id, text)) in options.indexed) ...[
                            if (i > 0) const SizedBox(width: 6),
                            GlassPill(
                              label: text,
                              selected: id == selected,
                              tone: id == selected
                                  ? GlassPillTone.selected
                                  : GlassPillTone.strong,
                              height: AppLayout.touchMin,
                              horizontalPadding: 16,
                              blur: false,
                              // Выбранная уже выбрана; остальные — в два
                              // шага, с вопросом.
                              onPressed: id == selected
                                  ? null
                                  : () => _chooseThisTill(
                                      id == branchDefault ? null : id,
                                      text,
                                    ),
                            ),
                          ],
                        ],
                      ),
                    );
                // В узкой карточке таблетки встают строкой под подписью:
                // рядом с ней им не хватило бы ширины.
                if (box.maxWidth < SettingsPrinterRow.compactBelow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(height: 28, child: label),
                      const SizedBox(height: 4),
                      pills(fromRight: false),
                    ],
                  );
                }
                return Row(
                  children: [
                    label,
                    const SizedBox(width: 12),
                    Expanded(child: pills(fromRight: true)),
                  ],
                );
              },
            ),
          ),
        ),
        if (printers.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 14, 6, 14),
            child: SettingsNote(l10n.noTillPrintersYet),
          ),
        for (final (i, printer) in printers.indexed)
          _TillPrinterRow(
            key: ValueKey(printer.id),
            printer: printer,
            isThisTill: printer.id == _choice.selectedId,
            canManage: widget.canManage,
            api: _api,
            onSave: _save,
            onDelete: () => _delete(printer),
            last: i == printers.length - 1,
          ),
        const SizedBox(height: 10),
      ],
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

/// Строка принтера кассы: помнит, что принтер ответил на «Проверить».
class _TillPrinterRow extends StatefulWidget {
  const _TillPrinterRow({
    super.key,
    required this.printer,
    this.isThisTill = false,
    required this.canManage,
    this.api,
    required this.onSave,
    this.onDelete,
    this.last = false,
  });

  final ReceiptPrinter printer;
  final bool isThisTill;
  final bool canManage;
  final ReceiptPrintersApiService? api;
  final Future<void> Function(ReceiptPrinter) onSave;
  final VoidCallback? onDelete;
  final bool last;

  @override
  State<_TillPrinterRow> createState() => _TillPrinterRowState();
}

class _TillPrinterRowState extends State<_TillPrinterRow> {
  bool _isTesting = false;
  PrinterStatus? _status;
  String? _testError;

  Future<void> _handleTest() async {
    if (_isTesting || widget.printer.id == null) return;
    setState(() {
      _isTesting = true;
      _testError = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final l10n = l10nOfRead(context);
    try {
      final status = await (widget.api ?? ReceiptPrintersApiService()).test(
        widget.printer.id!,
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

  Future<void> _edit() async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _TillPrinterForm(
        printer: widget.printer,
        onSave: widget.onSave,
        onDelete: widget.onDelete,
      ),
    );
    // Адрес мог смениться: прежний ответ был про прежний.
    if (saved == true && mounted) {
      setState(() {
        _status = null;
        _testError = null;
      });
    }
  }

  static String _languageLabel(String code) =>
      code == 'tm' ? 'TK' : code.toUpperCase();

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final p = widget.printer;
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

    return SettingsPrinterRow(
      icon: GlassIcons.receipt,
      name: p.name,
      badges: [
        if (widget.isThisTill) l10n.thisTillBadge,
        if (p.isCourier) l10n.courierBadge,
      ],
      sub: [
        if (p.address.isNotEmpty) p.address,
        _languageLabel(p.language),
        if (p.printerModel == 'zywell') 'Zywell',
      ].join(' · '),
      paper: l10n.paperWidthMm(p.paperWidth),
      stateLabel: label,
      stateKind: settingsChipKind(tone),
      off: !p.isActive,
      showTest: p.hasPrinter,
      testLabel: l10n.testPrinter,
      onTest: _isTesting ? null : _handleTest,
      editTooltip: widget.canManage ? l10n.edit : l10n.needsSettingsRight,
      onEdit: widget.canManage ? _edit : null,
      last: widget.last,
    );
  }
}

/// Цвет пометки состояния принтера.
GlassChipKind settingsChipKind(DsTone tone) => switch (tone) {
  DsTone.success => GlassChipKind.ok,
  DsTone.warning => GlassChipKind.wait,
  DsTone.error => GlassChipKind.tint,
  _ => GlassChipKind.soft,
};

/// Окно принтера кассы: новый или правка. Закрывается только после
/// сохранения, которое дошло до бокса.
class _TillPrinterForm extends StatefulWidget {
  const _TillPrinterForm({this.printer, required this.onSave, this.onDelete});

  /// Null — новый принтер.
  final ReceiptPrinter? printer;
  final Future<void> Function(ReceiptPrinter) onSave;
  final VoidCallback? onDelete;

  @override
  State<_TillPrinterForm> createState() => _TillPrinterFormState();
}

class _TillPrinterFormState extends State<_TillPrinterForm> {
  bool _isSaving = false;
  String? _nameError;
  String? _ipError;
  String? _portError;
  String? _saveError;

  late final TextEditingController _name = TextEditingController();
  late final TextEditingController _ip = TextEditingController();
  late final TextEditingController _port = TextEditingController();
  late String _model;
  late int _paperWidth;
  late String _language;
  late bool _isCourier;
  late bool _isActive;

  bool get _isCreating => widget.printer == null;

  @override
  void initState() {
    super.initState();
    final p = widget.printer ?? const ReceiptPrinter(name: '');
    _name.text = p.name;
    _ip.text = p.printerIp;
    _port.text = '${p.printerPort}';
    _model = p.printerModel;
    _paperWidth = p.paperWidth;
    _language = p.language;
    _isCourier = p.isCourier;
    _isActive = p.isActive;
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
    setState(() {
      _isSaving = true;
      _saveError = null;
    });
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
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      // Причину экран показал и сам; здесь она видна поверх окна. Набранное
      // остаётся.
      if (mounted) {
        setState(() {
          _isSaving = false;
          _saveError = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
        });
      }
    }
  }

  void _handleDelete() {
    // Подтверждение спрашивает экран — как и раньше.
    Navigator.of(context).pop(false);
    widget.onDelete?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    const gap = SizedBox(height: AppSpace.g6);
    return SettingsFormWindow(
      busy: _isSaving,
      title: _isCreating ? l10n.addTillPrinter : widget.printer!.name,
      leadingButton: _isCreating || widget.onDelete == null
          ? null
          : SettingsButton(
              label: l10n.delete,
              icon: Icons.delete_outline,
              danger: true,
              onPressed: _isSaving ? null : _handleDelete,
            ),
      buttons: [
        SettingsButton(
          label: l10n.cancel,
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
        ),
        SettingsButton(
          label: _isCreating ? l10n.addPrinter : l10n.save,
          primary: true,
          onPressed: _isSaving ? null : _handleSave,
        ),
      ],
      children: [
        SettingsTextField(
          label: l10n.name,
          controller: _name,
          hintText: l10n.tillPrinterNameHint,
          maxLength: 50,
          enabled: !_isSaving,
          errorText: _nameError,
        ),
        gap,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: SettingsTextField(
                label: l10n.ipAddress,
                controller: _ip,
                hintText: '192.168.0.100',
                numeric: true,
                enabled: !_isSaving,
                errorText: _ipError,
              ),
            ),
            const SizedBox(width: AppSpace.g5),
            Expanded(
              child: SettingsTextField(
                label: l10n.printerPort,
                controller: _port,
                hintText: '${ReceiptPrinter.defaultPort}',
                numeric: true,
                enabled: !_isSaving,
                errorText: _portError,
              ),
            ),
          ],
        ),
        gap,
        SettingsChoice<int>(
          label: l10n.paperWidth,
          value: _paperWidth,
          onChanged: _isSaving
              ? null
              : (v) => setState(() => _paperWidth = v),
          items: [(80, l10n.paperWidthMm(80)), (58, l10n.paperWidthMm(58))],
        ),
        gap,
        SettingsChoice<String>(
          label: l10n.printerModel,
          value: _model,
          onChanged: _isSaving ? null : (v) => setState(() => _model = v),
          items: const [('xprinter', 'Xprinter'), ('zywell', 'Zywell')],
        ),
        gap,
        SettingsChoice<String>(
          label: l10n.printerLanguage,
          value: _language,
          onChanged: _isSaving ? null : (v) => setState(() => _language = v),
          items: const [('tm', 'TK'), ('ru', 'RU'), ('en', 'EN')],
        ),
        gap,
        SettingsSwitch(
          label: l10n.courierReceiptSwitch,
          hint: l10n.courierReceiptHint,
          value: _isCourier,
          onChanged: _isSaving ? null : (v) => setState(() => _isCourier = v),
        ),
        SettingsSwitch(
          label: l10n.printerActive,
          value: _isActive,
          onChanged: _isSaving ? null : (v) => setState(() => _isActive = v),
        ),
        if (_saveError != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.g5),
            child: SettingsNote(_saveError!, color: AppColors.tintInk),
          ),
      ],
    );
  }
}
