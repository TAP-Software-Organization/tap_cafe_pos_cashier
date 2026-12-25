import '../../widgets/glass_section_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/providers.dart';
import '../../models/models.dart';
import '../../services/printers_api_service.dart';
import '../../services/receipt_printers_api_service.dart';
import '../../services/settings_api_service.dart';
import '../../services/till_printer_choice.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../widgets/confirm_dialog.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/hand_over_till_panel.dart';
import '../../widgets/licence_import_panel.dart';
import '../../widgets/receipt_design_card.dart';
import '../../widgets/receipt_logo_card.dart';
import 'shared/system_settings_section.dart';
import 'shared/system_settings_section_switcher.dart';
import 'till_printers_panel.dart';

/// What a printer is for.
///
/// A branch has many kitchen stations, each with its own printer, but a single
/// receipt printer — kitchen tickets and the guest's bill are different jobs
/// stored in different places. Adding a printer is choosing which.
enum PrinterRole { kitchen, receipt }

class PrintersControlTabScreen extends StatefulWidget {
  const PrintersControlTabScreen({
    super.key,
    required this.onSectionSelected,
    required this.visibleSections,
    this.api,
    this.settingsApi,
    this.tillApi,
    this.tillChoice,
  });

  final ValueChanged<SystemSettingsSection> onSectionSelected;
  final List<SystemSettingsSection> visibleSections;

  /// Подставные сервисы — для тестов раскладки. Null (так везде в кассе) —
  /// настоящие, как было.
  final PrintersApiService? api;
  final SettingsApiService? settingsApi;
  final ReceiptPrintersApiService? tillApi;
  final TillPrinterChoice? tillChoice;

  @override
  State<PrintersControlTabScreen> createState() =>
      _PrintersControlTabScreenState();
}

class _PrintersControlTabScreenState extends State<PrintersControlTabScreen> {
  late final PrintersApiService _api = widget.api ?? PrintersApiService();
  late final SettingsApiService _settingsApi =
      widget.settingsApi ?? SettingsApiService();

  List<Printer> _stations = [];
  BranchSettings? _settings;
  bool _isLoading = true;
  bool _isCreatingNew = false;
  String? _error;

