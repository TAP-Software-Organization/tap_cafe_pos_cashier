import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/models/table_time.dart';
import 'package:tap_console/screens/system_settings/printers_tab.dart';
import 'package:tap_console/screens/system_settings/service_charge_tab.dart';
import 'package:tap_console/screens/system_settings/shared/system_settings_section_switcher.dart';
import 'package:tap_console/screens/system_settings/table_tariffs_tab.dart';
import 'package:tap_console/services/printers_api_service.dart';
import 'package:tap_console/services/receipt_printers_api_service.dart';
import 'package:tap_console/services/settings_api_service.dart';
import 'package:tap_console/services/tables_api_service.dart';
import 'package:tap_console/services/till_printer_choice.dart';
import 'package:tap_console/screens/system_settings/shared/system_settings_section.dart';
import 'package:tap_console/screens/system_settings/system_settings_tab_screen.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_look_panel.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';

import '../support/preview_fonts.dart';
import '../support/sections_preview.dart';
import '../support/table_time_fakes.dart';

/// «Настройки системы» в облике «Стекло» (макет `GlassSettings`): разделы —
/// списком слева, выбранный — чёрный, содержимое — в карточке справа.
///
/// Экран проверяется на человеке без `menu.view` и `settings.manage`: ему
/// видны «Пароль планшетов меню» и «Адрес сервера», и оба раздела живут без
/// бокса. Остальные разделы ходят на бокс своими сервисами, и их
/// содержимое держат их собственные тесты (branch_settings_tabs_test,
/// till_printers_panel_test и др.).

const _viewer = [AppPermissions.ordersView];

