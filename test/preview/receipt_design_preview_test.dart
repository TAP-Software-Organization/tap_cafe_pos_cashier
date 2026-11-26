@Tags(['preview'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/settings_api_service.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/widgets/receipt_design_card.dart';

/// Real type in the picture: `flutter test` ships only the box font.
Future<void> _loadFonts() async {
  final loader = FontLoader('InterDisplay');
  for (final path in const [
    'assets/fonts/inter/InterDisplay-Regular.ttf',
    'assets/fonts/inter/InterDisplay-Medium.ttf',
    'assets/fonts/inter/InterDisplay-SemiBold.ttf',
    'assets/fonts/inter/InterDisplay-Bold.ttf',
  ]) {
    loader.addFont(
      File(path).readAsBytes().then((b) => ByteData.view(b.buffer)),
    );
  }
  await loader.load();

  // The paper column, in the face the app ships rather than whatever the
  // machine running the test calls "monospace". That substitution is the
  // bug this font was added for: the system's stand-in has no box-drawing
  // glyphs and drew every rule of the table as disconnected dashes.
  final mono = FontLoader('ReceiptMono');
  for (final path in const [
    'assets/fonts/receipt/JetBrainsMono-Regular.ttf',
    'assets/fonts/receipt/JetBrainsMono-Bold.ttf',
  ]) {
    mono.addFont(File(path).readAsBytes().then((b) => ByteData.view(b.buffer)));
  }
  await mono.load();

  // The gutter's buttons are Material glyphs, and `flutter test` does not
  // load that font either — without it the picture shows empty squares where
  // the buttons are, which is the one thing this golden is being taken for.
  // Only where the SDK's copy is where it usually is; a box without it gets
  // squares rather than a failing test.
  // Found by walking up from the test runner rather than by a fixed path:
  // the runner lives several directories deep inside the SDK's cache and how
  // deep depends on the platform it was built for.
  for (
    var dir = File(Platform.resolvedExecutable).parent;
    dir.path != dir.parent.path;
    dir = dir.parent
  ) {
    final icons = File('${dir.path}/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final loader = FontLoader('MaterialIcons');
      loader.addFont(icons.readAsBytes().then((b) => ByteData.view(b.buffer)));
      await loader.load();
      break;
    }
  }
}

/// The very lines the backend's builder produced for this sample, copied
/// from a live call so the picture is the real layout and not a guess.
const _lines = [
  ('MADO', 'BIG', true, true, ReceiptElement.cafeName),
  // The field holds an em dash; the roll has no glyph for one, so what
  // the builder emitted — and what the paper shows — is a hyphen.
  ('Her ertir - täze nahar', 'TALL', false, true, ReceiptElement.slogan),
  (
    'Aşgabat, Bitarap Türkmenistan 42',
    'NORMAL',
    false,
    true,
    ReceiptElement.address,
  ),
  ('+993 12 34 56 78', 'NORMAL', false, true, ReceiptElement.phone),
  ('Sargyt #108  Stol 4', 'TALL', false, true, ReceiptElement.order),
  ('24.09.2026 11:18', 'NORMAL', false, true, ReceiptElement.stamp),
  (
    '================================================',
    'NORMAL',
    false,
    false,
    null,
  ),
  (
    '┌─────────────────────┬─────┬────────┬─────────┐',
    'NORMAL',
    false,
    false,
    null,
  ),
  (
    '│ Ady                 │ San │ Bahasy │    Jemi │',
    'NORMAL',
    true,
    false,
    ReceiptElement.tableHeader,
  ),
  (
    '├─────────────────────┼─────┼────────┼─────────┤',
    'NORMAL',
    false,
    false,
    null,
  ),
  (
    '│ Plov                │   2 │  86.00 │  172.00 │',
    'NORMAL',
    false,
    false,
    ReceiptElement.items,
  ),
  (
    '│   Sogansyz          │     │        │         │',
    'NORMAL',
    false,
    false,
    ReceiptElement.items,
  ),
  (
    '├─────────────────────┼─────┼────────┼─────────┤',
    'NORMAL',
    false,
    false,
    null,
  ),
  (
    '│ Cay                 │   3 │  24.00 │   72.00 │',
    'NORMAL',
    false,
    false,
    ReceiptElement.items,
  ),
  (
    '├─────────────────────┼─────┴────────┴─────────┤',
    'NORMAL',
    false,
    false,
    null,
  ),
  (
    '│ Aralyk jemi         │                 244.00 │',
    'NORMAL',
    false,
    false,
    ReceiptElement.summary,
  ),
  (
    '├─────────────────────┼────────────────────────┤',
    'NORMAL',
    false,
    false,
    null,
  ),
  (
    '│ Hyzmat 10%          │                  24.40 │',
    'NORMAL',
    false,
    false,
    ReceiptElement.summary,
  ),
  (
    '├─────────────────────┼────────────────────────┤',
    'NORMAL',
    false,
    false,
    null,
  ),
  (
    '│ JEMI                │             268.40 m │',
    'NORMAL',
    true,
    false,
    ReceiptElement.total,
  ),
  (
    '└─────────────────────┴────────────────────────┘',
    'NORMAL',
    false,
    false,
    null,
  ),
];

class _Stub extends SettingsApiService {
  @override
  Future<BranchSettings> fetch() async => const BranchSettings(
    serviceTaxPercent: 10,
    maxOrderDiscountPercent: 100,
    receiptPrinterPort: 9100,
    receiptSlogan: 'Her ertir — täze nahar',
    receiptAddress: 'Aşgabat, Bitarap Türkmenistan 42',
    receiptPhone: '+993 12 34 56 78',
    receiptFooter: 'Sag boluň! Ýene geliň',
    receiptStyles: {
      ReceiptElement.slogan: ReceiptStyle(size: ReceiptSize.tall),
      ReceiptElement.phoneBottom: ReceiptStyle(
        bold: true,
        size: ReceiptSize.tall,
      ),
    },
    receiptPlacement: {ReceiptElement.phoneBottom: true},
  );

  @override
  Future<ReceiptPreview> preview({
    String? receiptSlogan,
    String? receiptAddress,
    String? receiptPhone,
    String? receiptFooter,
    ReceiptStyles? receiptStyles,
    ReceiptPlacement? receiptPlacement,
    bool? receiptShowQr,
  }) async => ReceiptPreview(
    width: 48,
    lines: [
      for (final (text, size, bold, centered, element) in _lines)
        ReceiptPreviewLine(
          text: text,
          size: ReceiptSize.fromWire(size),
          bold: bold,
          centered: centered,
          qr: false,
          element: element,
        ),
      const ReceiptPreviewLine(
        text: '',
        size: ReceiptSize.normal,
        bold: false,
        centered: true,
        qr: true,
      ),
      // The same number again at the foot of the bill — the branch put it
      // in both halves, which is the thing this picture is here to show.
      const ReceiptPreviewLine(
        text: '+993 12 34 56 78',
        size: ReceiptSize.tall,
        bold: true,
        centered: true,
        qr: false,
        element: ReceiptElement.phoneBottom,
      ),
      const ReceiptPreviewLine(
        text: 'Sag boluň! Ýene geliň',
        size: ReceiptSize.normal,
        bold: false,
        centered: true,
        qr: false,
        element: ReceiptElement.footer,
      ),
    ],
  );
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('receipt design', (tester) async {
    tester.view.physicalSize = const Size(1400, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    LanguageProvider.instance.setLanguage('ru');

    await tester.pumpWidget(
      ChangeNotifierProvider<LanguageProvider>.value(
        value: LanguageProvider.instance,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('ru'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            backgroundColor: AppColors.backgroundDefault,
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: ReceiptDesignCard(canManage: true, api: _Stub()),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('receipt_design.png'),
    );
  });
}
