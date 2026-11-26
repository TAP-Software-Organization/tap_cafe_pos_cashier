import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/receipt_logo_api_service.dart';
import 'package:tap_console/widgets/receipt_logo_card.dart';

/// A 1×1 PNG — enough for Image.memory to have something real to decode.
final _pixel = Uint8List.fromList([
  0x89,
  0x50,
  0x4e,
  0x47,
  0x0d,
  0x0a,
  0x1a,
  0x0a,
  0x00,
  0x00,
  0x00,
  0x0d,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1f,
  0x15,
  0xc4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0a,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9c,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0d,
  0x0a,
  0x2d,
  0xb4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4e,
  0x44,
  0xae,
  0x42,
  0x60,
  0x82,
]);

class _StubLogo extends ReceiptLogoApiService {
  _StubLogo(this.logo);

  ReceiptLogo? logo;
  bool cleared = false;

  @override
  Future<ReceiptLogo?> fetch() async => logo;

  @override
  Future<void> clear() async {
    cleared = true;
    logo = null;
  }
}

Future<void> pump(
  WidgetTester tester, {
  ReceiptLogo? logo,
  bool canManage = true,
}) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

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
            child: ReceiptLogoCard(canManage: canManage, api: _StubLogo(logo)),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('says plainly when the bill has no logo', (tester) async {
    await pump(tester);

    expect(find.text('Логотипа на чеке нет'), findsOneWidget);
    // And what kind of file to bring, before anyone picks the wrong one.
    expect(find.textContaining('чёрный на белом'), findsOneWidget);
    expect(find.text('Выбрать файл'), findsOneWidget);
  });

  testWidgets('shows the logo as paper will show it, with its size', (
    tester,
  ) async {
    await pump(
      tester,
      logo: ReceiptLogo(preview: _pixel, width: 384, height: 96),
    );

    // The dots, not the pixels of the file somebody picked.
    expect(find.textContaining('384×96'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Заменить'), findsOneWidget);
    expect(find.text('Убрать'), findsOneWidget);
  });

  testWidgets('someone who cannot change settings only looks', (tester) async {
    await pump(
      tester,
      logo: ReceiptLogo(preview: _pixel, width: 384, height: 96),
      canManage: false,
    );

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Заменить'), findsNothing);
    expect(find.text('Убрать'), findsNothing);
  });
}
