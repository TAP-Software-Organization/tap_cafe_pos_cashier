import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../screens/system_settings/shared/settings_card.dart';
import '../l10n/app_localizations.dart';
import '../services/settings_api_service.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// What a branch prints around the order on a guest's bill.
///
/// A thermal printer sets its own font at a fixed 48 characters to the line,
/// so there is nothing here about typefaces or point sizes. What a manager
/// can actually change is the words, which blocks print, where they print,
/// and — per block — the weight and size the printer's own font can take.
///
/// The left is the bill in three parts, in the order the roll comes out of
/// the printer: what is above the order, the framed table, and what is below
/// the figures. One part is open at a time and everything in it is set
/// there, so a manager fixing the foot of the bill is not reading past the
/// header to do it.
///
/// The slogan, the address and the phone appear in both the top part and the
/// bottom one, because either is a reasonable place for them and some cafes
/// want both. They are one set of words with a switch at each end rather
/// than two sets: a cafe has one address, and a second copy of it is a way
/// to end up with two different ones on the same bill.
///
/// The paper on the right is built by the backend's own receipt builder and
/// shown as the printer would set it. Rendering it here a second way would
/// be a preview that starts lying the moment either side changes, and the
/// manager would only find out on paper in front of a guest.
class ReceiptDesignCard extends StatefulWidget {
  const ReceiptDesignCard({super.key, required this.canManage, this.api});

  final bool canManage;

  /// Injected by tests; the screen lets it build its own.
  final SettingsApiService? api;

  @override
  State<ReceiptDesignCard> createState() => _ReceiptDesignCardState();
}

class _ReceiptDesignCardState extends State<ReceiptDesignCard> {
  late final _api = widget.api ?? SettingsApiService();

  final _slogan = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _footer = TextEditingController();

  /// Only the blocks this branch has actually changed. Blocks that are not
  /// in here keep whatever the receipt decides, now and after the receipt
  /// changes — which is why the console never writes a full map.
  ReceiptStyles _styles = {};
  ReceiptPlacement _placement = {};

  bool _showLogo = true;
  bool _showQr = true;

  ReceiptPreview? _preview;
  bool _loading = true;
  bool _saving = false;
  bool _dirty = false;
  String? _error;

  /// Which part of the bill is open. The top one to begin with: it is the
  /// part a manager comes here for, and an accordion that opens on nothing
  /// makes the screen look like it failed to load.
  _Part _open = _Part.top;

