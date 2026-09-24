import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/settings_api_service.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/receipt_design_card.dart';

BranchSettings _settings({
  String? slogan,
  ReceiptStyles styles = const {},
  bool showQr = true,
}) => BranchSettings(
  serviceTaxPercent: 10,
  maxOrderDiscountPercent: 100,
  receiptPrinterPort: 9100,
  receiptSlogan: slogan,
  receiptStyles: styles,
  receiptShowQr: showQr,
);

/// Answers with whatever the test set up, and remembers what was asked of it.
///
/// The preview it builds applies the styling it was sent, the way the real
/// backend does — the card reads the controls' starting positions off the
/// preview, so a stub that ignored the styles would leave every drawer
/// showing the defaults no matter what was chosen.
class _StubSettings extends SettingsApiService {
  _StubSettings(this.settings);

  BranchSettings settings;

  /// What the card last asked the backend to draw, and to save.
  Map<String, Object?>? previewedWith;
  Map<String, Object?>? savedWith;
  int previews = 0;

  ReceiptPreviewLine _line(
    String text,
    ReceiptElement? element,
    ReceiptStyles styles, {
    bool bold = false,
    ReceiptSize size = ReceiptSize.normal,
  }) {
    final chosen = element == null ? null : styles[element];
    return ReceiptPreviewLine(
      text: text,
      size: element != null && element.sizeIsFree
          ? (chosen?.size ?? size)
          : size,
      bold: chosen?.bold ?? bold,
      centered: element == ReceiptElement.cafeName,
      qr: false,
      element: element,
    );
  }

  @override
  Future<BranchSettings> fetch() async => settings;

  @override
  Future<ReceiptPreview> preview({
    String? receiptSlogan,
    String? receiptAddress,
    String? receiptPhone,
    String? receiptFooter,
    ReceiptStyles? receiptStyles,
    bool? receiptShowQr,
  }) async {
    previews++;
    previewedWith = {
      'slogan': receiptSlogan,
      'styles': receiptStyles == null ? null : Map.of(receiptStyles),
      'qr': receiptShowQr,
    };
    final styles = receiptStyles ?? const <ReceiptElement, ReceiptStyle>{};
    return ReceiptPreview(
      width: 48,
      lines: [
        _line('MADO', ReceiptElement.cafeName, styles,
            bold: true, size: ReceiptSize.big),
        // No slogan, no line — the builder leaves the block out entirely
        // rather than printing an empty one, and the card leans on that.
        if ((receiptSlogan ?? '').isNotEmpty)
          _line(receiptSlogan!, ReceiptElement.slogan, styles),
        // Structure: the frame belongs to no block and carries no tag.
        _line('┌──────────────┐', null, styles),
        _line('│JEMI   244.00│', ReceiptElement.total, styles, bold: true),
        if (receiptShowQr ?? true)
          const ReceiptPreviewLine(
            text: '',
            size: ReceiptSize.normal,
            bold: false,
            centered: true,
            qr: true,
          ),
      ],
    );
  }

  @override
  Future<BranchSettings> update({
    double? serviceTaxPercent,
    int? maxOrderDiscountPercent,
    bool setReceiptPrinter = false,
    String? receiptPrinterIp,
    int? receiptPrinterPort,
    String? receiptPrinterLanguage,
    String? receiptSlogan,
    String? receiptAddress,
    String? receiptPhone,
    String? receiptFooter,
    ReceiptStyles? receiptStyles,
    bool? receiptShowLogo,
    bool? receiptShowQr,
  }) async {
    savedWith = {
      'slogan': receiptSlogan,
      'footer': receiptFooter,
      'styles': receiptStyles == null ? null : Map.of(receiptStyles),
      'logo': receiptShowLogo,
      'qr': receiptShowQr,
    };
    return settings;
  }
}

