import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/settings_api_service.dart';
import 'package:tap_console/widgets/menu_password_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// The password the menu tablets ask for. The thing worth testing is not the
/// typing — it is that the password never comes back out, and that "take it
/// off" and "leave it alone" stay different requests.
class _FakeSettingsApi implements SettingsApiService {
  _FakeSettingsApi({this.isSet = false});

  bool isSet;
  int updates = 0;
  bool? lastSetFlag;
  String? lastPassword;

  BranchSettings _state() => BranchSettings(
    serviceTaxPercent: 0,
    maxOrderDiscountPercent: 100,
    receiptPrinterPort: 9100,
    menuPasswordSet: isSet,
  );

  @override
  Future<BranchSettings> fetch() async => _state();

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
    updates++;
    lastSetFlag = setMenuPassword;
    lastPassword = menuPassword;
    if (setMenuPassword) isSet = menuPassword != null;
    return _state();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pump(
  WidgetTester tester, {
  required _FakeSettingsApi api,
  bool canManage = true,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(900, 700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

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
            child: MenuPasswordPanel(canManage: canManage, api: api),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('says when no password has been set, and says it loudly', (
    tester,
  ) async {
    // Until one is, the gate it guards lets nobody through — which a manager
    // needs to know before a waiter is standing at a tablet guessing.
    await _pump(tester, api: _FakeSettingsApi());

    expect(find.textContaining('не задан'), findsOneWidget);
  });

  testWidgets('says when one is set, without saying what it is', (
    tester,
  ) async {
    final api = _FakeSettingsApi(isSet: true);
    await _pump(tester, api: api);

    expect(find.text('Пароль задан'), findsOneWidget);
  });

  testWidgets('only someone who manages settings can change it', (
    tester,
  ) async {
    await _pump(tester, api: _FakeSettingsApi(), canManage: false);
    expect(find.text('Задать'), findsNothing);

    await _pump(tester, api: _FakeSettingsApi(), canManage: true);
    expect(find.text('Задать'), findsOneWidget);
  });

  testWidgets('sends the new password once', (tester) async {
    final api = _FakeSettingsApi();
    await _pump(tester, api: api);

    await tester.tap(find.text('Задать'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'ofisiant2026');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(api.updates, 1);
    expect(api.lastSetFlag, isTrue);
    expect(api.lastPassword, 'ofisiant2026');
    expect(find.text('Пароль задан'), findsOneWidget);
  });

  testWidgets('refuses one too short to be worth having', (tester) async {
    final api = _FakeSettingsApi();
    await _pump(tester, api: api);

    await tester.tap(find.text('Задать'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '12');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(api.updates, 0);
    expect(find.textContaining('четырёх'), findsOneWidget);
  });

  testWidgets('clearing it is a different request from changing it', (
    tester,
  ) async {
    // Null means "take it off", and it only means that because the flag said
    // the field was sent at all. Without the flag, every save of some other
    // setting would quietly clear the password.
    final api = _FakeSettingsApi(isSet: true);
    await _pump(tester, api: api);

    await tester.tap(find.text('Задать'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Убрать пароль'));
    await tester.pumpAndSettle();

    expect(api.lastSetFlag, isTrue);
    expect(api.lastPassword, isNull);
    expect(find.textContaining('не задан'), findsOneWidget);
  });

  testWidgets('offers no way to remove one that was never set', (tester) async {
    await _pump(tester, api: _FakeSettingsApi());

    await tester.tap(find.text('Задать'));
    await tester.pumpAndSettle();

    expect(find.text('Убрать пароль'), findsNothing);
  });
}