  /// Typing redraws the paper, but not on every keystroke — the preview is a
  /// round trip, and a manager writing a slogan would otherwise fire one per
  /// letter. A switch is a single decision, so that one redraws at once.
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _slogan.dispose();
    _address.dispose();
    _phone.dispose();
    _footer.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final settings = await _api.fetch();
      if (!mounted) return;
      _slogan.text = settings.receiptSlogan ?? '';
      _address.text = settings.receiptAddress ?? '';
      _phone.text = settings.receiptPhone ?? '';
      _footer.text = settings.receiptFooter ?? '';
      setState(() {
        _styles = Map.of(settings.receiptStyles);
        _placement = Map.of(settings.receiptPlacement);
        _showLogo = settings.receiptShowLogo;
        _showQr = settings.receiptShowQr;
        _loading = false;
        _dirty = false;
      });
      await _refreshPreview();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = apiErrorMessage(error);
      });
    }
  }

  void _touched() {
    setState(() => _dirty = true);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _refreshPreview);
  }

  /// One deliberate tap, so the paper answers at once rather than in 400ms —
  /// the manager is looking straight at the thing they just changed.
  void _decided() {
    setState(() => _dirty = true);
    _debounce?.cancel();
    unawaited(_refreshPreview());
  }

  Future<void> _refreshPreview() async {
    try {
      final preview = await _api.preview(
        receiptSlogan: _slogan.text,
        receiptAddress: _address.text,
        receiptPhone: _phone.text,
        receiptFooter: _footer.text,
        receiptStyles: _styles,
        receiptPlacement: _placement,
        receiptShowQr: _showQr,
      );
      if (!mounted) return;
      setState(() => _preview = preview);
    } catch (_) {
      // A preview that cannot be built is not worth an error banner over the
      // fields the manager is typing into — the paper simply keeps the last
      // good picture.
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _api.update(
        receiptSlogan: _slogan.text,
        receiptAddress: _address.text,
        receiptPhone: _phone.text,
        receiptFooter: _footer.text,
        receiptStyles: _styles,
        receiptPlacement: _placement,
        receiptShowLogo: _showLogo,
        receiptShowQr: _showQr,
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _dirty = false;
      });
      final l10n = l10nOfRead(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.receiptSaved)));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _dirty = false;
        _error = apiErrorMessage(error);
      });
    }
  }

  /// Record one setting for one block, leaving the block's other setting as
  /// it was — set or unset. [clear] puts the block back the way it came.
  void _restyle(
    ReceiptElement element, {
    bool? bold,
    ReceiptSize? size,
    bool clear = false,
  }) {
    setState(() {
      if (clear) {
        _styles.remove(element);
      } else {
        final next = (_styles[element] ?? const ReceiptStyle()).copyWith(
          bold: bold,
          size: size,
        );
        if (next.isEmpty) {
          _styles.remove(element);
        } else {
          _styles[element] = next;
        }
      }
    });
    _decided();
  }

  void _place(ReceiptElement element, bool prints) {
    setState(() => _placement[element] = prints);
    _decided();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    // Содержимое — набором настроек, без белой панели; «Сохранить» чёрная:
    // красное на экране — одно.
    return SettingsPanel(
      title: l10n.receiptDesign,
      subtitle: l10n.receiptDesignSub,
      trailing: widget.canManage && _dirty && !_loading
          ? SettingsButton(
              label: l10n.save,
              primary: true,
              onPressed: _saving ? null : _save,
            )
          : null,
      child: _loading
          ? const Padding(
              padding: EdgeInsets.all(AppSpace.s8),
              child: Center(child: CircularProgressIndicator()),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final parts = _parts(l10n);
                final paper = _paper(l10n);

                // Side by side on a till, stacked on a narrow tablet held
                // upright — the paper is useless if it pushes the sections
                // off the screen.
                if (constraints.maxWidth < 900) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      parts,
                      const SizedBox(height: AppSpace.s5),
                      paper,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: parts),
                    const SizedBox(width: AppSpace.s6),
                    SizedBox(width: 520, child: paper),
                  ],
                );
              },
            ),
    );
  }

  // --- The bill in three parts -------------------------------------------

  Widget _parts(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          Text(
            _error!,
            style: AppStyle.paraSm.copyWith(color: AppColors.textError),
          ),
          const SizedBox(height: AppSpace.s4),
        ],
        _section(
          part: _Part.top,
          title: l10n.receiptSectionTop,
          subtitle: l10n.receiptSectionTopSub,
          children: [
            _switchRow(
              label: l10n.receiptShowLogo,
              value: _showLogo,
              onChanged: (value) {
                setState(() => _showLogo = value);
                _decided();
              },
            ),
            _styleRow(l10n, ReceiptElement.cafeName),
            _wordsRow(
              l10n,
              ReceiptElement.slogan,
              _slogan,
              l10n.receiptSlogan,
              l10n.receiptSloganHint,
              80,
            ),
            _wordsRow(
              l10n,
              ReceiptElement.address,
              _address,
              l10n.receiptAddressField,
              l10n.receiptAddressHint,
              120,
            ),
            _wordsRow(
              l10n,
              ReceiptElement.phone,
              _phone,
              l10n.receiptPhoneField,
              null,
              40,
            ),
            _styleRow(l10n, ReceiptElement.order),
            _styleRow(l10n, ReceiptElement.stamp),
          ],
        ),
        const SizedBox(height: AppSpace.s3),
        _section(
          part: _Part.table,
          title: l10n.receiptSectionTable,
          subtitle: l10n.receiptSectionTableSub,
          children: [
            _styleRow(l10n, ReceiptElement.tableHeader),
            _styleRow(l10n, ReceiptElement.items),
            _styleRow(l10n, ReceiptElement.summary),
            _styleRow(l10n, ReceiptElement.total),
          ],
        ),
        const SizedBox(height: AppSpace.s3),
        _section(
          part: _Part.bottom,
          title: l10n.receiptSectionBottom,
          subtitle: l10n.receiptSectionBottomSub,
          children: [
            _wordsRow(
              l10n,
              ReceiptElement.sloganBottom,
              _slogan,
              l10n.receiptSlogan,
              l10n.receiptSloganHint,
              80,
              echoesTop: true,
            ),
            _wordsRow(
              l10n,
              ReceiptElement.addressBottom,
              _address,
              l10n.receiptAddressField,
              l10n.receiptAddressHint,
              120,
              echoesTop: true,
            ),
            _wordsRow(
              l10n,
              ReceiptElement.phoneBottom,
              _phone,
              l10n.receiptPhoneField,
              null,
              40,
              echoesTop: true,
            ),
            _switchRow(
              label: l10n.receiptShowQr,
              value: _showQr,
              onChanged: (value) {
                setState(() => _showQr = value);
                _decided();
              },
            ),
            _styleRow(l10n, ReceiptElement.qrCaption),
            _wordsRow(
              l10n,
              ReceiptElement.footer,
              _footer,
              l10n.receiptFooterField,
              l10n.receiptFooterHint,
              160,
              movable: false,
            ),
          ],
        ),
      ],
    );
  }

  Widget _section({
    required _Part part,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    final open = _open == part;

    return Container(
      // Часть чека — мягкая серая плашка без рамки, как поля набора.
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            // One part open at a time. Three open at once is the long list
            // the sections were there to break up.
            onTap: () => setState(() => _open = open ? _Part.none : part),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s4,
                vertical: AppSpace.s3,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: AppStyle.labelSm.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    open ? Icons.expand_less : Icons.expand_more,
                    size: 22,
                    color: AppColors.textTertiary,
                  ),
                ],
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s4,
                0,
                AppSpace.s4,
                AppSpace.s4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
        ],
      ),
    );
  }

  // --- Rows ---------------------------------------------------------------

  Widget _switchRow({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppStyle.paraSm)),
          DsSwitch(
            value: value,
            semanticLabel: label,
            onChanged: widget.canManage && !_saving ? onChanged : null,
          ),
        ],
      ),
    );
  }

  /// A block with no words of its own — the cafe name, the order line, the
  /// table. All there is to decide about it is how it is set.
  Widget _styleRow(AppLocalizations l10n, ReceiptElement element) {
    final line = _lineOf(element);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s3),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_blockName(l10n, element), style: AppStyle.paraSm),
                const SizedBox(height: 2),
                Text(
                  _howItIsSet(l10n, line),
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          _styleButton(l10n, element, line),
        ],
      ),
    );
  }

  /// A block the branch types the words for.
  ///
  /// A [movable] block has a switch, and the switch is for this end of the
  /// bill only: the same words can print under the cafe name, above the
  /// sign-off, or both. The last words are not movable — they are the last
  /// words.
  Widget _wordsRow(
    AppLocalizations l10n,
    ReceiptElement element,
    TextEditingController controller,
    String label,
    String? hint,
    int maxLength, {
    bool movable = true,
    bool echoesTop = false,
  }) {
    final enabled = widget.canManage && !_saving;
    final prints = !movable || receiptPrints(_placement, element);
    final line = _lineOf(element);
    final isPhone =
        element == ReceiptElement.phone ||
        element == ReceiptElement.phoneBottom;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (movable) ...[
            Row(
              children: [
                Expanded(child: Text(label, style: AppStyle.paraSm)),
                Text(
                  l10n.receiptPrintHere,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                DsSwitch(
                  value: prints,
                  semanticLabel: '$label · ${l10n.receiptPrintHere}',
                  onChanged: enabled ? (value) => _place(element, value) : null,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s2),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: DsField(
                  // The label is already on the switch row above; repeating
                  // it over the box says the same word twice.
                  label: movable ? '' : label,
                  controller: controller,
                  hintText: hint,
                  keyboardType: isPhone ? TextInputType.phone : null,
                  maxLength: maxLength,
                  enabled: enabled,
                  onChanged: (_) => _touched(),
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              _styleButton(l10n, element, line),
            ],
          ),
          // Said out loud, because a second box holding the same words looks
          // like a second address to keep up to date.
          if (echoesTop) ...[
            const SizedBox(height: AppSpace.s1),
            Text(
              l10n.receiptSameWords,
              style: AppStyle.paraXs.copyWith(color: AppColors.textFaint),
            ),
          ],
        ],
      ),
    );
  }

  /// The button that opens a block's weight and size.
  ///
  /// Live only once the block has a line on the paper. Weight set on a line
  /// that does not print is a setting a manager would set and never see take
  /// effect — which includes a block they have just switched off at this end
  /// of the bill.
  Widget _styleButton(
    AppLocalizations l10n,
    ReceiptElement element,
    ReceiptPreviewLine? line,
  ) {
    final live = widget.canManage && !_saving && line != null;

    return Tooltip(
      message: _blockName(l10n, element),
      child: SizedBox(
        width: AppLayout.touchTarget,
        height: AppLayout.touchTarget,
        child: Material(
          color: AppColors.backgroundTertiary,
          borderRadius: BorderRadius.circular(AppRadius.r10),
          child: InkWell(
            onTap: live ? () => _openStyle(element, line) : null,
            borderRadius: BorderRadius.circular(AppRadius.r10),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.r10),
                border: Border.all(color: AppColors.borderDefault),
              ),
              child: Icon(
                Icons.tune,
                size: 18,
                color: live ? AppColors.textSecondary : AppColors.textFaint,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// How a block is set right now, in words — read off the paper rather than
  /// out of [_styles], so it says what the printer would do and not what the
  /// console last wrote down.
  String _howItIsSet(AppLocalizations l10n, ReceiptPreviewLine? line) {
    if (line == null) return l10n.receiptNotPrinted;

    final parts = <String>[
      if (line.bold) l10n.receiptStyleBoldShort,
      if (line.size == ReceiptSize.tall) l10n.receiptSizeTall.toLowerCase(),
      if (line.size == ReceiptSize.big) l10n.receiptSizeBig.toLowerCase(),
    ];
    return parts.isEmpty
        ? l10n.receiptSizeNormal.toLowerCase()
        : parts.join(' · ');
  }

  /// The first line of the drawn bill that belongs to [element], or null when
  /// this branch prints no such line.
  ReceiptPreviewLine? _lineOf(ReceiptElement element) {
    for (final line in _preview?.lines ?? const <ReceiptPreviewLine>[]) {
      if (line.element == element) return line;
    }
    return null;
  }

  // --- The paper ----------------------------------------------------------

  Widget _paper(AppLocalizations l10n) {
    final preview = _preview;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.receiptPreview, style: AppStyle.paraSm),
        const SizedBox(height: AppSpace.s1),
        Text(
          l10n.receiptTapHint,
          style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
        ),
        const SizedBox(height: AppSpace.s2),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s3,
            vertical: AppSpace.s5,
          ),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.r12),
            border: Border.all(color: AppColors.borderDefault),
          ),
          child: preview == null
              ? const Center(child: CircularProgressIndicator())
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    // The roll is measured in characters, so the paper is
                    // drawn in a monospace column of exactly that many. Any
                    // other width and the framed table stops lining up.
                    width: preview.width * _cell,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final line in preview.lines) _drawn(line, l10n),
                      ],
                    ),
                  ),
                ),
        ),
        const SizedBox(height: AppSpace.s2),
        Text(
          l10n.receiptFontNote(preview?.width ?? 48),
          style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
        ),
      ],
    );
  }

  /// Width of one character cell on the drawn paper.
  ///
  /// JetBrains Mono advances 0.6em, so a cell is 0.6 of the font size. The
  /// column is sized from this rather than measured, because the frame only
  /// meets at its corners if every line is exactly [ReceiptPreview.width]
  /// cells wide.
  static const double _fontSize = 15;
  static const double _cell = _fontSize * 0.6;
  static const double _leading = 1.2;

  Widget _drawn(ReceiptPreviewLine previewLine, AppLocalizations l10n) {
    if (previewLine.qr) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
        child: Center(
          child: Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.borderDefault),
              borderRadius: BorderRadius.circular(AppRadius.r8),
            ),
            child: Text(
              l10n.receiptPreviewQr,
              style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
            ),
          ),
        ),
      );
    }

    // The printer's three sizes, drawn as the paper will carry them: TALL is
    // twice the height on the same number of columns, BIG is twice both. A
    // preview that showed TALL at normal height would hide the one thing a
    // manager needs to judge — how much roll the line eats.
    final line = Text(
      previewLine.text,
      textAlign: previewLine.centered ? TextAlign.center : TextAlign.left,
      maxLines: 1,
      softWrap: false,
      // The column is exactly as wide as the roll is in characters, and a
      // full-width line measures a hair over that once it is rasterised —
      // enough for the clip to eat the table's right-hand border and leave
      // the frame open down one side.
      overflow: TextOverflow.visible,
      style: TextStyle(
        // Bundled, and bundled for one reason: the bill draws its table with
        // box-drawing characters, Android's own monospace face has no glyphs
        // for them, and the substitute it reached for drew every rule as
        // disconnected dashes.
        fontFamily: 'ReceiptMono',
        fontSize: previewLine.size == ReceiptSize.big
            ? _fontSize * 2
            : _fontSize,
        height: _leading,
        fontWeight: previewLine.bold ? FontWeight.w700 : FontWeight.w400,
        color: AppColors.textPrimary,
      ),
    );

    if (previewLine.size != ReceiptSize.tall) return line;

    return SizedBox(
      height: _fontSize * _leading * 2,
      child: Transform.scale(
        scaleY: 2,
        alignment: Alignment.topCenter,
        child: line,
      ),
    );
  }

  /// The switches for one block.
  ///
  /// What the controls start on is read from the preview line, not from
  /// [_styles]: the line carries what the printer would actually do, which
  /// is the branch's choice where it made one and the receipt's own default
  /// everywhere else. The console never has to keep a copy of those
  /// defaults, and so cannot show a stale one.
  void _openStyle(ReceiptElement element, ReceiptPreviewLine line) {
    showDsDrawer<void>(
      context: context,
      builder: (sheetContext) => _StyleSheet(
        element: element,
        sample: line.text.trim(),
        bold: line.bold,
        size: line.size,
        sizeIsFree: element.sizeIsFree,
        changed: _styles.containsKey(element),
        onBold: (value) => _restyle(element, bold: value),
        onSize: (value) => _restyle(element, size: value),
        onReset: () {
          _restyle(element, clear: true);
          Navigator.of(sheetContext).pop();
        },
        onClose: () => Navigator.of(sheetContext).pop(),
      ),
    );
  }
}