Future<void> _pump(
  WidgetTester tester, {
  Size size = sectionWide,
  List<String> permissions = _viewer,
  bool sellsTableTime = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await pumpSection(
    tester,
    size: size,
    tab: DashboardTab.printers,
    permissions: permissions,
    body: SystemSettingsTabScreen(sellsTableTime: sellsTableTime),
    settle: false,
  );
  await tester.pump(const Duration(milliseconds: 300));
}

List<String> _master(WidgetTester tester) => [
  for (final row in tester.widgetList<GlassMasterRow>(
    find.byType(GlassMasterRow),
  ))
    row.label,
];

void main() {
  _narrowTabs();
  _previews();

  testWidgets('разделы — списком слева, выбранный — чёрный', (tester) async {
    await _pump(tester);

    expect(tester.takeException(), isNull);
    expect(_master(tester), ['Пароль планшетов меню', 'Адрес сервера']);
    final rows = tester
        .widgetList<GlassMasterRow>(find.byType(GlassMasterRow))
        .toList();
    expect(rows[0].selected, isTrue);
    expect(rows[1].selected, isFalse);
    // Прежнего переключателя-полосы внутри раздела нет: он был бы вторым
    // способом выбрать то же самое.
    expect(find.byWidgetPredicate((w) => w is DsSegment), findsNothing);

    // Список слева, содержимое справа от него.
    final list = tester.getRect(find.byType(GlassMasterRow).first);
    final cards = tester.widgetList<GlassCard>(find.byType(GlassCard));
    expect(cards.length, greaterThanOrEqualTo(2));
    final detail = tester.getRect(find.byType(GlassCard).at(1));
    expect(detail.left, greaterThan(list.right));
  });

  testWidgets('выключатель размытия остался доступен: Настройки системы → '
      'Адрес сервера', (tester) async {
    await _pump(tester);

    await tester.tap(find.text('Адрес сервера'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);

    expect(find.byType(GlassLookPanel), findsOneWidget);
    expect(find.text('Вид на этом устройстве'), findsOneWidget);
    final before = GlassPrefs.instance.blur;
    await tester.ensureVisible(find.text('Размытие фона под стеклом'));
    await tester.tap(find.text('Размытие фона под стеклом'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(GlassPrefs.instance.blur, !before);

    final rows = tester
        .widgetList<GlassMasterRow>(find.byType(GlassMasterRow))
        .toList();
    expect(rows[1].selected, isTrue);
  });

  test('состав разделов по правам не менялся', () {
    List<SystemSettingsSection> of({
      bool menu = false,
      bool settings = false,
      bool time = false,
    }) => visibleSystemSettingsSections(
      canViewMenu: menu,
      canManageSettings: settings,
      sellsTableTime: time,
    );

    expect(of(), [
      SystemSettingsSection.menuPassword,
      SystemSettingsSection.serverAddress,
    ]);
    expect(of(menu: true), [
      SystemSettingsSection.printers,
      SystemSettingsSection.menuPassword,
      SystemSettingsSection.serverAddress,
    ]);
    expect(of(settings: true), [
      SystemSettingsSection.printers,
      SystemSettingsSection.serviceCharge,
      SystemSettingsSection.delivery,
      SystemSettingsSection.openingHours,
      SystemSettingsSection.ordering,
      SystemSettingsSection.menuPassword,
      SystemSettingsSection.serverAddress,
    ]);
    expect(of(settings: true, time: true), SystemSettingsSection.values);
  });

  for (final size in sectionSizes) {
    testWidgets('без переполнений: ${sizeTag(size)}', (tester) async {
      await _pump(tester, size: size);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Адрес сервера'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });
  }
}

// ------------------------------------------------------------------------
// Вкладки, которые ходят на бокс своими сервисами, — в карточке раздела той
// ширины, какая остаётся справа от списка разделов на узких экранах кассы.

class _Settings implements SettingsApiService {
  @override
  Future<BranchSettings> fetch() async => const BranchSettings(
    serviceTaxPercent: 10,
    maxOrderDiscountPercent: 100,
    receiptPrinterIp: '192.168.1.40',
    receiptPrinterPort: 9100,
  );

  @override
  Future<List<ServiceChargeRow>> fetchServiceCharges() async => const [
    ServiceChargeRow(
      id: 'sc1',
      name: 'VIP room',
      nameRu: 'VIP-комната, обслуживание и сервировка',
      chargeType: 'FIXED',
      amount: 150,
      hallId: 'h1',
    ),
    ServiceChargeRow(
      id: 'sc2',
      name: 'Service',
      nameRu: 'Обслуживание',
      chargeType: 'PERCENT',
      amount: 10,
      isAuto: true,
      staffSharePercent: 50,
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Tables implements TablesApiService {
  @override
  Future<List<RestaurantHall>> fetchHalls() async => const [
    RestaurantHall(id: 'h1', branchId: 'b1', name: 'Основной зал'),
  ];

  @override
  Future<List<RestaurantTable>> fetchTables({String? hallId}) async => const [
    RestaurantTable(id: 't1', hallId: 'h1', name: 'Стол 1'),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Stations implements PrintersApiService {
  @override
  Future<List<Printer>> fetchAll() async => const [
    Printer(
      id: 'k1',
      name: 'Горячий цех и раздача',
      printerIp: '192.168.1.61',
      dishCount: 31,
      language: 'tm',
    ),
    Printer(
      id: 'k2',
      name: 'Бар',
      printerIp: '192.168.1.62',
      dishCount: 18,
      isBar: true,
      paperWidth: 58,
    ),
    Printer(id: 'k3', name: 'Кальянная', printerIp: '', isActive: false),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _tills = [
  ReceiptPrinter(id: 'r1', name: 'Касса 1 · вход', printerIp: '192.168.1.50'),
  ReceiptPrinter(
    id: 'r2',
    name: 'Касса 2 · терраса',
    printerIp: '192.168.1.51',
    paperWidth: 58,
    isCourier: true,
  ),
];

class _Tills implements ReceiptPrintersApiService {
  @override
  Future<List<ReceiptPrinter>?> fetchAll() async => _tills;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Tariffs extends FakeTableTime {
  @override
  Future<List<TableTariff>> tariffs() async => const [
    TableTariff(id: 'tt1', name: 'Будни днём', pricePerHour: 40),
    TableTariff(
      id: 'tt2',
      name: 'Вечер и выходные, большой стол',
      pricePerHour: 60,
      fromMinute: 1080,
      minMinutes: 30,
    ),
  ];
}

/// Ширина карточки раздела: окно минус шторка, поля и список разделов.
/// 1024 → 708, 1138 → 822.
double _cardWidth(Size size) => size.width - 12 - 72 - 12 - 196 - 12 - 12;

Future<void> _pumpTab(WidgetTester tester, Size size, Widget tab) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await pumpBare(
    tester,
    size: size,
    home: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: _cardWidth(size),
        height: size.height - 60 - 12,
        child: SystemSettingsMasterScope(child: tab),
      ),
    ),
    settle: false,
  );
  // Панели внутри (логотип, лицензия) спрашивают бокс сами и ответа в тесте
  // не получат; ждём только свои подставные ответы.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// Снимки вкладок в карточке раздела — посмотреть глазами рядом с макетом
/// `GlassSettings`. Перерисовать:
///   flutter test --tags preview --run-skipped --update-goldens
void _previews() {
  const sections = SystemSettingsSection.values;

  for (final (size, tag, master) in const [
    (sectionWide, '1366', 252.0),
    (sectionNarrow, '1024', 196.0),
  ]) {
    Future<void> draw(WidgetTester tester, Widget tab, String file) async {
      await tester.runAsync(loadPreviewFonts);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final rail = size.width < 1200 ? 72.0 : 88.0;
      await pumpBare(
        tester,
        size: size,
        soft: true,
        settle: false,
        home: Padding(
          padding: EdgeInsets.fromLTRB(
            rail + 12 + 12 + master + 12,
            60,
            12,
            12,
          ),
          child: GlassCard(
            padding: EdgeInsets.zero,
            clip: true,
            child: SystemSettingsMasterScope(child: tab),
          ),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(tester.takeException(), isNull);
      await snapSection('../preview/$file');
    }

    testWidgets('снимок: принтеры, $tag', tags: ['preview'], (tester) async {
      await draw(
        tester,
        PrintersControlTabScreen(
          onSectionSelected: (_) {},
          visibleSections: sections,
          api: _Stations(),
          settingsApi: _Settings(),
          tillApi: _Tills(),
          tillChoice: TillPrinterChoice(fetch: () async => _tills),
        ),
        'glass_settings_printers_$tag.png',
      );
    });

    testWidgets('снимок: сервис, $tag', tags: ['preview'], (tester) async {
      await draw(
        tester,
        ServiceChargeTab(
          onSectionSelected: (_) {},
          visibleSections: sections,
          api: _Settings(),
          tablesApi: _Tables(),
        ),
        'glass_settings_service_$tag.png',
      );
    });
  }
}

void _narrowTabs() {
  const sections = SystemSettingsSection.values;

  for (final size in const [sectionNarrow, sectionShort]) {
    group('в карточке раздела, ${sizeTag(size)}', () {
      testWidgets('принтеры входят', (tester) async {
        await _pumpTab(
          tester,
          size,
          PrintersControlTabScreen(
            onSectionSelected: (_) {},
            visibleSections: sections,
            api: _Stations(),
            settingsApi: _Settings(),
            tillApi: _Tills(),
            tillChoice: TillPrinterChoice(fetch: () async => _tills),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Горячий цех и раздача'), findsOneWidget);
        expect(find.text('Касса 1 · вход'), findsWidgets);
        expect(find.byType(SystemSettingsSectionSwitcher), findsNothing);
      });

      testWidgets('сервис входит', (tester) async {
        await _pumpTab(
          tester,
          size,
          ServiceChargeTab(
            onSectionSelected: (_) {},
            visibleSections: sections,
            api: _Settings(),
            tablesApi: _Tables(),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.textContaining('VIP-комната'), findsOneWidget);
        expect(find.byType(SystemSettingsSectionSwitcher), findsNothing);
      });

      testWidgets('время столов входит', (tester) async {
        await _pumpTab(
          tester,
          size,
          TableTariffsTab(
            onSectionSelected: (_) {},
            visibleSections: sections,
            api: _Tariffs(),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.textContaining('Будни днём'), findsOneWidget);
        expect(find.byType(SystemSettingsSectionSwitcher), findsNothing);
      });
    });
  }
}