Future<_StubSettings> pump(
  WidgetTester tester, {
  BranchSettings? settings,
  bool canManage = true,
}) async {
  tester.view.physicalSize = const Size(1280, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final api = _StubSettings(settings ?? _settings());
  LanguageProvider.instance.setLanguage('ru');

  await tester.pumpWidget(
    ChangeNotifierProvider<LanguageProvider>.value(
      value: LanguageProvider.instance,
      child: MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ReceiptDesignCard(canManage: canManage, api: api),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

/// A line of the drawn paper — the one set in the receipt face, not the
/// field beside it that happens to hold the same words.
Finder paperLine(String text) => find.byWidgetPredicate(
  (widget) =>
      widget is Text &&
      widget.data == text &&
      widget.style?.fontFamily == 'ReceiptMono',
  description: 'receipt line "$text"',
);

/// The one button that styles [block], wherever it lives — beside the field
/// a manager types it into, or in the gutter against the line it prints on.
/// Each block has exactly one, which is the point.
Finder blockButton(String block) => find.byTooltip(block);

/// The gutter button beside [text]'s line.
Finder lineButton(String text) => find.descendant(
  of: find.ancestor(of: paperLine(text), matching: find.byType(Row)).first,
  matching: find.byType(InkWell),
);

/// Presses a block's button and waits for its drawer.
Future<void> openBlock(WidgetTester tester, String block) async {
  await tester.tap(blockButton(block));
  await tester.pumpAndSettle();
}

/// The weight switch inside the open drawer — not one of the card's own two,
/// which sit behind it on the same screen.
final drawerSwitch = find.descendant(
  of: find.byType(DsDrawerSheet),
  matching: find.byType(DsSwitch),
);

void main() {
  testWidgets('opens on what the branch already prints', (tester) async {
    await pump(tester, settings: _settings(slogan: 'Каждое утро — свежее'));

    expect(find.text('Каждое утро — свежее'), findsWidgets);
  });

  /// The preview is the whole point of the screen: it is drawn from the
  /// backend's own receipt builder, so what is on screen is what the paper
  /// will carry.
  testWidgets('shows the paper as the printer will set it', (tester) async {
    await pump(tester, settings: _settings(slogan: 'Привет'));

    expect(find.text('MADO'), findsOneWidget);
    expect(find.text('На бумаге'), findsOneWidget);
  });

  testWidgets('draws the QR as a block, not as its bytes', (tester) async {
    await pump(tester);
    expect(find.text('QR-код'), findsOneWidget);
  });

  testWidgets('redraws the paper when the slogan changes', (tester) async {
    final api = await pump(tester);

    await tester.enterText(find.byType(TextField).first, 'Новый слоган');
    // The preview is debounced — a round trip per keystroke would be one
    // request per letter.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(api.previewedWith?['slogan'], 'Новый слоган');
  });

  /// Nothing is saved until it is asked for: the button only appears once
  /// something has been touched, so an open screen cannot overwrite a bill.
  testWidgets('offers to save only after an edit', (tester) async {
    await pump(tester);
    expect(find.text('Сохранить'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'Слоган');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Сохранить'), findsOneWidget);
  });

  testWidgets('sends every field it shows, so nothing is half-saved', (
    tester,
  ) async {
    final api = await pump(tester);

    await tester.enterText(find.byType(TextField).first, 'Слоган');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(api.savedWith?['slogan'], 'Слоган');
    expect(api.savedWith?['qr'], true);
    expect(api.savedWith?['logo'], true);
  });

  testWidgets('a manager who may not change settings gets no save button', (
    tester,
  ) async {
    await pump(tester, canManage: false);

    expect(find.text('Сохранить'), findsNothing);
    // And the boxes are read-only rather than merely ignored.
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.enabled, isFalse);
  });

  // --- Styling a block by tapping its line -------------------------------

  testWidgets('the button beside a line opens the block behind it', (
    tester,
  ) async {
    await pump(tester);

    await openBlock(tester, 'Итого');

    expect(find.text('Итого'), findsOneWidget);
    expect(find.text('Жирный'), findsOneWidget);
  });

  /// The complaint this was built for: the total printed bold and there was
  /// no way to turn it down.
  testWidgets('turning the weight off the total is sent as that alone', (
    tester,
  ) async {
    final api = await pump(tester);

    await openBlock(tester, 'Итого');
    await tester.tap(drawerSwitch);
    await tester.pumpAndSettle();

    final styles = api.previewedWith?['styles'] as ReceiptStyles?;
    expect(styles?[ReceiptElement.total]?.bold, isFalse);
    // Only the weight: recording today's default size as well would freeze
    // it into this branch for good.
    expect(styles?[ReceiptElement.total]?.size, isNull);
  });

  testWidgets('the paper answers a switch at once, without the typing wait', (
    tester,
  ) async {
    final api = await pump(tester);
    final before = api.previews;

    await openBlock(tester, 'Итого');
    await tester.tap(drawerSwitch);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(api.previews, greaterThan(before));
  });

  /// Double width halves the columns and double height stretches the frame's
  /// verticals past the rules above and below. Rather than offering a size
  /// that would be ignored, the drawer says why there is none.
  testWidgets('a block inside the frame is offered weight but not size', (
    tester,
  ) async {
    await pump(tester);

    await openBlock(tester, 'Итого');

    expect(find.text('Жирный'), findsOneWidget);
    expect(find.text('Обычный'), findsNothing);
    expect(find.textContaining('рамке таблицы'), findsOneWidget);
  });

  testWidgets('a block that stands on its own is offered all three sizes', (
    tester,
  ) async {
    await pump(tester);

    await openBlock(tester, 'Название кафе');

    expect(find.text('Обычный'), findsOneWidget);
    expect(find.text('Высокий'), findsOneWidget);
    expect(find.text('Крупный'), findsOneWidget);
  });

  testWidgets('a size choice is sent for the block that was tapped', (
    tester,
  ) async {
    final api = await pump(tester, settings: _settings(slogan: 'Привет'));

    await openBlock(tester, 'Слоган');
    await tester.tap(find.text('Высокий'));
    await tester.pumpAndSettle();

    final styles = api.previewedWith?['styles'] as ReceiptStyles?;
    expect(styles?[ReceiptElement.slogan]?.size, ReceiptSize.tall);
    expect(styles?[ReceiptElement.slogan]?.bold, isNull);
  });

  /// The frame, the rules and the blank above the QR belong to no block.
  /// Nothing about them is the branch's to change, so they get no button —
  /// an empty gutter says that more plainly than a button that does nothing.
  testWidgets('the frame is drawn but gets no button', (tester) async {
    await pump(tester);

    expect(paperLine('┌──────────────┐'), findsOneWidget);
    expect(lineButton('┌──────────────┐'), findsNothing);
  });

  /// The paper is a picture of the paper. Prodding it should do nothing at
  /// all — that is what the gutter is for.
  testWidgets('the bill itself does not react to being tapped', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(paperLine('│JEMI   244.00│'));
    await tester.pumpAndSettle();

    expect(find.text('Жирный'), findsNothing);
  });

  /// One button to a line, exactly as tall as the line it sits beside. A
  /// button that made its row taller would pull that row's frame away from
  /// the row above it.
  testWidgets('a gutter button matches the height of its own line', (
    tester,
  ) async {
    await pump(tester, settings: _settings(slogan: 'Привет'));

    for (final text in ['MADO', '│JEMI   244.00│']) {
      expect(
        tester.getSize(lineButton(text)).height,
        tester.getSize(paperLine(text)).height,
        reason: 'the button beside "$text" is not its line\'s height',
      );
    }
  });

  /// A block whose words are typed is styled from beside the box they are
  /// typed into. A second button against the paper would be the same button
  /// twice, and the manager would wonder which one was the real one.
  testWidgets('a typed block is styled from its field, not from the paper', (
    tester,
  ) async {
    await pump(tester, settings: _settings(slogan: 'Привет'));

    expect(blockButton('Слоган'), findsOneWidget);
    expect(lineButton('Привет'), findsNothing);
  });

  /// Nothing typed, nothing printed — and a weight set on a line that does
  /// not exist is a setting a manager would never see take effect.
  testWidgets('the button by an empty field is dead until it has words', (
    tester,
  ) async {
    await pump(tester);

    await openBlock(tester, 'Слоган');
    expect(find.text('Жирный'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'Привет');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    await openBlock(tester, 'Слоган');
    expect(find.text('Жирный'), findsOneWidget);
  });

  /// One field, one block: a phone big enough to read across a counter must
  /// not drag the street address up with it.
  testWidgets('the address and the phone are styled apart', (tester) async {
    await pump(tester);

    expect(blockButton('Адрес'), findsOneWidget);
    expect(blockButton('Телефон'), findsOneWidget);
  });

  /// Only a block the branch has actually spoken about has something to put
  /// back, so that is the only one offered the way out.
  testWidgets('a block left alone is not offered a reset', (tester) async {
    await pump(tester);

    await openBlock(tester, 'Итого');
    expect(find.text('Вернуть как было'), findsNothing);
  });

  testWidgets('a changed block can be put back the way it came', (
    tester,
  ) async {
    final api = await pump(
      tester,
      settings: _settings(
        styles: {ReceiptElement.total: const ReceiptStyle(bold: false)},
      ),
    );

    await openBlock(tester, 'Итого');
    await tester.tap(find.text('Вернуть как было'));
    await tester.pumpAndSettle();

    final styles = api.previewedWith?['styles'] as ReceiptStyles?;
    expect(styles?.containsKey(ReceiptElement.total), isFalse);
  });

  testWidgets('a manager who may not change settings gets no buttons', (
    tester,
  ) async {
    await pump(tester, canManage: false);

    expect(paperLine('│JEMI   244.00│'), findsOneWidget);
    expect(lineButton('│JEMI   244.00│'), findsNothing);
  });
}