/// Which part of the bill is open on the left.
enum _Part { none, top, table, bottom }

/// The drawer behind one block of the bill.
///
/// Its own widget with its own state so the switches move under the finger
/// straight away. The card is rebuilding at the same time — it has just
/// asked the backend for a new preview — and a drawer driven by that round
/// trip would sit on its old value until the paper came back.
class _StyleSheet extends StatefulWidget {
  const _StyleSheet({
    required this.element,
    required this.sample,
    required this.bold,
    required this.size,
    required this.sizeIsFree,
    required this.changed,
    required this.onBold,
    required this.onSize,
    required this.onReset,
    required this.onClose,
  });

  final ReceiptElement element;
  final String sample;
  final bool bold;
  final ReceiptSize size;
  final bool sizeIsFree;

  /// Whether this branch has said anything about this block. Only then is
  /// there something to put back.
  final bool changed;

  final ValueChanged<bool> onBold;
  final ValueChanged<ReceiptSize> onSize;
  final VoidCallback onReset;
  final VoidCallback onClose;

  @override
  State<_StyleSheet> createState() => _StyleSheetState();
}

class _StyleSheetState extends State<_StyleSheet> {
  late bool _bold = widget.bold;
  late ReceiptSize _size = widget.size;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return DsDrawerSheet(
      title: _blockName(l10n, widget.element),
      subtitle: widget.sample.isEmpty ? null : widget.sample,
      onClose: widget.onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          DsRow(
            children: [
              Expanded(
                child: Text(l10n.receiptStyleBold, style: AppStyle.paraSm),
              ),
              DsSwitch(
                value: _bold,
                semanticLabel: l10n.receiptStyleBold,
                onChanged: (value) {
                  setState(() => _bold = value);
                  widget.onBold(value);
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s4),
          Text(l10n.receiptStyleSize, style: AppStyle.paraSm),
          const SizedBox(height: AppSpace.s2),
          if (widget.sizeIsFree)
            DsSegment<ReceiptSize>(
              compact: true,
              value: _size,
              onChanged: (value) {
                setState(() => _size = value);
                widget.onSize(value);
              },
              items: [
                DsSegmentItem(
                  value: ReceiptSize.normal,
                  label: l10n.receiptSizeNormal,
                ),
                DsSegmentItem(
                  value: ReceiptSize.tall,
                  label: l10n.receiptSizeTall,
                ),
                DsSegmentItem(
                  value: ReceiptSize.big,
                  label: l10n.receiptSizeBig,
                ),
              ],
            )
          else
            // Said rather than shown greyed out: a disabled control invites
            // the manager to work out what they did wrong, and they did
            // nothing wrong — the frame is what will not bend.
            Text(
              l10n.receiptStyleFramedNote,
              style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
            ),
          if (widget.changed) ...[
            const SizedBox(height: AppSpace.s5),
            DsButton(
              label: l10n.receiptStyleReset,
              expand: true,
              onPressed: widget.onReset,
            ),
          ],
        ],
      ),
    );
  }
}

