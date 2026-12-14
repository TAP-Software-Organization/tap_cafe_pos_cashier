@Tags(['preview'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/cash_movements_api_service.dart';
import 'package:tap_console/widgets/cash_desks_sheet.dart';
import 'package:tap_console/widgets/till_cash_sheet.dart';

/// «Кассы и переводы» на кассе (бокс 1.1.35): как выглядят листы.
///
///   Перерисовать: flutter test test/preview/cash_desks_preview_test.dart --run-skipped --update-goldens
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
  for (
    var dir = File(Platform.resolvedExecutable).parent;
    dir.path != dir.parent.path;
    dir = dir.parent
  ) {
    final icons = File('${dir.path}/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final glyphs = FontLoader('MaterialIcons');
      glyphs.addFont(icons.readAsBytes().then((b) => ByteData.view(b.buffer)));
      await glyphs.load();
      break;
    }
  }
}

const _desks = [
  CashDesk(
    id: 'safe',
    name: 'Сейф',
    holderName: 'Мерет Аннаев',
    mine: true,
    balance: 12450,
    pendingIn: 3200,
    pendingInCount: 1,
  ),
  CashDesk(
    id: 'mgr',
    name: 'Касса управляющего',
    holderName: 'Гульшат',
    balance: 1870,
  ),
  CashDesk(id: 'bank', name: 'Банк (Сенагат)', kind: 'BANK', balance: 48300),
];

class _Api extends CashMovementsApiService {
  _Api() : super(authService: null);

  @override
  Future<CashDesks> desks() async =>
      const CashDesks(drawerBalance: 4785.5, desks: _desks);

  @override
  Future<List<CashTransfer>> transfers({
    String? status,
    int limit = 100,
  }) async => [
    CashTransfer(
      id: 't1',
      amount: 3200,
      status: 'PENDING',
      toDeskId: 'safe',
      fromName: null,
      toName: 'Сейф',
      createdByName: 'Айна (кассир)',
      comment: 'Выручка обеда',
      canDecide: true,
    ),
    CashTransfer(
      id: 't2',
      amount: 500,
      status: 'PENDING',
      fromDeskId: 'mgr',
      fromName: 'Касса управляющего',
      toName: 'Банк (Сенагат)',
      createdByName: 'Гульшат',
      canCancel: true,
    ),
    CashTransfer(
      id: 't3',
      amount: 6000,
      status: 'ACCEPTED',
      fromDeskId: 'safe',
      toDeskId: 'bank',
      fromName: 'Сейф',
      toName: 'Банк (Сенагат)',
      createdByName: 'Мерет Аннаев',
      decidedByName: 'Расул',
      comment: 'Инкассация',
    ),
    CashTransfer(
      id: 't4',
      amount: 1500,
      status: 'REJECTED',
      toDeskId: 'mgr',
      toName: 'Касса управляющего',
      createdByName: 'Айна (кассир)',
      decidedByName: 'Гульшат',
      comment: 'Не та сумма',
    ),
  ];

  @override
  Future<List<CashCategory>> categories() async => const [
    CashCategory(id: 'c1', name: 'Продукты'),
  ];
}

Widget _app(Widget sheet) {
  LanguageProvider.instance.setLanguage('ru');
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<LanguageProvider>.value(
        value: LanguageProvider.instance,
      ),
      BlocProvider<ShiftBloc>(create: (_) => ShiftBloc()),
    ],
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
      theme: ThemeData(fontFamily: 'InterDisplay'),
      home: Scaffold(
        backgroundColor: const Color(0xFF8A8A8A),
        body: Align(alignment: Alignment.centerRight, child: sheet),
      ),
    ),
  );
}

Future<void> _shot(WidgetTester tester, Widget sheet, String file) async {
  tester.view.physicalSize = const Size(640, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(sheet));
  await tester.pumpAndSettle();
  await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('кассы и переводы', (tester) async {
    await _shot(tester, CashDesksSheet(api: _Api()), 'cash_desks.png');
  });

  testWidgets('передать деньги', (tester) async {
    await _shot(
      tester,
      CashTransferSheet(api: _Api(), desks: _desks, toDeskId: 'safe'),
      'cash_transfer.png',
    );
  });

  testWidgets('расход: из какой кассы', (tester) async {
    await _shot(
      tester,
      TillCashSheet(type: CashMovementType.expense, api: _Api()),
      'cash_expense_desk.png',
    );
  });
}
