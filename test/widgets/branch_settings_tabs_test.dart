import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/system_settings/delivery_tab.dart';
import 'package:tap_console/screens/system_settings/opening_hours_tab.dart';
import 'package:tap_console/screens/system_settings/ordering_tab.dart';
import 'package:tap_console/screens/system_settings/shared/system_settings_section.dart';
import 'package:tap_console/screens/system_settings/shared/system_settings_section_switcher.dart';
import 'package:tap_console/services/settings_api_service.dart';
import 'package:tap_console/widgets/ds/ds.dart';

/// The settings a cafe keeps about itself, as the console edits them.
///
/// The columns were on the branch row all along — they sync with the server,
/// which has had screens for them for weeks — but nothing here could show or
/// change one, so every setting sat at its default.
class _FakeSettings implements SettingsApiService {
  _FakeSettings({
    this.deliveryFee = 0,
    this.freeDeliveryFrom,
    this.ordersPausedUntil,
    this.dineInEnabled = true,
    this.kitchenCancelMinutes,
    List<BranchHoursRow>? hours,
    List<SpecialDay>? specialDays,
  }) : hours = hours ?? [],
       specialDays = specialDays ?? [];

  double deliveryFee;
  double? freeDeliveryFrom;
  DateTime? ordersPausedUntil;
  bool dineInEnabled;
  int? kitchenCancelMinutes;
  List<BranchHoursRow> hours;
  List<SpecialDay> specialDays;

  int updates = 0;
  int hoursSaves = 0;
  Map<String, Object?> lastUpdate = {};
  List<BranchHoursRow> lastHours = [];

  BranchSettings _state() => BranchSettings(
    serviceTaxPercent: 0,
    maxOrderDiscountPercent: 100,
    receiptPrinterPort: 9100,
    deliveryFee: deliveryFee,
    freeDeliveryFrom: freeDeliveryFrom,
    ordersPausedUntil: ordersPausedUntil,
    dineInEnabled: dineInEnabled,
    specialDays: specialDays,
    kitchenCancelMinutes: kitchenCancelMinutes,
  );

  @override
  Future<BranchSettings> fetch() async => _state();

  @override
  Future<OpeningHours> fetchHours() async =>
      OpeningHours(hours: hours, isOpen: hours.isEmpty);

  @override
  Future<OpeningHours> saveHours(List<BranchHoursRow> rows) async {
    hoursSaves++;
    lastHours = rows;
    hours = rows;
    return OpeningHours(hours: rows, isOpen: true);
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
    int? delayPercent,
  }) async {
    updates++;
    lastUpdate = {
      'deliveryFee': deliveryFee,
      'setFreeDeliveryFrom': setFreeDeliveryFrom,
      'freeDeliveryFrom': freeDeliveryFrom,
      'dineInEnabled': dineInEnabled,
      'setOrdersPausedUntil': setOrdersPausedUntil,
      'ordersPausedUntil': ordersPausedUntil,
      'specialDays': specialDays,
      'kitchenCancelMinutes': kitchenCancelMinutes,
    };
    if (kitchenCancelMinutes != null) {
      this.kitchenCancelMinutes = kitchenCancelMinutes;
    }
    if (deliveryFee != null) this.deliveryFee = deliveryFee;
    if (setFreeDeliveryFrom) this.freeDeliveryFrom = freeDeliveryFrom;
    if (dineInEnabled != null) this.dineInEnabled = dineInEnabled;
    if (setOrdersPausedUntil) this.ordersPausedUntil = ordersPausedUntil;
    if (specialDays != null) this.specialDays = specialDays;
    return _state();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1200, 1400);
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
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

const _sections = [
  SystemSettingsSection.delivery,
  SystemSettingsSection.openingHours,
  SystemSettingsSection.ordering,
];