/// What a manager calls each block. The receipt's own key — `tableHeader`,
/// `qrCaption` — is a programmer's name for it and never reaches the screen.
///
/// A block and its copy at the other end of the bill share a name: they are
/// the same words, and the part of the screen they are read in already says
/// which end.
String _blockName(AppLocalizations l10n, ReceiptElement element) =>
    switch (element) {
      ReceiptElement.cafeName => l10n.receiptBlockName,
      ReceiptElement.slogan ||
      ReceiptElement.sloganBottom => l10n.receiptBlockSlogan,
      ReceiptElement.address ||
      ReceiptElement.addressBottom => l10n.receiptBlockAddress,
      ReceiptElement.phone ||
      ReceiptElement.phoneBottom => l10n.receiptBlockPhone,
      ReceiptElement.order => l10n.receiptBlockOrder,
      ReceiptElement.stamp => l10n.receiptBlockStamp,
      ReceiptElement.tableHeader => l10n.receiptBlockTableHeader,
      ReceiptElement.items => l10n.receiptBlockItems,
      ReceiptElement.summary => l10n.receiptBlockSummary,
      ReceiptElement.total => l10n.receiptBlockTotal,
      ReceiptElement.qrCaption => l10n.receiptBlockQrCaption,
      ReceiptElement.footer => l10n.receiptBlockFooter,
    };
