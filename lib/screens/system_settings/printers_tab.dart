import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/licence_api_service.dart';
import '../../services/printers_api_service.dart';
import '../../services/receipt_printers_api_service.dart';
import '../../services/settings_api_service.dart';
import '../../services/till_printer_choice.dart';
import '../../utils/colors.dart';
import '../../utils/tokens.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_form_screen.dart';
import '../../widgets/glass_section_scaffold.dart';
import '../../widgets/licence_import_panel.dart';
import '../../widgets/receipt_design_card.dart';
import '../../widgets/receipt_logo_card.dart';
import 'shared/settings_card.dart';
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
    this.licenceApi,
  });

  final ValueChanged<SystemSettingsSection> onSectionSelected;
  final List<SystemSettingsSection> visibleSections;

  /// Подставные сервисы — для тестов раскладки. Null (так везде в кассе) —
  /// настоящие, как было.
  final PrintersApiService? api;
  final SettingsApiService? settingsApi;
  final ReceiptPrintersApiService? tillApi;
  final TillPrinterChoice? tillChoice;
  final LicenceApiService? licenceApi;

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
  String? _error;

  /// Бокс знает принтеры касс — тогда принтер чеков филиала становится
  /// принтером «по умолчанию» и подписан так.
  bool _hasTillPrinters = false;

  /// Панель принтеров касс: плитка «Принтер кассы» открывает её окно.
  final _tillPanel = GlobalKey<TillPrintersPanelState>();

  /// Лицензии на этом боксе в ходу — тогда есть плитка «Лицензия». Спрашиваем
  /// один раз и только за того, кто правит настройки, как делала панель.
  bool _licenceAvailable = false;
  bool _licenceAsked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final canManage =
        Provider.of<AuthProvider>(context).user?.canManageSettings ?? false;
    if (canManage && !_licenceAsked) {
      _licenceAsked = true;
      _askLicence();
    }
  }

  Future<void> _askLicence() async {
    try {
      final status = await (widget.licenceApi ?? LicenceApiService())
          .fetchStatus();
      if (!mounted) return;
      setState(
        () => _licenceAvailable = status != null && status.state != 'OFF',
      );
    } catch (_) {
      // Не дозвонились — плитки нет, как не было панели.
    }
  }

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


  Future<void> _saveKitchen(Printer printer) async {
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

  /// Окно нового принтера — по красной плитке «Добавить принтер».
  void _addNew({
    required bool canManageStations,
    required bool canManageReceipt,
  }) {
    showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PrinterForm(
        isCreating: true,
        // A new printer opens on whichever role this user can actually
        // create.
        role: canManageStations ? PrinterRole.kitchen : PrinterRole.receipt,
        canManageStations: canManageStations,
        canManageReceipt: canManageReceipt,
        receiptExists: _hasReceipt,
        supportsPaperWidth: _supportsPaperWidth,
        supportsPrinterModel: _supportsPrinterModel,
        supportsPrintsAll: _supportsPrintsAll,
        supportsIsBar: _supportsIsBar,
        onSaveKitchen: _saveKitchen,
        onSaveReceipt: _saveReceipt,
      ),
    );
  }

  /// Панель, что стояла в общей ленте, — своим экраном в общем каркасе.
  void _openPanel(String title, Widget panel) {
    final l10n = l10nOfRead(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.transparent,
          body: GlassFormScreen(
            title: title,
            backLabel: l10n.printers,
            maxContentWidth: 860,
            child: panel,
          ),
        ),
      ),
    );
  }

  /// «Передать кассу»: то же предупреждение, что стояло в панели, и та же
  /// кнопка — окном.
  void _handOver() {
    final l10n = l10nOfRead(context);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (window) => SettingsFormWindow(
        title: l10n.loginOtherTenant,
        subtitle: l10n.setupHandoverSubtitle,
        maxWidth: 520,
        buttons: [
          SettingsButton(
            label: l10n.cancel,
            onPressed: () => Navigator.of(window).pop(),
          ),
          SettingsButton(
            label: l10n.secGlassHandOverTile,
            primary: true,
            onPressed: () {
              Navigator.of(window).pop();
              if (mounted) context.read<SetupProvider>().openSetup();
            },
          ),
        ],
        children: const [],
      ),
    );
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

    final nothingYet = _stations.isEmpty && !_hasReceipt;

    // Плитки правой колонки (макет GlassSettings). Условия те же, при
    // которых раньше стояли кнопка или панель в ленте.
    final actions = <Widget>[
      if (canAddAnything && !_isLoading && _error == null)
        GlassSectionAction(
          label: l10n.addPrinter,
          icon: Icons.add,
          // Единственное красное на экране.
          tone: GlassTileTone.primary,
          onPressed: () => _addNew(
            canManageStations: canManageStations,
            canManageReceipt: canManageReceipt,
          ),
        ),
      if (canManageReceipt && _hasTillPrinters)
        GlassSectionAction(
          label: l10n.secGlassTillPrinterTile,
          icon: Icons.add,
          tooltip: l10n.addTillPrinter,
          onPressed: () => _tillPanel.currentState?.startCreating(),
        ),
      if (canManageReceipt || _hasReceipt) ...[
        GlassSectionAction(
          label: l10n.receiptLogoTitle,
          icon: Icons.description_outlined,
          onPressed: () => _openPanel(
            l10n.receiptLogoTitle,
            ReceiptLogoCard(canManage: canManageReceipt),
          ),
        ),
        GlassSectionAction(
          label: l10n.receiptDesign,
          icon: Icons.receipt_long_outlined,
          onPressed: () => _openPanel(
            l10n.receiptDesign,
            ReceiptDesignCard(canManage: canManageReceipt),
          ),
        ),
      ],
      // The licence and the hand-over stayed on this page, because neither
      // is a question — one is a file somebody was sent, the other is the
      // end of a shift.
      if (canManageReceipt && _licenceAvailable)
        GlassSectionAction(
          label: l10n.licenceImportTitle,
          icon: Icons.lock_outline,
          onPressed: () => _openPanel(
            l10n.licenceImportTitle,
            LicenceImportPanel(api: widget.licenceApi),
          ),
        ),
      if (canManageReceipt)
        GlassSectionAction(
          label: l10n.secGlassHandOverTile,
          icon: Icons.swap_horiz,
          tooltip: l10n.loginOtherTenant,
          onPressed: _handOver,
        ),
    ];

    final rows = <Widget>[
      // The receipt printer first — it is the one every bill needs.
      if (_hasReceipt)
        _PrinterRow(
          key: const ValueKey('receipt'),
          role: PrinterRole.receipt,
          canManage: canManageReceipt,
          canManageStations: canManageStations,
          canManageReceipt: canManageReceipt,
          receiptExists: true,
          receiptIp: _settings!.receiptPrinterIp,
          receiptPort: _settings!.receiptPrinterPort,
          receiptLanguage: _settings!.receiptPrinterLanguage,
          receiptPaperWidth: _settings!.receiptPaperWidth,
          receiptPrinterModel: _settings!.receiptPrinterModel,
          isBranchDefault: _hasTillPrinters,
          supportsPaperWidth: _supportsPaperWidth,
          supportsPrinterModel: _supportsPrinterModel,
          supportsPrintsAll: _supportsPrintsAll,
          supportsIsBar: _supportsIsBar,
          onSaveKitchen: _saveKitchen,
          onSaveReceipt: _saveReceipt,
          onDelete: _deleteReceipt,
          last: _stations.isEmpty,
        ),
      for (final (i, station) in _stations.indexed)
        _PrinterRow(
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
          last: i == _stations.length - 1,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SystemSettingsTabHead(
          selected: SystemSettingsSection.printers,
          onSelected: widget.onSectionSelected,
          visibleSections: widget.visibleSections,
        ),
        Expanded(
          child: SettingsTabBody(
            actions: actions,
            children: [
              // Принтеры касс — сверху: «принтер этой кассы» и есть то, за
              // чем сюда приходит кассир. На старом боксе панели нет.
              TillPrintersPanel(
                key: _tillPanel,
                canManage: canManageReceipt,
                api: widget.tillApi,
                choice: widget.tillChoice,
                onSupportKnown: (known) {
                  if (mounted && known != _hasTillPrinters) {
                    setState(() => _hasTillPrinters = known);
                  }
                },
              ),
              SettingsGroupHead(
                title: l10n.printers,
                hint: l10n.navSubPrinters,
              ),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(AppSpace.s8),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                DsEmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: l10n.errorLabel(_error!),
                  action: SettingsButton(label: l10n.retry, onPressed: _load),
                )
              else if (nothingYet)
                // Кнопки здесь нет: добавляет красная плитка справа.
                DsEmptyState(
                  icon: Icons.print_outlined,
                  title: l10n.noPrintersYet,
                )
              else
                ...rows,
            ],
          ),
        ),
      ],
    );
  }
}