void main() {
  group('what delivery costs', () {
    testWidgets('shows the branch’s own price', (tester) async {
      final api = _FakeSettings(deliveryFee: 12.5, freeDeliveryFrom: 100);

      await _pump(
        tester,
        DeliveryTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: api,
        ),
      );

      expect(find.text('12.50'), findsOneWidget);
      expect(find.text('100.00'), findsOneWidget);
    });

    testWidgets('saves what was typed', (tester) async {
      final api = _FakeSettings(deliveryFee: 10);
      await _pump(
        tester,
        DeliveryTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: api,
        ),
      );

      await tester.enterText(find.text('10.00'), '14');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(api.lastUpdate['deliveryFee'], 14);
    });

    testWidgets('an empty free-delivery box takes the line off', (
      tester,
    ) async {
      // Null is not zero: a line of zero would make every delivery free, so
      // clearing the box has to reach the server as "there is no line".
      final api = _FakeSettings(freeDeliveryFrom: 100);
      await _pump(
        tester,
        DeliveryTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: api,
        ),
      );

      await tester.enterText(find.text('100.00'), '');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(api.lastUpdate['setFreeDeliveryFrom'], true);
      expect(api.lastUpdate['freeDeliveryFrom'], isNull);
    });
  });

  group('which orders the branch takes', () {
    testWidgets('a switch saves on the spot', (tester) async {
      // "Stop taking orders at the table" is a decision made in the middle
      // of service, not one to leave behind a Save button nobody pressed.
      final api = _FakeSettings();
      await _pump(
        tester,
        OrderingTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: api,
        ),
      );

      await tester.tap(find.byType(DsSwitch).first);
      await tester.pumpAndSettle();

      expect(api.lastUpdate['dineInEnabled'], false);
    });

    testWidgets('pausing names the moment it lifts', (tester) async {
      final api = _FakeSettings();
      await _pump(
        tester,
        OrderingTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: api,
        ),
      );

      await tester.tap(find.text('На 30 мин'));
      await tester.pumpAndSettle();

      expect(api.lastUpdate['setOrdersPausedUntil'], true);
      expect(api.ordersPausedUntil, isNotNull);
      expect(find.textContaining('на паузе до'), findsOneWidget);
    });

    testWidgets('lifting the pause clears it rather than leaving it', (
      tester,
    ) async {
      final api = _FakeSettings(
        ordersPausedUntil: DateTime.now().add(const Duration(minutes: 30)),
      );
      await _pump(
        tester,
        OrderingTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: api,
        ),
      );

      await tester.tap(find.text('Снять паузу'));
      await tester.pumpAndSettle();

      expect(api.lastUpdate['setOrdersPausedUntil'], true);
      expect(api.lastUpdate['ordersPausedUntil'], isNull);
    });
  });

  group('special dates', () {
    testWidgets('lists the holidays the cafe has set', (tester) async {
      final api = _FakeSettings(
        specialDays: const [
          SpecialDay(date: '2027-01-01', closed: true, note: 'Новый год'),
        ],
      );

      await _pump(
        tester,
        OrderingTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: api,
        ),
      );

      expect(find.textContaining('2027-01-01'), findsOneWidget);
      expect(find.text('Новый год'), findsOneWidget);
    });

    testWidgets('dropping one sends the rest back with it', (tester) async {
      // The list is stored whole, so removing a date means sending the
      // others — a request carrying only the removed one would clear them.
      final api = _FakeSettings(
        specialDays: const [
          SpecialDay(date: '2027-01-01', closed: true),
          SpecialDay(date: '2027-03-08', closed: true),
        ],
      );
      await _pump(
        tester,
        OrderingTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: api,
        ),
      );

      // Кнопка стоит в самом низу карточки и легко уезжает за край экрана:
      // без прокрутки tap() попадает мимо и молча ничего не удаляет.
      final drop = find.byIcon(Icons.close).first;
      await tester.ensureVisible(drop);
      await tester.pumpAndSettle();
      await tester.tap(drop);
      await tester.pumpAndSettle();

      expect(api.specialDays.map((d) => d.date), ['2027-03-08']);
    });
  });

  group('opening hours', () {
    testWidgets('a day can hold a lunch break', (tester) async {
      // One row per weekday could only ever say one thing; a kitchen that
      // shuts between lunch and dinner had no way to put it.
      final api = _FakeSettings(
        hours: [
          const BranchHoursRow(weekday: 1, opensAt: '11:00', closesAt: '15:00'),
        ],
      );
      await _pump(
        tester,
        OpeningHoursTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: api,
        ),
      );

      expect(find.text('11:00'), findsOneWidget);
      await tester.tap(find.text('Ещё интервал').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(api.lastHours.where((h) => h.weekday == 1), hasLength(2));
    });

    testWidgets('marking a day closed leaves it one row and no times', (
      tester,
    ) async {
      final api = _FakeSettings(
        hours: [
          const BranchHoursRow(weekday: 1, opensAt: '11:00', closesAt: '23:00'),
        ],
      );
      await _pump(
        tester,
        OpeningHoursTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: api,
        ),
      );

      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      final monday = api.lastHours.where((h) => h.weekday == 1).toList();
      expect(monday, hasLength(1));
      expect(monday.single.isClosed, isTrue);
    });

    testWidgets('says the branch counts as open while nothing is set', (
      tester,
    ) async {
      await _pump(
        tester,
        OpeningHoursTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: _FakeSettings(),
        ),
      );

      expect(
        find.text('Часы не заданы — заведение считается открытым'),
        findsOneWidget,
      );
    });
  });

  group('cancelling after the kitchen', () {
    Widget tab(_FakeSettings api) => OrderingTab(
      onSectionSelected: (_) {},
      visibleSections: _sections,
      api: api,
    );

    testWidgets('is not offered by a box that does not know the rule', (
      tester,
    ) async {
      await _pump(tester, tab(_FakeSettings()));

      expect(find.byKey(const ValueKey('kitchen-cancel-window')), findsNothing);
    });

    testWidgets('shows the branch window and saves a new one', (tester) async {
      final api = _FakeSettings(kitchenCancelMinutes: 5);
      await _pump(tester, tab(api));

      final card = find.byKey(const ValueKey('kitchen-cancel-window'));
      expect(card, findsOneWidget);
      expect(find.text('Отмена после кухни'), findsOneWidget);

      await tester.enterText(
        find.descendant(of: card, matching: find.byType(TextField)),
        '10',
      );
      await tester.tap(
        find.descendant(of: card, matching: find.text('Сохранить')),
      );
      await tester.pumpAndSettle();

      expect(api.lastUpdate['kitchenCancelMinutes'], 10);
    });
  });

  // Раздел «Настройки системы» в облике «Стекло»: разделы выбирают в списке
  // слева, и вкладке остаётся место справа — на экране 1024×768 оно шириной
  // 708 px (карточка и колонка плиток), заметно у́же, чем вкладка была
  // раньше.
  group('внутри раздела, в карточке шириной как на экране 1024', () {
    Future<void> pumpInCard(WidgetTester tester, Widget tab) => _pump(
      tester,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 708,
          height: 696,
          child: SystemSettingsMasterScope(child: tab),
        ),
      ),
    );

    final full = _FakeSettings(
      deliveryFee: 12.5,
      freeDeliveryFrom: 100,
      kitchenCancelMinutes: 5,
      ordersPausedUntil: DateTime(2027, 1, 1, 12),
      specialDays: const [
        SpecialDay(date: '2027-01-01', closed: true, note: 'Новый год'),
      ],
    );

    testWidgets('доставка входит и своего переключателя не рисует', (
      tester,
    ) async {
      await pumpInCard(
        tester,
        DeliveryTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: full,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(SystemSettingsSectionSwitcher), findsNothing);
      expect(find.text('12.50'), findsOneWidget);
    });

    testWidgets('часы работы входят', (tester) async {
      await pumpInCard(
        tester,
        OpeningHoursTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: full,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(SystemSettingsSectionSwitcher), findsNothing);
    });

    testWidgets('приём заказов входит', (tester) async {
      await pumpInCard(
        tester,
        OrderingTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: full,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(SystemSettingsSectionSwitcher), findsNothing);
      expect(find.text('Новый год'), findsOneWidget);
    });

    testWidgets('сама по себе вкладка по-прежнему несёт переключатель', (
      tester,
    ) async {
      await _pump(
        tester,
        DeliveryTab(
          onSectionSelected: (_) {},
          visibleSections: _sections,
          api: full,
        ),
      );

      expect(find.byType(SystemSettingsSectionSwitcher), findsOneWidget);
    });
  });
}
