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
  String? address,
  String? phone,
  ReceiptStyles styles = const {},
  ReceiptPlacement placement = const {},
  bool showQr = true,
}) => BranchSettings(
  serviceTaxPercent: 10,
  maxOrderDiscountPercent: 100,
  receiptPrinterPort: 9100,
  receiptSlogan: slogan,
  receiptAddress: address,
  receiptPhone: phone,
  receiptStyles: styles,
  receiptPlacement: placement,
  receiptShowQr: showQr,
);

/// Answers with whatever the test set up, and remembers what was asked of it.
///
/// The preview it builds honours both the styling and the placement it was
/// sent, the way the real builder does. The card reads the state of every row
/// off the preview, so a stub that ignored either would leave the screen
/// showing defaults no matter what was chosen.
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
    ReceiptPlacement? receiptPlacement,
    bool? receiptShowQr,
  }) async {
    previews++;
    previewedWith = {
      'slogan': receiptSlogan,
      'styles': receiptStyles == null ? null : Map.of(receiptStyles),
      'placement': receiptPlacement == null ? null : Map.of(receiptPlacement),
      'qr': receiptShowQr,
    };
    final styles = receiptStyles ?? const <ReceiptElement, ReceiptStyle>{};
    final placement = receiptPlacement ?? const <ReceiptElement, bool>{};

    // Words a branch has not written print nowhere, and a block switched off
    // at one end of the bill prints only at the other.
    final lines = <ReceiptPreviewLine>[
      _line(
        'MADO',
        ReceiptElement.cafeName,
        styles,
        bold: true,
        size: ReceiptSize.big,
      ),
    ];

    void movable(ReceiptElement element, String? text) {
      if ((text ?? '').isEmpty) return;
      if (!receiptPrints(placement, element)) return;
      lines.add(_line(text!, element, styles));
    }

    movable(ReceiptElement.slogan, receiptSlogan);
    movable(ReceiptElement.address, receiptAddress);
    movable(ReceiptElement.phone, receiptPhone);
    // Structure: the frame belongs to no block and carries no tag.
    lines.add(_line('┌──────────────┐', null, styles));
    lines.add(
      _line('│JEMI   244.00│', ReceiptElement.total, styles, bold: true),
    );
    movable(ReceiptElement.sloganBottom, receiptSlogan);
    movable(ReceiptElement.addressBottom, receiptAddress);
    movable(ReceiptElement.phoneBottom, receiptPhone);
    if (receiptShowQr ?? true) {
      lines.add(
        const ReceiptPreviewLine(
          text: '',
          size: ReceiptSize.normal,
          bold: false,
          centered: true,
          qr: true,
        ),
      );
    }

    return ReceiptPreview(width: 48, lines: lines);
  }

  @override
  Future<BranchSettings> update({
    double? serviceTaxPercent,
    int? maxOrderDiscountPercent,
    double? bookingFee,
    bool setMenuPassword = false,
    String? menuPassword,
    bool setReceiptPrinter = false,
    String? receiptPrinterIp,
    int? receiptPrinterPort,
    String? receiptPrinterLanguage,
    int? receiptPaperWidth,
    String? receiptPrinterModel,
    String? receiptSlogan,
    String? receiptAddress,
    String? receiptPhone,
    String? receiptFooter,
    ReceiptStyles? receiptStyles,
    ReceiptPlacement? receiptPlacement,
    bool? receiptShowLogo,
    bool? receiptShowQr,
    double? deliveryFee,
    double? minOrder,
    bool setFreeDeliveryFrom = false,
    double? freeDeliveryFrom,
    int? deliveryEtaMin,
    int? deliveryEtaMax,
    bool? deliveryFeeToCafe,
    double? deliveryRadiusKm,
    double? courierFee,
    bool? dineInEnabled,
    bool? deliveryEnabled,
    bool? takeawayEnabled,
    bool setOrdersPausedUntil = false,
    DateTime? ordersPausedUntil,
    bool? acceptsReservations,
    bool? allowsPreorder,
    int? bookingSlotMinutes,
    int? bookingHorizonDays,
    int? tableHoldMinutes,
    int? lastSeatingMinutes,
    List<SpecialDay>? specialDays,
    int? kitchenCancelMinutes,
    bool? waiterCanCancelAccepted,
    int? delayPercent,
  }) async {
    savedWith = {
      'slogan': receiptSlogan,
      'footer': receiptFooter,
      'styles': receiptStyles == null ? null : Map.of(receiptStyles),
      'placement': receiptPlacement == null ? null : Map.of(receiptPlacement),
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
  tester.view.physicalSize = const Size(1280, 2200);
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

/// A line of the drawn paper — the one set in the receipt face, not a field
/// on the left that happens to hold the same words.
Finder paperLine(String text) => find.byWidgetPredicate(
  (widget) =>
      widget is Text &&
      widget.data == text &&
      widget.style?.fontFamily == 'ReceiptMono',
  description: 'receipt line "$text"',
);

/// Opens one of the three parts of the bill. Only one is open at a time, so
/// every row finder below is scoped by whichever part was opened last.
Future<void> openPart(WidgetTester tester, String title) async {
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
}

/// The one button that styles [block] inside the open part.
Finder blockButton(String block) => find.byTooltip(block);

/// Presses a block's button and waits for its drawer.
Future<void> openBlock(WidgetTester tester, String block) async {
  await tester.tap(blockButton(block));
  await tester.pumpAndSettle();
}

/// The "print here" switch on a row, found through the row's own label.
Finder printSwitch(String label) =>
    find.bySemanticsLabel('$label · Печатать здесь');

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

    expect(paperLine('MADO'), findsOneWidget);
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
    expect(api.savedWith?['placement'], isNotNull);
  });

  testWidgets('a manager who may not change settings gets no save button', (
    tester,
  ) async {
    await pump(tester, canManage: false);

    expect(find.text('Сохранить'), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.enabled, isFalse);
  });

  // --- The bill in three parts -------------------------------------------

  /// The roll comes out of the printer in this order, and the screen is read
  /// in the same one.
  testWidgets('shows the bill as three parts, in the order it prints', (
    tester,
  ) async {
    await pump(tester);

    for (final part in ['Верх', 'Таблица', 'Низ']) {
      expect(find.text(part), findsOneWidget, reason: 'нет секции «$part»');
    }
  });

  testWidgets('opens one part at a time', (tester) async {
    await pump(tester);

    // The top part opens on arrival, so the table's blocks are not shown.
    expect(blockButton('Название кафе'), findsOneWidget);
    expect(blockButton('Итого'), findsNothing);

    await openPart(tester, 'Таблица');

    expect(blockButton('Итого'), findsOneWidget);
    expect(blockButton('Название кафе'), findsNothing);
  });

  testWidgets('a part that is open can be shut again', (tester) async {
    await pump(tester);
    expect(blockButton('Название кафе'), findsOneWidget);

    await openPart(tester, 'Верх');

    expect(blockButton('Название кафе'), findsNothing);
  });

  // --- Styling a block ----------------------------------------------------

  testWidgets('the button beside a block opens it', (tester) async {
    await pump(tester);
    await openPart(tester, 'Таблица');

    await openBlock(tester, 'Итого');

    expect(find.text('Жирный'), findsOneWidget);
  });

  /// The complaint this was built for: the total printed bold and there was
  /// no way to turn it down.
  testWidgets('turning the weight off the total is sent as that alone', (
    tester,
  ) async {
    final api = await pump(tester);
    await openPart(tester, 'Таблица');
    await openBlock(tester, 'Итого');

    await tester.tap(
      find.descendant(
        of: find.byType(DsDrawerSheet),
        matching: find.byType(DsSwitch),
      ),
    );
    await tester.pumpAndSettle();

    final styles = api.previewedWith?['styles'] as ReceiptStyles?;
    expect(styles?[ReceiptElement.total]?.bold, isFalse);
    // Only the weight: recording today's default size as well would freeze
    // it into this branch for good.
    expect(styles?[ReceiptElement.total]?.size, isNull);
  });

  /// Double width halves the columns and double height stretches the frame's
  /// verticals past the rules above and below. Rather than offering a size
  /// that would be ignored, the drawer says why there is none.
  testWidgets('a block inside the frame is offered weight but not size', (
    tester,
  ) async {
    await pump(tester);
    await openPart(tester, 'Таблица');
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

  /// The paper is a picture of the paper. Prodding it should do nothing at
  /// all — everything is set from the parts on the left.
  testWidgets('the bill itself does not react to being tapped', (tester) async {
    await pump(tester);

    await tester.tap(paperLine('│JEMI   244.00│'));
    await tester.pumpAndSettle();

    expect(find.text('Жирный'), findsNothing);
  });

  testWidgets('a block left alone is not offered a reset', (tester) async {
    await pump(tester);
    await openPart(tester, 'Таблица');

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
    await openPart(tester, 'Таблица');

    await openBlock(tester, 'Итого');
    await tester.tap(find.text('Вернуть как было'));
    await tester.pumpAndSettle();

    final styles = api.previewedWith?['styles'] as ReceiptStyles?;
    expect(styles?.containsKey(ReceiptElement.total), isFalse);
  });

  testWidgets('a manager who may not change settings gets no live buttons', (
    tester,
  ) async {
    await pump(tester, canManage: false);

    await openBlock(tester, 'Название кафе');

    expect(find.text('Жирный'), findsNothing);
  });

  // --- Where the branch's own words print ---------------------------------

  /// One set of words, a switch at each end of the bill. A cafe has one
  /// address, and a second copy of it is a way to end up with two.
  testWidgets('the same words stand in both parts and change together', (
    tester,
  ) async {
    await pump(tester, settings: _settings(address: 'Гарашсызлык 12'));

    expect(find.widgetWithText(TextField, 'Гарашсызлык 12'), findsOneWidget);

    await openPart(tester, 'Низ');

    // The same words, in the bottom part's own box.
    expect(find.widgetWithText(TextField, 'Гарашсызлык 12'), findsOneWidget);
    expect(find.textContaining('меняются вместе'), findsWidgets);
  });

  testWidgets('a block can be moved to the foot of the bill', (tester) async {
    final api = await pump(tester, settings: _settings(phone: '+993 12'));

    await tester.tap(printSwitch('Телефон'));
    await tester.pumpAndSettle();

    await openPart(tester, 'Низ');
    await tester.tap(printSwitch('Телефон'));
    await tester.pumpAndSettle();

    final placement = api.previewedWith?['placement'] as ReceiptPlacement?;
    expect(placement?[ReceiptElement.phone], isFalse);
    expect(placement?[ReceiptElement.phoneBottom], isTrue);
    // Gone from the head of the bill, printed once at its foot.
    expect(paperLine('+993 12'), findsOneWidget);
  });

  testWidgets('a block can print in both halves at once', (tester) async {
    await pump(tester, settings: _settings(address: 'Гарашсызлык 12'));

    await openPart(tester, 'Низ');
    await tester.tap(printSwitch('Адрес'));
    await tester.pumpAndSettle();

    // Two lines of the same words, one in each half.
    expect(paperLine('Гарашсызлык 12'), findsNWidgets(2));
  });

  /// The two copies are separate blocks precisely so they can be set apart:
  /// a phone big enough to read across a counter at the foot of the bill,
  /// and the same number quietly under the name.
  testWidgets('the two copies of a block are styled apart', (tester) async {
    final api = await pump(tester, settings: _settings(phone: '+993 12'));

    await openPart(tester, 'Низ');
    await tester.tap(printSwitch('Телефон'));
    await tester.pumpAndSettle();
    await openBlock(tester, 'Телефон');
    await tester.tap(find.text('Высокий'));
    await tester.pumpAndSettle();

    final styles = api.previewedWith?['styles'] as ReceiptStyles?;
    expect(styles?[ReceiptElement.phoneBottom]?.size, ReceiptSize.tall);
    expect(styles?.containsKey(ReceiptElement.phone), isFalse);
  });

  /// Weight set on a line that does not print is a setting a manager would
  /// set and never see take effect.
  testWidgets('the button on a block switched off here is dead', (
    tester,
  ) async {
    await pump(tester, settings: _settings(phone: '+993 12'));

    await openPart(tester, 'Низ');
    // Nothing placed at the foot yet, so there is no line to style.
    await openBlock(tester, 'Телефон');
    expect(find.text('Жирный'), findsNothing);

    await tester.tap(printSwitch('Телефон'));
    await tester.pumpAndSettle();
    await openBlock(tester, 'Телефон');
    expect(find.text('Жирный'), findsOneWidget);
  });

  /// The last words are the last words. There is no other end of the bill to
  /// move them to, so they get no switch.
  testWidgets('the last words are not offered a place to move to', (
    tester,
  ) async {
    await pump(tester);
    await openPart(tester, 'Низ');

    expect(find.text('Последние слова'), findsOneWidget);
    expect(printSwitch('Последние слова'), findsNothing);
  });
}