/// Строка принтера кухни или чеков: помнит, что принтер ответил на
/// «Проверить». Правка — окном [_PrinterForm].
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
    this.canManage = true,
    this.canManageStations = true,
    this.canManageReceipt = true,
    this.receiptExists = false,
    required this.onSaveKitchen,
    required this.onSaveReceipt,
    this.onDelete,
    this.last = false,
  });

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

  /// Whether this row's own role can be edited or deleted by this user.
  final bool canManage;
  final bool canManageStations;
  final bool canManageReceipt;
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
  final VoidCallback? onDelete;
  final bool last;

  @override
  State<_PrinterRow> createState() => _PrinterRowState();
}

class _PrinterRowState extends State<_PrinterRow> {
  bool _isTesting = false;

  /// The last answer the printer gave, or null before anyone asked. The row
  /// shows what is stored until then — an address on file is not a printer
  /// that works, and only asking tells them apart.
  PrinterStatus? _status;
  String? _testError;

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

  Future<void> _edit() async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PrinterForm(
        role: widget.role,
        printer: widget.printer,
        receiptIp: widget.receiptIp,
        receiptPort: widget.receiptPort,
        receiptLanguage: widget.receiptLanguage,
        receiptPaperWidth: widget.receiptPaperWidth,
        receiptPrinterModel: widget.receiptPrinterModel,
        isBranchDefault: widget.isBranchDefault,
        canManageStations: widget.canManageStations,
        canManageReceipt: widget.canManageReceipt,
        receiptExists: widget.receiptExists,
        supportsPaperWidth: widget.supportsPaperWidth,
        supportsPrinterModel: widget.supportsPrinterModel,
        supportsPrintsAll: widget.supportsPrintsAll,
        supportsIsBar: widget.supportsIsBar,
        onSaveKitchen: widget.onSaveKitchen,
        onSaveReceipt: widget.onSaveReceipt,
        onDelete: widget.onDelete,
      ),
    );
    // The address may have changed; the old answer is about the old one.
    if (saved == true && mounted) {
      setState(() {
        _status = null;
        _testError = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final receipt = widget.role == PrinterRole.receipt;

    final name = receipt
        ? (widget.isBranchDefault
              ? '${l10n.receiptPrinter} · ${l10n.receiptPrinterDefaultTag}'
              : l10n.receiptPrinter)
        : widget.printer!.name;
    final address = receipt
        ? '${widget.receiptIp}:${widget.receiptPort}'
        : widget.printer!.address;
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

    // A station with dishes but no address is the one state that is
    // actively losing tickets during service — the runtime treats it as
    // "nothing to print" and moves on, so this screen is where it has to be
    // caught. Тогда вторая строка — само предупреждение.
    final losing =
        !receipt &&
        !hasIp &&
        !onScreenOnly &&
        active &&
        widget.printer!.dishCount > 0;

    final sub = losing
        ? l10n.stationDishesNotPrinting(widget.printer!.dishCount)
        : [
            if (!receipt) l10n.dishesCount(widget.printer!.dishCount),
            if (address.isNotEmpty) address,
            _languageLabel(
              receipt ? widget.receiptLanguage : widget.printer!.language,
            ),
            if (widget.supportsPrinterModel && _storedPrinterModel == 'zywell')
              'Zywell',
            if (!receipt)
              switch (widget.printer!.ticketMode) {
                TicketMode.printer => l10n.ticketModePrinter,
                TicketMode.screen => l10n.ticketModeScreen,
                TicketMode.both => l10n.ticketModeBoth,
              },
          ].join(' · ');

    return SettingsPrinterRow(
      icon: receipt ? GlassIcons.receipt : GlassIcons.print,
      name: name,
      badges: [
        // Стол раздачи получает все блюда заказа — это видно в списке
        // сразу, не открывая станцию.
        if (!receipt && widget.printer!.printsAll == true)
          l10n.passStationBadge,
        if (!receipt && widget.printer!.isBar == true) l10n.barStationBadge,
      ],
      sub: sub,
      subWarns: losing,
      paper: widget.supportsPaperWidth
          ? l10n.paperWidthMm(_storedPaperWidth)
          : '',
      stateLabel: label,
      stateKind: settingsChipKind(tone),
      off: !active,
      showTest: hasIp,
      testLabel: l10n.testPrinter,
      onTest: _isTesting ? null : _handleTest,
      // Shown even to someone who may not use it, disabled and with the
      // reason beside it. Hiding it outright left no way to tell a missing
      // feature from a missing right.
      editTooltip: widget.canManage ? l10n.edit : l10n.needsSettingsRight,
      onEdit: widget.canManage ? _edit : null,
      last: widget.last,
    );
  }
}

/// Окно принтера: новый (с выбором роли) или правка. Закрывается только
/// после сохранения, которое дошло до бокса; удаление — кнопкой слева внизу,
/// подтверждение спрашивает экран.
class _PrinterForm extends StatefulWidget {
  const _PrinterForm({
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
    this.canManageStations = true,
    this.canManageReceipt = true,
    this.receiptExists = false,
    required this.onSaveKitchen,
    required this.onSaveReceipt,
    this.onDelete,
  });

  /// The role of an existing printer, or the starting role of a new one.
  final PrinterRole role;
  final Printer? printer;
  final String? receiptIp;
  final int receiptPort;
  final String receiptLanguage;
  final int? receiptPaperWidth;
  final bool supportsPaperWidth;
  final String? receiptPrinterModel;
  final bool supportsPrinterModel;
  final bool supportsPrintsAll;
  final bool supportsIsBar;
  final bool isBranchDefault;
  final bool isCreating;

  /// Which roles a new printer may be saved as — a station is menu.manage,
  /// the receipt printer is settings.manage, and a user may hold either.
  final bool canManageStations;
  final bool canManageReceipt;

  /// Whether a receipt printer is already configured — a new one warns that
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
  final VoidCallback? onDelete;

  @override
  State<_PrinterForm> createState() => _PrinterFormState();
}

class _PrinterFormState extends State<_PrinterForm> {
  bool _isSaving = false;
  String? _nameError;
  String? _ipError;
  String? _portError;
  String? _saveError;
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

  @override
  void initState() {
    super.initState();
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
    _paperWidth =
        (widget.role == PrinterRole.receipt
            ? widget.receiptPaperWidth
            : widget.printer?.paperWidth) ??
        80;
    _printerModel =
        (widget.role == PrinterRole.receipt
                ? widget.receiptPrinterModel
                : widget.printer?.printerModel) ==
            'zywell'
        ? 'zywell'
        : 'xprinter';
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

    setState(() {
      _isSaving = true;
      _saveError = null;
    });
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
      // Only a save that landed closes the window.
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      // The parent has already shown the reason; here it is repeated above
      // the buttons, where the window does not hide it. The typed values
      // stay.
      if (mounted) {
        setState(() {
          _isSaving = false;
          _saveError = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
        });
      }
    }
  }

  /// Whether this user may save the role currently chosen. Hiding a role they
  /// cannot save left no way to tell a missing feature from a missing right —
  /// which is exactly how "there is no receipt option" was read.
  bool get _canSaveRole => _role == PrinterRole.receipt
      ? widget.canManageReceipt
      : widget.canManageStations;

  void _handleDelete() {
    Navigator.of(context).pop(false);
    widget.onDelete?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final receipt = _role == PrinterRole.receipt;
    const gap = SizedBox(height: AppSpace.g6);

    final title = widget.isCreating
        ? l10n.addPrinter
        : widget.role == PrinterRole.receipt
        ? (widget.isBranchDefault
              ? '${l10n.receiptPrinter} · ${l10n.receiptPrinterDefaultTag}'
              : l10n.receiptPrinter)
        : widget.printer!.name;

    return SettingsFormWindow(
      busy: _isSaving,
      title: title,
      leadingButton: widget.isCreating || widget.onDelete == null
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
          label: widget.isCreating ? l10n.addPrinter : l10n.save,
          primary: true,
          onPressed: _isSaving || !_canSaveRole ? null : _handleSave,
        ),
      ],
      children: [
        // The role is chosen only while adding — an existing printer cannot
        // move between the two, they are stored in different places.
        if (widget.isCreating) ...[
          SettingsChoice<PrinterRole>(
            label: l10n.printerRoleLabel,
            value: _role,
            onChanged: (r) => setState(() {
              _role = r;
              _nameError = null;
              _ipError = null;
              _portError = null;
            }),
            items: [
              (PrinterRole.kitchen, l10n.printerRoleKitchen),
              (PrinterRole.receipt, l10n.printerRoleReceipt),
            ],
          ),
          if (!_canSaveRole)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SettingsNote(
                l10n.needsSettingsRight,
                color: AppColors.tintInk,
              ),
            )
          else if (receipt && widget.receiptExists)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SettingsNote(
                l10n.oneReceiptPerBranch,
                color: AppColors.waitInk,
              ),
            ),
          gap,
        ],
        // A kitchen station is named; the receipt printer is the branch's
        // one and needs no name.
        if (!receipt) ...[
          SettingsTextField(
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
          gap,
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: SettingsTextField(
                label: l10n.ipAddress,
                controller: _ipController,
                hintText: '192.168.0.100',
                numeric: true,
                enabled: !_isSaving,
                errorText: _ipError,
                onChanged: (_) {
                  if (_ipError != null) setState(() => _ipError = null);
                },
              ),
            ),
            const SizedBox(width: AppSpace.g5),
            Expanded(
              child: SettingsTextField(
                label: l10n.printerPort,
                controller: _portController,
                hintText: '${Printer.defaultPort}',
                numeric: true,
                enabled: !_isSaving,
                errorText: _portError,
                onChanged: (_) {
                  if (_portError != null) setState(() => _portError = null);
                },
              ),
            ),
          ],
        ),
        // A 50 or 58 mm roll takes 32 characters a line, an 80 mm one 48. The
        // box lays every ticket out for the paper chosen here.
        if (widget.supportsPaperWidth &&
            (receipt || _ticketMode != TicketMode.screen)) ...[
          gap,
          SettingsChoice<int>(
            label: l10n.paperWidth,
            hint: l10n.paperWidthHint,
            value: _paperWidth,
            onChanged: _isSaving
                ? null
                : (v) => setState(() => _paperWidth = v),
            items: [(80, l10n.paperWidthMm(80)), (58, l10n.paperWidthMm(58))],
          ),
        ],
        if (widget.role == PrinterRole.kitchen) ...[
          gap,
          SettingsChoice<TicketMode>(
            label: l10n.ticketDestination,
            value: _ticketMode,
            onChanged: _isSaving
                ? null
                : (v) => setState(() => _ticketMode = v),
            items: [
              (TicketMode.printer, l10n.ticketModePrinter),
              (TicketMode.screen, l10n.ticketModeScreen),
              (TicketMode.both, l10n.ticketModeBoth),
            ],
          ),
        ],
        gap,
        SettingsChoice<String>(
          label: l10n.printerLanguage,
          value: _language,
          onChanged: _isSaving ? null : (v) => setState(() => _language = v),
          items: const [('tm', 'TK'), ('ru', 'RU'), ('en', 'EN')],
        ),
        // Xprinter and Zywell number their code pages differently; on the
        // wrong one a Zywell prints neither Russian nor the table's lines.
        if (widget.supportsPrinterModel &&
            (receipt || _ticketMode != TicketMode.screen)) ...[
          gap,
          SettingsChoice<String>(
            label: l10n.printerModel,
            hint: l10n.printerModelHint,
            value: _printerModel,
            onChanged: _isSaving
                ? null
                : (v) => setState(() => _printerModel = v),
            items: const [('xprinter', 'Xprinter'), ('zywell', 'Zywell')],
          ),
        ],
        if (!receipt) ...[
          gap,
          SettingsSwitch(
            label: l10n.stationActive,
            value: _isActive,
            onChanged: _isSaving ? null : (v) => setState(() => _isActive = v),
          ),
        ],
        // Стол раздачи: на него печатается каждое блюдо заказа, на какой бы
        // станции его ни готовили. Только у станции кухни и только если бокс
        // знает этот флаг.
        if (!receipt && widget.supportsPrintsAll)
          SettingsSwitch(
            label: l10n.passStationLabel,
            hint: l10n.passStationHint,
            value: _printsAll,
            onChanged: _isSaving
                ? null
                : (v) => setState(() {
                    _printsAll = v;
                    // Раздача и бар — противоположности: станция,
                    // получающая всё, не может быть «не на раздачу».
                    if (v) _isBar = false;
                  }),
          ),
        // Бар: блюда, которые готовит только он, не идут на стол раздачи.
        // Только у станции кухни и только если бокс знает этот флаг.
        if (!receipt && widget.supportsIsBar)
          SettingsSwitch(
            label: l10n.barStationLabel,
            hint: l10n.barStationHint,
            value: _isBar,
            onChanged: _isSaving
                ? null
                : (v) => setState(() {
                    _isBar = v;
                    if (v) _printsAll = false;
                  }),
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