  /// Бокс знает принтеры касс — тогда принтер чеков филиала становится
  /// принтером «по умолчанию» и подписан так.
  bool _hasTillPrinters = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      // The receipt printer lives in branch settings, the stations in their
      // own list — one screen, two sources.
      final results = await Future.wait([
        _api.fetchAll(),
        _settingsApi.fetch(),
      ]);
      if (!mounted) return;
      setState(() {
        _stations = results[0] as List<Printer>;
        _settings = results[1] as BranchSettings;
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

  bool get _hasReceipt =>
      (_settings?.receiptPrinterIp?.trim().isNotEmpty) ?? false;

  /// Whether the box knows paper widths. One from before the choice answers
  /// without them, prints everything at 80 mm, and would refuse the field —
  /// so the choice is neither shown nor sent.
  bool get _supportsPaperWidth =>
      _settings?.receiptPaperWidth != null ||
      _stations.any((s) => s.paperWidth != null);

  /// Whether the box knows printer makes. One from before the choice prints
  /// for an Xprinter and would refuse the field, so it is neither shown nor
  /// sent.
  bool get _supportsPrinterModel =>
      _settings?.receiptPrinterModel != null ||
      _stations.any((s) => s.printerModel != null);

  /// Whether the box knows the pass station («стол раздачи»). One from
  /// before the flag leaves `printsAll` out of the station list and would
  /// refuse the field, so the switch is neither shown nor sent.
  bool get _supportsPrintsAll => _stations.any((s) => s.printsAll != null);

  /// Whether the box knows the bar flag («Бар — не на раздачу», бокс 1.1.8+).
  /// An older one leaves `isBar` out and would refuse it, so the switch is
  /// neither shown nor sent.
  bool get _supportsIsBar => _stations.any((s) => s.isBar != null);

  /// A session is issued by one machine and means nothing to another, so a
  /// till that has been pointed somewhere else has to sign in again. Doing it
  /// here, immediately, beats the alternative: every screen failing with 401
  /// and nobody able to say why.
  void _addNew() => setState(() => _isCreatingNew = true);
  void _cancelCreate() => setState(() => _isCreatingNew = false);

  Future<void> _saveKitchen(Printer printer) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (printer.id == null) {
        await _api.create(printer);
      } else {
        await _api.update(printer.id!, printer);
      }
      if (!mounted) return;
      setState(() => _isCreatingNew = false);
      await _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(_reason(e))));
      rethrow;
    }
  }

  /// `Exception: ...` is the wrapper Dart prints, not something to show.
  static String _reason(Object error) =>
      error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');

  Future<void> _saveReceipt(
    String ip,
    int port,
    String language,
    int? paperWidth,
    String? printerModel,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _settingsApi.update(
        setReceiptPrinter: true,
        receiptPrinterIp: ip,
        receiptPrinterPort: port,
        receiptPrinterLanguage: language,
        receiptPaperWidth: paperWidth,
        receiptPrinterModel: printerModel,
      );
      if (!mounted) return;
      setState(() => _isCreatingNew = false);
      await _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(_reason(e))));
      rethrow;
    }
  }

  Future<void> _deleteStation(Printer printer) async {
    final l10n = l10nOfRead(context);
    // Every dish prints somewhere, so the server refuses to delete a station
    // its dishes still point at. Say that here instead of walking the user
    // through a confirmation that can only end in a 409.
    if (printer.dishCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${l10n.dishesCount(printer.dishCount)} · ${l10n.stationHasDishes}',
          ),
        ),
      );
      return;
    }

    final message = l10n.deletePrinterConfirm(printer.name);
    final confirmed = await showConfirmDialog(
      context: context,
      title: l10n.deletePrinter,
      message: message,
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

  Future<void> _deleteReceipt() async {
    final l10n = l10nOfRead(context);
    final confirmed = await showConfirmDialog(
      context: context,
      title: l10n.deleteReceiptPrinter,
      message: l10n.deleteReceiptPrinterConfirm,
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.delete,
      confirmIsDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      // Empty ip clears the printer — the backend reads "" as "none".
      await _settingsApi.update(setReceiptPrinter: true, receiptPrinterIp: '');
      await _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(_reason(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    // The two printers are stored in different places and guarded by
    // different permissions: a station is part of the menu, the receipt
    // printer is a branch setting. Gating both on menu.manage would offer a
    // "receipt" option that can only come back 403.
    final user = context.watch<AuthProvider>().user;
    final canManageStations = user?.canManageMenu ?? false;
    final canManageReceipt = user?.canManageSettings ?? false;
    final canAddAnything = canManageStations || canManageReceipt;

    final nothingYet = _stations.isEmpty && !_hasReceipt && !_isCreatingNew;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SystemSettingsTabHead(
          selected: SystemSettingsSection.printers,
          onSelected: widget.onSectionSelected,
          visibleSections: widget.visibleSections,
          bottom: 0,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.s6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Принтеры касс — сверху: «принтер этой кассы» и есть то, за
                // чем сюда приходит кассир. На старом боксе панели нет.
                TillPrintersPanel(
                  canManage: canManageReceipt,
                  api: widget.tillApi,
                  choice: widget.tillChoice,
                  onSupportKnown: (known) {
                    if (mounted && known != _hasTillPrinters) {
                      setState(() => _hasTillPrinters = known);
                    }
                  },
                ),
                // Без своей коробки: раздел стоит в стеклянной карточке
                // экрана (макет GlassSettings), строки — на волоске.
                GlassSectionHeader(
                  padding: const EdgeInsets.fromLTRB(4, 0, 0, 10),
                  title: l10n.printers,
                  subtitle: l10n.navSubPrinters,
                  // Единственное красное в разделе.
                  trailing: canAddAnything && !_isLoading && _error == null
                      ? DsButton.primary(
                          label: l10n.addPrinter,
                          icon: Icons.add,
                          onPressed: _addNew,
                        )
                      : null,
                ),
                Padding(
                  padding: EdgeInsets.zero,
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
                          action: DsButton(label: l10n.retry, onPressed: _load),
                        )
                      else if (nothingYet)
                        DsEmptyState(
                          icon: Icons.print_disabled_outlined,
                          title: l10n.noPrintersYet,
                          action: canAddAnything
                              ? DsButton.primary(
                                  label: l10n.addPrinter,
                                  icon: Icons.add,
                                  onPressed: _addNew,
                                )
                              : null,
                        )
                      else ...[
                        if (_isCreatingNew)
                          Padding(
                            padding: EdgeInsets.zero,
                            child: _PrinterRow(
                              key: const ValueKey('new'),
                              isCreating: true,
                              // A new row opens on whichever role this user can
                              // actually create.
                              role: canManageStations
                                  ? PrinterRole.kitchen
                                  : PrinterRole.receipt,
                              canManage: true,
                              canManageStations: canManageStations,
                              canManageReceipt: canManageReceipt,
                              receiptExists: _hasReceipt,
                              supportsPaperWidth: _supportsPaperWidth,
                              supportsPrinterModel: _supportsPrinterModel,
                              supportsPrintsAll: _supportsPrintsAll,
                              supportsIsBar: _supportsIsBar,
                              onSaveKitchen: _saveKitchen,
                              onSaveReceipt: _saveReceipt,
                              onCancel: _cancelCreate,
                            ),
                          ),
                        // The receipt printer first — it is the one every bill needs.
                        if (_hasReceipt)
                          Padding(
                            padding: EdgeInsets.zero,
                            child: _PrinterRow(
                              key: const ValueKey('receipt'),
                              role: PrinterRole.receipt,
                              canManage: canManageReceipt,
                              canManageStations: canManageStations,
                              canManageReceipt: canManageReceipt,
                              receiptExists: true,
                              receiptIp: _settings!.receiptPrinterIp,
                              receiptPort: _settings!.receiptPrinterPort,
                              receiptLanguage:
                                  _settings!.receiptPrinterLanguage,
                              receiptPaperWidth: _settings!.receiptPaperWidth,
                              receiptPrinterModel:
                                  _settings!.receiptPrinterModel,
                              isBranchDefault: _hasTillPrinters,
                              supportsPaperWidth: _supportsPaperWidth,
                              supportsPrinterModel: _supportsPrinterModel,
                              supportsPrintsAll: _supportsPrintsAll,
                              supportsIsBar: _supportsIsBar,
                              onSaveKitchen: _saveKitchen,
                              onSaveReceipt: _saveReceipt,
                              onDelete: _deleteReceipt,
                            ),
                          ),
                        for (final station in _stations)
                          Padding(
                            padding: EdgeInsets.zero,
                            child: _PrinterRow(
                              key: ValueKey(station.id),
                              role: PrinterRole.kitchen,
                              printer: station,
                              canManage: canManageStations,
                              canManageStations: canManageStations,
                              canManageReceipt: canManageReceipt,
                              receiptExists: _hasReceipt,
                              supportsPaperWidth: _supportsPaperWidth,
                              supportsPrinterModel: _supportsPrinterModel,
                              supportsPrintsAll: _supportsPrintsAll,
                              supportsIsBar: _supportsIsBar,
                              onSaveKitchen: _saveKitchen,
                              onSaveReceipt: _saveReceipt,
                              onDelete: () => _deleteStation(station),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                if (canManageReceipt || _hasReceipt) ...[
                  const SizedBox(height: AppSpace.s5),
                  ReceiptLogoCard(canManage: canManageReceipt),
                  const SizedBox(height: AppSpace.s5),
                  ReceiptDesignCard(canManage: canManageReceipt),
                ],
                // The menu password and the server address have tabs of their own
                // now: both were questions somebody comes here to answer, and both
                // were at the bottom of this page under the receipt design.
                //
                // The licence and the hand-over stayed, because neither is a
                // question — one is a file somebody was sent, the other is the end
                // of a shift — and a tab apiece for two buttons is a worse page.
                if (canManageReceipt) const LicenceImportPanel(),
                const SizedBox(height: AppSpace.s5),
                HandOverTillPanel(canManage: canManageReceipt),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PrinterRow extends StatefulWidget {
  const _PrinterRow({
    super.key,
    this.role = PrinterRole.kitchen,
    this.printer,
    this.receiptIp,
    this.receiptPort = 9100,
    this.receiptLanguage = 'en',
    this.receiptPaperWidth,
    this.supportsPaperWidth = false,
    this.receiptPrinterModel,
    this.supportsPrinterModel = false,
    this.supportsPrintsAll = false,
    this.supportsIsBar = false,
    this.isBranchDefault = false,
    this.isCreating = false,
    this.canManage = true,
    this.canManageStations = true,
    this.canManageReceipt = true,
    this.receiptExists = false,
    required this.onSaveKitchen,
    required this.onSaveReceipt,
    this.onCancel,
    this.onDelete,
  });

  /// The role of an existing row, or the starting role of a new one.
  final PrinterRole role;

  /// Set for a kitchen station row.
  final Printer? printer;

  /// Set for the receipt printer row.
  final String? receiptIp;
  final int receiptPort;
  final String receiptLanguage;
  final int? receiptPaperWidth;

  /// Whether the box can be told a paper width (see the screen's getter).
  final bool supportsPaperWidth;

  final String? receiptPrinterModel;

  /// Whether the box can be told a printer make (see the screen's getter).
  final bool supportsPrinterModel;

  /// Whether the box knows the pass station flag (see the screen's getter).
  final bool supportsPrintsAll;
  final bool supportsIsBar;

  /// Принтер чеков филиала, когда у касс есть свои: на нём печатается всё,
  /// для чего касса свой не выбрала.
  final bool isBranchDefault;

  final bool isCreating;

  /// Whether this row's own role can be edited or deleted by this user.
  final bool canManage;

  /// Which roles a new row may be saved as — a station is menu.manage, the
  /// receipt printer is settings.manage, and a user may hold either.
  final bool canManageStations;
  final bool canManageReceipt;

  /// Whether a receipt printer is already configured — a new row warns that
  /// choosing "receipt" replaces it, since a branch has only one.
  final bool receiptExists;

  final Future<void> Function(Printer) onSaveKitchen;
  final Future<void> Function(
    String ip,
    int port,
    String language,
    int? paperWidth,
    String? printerModel,
  )
  onSaveReceipt;
  final VoidCallback? onCancel;
  final VoidCallback? onDelete;

  @override
  State<_PrinterRow> createState() => _PrinterRowState();
}

class _PrinterRowState extends State<_PrinterRow> {
  bool _isEditing = false;
  bool _isSaving = false;
  bool _isTesting = false;

  /// The last answer the printer gave, or null before anyone asked. The row
  /// shows what is stored until then — an address on file is not a printer
  /// that works, and only asking tells them apart.
  PrinterStatus? _status;
  String? _testError;
  String? _nameError;
  String? _ipError;
  String? _portError;
  late PrinterRole _role;
  late TextEditingController _nameController;
  late TextEditingController _ipController;
  late TextEditingController _portController;
  late bool _isActive;

  /// What this printer prints in. A station's crew and the counter's need not
  /// read the same language, so each printer carries its own.
  late String _language;

  /// Where this station's tickets go. Only a kitchen station has the choice —
  /// a receipt printer is a printer.
  late TicketMode _ticketMode;

  /// The paper this printer takes, in mm: 80 or 58. Every printer set up
  /// before the choice existed is 80.
  late int _paperWidth;

  /// 'xprinter' (and most others) or 'zywell': they number code pages
  /// differently, and the box encodes the ticket for the one chosen here.
  late String _printerModel;

  /// «Стол раздачи»: сюда печатаются все блюда заказа, в дополнение к
  /// станции, которая их готовит.
  late bool _printsAll;

  /// «Бар — не на раздачу».
  late bool _isBar;

  String get _storedPrinterModel =>
      (widget.role == PrinterRole.receipt
              ? widget.receiptPrinterModel
              : widget.printer?.printerModel) ==
          'zywell'
      ? 'zywell'
      : 'xprinter';

  int get _storedPaperWidth =>
      (widget.role == PrinterRole.receipt
          ? widget.receiptPaperWidth
          : widget.printer?.paperWidth) ??
      80;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.isCreating;
    _role = widget.role;
    _nameController = TextEditingController(text: widget.printer?.name ?? '');
    _ipController = TextEditingController(
      text: widget.printer?.printerIp ?? widget.receiptIp ?? '',
    );
    _portController = TextEditingController(
      text:
          '${widget.printer?.printerPort ?? (widget.role == PrinterRole.receipt ? widget.receiptPort : Printer.defaultPort)}',
    );
    _isActive = widget.printer?.isActive ?? true;
    _language = widget.printer?.language ?? widget.receiptLanguage;
    _ticketMode = widget.printer?.ticketMode ?? TicketMode.printer;
    _paperWidth = _storedPaperWidth;
    _printerModel = _storedPrinterModel;
    _printsAll = widget.printer?.printsAll ?? false;
    _isBar = widget.printer?.isBar ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  /// Checks the form and paints the messages under the offending fields.
  /// The server enforces the same rules, so this only decides whether the
  /// request is worth making.
  bool _validate() {
    final l10n = l10nOfRead(context);
    final receipt = _role == PrinterRole.receipt;
    final ip = _ipController.text.trim();
    final port = _portController.text.trim();

    String? nameError;
    if (!receipt && _nameController.text.trim().isEmpty) {
      nameError = l10n.pleaseEnterPrinterName;
    }

    String? ipError;
    if (ip.isEmpty) {
      // The receipt printer has to reach something; a station may legitimately
      // have no printer wired up yet, and one worked off a tablet never will.
      if (receipt) ipError = l10n.pleaseEnterPrinterIp;
    } else if (!PrinterAddress.isValidIp(ip)) {
      ipError = l10n.invalidIpAddress;
    }

    final portError = PrinterAddress.isValidPort(port)
        ? null
        : l10n.invalidPort;

    setState(() {
      _nameError = nameError;
      _ipError = ipError;
      _portError = portError;
    });
    return nameError == null && ipError == null && portError == null;
  }

  Future<void> _handleSave() async {
    if (_isSaving || !_validate()) return;

    final ip = _ipController.text.trim();
    final port = int.parse(_portController.text.trim());

    setState(() => _isSaving = true);
    try {
      if (_role == PrinterRole.receipt) {
        await widget.onSaveReceipt(
          ip,
          port,
          _language,
          widget.supportsPaperWidth ? _paperWidth : null,
          widget.supportsPrinterModel ? _printerModel : null,
        );
      } else {
        // A station with no printer is allowed — it just has nowhere to send
        // tickets yet, and the row says so.
        await widget.onSaveKitchen(
          Printer(
            id: widget.printer?.id,
            name: _nameController.text.trim(),
            printerIp: ip,
            printerPort: port,
            isActive: _isActive,
            language: _language,
            ticketMode: _ticketMode,
            paperWidth: widget.supportsPaperWidth ? _paperWidth : null,
            printerModel: widget.supportsPrinterModel ? _printerModel : null,
            printsAll: widget.supportsPrintsAll ? _printsAll : null,
            isBar: widget.supportsIsBar ? _isBar : null,
          ),
        );
      }
      // Only a save that landed closes the form. On a create the row is torn
      // down by the parent, so there is nothing left to close.
      if (mounted && !widget.isCreating) {
        setState(() {
          _isEditing = false;
          // The address may have changed; the old answer is about the old one.
          _status = null;
          _testError = null;
        });
      }
    } catch (_) {
      // The parent has already shown the reason; keep the typed values.
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _handleTest() async {
    if (_isTesting) return;
    setState(() {
      _isTesting = true;
      _testError = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final l10n = l10nOfRead(context);
    // A box that knows paper widths prints a test page too, laid out for the
    // paper this printer is set to: it is how a wrong width shows itself.
    final print = widget.supportsPaperWidth;
    try {
      final status = widget.role == PrinterRole.receipt
          ? await SettingsApiService().testReceiptPrinter(print: print)
          : await PrintersApiService().test(widget.printer!.id!, print: print);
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

  /// The printer's own words, once it has been asked.
  (String, DsTone)? _liveState(AppLocalizations l10n) {
    if (_testError != null) return (_testError!, DsTone.error);
    final status = _status;
    if (status == null) return null;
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

  /// 'tm' is Turkmen, which the apps label TK — the same pair the console's
  /// own language button uses.
  static String _languageLabel(String code) =>
      code == 'tm' ? 'TK' : code.toUpperCase();

  /// Whether this user may save the role currently chosen. Hiding a role they
  /// cannot save left no way to tell a missing feature from a missing right —
  /// which is exactly how "there is no receipt option" was read.
  bool get _canSaveRole => _role == PrinterRole.receipt
      ? widget.canManageReceipt
      : widget.canManageStations;

  void _handleCancel() {
    if (_isSaving) return;
    if (widget.isCreating) {
      widget.onCancel?.call();
      return;
    }
    setState(() {
      _isEditing = false;
      _nameError = null;
      _ipError = null;
      _portError = null;
      _role = widget.role;
      _nameController.text = widget.printer?.name ?? '';
      _ipController.text = widget.printer?.printerIp ?? widget.receiptIp ?? '';
      _portController.text =
          '${widget.printer?.printerPort ?? (widget.role == PrinterRole.receipt ? widget.receiptPort : Printer.defaultPort)}';
      _isActive = widget.printer?.isActive ?? true;
      _language = widget.printer?.language ?? widget.receiptLanguage;
      _ticketMode = widget.printer?.ticketMode ?? TicketMode.printer;
      _paperWidth = _storedPaperWidth;
      _printerModel = _storedPrinterModel;
      _printsAll = widget.printer?.printsAll ?? false;
      _isBar = widget.printer?.isBar ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: EdgeInsets.symmetric(
        horizontal: 4,
        vertical: _isEditing ? AppSpace.s4 : 8,
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.hair)),
      ),
      child: _isEditing
          ? _buildExpandedForm(context)
          : _buildCollapsedRow(context),
    );
  }

  Widget _buildCollapsedRow(BuildContext context) {
    final l10n = l10nOf(context);
    final receipt = widget.role == PrinterRole.receipt;

    final name = receipt
        ? (widget.isBranchDefault
              ? '${l10n.receiptPrinter} · ${l10n.receiptPrinterDefaultTag}'
              : l10n.receiptPrinter)
        : widget.printer!.name;
    final address = receipt
        ? '${widget.receiptIp}:${widget.receiptPort}'
        : (widget.printer!.address.isEmpty ? '—' : widget.printer!.address);
    final active = receipt ? true : widget.printer!.isActive;
    final hasIp = receipt
        ? (widget.receiptIp?.trim().isNotEmpty ?? false)
        : widget.printer!.hasPrinter;

    // Three states worth telling apart: ready, no printer wired up yet, and
    // switched off. "Switched off" wins — a disabled station will not print
    // whatever its address says.
    // A station worked off a tablet is not missing anything when it has no
    // address — that is the whole point of it.
    final onScreenOnly =
        !receipt && widget.printer!.ticketMode == TicketMode.screen;

    final (label, tone) =
        _liveState(l10n) ??
        (!active
            ? (l10n.printerDisabled, DsTone.neutral)
            : onScreenOnly
            ? (l10n.stationOnScreen, DsTone.success)
            : hasIp
            ? (l10n.printerOnline, DsTone.success)
            : (l10n.printerNoIp, DsTone.warning));
    final stateKind = switch (tone) {
      DsTone.success => GlassChipKind.ok,
      DsTone.warning => GlassChipKind.wait,
      DsTone.error => GlassChipKind.tint,
      _ => GlassChipKind.soft,
    };

    // В узкой карточке (раздел настроек на экране 1024) отдельной колонке
    // адреса места нет: бейджи и кнопки выталкивали её за край. Тогда адрес
    // встаёт в строку под названием — те же сведения, на строку ниже.
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 700;
        // Пометки строки: предупреждение, «раздача», «бар» и состояние.
        final marks = <Widget>[
          // A station with dishes but no address is the one state that is
          // actively losing tickets during service — the runtime treats it
          // as "nothing to print" and moves on, so this screen is where it
          // has to be caught.
          if (!receipt &&
              !hasIp &&
              !onScreenOnly &&
              active &&
              widget.printer!.dishCount > 0)
            Text(
              l10n.stationDishesNotPrinting(widget.printer!.dishCount),
              style: AppStyle.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.waitInk,
              ),
              textAlign: compact ? TextAlign.left : TextAlign.right,
            ),
          // Стол раздачи получает все блюда заказа — это видно в списке
          // сразу, не открывая станцию.
          if (!receipt && widget.printer!.printsAll == true)
            GlassChip(label: l10n.passStationBadge),
          if (!receipt && widget.printer!.isBar == true)
            GlassChip(label: l10n.barStationBadge),
          GlassChip(label: label, kind: stateKind),
        ];
        return Row(
          children: [
            Container(
              width: AppLayout.touchMin,
              height: AppLayout.touchMin,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.soft2,
                borderRadius: BorderRadius.circular(AppRadius.inner),
              ),
              child: GlassGlyph(
                receipt ? GlassIcons.receipt : GlassIcons.print,
                size: 20,
                color: active ? AppColors.ink : AppColors.ink3,
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    style: AppStyle.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: active ? AppColors.ink : AppColors.ink2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    [
                      receipt
                          ? l10n.printerRoleReceipt
                          : '${l10n.printerRoleKitchen} · ${l10n.dishesCount(widget.printer!.dishCount)}',
                      _languageLabel(
                        receipt
                            ? widget.receiptLanguage
                            : widget.printer!.language,
                      ),
                      if (widget.supportsPaperWidth)
                        l10n.paperWidthMm(_storedPaperWidth),
                      if (widget.supportsPrinterModel &&
                          _storedPrinterModel == 'zywell')
                        'Zywell',
                      if (!receipt)
                        switch (widget.printer!.ticketMode) {
                          TicketMode.printer => l10n.ticketModePrinter,
                          TicketMode.screen => l10n.ticketModeScreen,
                          TicketMode.both => l10n.ticketModeBoth,
                        },
                      if (compact) address,
                    ].join(' · '),
                    maxLines: compact ? 1 : null,
                    overflow: compact ? TextOverflow.ellipsis : null,
                    style: AppStyle.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink2,
                    ),
                  ),
                  if (compact)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: AppSpace.s2,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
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
                  address,
                  style: AppStyle.label.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink2,
                  ),
                ),
              ),
            // В широкой строке пометки стоят перед кнопками; в узкой они
            // ушли под название (см. `marks` выше).
            if (!compact) ...[
              for (final (i, mark) in marks.indexed) ...[
                if (i > 0) const SizedBox(width: AppSpace.s2),
                mark,
              ],
            ],
            if (hasIp) ...[
              const SizedBox(width: AppSpace.s3),
              if (compact)
                GlassIconButton(
                  icon: Icons.print_outlined,
                  tooltip: l10n.testPrinter,
                  size: AppLayout.touchMin,
                  level: GlassLevel.strong,
                  blur: false,
                  onPressed: _isTesting ? null : _handleTest,
                )
              else
                GlassRowEditPill(
                  label: l10n.testPrinter,
                  icon: Icons.print_outlined,
                  onPressed: _isTesting ? null : _handleTest,
                ),
            ],
            // Shown even to someone who may not use them, disabled and with the
            // reason beside them. Hiding the pair outright left no way to tell a
            // missing feature from a missing right — the receipt printer looked
            // like it simply could not be deleted.
            const SizedBox(width: AppSpace.s2),
            GlassIconButton(
              icon: Icons.edit_outlined,
              tooltip: widget.canManage ? l10n.edit : l10n.needsSettingsRight,
              size: AppLayout.touchMin,
              level: GlassLevel.strong,
              blur: false,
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

  Widget _buildExpandedForm(BuildContext context) {
    final l10n = l10nOf(context);
    final receipt = _role == PrinterRole.receipt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The role is chosen only while adding — an existing printer cannot
        // move between the two, they are stored in different places. And it
        // is only a choice when this user holds both permissions; with one,
        // the role is settled and the segment would just be a dead control.
        if (widget.isCreating) ...[
          Text(
            l10n.printerRoleLabel,
            style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          DsSegment<PrinterRole>(
            value: _role,
            onChanged: (r) => setState(() {
              _role = r;
              _nameError = null;
              _ipError = null;
              _portError = null;
            }),
            items: [
              DsSegmentItem(
                value: PrinterRole.kitchen,
                label: l10n.printerRoleKitchen,
              ),
              DsSegmentItem(
                value: PrinterRole.receipt,
                label: l10n.printerRoleReceipt,
              ),
            ],
          ),
          if (!_canSaveRole) ...[
            const SizedBox(height: AppSpace.s2),
            Text(
              l10n.needsSettingsRight,
              style: AppStyle.paraXs.copyWith(color: AppColors.textError),
            ),
          ] else if (receipt && widget.receiptExists) ...[
            const SizedBox(height: AppSpace.s2),
            Text(
              l10n.oneReceiptPerBranch,
              style: AppStyle.paraXs.copyWith(color: AppColors.textWarning),
            ),
          ],
          const SizedBox(height: AppSpace.s4),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // A kitchen station is named; the receipt printer is the branch's
            // one and needs no name.
            if (!receipt) ...[
              Expanded(
                flex: 4,
                child: DsField(
                  label: l10n.stationName,
                  controller: _nameController,
                  hintText: l10n.name,
                  maxLength: 50,
                  enabled: !_isSaving,
                  errorText: _nameError,
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                ),
              ),
              const SizedBox(width: AppSpace.s3),
            ],
            Expanded(
              flex: 4,
              child: DsField(
                label: l10n.ipAddress,
                controller: _ipController,
                hintText: '192.168.0.100',
                keyboardType: TextInputType.number,
                enabled: !_isSaving,
                errorText: _ipError,
                onChanged: (_) {
                  if (_ipError != null) setState(() => _ipError = null);
                },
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
                enabled: !_isSaving,
                errorText: _portError,
                onChanged: (_) {
                  if (_portError != null) setState(() => _portError = null);
                },
              ),
            ),
            if (!receipt) ...[
              const SizedBox(width: AppSpace.s4),
              Padding(
                padding: const EdgeInsets.only(top: 22),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DsSwitch(
                      value: _isActive,
                      semanticLabel: l10n.stationActive,
                      onChanged: _isSaving
                          ? null
                          : (v) => setState(() => _isActive = v),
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
          ],
        ),
        if (widget.role == PrinterRole.kitchen) ...[
          const SizedBox(height: AppSpace.s4),
          Text(
            l10n.ticketDestination,
            style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          DsSegment<TicketMode>(
            value: _ticketMode,
            onChanged: (v) {
              if (_isSaving) return;
              setState(() => _ticketMode = v);
            },
            items: [
              DsSegmentItem(
                value: TicketMode.printer,
                label: l10n.ticketModePrinter,
              ),
              DsSegmentItem(
                value: TicketMode.screen,
                label: l10n.ticketModeScreen,
              ),
              DsSegmentItem(value: TicketMode.both, label: l10n.ticketModeBoth),
            ],
          ),
        ],
        // Стол раздачи: на него печатается каждое блюдо заказа, на какой бы
        // станции его ни готовили. Только у станции кухни и только если бокс
        // знает этот флаг.
        if (!receipt && widget.supportsPrintsAll) ...[
          const SizedBox(height: AppSpace.s4),
          Row(
            children: [
              DsSwitch(
                value: _printsAll,
                semanticLabel: l10n.passStationLabel,
                onChanged: _isSaving
                    ? null
                    : (v) => setState(() {
                        _printsAll = v;
                        // Раздача и бар — противоположности: станция,
                        // получающая всё, не может быть «не на раздачу».
                        if (v) _isBar = false;
                      }),
              ),
              const SizedBox(width: AppSpace.s2),
              Flexible(
                child: Text(
                  l10n.passStationLabel,
                  style: AppStyle.labelSm.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.passStationHint,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        ],
        // Бар: блюда, которые готовит только он, не идут на стол раздачи.
        // Только у станции кухни и только если бокс знает этот флаг.
        if (!receipt && widget.supportsIsBar) ...[
          const SizedBox(height: AppSpace.s4),
          Row(
            children: [
              DsSwitch(
                value: _isBar,
                semanticLabel: l10n.barStationLabel,
                onChanged: _isSaving
                    ? null
                    : (v) => setState(() {
                        _isBar = v;
                        if (v) _printsAll = false;
                      }),
              ),
              const SizedBox(width: AppSpace.s2),
              Flexible(
                child: Text(
                  l10n.barStationLabel,
                  style: AppStyle.labelSm.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.barStationHint,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        ],
        const SizedBox(height: AppSpace.s4),
        Text(
          l10n.printerLanguage,
          style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        DsSegment<String>(
          value: _language,
          onChanged: (v) {
            if (_isSaving) return;
            setState(() => _language = v);
          },
          items: const [
            DsSegmentItem(value: 'tm', label: 'TK'),
            DsSegmentItem(value: 'ru', label: 'RU'),
            DsSegmentItem(value: 'en', label: 'EN'),
          ],
        ),
        // A 50 or 58 mm roll takes 32 characters a line, an 80 mm one 48. The
        // box lays every ticket out for the paper chosen here.
        if (widget.supportsPaperWidth &&
            (receipt || _ticketMode != TicketMode.screen)) ...[
          const SizedBox(height: AppSpace.s4),
          Text(
            l10n.paperWidth,
            style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          DsSegment<int>(
            value: _paperWidth,
            onChanged: (v) {
              if (_isSaving) return;
              setState(() => _paperWidth = v);
            },
            items: [
              DsSegmentItem(value: 80, label: l10n.paperWidthMm(80)),
              DsSegmentItem(value: 58, label: l10n.paperWidthMm(58)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.paperWidthHint,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        ],
        // Xprinter and Zywell number their code pages differently; on the
        // wrong one a Zywell prints neither Russian nor the table's lines.
        if (widget.supportsPrinterModel &&
            (receipt || _ticketMode != TicketMode.screen)) ...[
          const SizedBox(height: AppSpace.s4),
          Text(
            l10n.printerModel,
            style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          DsSegment<String>(
            value: _printerModel,
            onChanged: (v) {
              if (_isSaving) return;
              setState(() => _printerModel = v);
            },
            items: const [
              DsSegmentItem(value: 'xprinter', label: 'Xprinter'),
              DsSegmentItem(value: 'zywell', label: 'Zywell'),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.printerModelHint,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        ],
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
              onPressed: _isSaving || !_canSaveRole ? null : _handleSave,
            ),
          ],
        ),
      ],
    );
  }
}
