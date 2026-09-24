import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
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
/// can actually change is the words, which blocks print, and — per block —
/// the weight and size the printer's own font can take.
///
/// Styling is reached from a button, never from the paper itself: a bill
/// that reacts to being prodded is a bill a manager stops trusting as a
/// picture of the bill.
///
/// Where a block has a field of its own — the slogan, the address, the
/// phone, the last words — its button sits beside that field, because that
/// is where a manager is already looking when they decide the phone should
/// be bigger. The rest of the bill is written by the till rather than typed,
/// so those blocks keep a button in the gutter beside the line they print
/// on. Nobody has to learn that the receipt calls a block `qrCaption` and
/// find it in a list.
///
/// The preview itself is built by the backend's own receipt builder and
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
  /// in here print whatever the receipt decides, now and after the receipt
  /// changes — which is why the console never writes a full map.
  ReceiptStyles _styles = {};

  bool _showLogo = true;
  bool _showQr = true;

  ReceiptPreview? _preview;
  bool _loading = true;
  bool _saving = false;
  bool _dirty = false;
  String? _error;

  /// Typing redraws the paper, but not on every keystroke — the preview is a
  /// round trip, and a manager writing a slogan would otherwise fire one per
  /// letter. A switch in the drawer is a single decision, so that one redraws
  /// at once.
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

  Future<void> _refreshPreview() async {
    try {
      final preview = await _api.preview(
        receiptSlogan: _slogan.text,
        receiptAddress: _address.text,
        receiptPhone: _phone.text,
        receiptFooter: _footer.text,
        receiptStyles: _styles,
        receiptShowQr: _showQr,
      );
      if (!mounted) return;
      setState(() => _preview = preview);
    } catch (_) {
      // A preview that cannot be built is not worth an error banner over the
      // fields the manager is typing into — the paper below simply keeps the
      // last good picture.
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
        receiptShowLogo: _showLogo,
        receiptShowQr: _showQr,
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _dirty = false;
      });
      final l10n = l10nOf(context);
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
  /// it was — set or unset. Passing both as null clears the block entirely,
  /// which is how a manager puts it back the way it came.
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
        final current = _styles[element] ?? const ReceiptStyle();
        final next = current.copyWith(bold: bold, size: size);
        if (next.isEmpty) {
          _styles.remove(element);
        } else {
          _styles[element] = next;
        }
      }
      _dirty = true;
    });
    // One deliberate tap, so the paper answers at once rather than in
    // 400ms — the manager is looking straight at the line they changed.
    _debounce?.cancel();
    unawaited(_refreshPreview());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return DsPanel(
      title: l10n.receiptDesign,
      subtitle: l10n.receiptDesignSub,
      trailing: widget.canManage && _dirty && !_loading
          ? DsButton.primary(
              label: l10n.save,
              busy: _saving,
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
                final fields = _fields(l10n);
                final paper = _paper(l10n);

                // Side by side on a till, stacked on a narrow tablet held
                // upright — the paper is useless if it pushes the fields off
                // the screen.
                if (constraints.maxWidth < 900) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      fields,
                      const SizedBox(height: AppSpace.s5),
                      paper,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: fields),
                    const SizedBox(width: AppSpace.s6),
                    SizedBox(width: 520, child: paper),
                  ],
                );
              },
            ),
    );
  }

  Widget _fields(AppLocalizations l10n) {
    final enabled = widget.canManage && !_saving;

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
        _field(
          ReceiptElement.slogan,
          l10n,
          DsField(
            label: l10n.receiptSlogan,
            controller: _slogan,
            hintText: l10n.receiptSloganHint,
            maxLength: 80,
            enabled: enabled,
            onChanged: (_) => _touched(),
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        _field(
          ReceiptElement.address,
          l10n,
          DsField(
            label: l10n.receiptAddressField,
            controller: _address,
            hintText: l10n.receiptAddressHint,
            maxLength: 120,
            enabled: enabled,
            onChanged: (_) => _touched(),
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        _field(
          ReceiptElement.phone,
          l10n,
          DsField(
            label: l10n.receiptPhoneField,
            controller: _phone,
            keyboardType: TextInputType.phone,
            maxLength: 40,
            enabled: enabled,
            onChanged: (_) => _touched(),
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        _field(
          ReceiptElement.footer,
          l10n,
          DsField(
            label: l10n.receiptFooterField,
            controller: _footer,
            hintText: l10n.receiptFooterHint,
            maxLength: 160,
            enabled: enabled,
            onChanged: (_) => _touched(),
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        DsRow(
          children: [
            Expanded(child: Text(l10n.receiptShowLogo, style: AppStyle.paraSm)),
            DsSwitch(
              value: _showLogo,
              semanticLabel: l10n.receiptShowLogo,
              onChanged: enabled
                  ? (value) {
                      setState(() => _showLogo = value);
                      _touched();
                    }
                  : null,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s2),
        DsRow(
          children: [
            Expanded(child: Text(l10n.receiptShowQr, style: AppStyle.paraSm)),
            DsSwitch(
              value: _showQr,
              semanticLabel: l10n.receiptShowQr,
              onChanged: enabled
                  ? (value) {
                      setState(() => _showQr = value);
                      _touched();
                    }
                  : null,
            ),
          ],
        ),
      ],
    );
  }

  /// A field and, beside it, the button that styles what the field prints.
  ///
  /// The button is only live once the field has words in it. An empty slogan
  /// prints no line at all, and a weight for a line that does not exist is a
  /// setting a manager would set and never see — so there is nothing to open
  /// until they have typed something. The last words are the exception and
  /// need no special case: left empty the bill still prints its stock
  /// thank-you, so that block always has a line on the paper.
  Widget _field(ReceiptElement element, AppLocalizations l10n, DsField field) {
    final line = _lineOf(element);
    final live = widget.canManage && !_saving && line != null;

    return Row(
      // Against the box, not the label above it — the button belongs to what
      // is typed, and the label is a different height in every language.
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: field),
        const SizedBox(width: AppSpace.s2),
        Tooltip(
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
        ),
      ],
    );
  }

  /// The first line of the drawn bill that belongs to [element], or null when
  /// this branch prints no such line.
  ReceiptPreviewLine? _lineOf(ReceiptElement element) {
    for (final line in _preview?.lines ?? const <ReceiptPreviewLine>[]) {
      if (line.element == element) return line;
    }
    return null;
  }

  Widget _paper(AppLocalizations l10n) {
    final preview = _preview;
    // Which blocks have had their button drawn already, as the paper is
    // walked from the top down.
    final seen = <ReceiptElement>{};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.receiptPreview, style: AppStyle.paraSm),
        if (widget.canManage) ...[
          const SizedBox(height: AppSpace.s1),
          Text(
            l10n.receiptTapHint,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        ],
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
                    // other width and the framed table stops lining up. The
                    // gutter for the buttons is extra, outside that count.
                    width: preview.width * _cell + _gutter,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final line in preview.lines)
                          _row(
                            line,
                            preview.width,
                            // A block can run to several lines, and they need
                            // not even be next to each other: the dishes are
                            // parted by the table's own dividers. One button
                            // for the block, beside the first line of it —
                            // four identical buttons down the side of the
                            // order read as a fault, not as a choice.
                            line.element != null && seen.add(line.element!),
                            l10n,
                          ),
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

  /// The strip down the right of the paper that holds the buttons.
  static const double _gutter = 38;

  /// Blocks a manager types the words for. Their button lives beside their
  /// field; a second one against the paper would be the same button twice.
  static const _typed = {
    ReceiptElement.slogan,
    ReceiptElement.address,
    ReceiptElement.phone,
    ReceiptElement.footer,
  };

  /// One line of paper, and the button that styles the block it came from.
  ///
  /// The button is exactly as tall as the line beside it, which is what keeps
  /// the rows the same height as each other. A button that made its row
  /// taller would pull that row's `│` away from the one above it, and the
  /// table's frame would come apart at every block — which is the fault this
  /// preview was rebuilt to stop showing.
  Widget _row(
    ReceiptPreviewLine previewLine,
    int width,
    bool startsBlock,
    AppLocalizations l10n,
  ) {
    final element = previewLine.element;
    // A blank line belongs to no one worth pointing at, and structure — the
    // frame, the rules, the space above the QR — is not the branch's to
    // change. Either way the gutter stays empty there.
    final styleable =
        element != null &&
        startsBlock &&
        !_typed.contains(element) &&
        widget.canManage &&
        !previewLine.qr &&
        previewLine.text.trim().isNotEmpty;

    return Row(
      children: [
        SizedBox(width: width * _cell, child: _drawn(previewLine, l10n)),
        SizedBox(
          width: _gutter,
          height: styleable ? _lineHeight(previewLine) : null,
          child: styleable
              ? Tooltip(
                  message: _blockName(l10n, element),
                  child: InkWell(
                    onTap: () => _openStyle(element, previewLine),
                    borderRadius: BorderRadius.circular(AppRadius.r6),
                    child: Center(
                      child: Icon(
                        Icons.tune,
                        size: 15,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                )
              : null,
        ),
      ],
    );
  }

  /// How tall the drawn line is, worked out rather than measured — the button
  /// beside it has to match exactly, and asking the laid-out text would mean
  /// a second pass.
  double _lineHeight(ReceiptPreviewLine previewLine) =>
      previewLine.size == ReceiptSize.normal
      ? _fontSize * _leading
      : _fontSize * _leading * 2;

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
      // the frame open down one side. Let it paint the last character; the
      // gutter beside it has room to spare.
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

  /// The switches for one block, opened from the button beside its line.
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

/// The drawer behind one line of the bill.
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
String _blockName(AppLocalizations l10n, ReceiptElement element) =>
    switch (element) {
      ReceiptElement.cafeName => l10n.receiptBlockName,
      ReceiptElement.slogan => l10n.receiptBlockSlogan,
      ReceiptElement.address => l10n.receiptBlockAddress,
      ReceiptElement.phone => l10n.receiptBlockPhone,
      ReceiptElement.order => l10n.receiptBlockOrder,
      ReceiptElement.stamp => l10n.receiptBlockStamp,
      ReceiptElement.tableHeader => l10n.receiptBlockTableHeader,
      ReceiptElement.items => l10n.receiptBlockItems,
      ReceiptElement.summary => l10n.receiptBlockSummary,
      ReceiptElement.total => l10n.receiptBlockTotal,
      ReceiptElement.qrCaption => l10n.receiptBlockQrCaption,
      ReceiptElement.footer => l10n.receiptBlockFooter,
    };
