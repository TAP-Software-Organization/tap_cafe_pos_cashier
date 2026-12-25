import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/providers/setup_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/models/table_time.dart';
import 'package:tap_console/screens/system_settings/printers_tab.dart';
import 'package:tap_console/screens/system_settings/delivery_tab.dart';
import 'package:tap_console/screens/system_settings/opening_hours_tab.dart';
import 'package:tap_console/screens/system_settings/ordering_tab.dart';
import 'package:tap_console/screens/system_settings/service_charge_tab.dart';
import 'package:tap_console/screens/system_settings/shared/settings_card.dart';
import 'package:tap_console/screens/system_settings/shared/system_settings_section_switcher.dart';
import 'package:tap_console/screens/system_settings/table_tariffs_tab.dart';
import 'package:tap_console/services/licence_api_service.dart';
import 'package:tap_console/services/printers_api_service.dart';
import 'package:tap_console/services/receipt_printers_api_service.dart';
import 'package:tap_console/services/settings_api_service.dart';
import 'package:tap_console/services/tables_api_service.dart';
import 'package:tap_console/services/till_printer_choice.dart';
import 'package:tap_console/screens/system_settings/shared/system_settings_section.dart';
import 'package:tap_console/screens/system_settings/system_settings_tab_screen.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_form_screen.dart';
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
/// бокса. Остальные разделы ходят на бокс своими сервисами — здесь они
/// стоят в том же экране на подставных (`tabBuilder`), а их поведение
/// держат их собственные тесты (branch_settings_tabs_test,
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
  _everyTab();
  _tiles();
  _windows();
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
    // У этих двух разделов действий нет — нет и колонки плиток.
    expect(find.byType(GlassSectionAction), findsNothing);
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
// Вкладки, которые ходят на бокс своими сервисами, — в самом экране раздела
// на подставных ответах: список разделов слева, карточка, плитки справа.

class _Settings implements SettingsApiService {
  @override
  Future<BranchSettings> fetch() async => BranchSettings(
    serviceTaxPercent: 10,
    maxOrderDiscountPercent: 100,
    receiptPrinterIp: '192.168.1.40',
    receiptPrinterPort: 9100,
    receiptPaperWidth: 80,
    deliveryFee: 12.5,
    freeDeliveryFrom: 100,
    deliveryFeeToCafe: true,
    kitchenCancelMinutes: 5,
    delayPercent: 20,
    ordersPausedUntil: DateTime(2027, 1, 1, 12),
    specialDays: const [
      SpecialDay(date: '2027-01-01', closed: true, note: 'Новый год'),
    ],
  );

  @override
  Future<OpeningHours> fetchHours() async => const OpeningHours(
    isOpen: true,
    closesAt: '23:00',
    hours: [
      BranchHoursRow(weekday: 1, opensAt: '09:00', closesAt: '14:00'),
      BranchHoursRow(weekday: 1, opensAt: '15:00', closesAt: '18:00'),
      BranchHoursRow(weekday: 1, opensAt: '19:00', closesAt: '23:00'),
      BranchHoursRow(weekday: 2, opensAt: '09:00', closesAt: '23:00'),
      BranchHoursRow(
        weekday: 0,
        opensAt: '00:00',
        closesAt: '00:00',
        isClosed: true,
      ),
    ],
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
  /// Что удалили — общее на тест, чистится в `_windows`.
  static final deleted = <String>[];

  @override
  Future<void> delete(String id) async => deleted.add(id);

  @override
  Future<List<Printer>> fetchAll() async => const [
    Printer(
      id: 'k1',
      name: 'Горячий цех и раздача',
      printerIp: '192.168.1.61',
      dishCount: 31,
      language: 'tm',
      printsAll: true,
      ticketMode: TicketMode.both,
    ),
    Printer(
      id: 'k2',
      name: 'Бар',
      printerIp: '192.168.1.62',
      dishCount: 18,
      isBar: true,
      paperWidth: 58,
    ),
    Printer(
      id: 'k4',
      name: 'Холодный цех',
      printerIp: '',
      dishCount: 12,
      ticketMode: TicketMode.screen,
    ),
    Printer(id: 'k5', name: 'Мангал', printerIp: '', dishCount: 24),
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

class _Licence extends LicenceApiService {
  @override
  Future<LicenceStatus?> fetchStatus() async =>
      const LicenceStatus(state: 'NONE');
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

/// Вкладки на подставных сервисах; пароль планшетов и адрес сервера — как в
/// кассе (бокс им в тесте не отвечает, и они это переносят).
Widget? _fakeTab(
  SystemSettingsSection section,
  ValueChanged<SystemSettingsSection> onSelected,
  List<SystemSettingsSection> visible,
) => switch (section) {
  SystemSettingsSection.printers => PrintersControlTabScreen(
    onSectionSelected: onSelected,
    visibleSections: visible,
    api: _Stations(),
    settingsApi: _Settings(),
    tillApi: _Tills(),
    tillChoice: TillPrinterChoice(fetch: () async => _tills),
    licenceApi: _Licence(),
  ),
  SystemSettingsSection.serviceCharge => ServiceChargeTab(
    onSectionSelected: onSelected,
    visibleSections: visible,
    api: _Settings(),
    tablesApi: _Tables(),
  ),
  SystemSettingsSection.delivery => DeliveryTab(
    onSectionSelected: onSelected,
    visibleSections: visible,
    api: _Settings(),
  ),
  SystemSettingsSection.openingHours => OpeningHoursTab(
    onSectionSelected: onSelected,
    visibleSections: visible,
    api: _Settings(),
  ),
  SystemSettingsSection.ordering => OrderingTab(
    onSectionSelected: onSelected,
    visibleSections: visible,
    api: _Settings(),
  ),
  SystemSettingsSection.tableTariffs => TableTariffsTab(
    onSectionSelected: onSelected,
    visibleSections: visible,
    api: _Tariffs(),
  ),
  _ => null,
};

/// Раздел в оболочке кассы глазами владельца: все восемь разделов.
Future<void> _pumpOwner(
  WidgetTester tester,
  Size size, {
  List<String> permissions = ownerPermissions,
  bool soft = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await pumpSection(
    tester,
    size: size,
    tab: DashboardTab.printers,
    permissions: permissions,
    body: const SystemSettingsTabScreen(
      sellsTableTime: true,
      tabBuilder: _fakeTab,
    ),
    soft: soft,
    settle: false,
  );
  await _wait(tester);
}

/// Панели внутри спрашивают бокс сами и ответа в тесте не получат; ждём
/// только свои подставные ответы.
Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _open(WidgetTester tester, String section) async {
  await tester.tap(
    find.descendant(
      of: find.byType(GlassMasterRow),
      matching: find.text(section),
    ),
  );
  await _wait(tester);
}

List<String> _tileLabels(WidgetTester tester) => [
  for (final tile in tester.widgetList<GlassSectionAction>(
    find.byType(GlassSectionAction),
  ))
    tile.label,
];

/// Сколько красных плиток на экране.
int _redTiles(WidgetTester tester) => tester
    .widgetList<GlassSectionAction>(find.byType(GlassSectionAction))
    .where((t) => t.tone == GlassTileTone.primary)
    .length;

/// Что должно быть видно в каждом разделе — и что раскладка его вместила.
const _tabs = <(String, String)>[
  ('Принтеры', 'Горячий цех и раздача'),
  ('Сервис', 'VIP room'),
  ('Доставка', 'Кому идёт плата за доставку'),
  ('Часы работы', 'Понедельник'),
  ('Приём заказов', 'Новый год'),
  ('Время столов', 'Будни днём'),
  ('Пароль планшетов меню', 'Пароль планшетов меню'),
  ('Адрес сервера', 'Вид на этом устройстве'),
];

void _everyTab() {
  for (final size in sectionSizes) {
    group('каждый раздел без переполнений, ${sizeTag(size)}', () {
      for (final (section, marker) in _tabs) {
        testWidgets(section, (tester) async {
          await _pumpOwner(tester, size);
          expect(tester.takeException(), isNull);
          if (section != 'Принтеры') await _open(tester, section);

          expect(tester.takeException(), isNull);
          expect(find.textContaining(marker), findsWidgets);
          expect(find.byType(SystemSettingsSectionSwitcher), findsNothing);
          // Красное на экране одно — плитка справа, и не больше одной.
          expect(_redTiles(tester), lessThanOrEqualTo(1));
        });
      }
    });
  }
}

class _Setup extends SetupProvider {
  int opened = 0;

  @override
  void openSetup() => opened++;
}

/// Окна настроек: закрываются только своим решением, а удаление и передача
/// кассы — только после подтверждения.
void _windows() {
  Finder pencilOf(String printer) => find.descendant(
    of: find.ancestor(
      of: find.text(printer),
      matching: find.byType(SettingsPrinterRow),
    ),
    matching: find.byTooltip('Изменить'),
  );

  testWidgets('«Удалить» из окна правки принтера: сперва вопрос, удаление — '
      'только после подтверждения', (tester) async {
    _Stations.deleted.clear();
    await _pumpOwner(tester, sectionWide);

    await tester.ensureVisible(pencilOf('Кальянная'));
    await tester.tap(pencilOf('Кальянная'));
    await _wait(tester);
    expect(find.byType(SettingsFormWindow), findsOneWidget);

    await tester.tap(find.text('Удалить'));
    await _wait(tester);
    expect(find.byType(SettingsFormWindow), findsNothing);
    expect(
      find.text('Вы уверены, что хотите удалить "Кальянная"?'),
      findsOneWidget,
    );
    expect(_Stations.deleted, isEmpty);

    await tester.tap(find.text('Отмена'));
    await _wait(tester);
    expect(_Stations.deleted, isEmpty);

    await tester.tap(pencilOf('Кальянная'));
    await _wait(tester);
    await tester.tap(find.text('Удалить'));
    await _wait(tester);
    await tester.tap(find.text('Удалить').last);
    await _wait(tester);
    expect(_Stations.deleted, ['k3']);
  });

  testWidgets('«Передать кассу»: окно с предупреждением; «Отмена» ничего не '
      'делает, кнопка окна открывает привязку', (tester) async {
    final setup = _Setup();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await pumpSection(
      tester,
      size: sectionWide,
      tab: DashboardTab.printers,
      providers: [ChangeNotifierProvider<SetupProvider>.value(value: setup)],
      body: const SystemSettingsTabScreen(
        sellsTableTime: true,
        tabBuilder: _fakeTab,
      ),
      settle: false,
    );
    await _wait(tester);

    await tester.tap(find.text('Передать кассу'));
    await _wait(tester);
    expect(find.byType(SettingsFormWindow), findsOneWidget);
    expect(find.textContaining('уже привязана к филиалу'), findsOneWidget);
    await tester.tap(find.text('Отмена'));
    await _wait(tester);
    expect(find.byType(SettingsFormWindow), findsNothing);
    expect(setup.opened, 0);

    await tester.tap(find.text('Передать кассу'));
    await _wait(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(SettingsFormWindow),
        matching: find.text('Передать кассу'),
      ),
    );
    await _wait(tester);
    expect(find.byType(SettingsFormWindow), findsNothing);
    expect(setup.opened, 1);
  });

  testWidgets(
    'окно правки: касание мимо и Esc не закрывают; «назад» у нетронутого '
    'закрывает, после правки — спрашивает',
    (tester) async {
      await _pumpOwner(tester, sectionWide);
      await tester.tap(find.text('Добавить принтер'));
      await _wait(tester);

      await tester.tapAt(const Offset(4, 4));
      await _wait(tester);
      expect(find.byType(SettingsFormWindow), findsOneWidget);

      // Esc тоже не закрывает: у окна без закрытия по касанию мимо его нет.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _wait(tester);
      expect(find.byType(SettingsFormWindow), findsOneWidget);

      // Системное «назад» у нетронутого окна закрывает его сразу.
      await tester.binding.handlePopRoute();
      await _wait(tester);
      expect(find.byType(SettingsFormWindow), findsNothing);

      await tester.tap(find.text('Добавить принтер'));
      await _wait(tester);
      final field = find.descendant(
        of: find.byType(SettingsFormWindow),
        matching: find.byType(TextField),
      );
      await tester.tap(field.first);
      await tester.enterText(field.first, 'Новый');
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();

      await tester.binding.handlePopRoute();
      await _wait(tester);
      expect(find.text('Выйти без сохранения?'), findsOneWidget);
      await tester.tap(find.text('Остаться'));
      await _wait(tester);
      expect(find.byType(SettingsFormWindow), findsOneWidget);
      expect(find.text('Новый'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await _wait(tester);
      await tester.tap(find.text('Выйти').last);
      await _wait(tester);
      expect(find.byType(SettingsFormWindow), findsNothing);
    },
  );

  testWidgets('во время сохранения окно не закрывается ни Esc, ни «назад», ни '
      'касанием мимо', (tester) async {
    await tester.pumpWidget(
      sectionApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => const SettingsFormWindow(
                  title: 'Принтер',
                  busy: true,
                  buttons: [],
                  children: [],
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await _wait(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.binding.handlePopRoute();
    await tester.tapAt(const Offset(4, 4));
    await _wait(tester);
    expect(find.byType(SettingsFormWindow), findsOneWidget);
    expect(find.text('Выйти без сохранения?'), findsNothing);
  });
}

void _tiles() {
  testWidgets('принтеры: плитки правой колонки как на макете, красная одна', (
    tester,
  ) async {
    await _pumpOwner(tester, sectionWide);

    expect(_tileLabels(tester), [
      'Добавить принтер',
      'Принтер кассы',
      'Логотип на чеке',
      'Дизайн чека',
      'Лицензия',
      'Передать кассу',
    ]);
    expect(_redTiles(tester), 1);
    // Панели ушли из общей ленты: их открывает плитка.
    expect(find.text('Что печатается вокруг заказа'), findsNothing);
    // Строки — по макету: ширина бумаги своей колонкой, состояние пометкой.
    expect(find.byType(SettingsPrinterRow), findsNWidgets(8));
    expect(find.text('58 мм'), findsNWidgets(2));
    expect(find.text('Принтер этой кассы'), findsOneWidget);
    expect(find.text('Принтер филиала по умолчанию'), findsOneWidget);
    // Блюда станции без адреса не печатаются — это видно в строке.
    expect(find.textContaining('24'), findsWidgets);
  });

  testWidgets('принтеры: без права на настройки плиток кассы, лицензии и '
      'передачи нет', (tester) async {
    await _pumpOwner(
      tester,
      sectionWide,
      permissions: const [
        AppPermissions.menuView,
        AppPermissions.menuManage,
        AppPermissions.ordersView,
      ],
    );

    // Принтер чеков заведён — логотип и дизайн видны и без права, как были.
    expect(_tileLabels(tester), [
      'Добавить принтер',
      'Логотип на чеке',
      'Дизайн чека',
    ]);
  });

  testWidgets('принтеры: плитка открывает окно нового принтера, карандаш — '
      'правку с удалением', (tester) async {
    await _pumpOwner(tester, sectionWide);

    await tester.tap(find.text('Добавить принтер'));
    await _wait(tester);
    expect(find.byType(SettingsFormWindow), findsOneWidget);
    expect(find.text('Роль'), findsWidgets);
    await tester.tap(find.text('Отмена'));
    await _wait(tester);
    expect(find.byType(SettingsFormWindow), findsNothing);

    await tester.tap(find.byTooltip('Изменить').last);
    await _wait(tester);
    expect(find.byType(SettingsFormWindow), findsOneWidget);
    expect(find.text('Удалить'), findsOneWidget);
    expect(find.text('Сохранить'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('принтеры: «Принтер кассы» открывает окно принтера кассы', (
    tester,
  ) async {
    await _pumpOwner(tester, sectionNarrow);

    await tester.tap(find.byTooltip('Добавить принтер кассы'));
    await _wait(tester);
    expect(find.byType(SettingsFormWindow), findsOneWidget);
    expect(find.text('Чек для курьеров'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('принтеры: «Дизайн чека» и «Лицензия» открываются экраном, '
      '«Передать кассу» — окном с предупреждением', (tester) async {
    await _pumpOwner(tester, sectionWide);

    await tester.tap(find.text('Дизайн чека'));
    await _wait(tester);
    expect(find.byType(GlassFormScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Возврат — кнопкой слева вверху, на тот же раздел.
    await tester.tap(find.byType(GlassBackButton));
    await _wait(tester);
    expect(find.byType(GlassFormScreen), findsNothing);

    await tester.tap(find.text('Передать кассу'));
    await _wait(tester);
    expect(find.byType(SettingsFormWindow), findsOneWidget);
    expect(find.text('Передать кассу другому филиалу'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('вкладки с одной «Сохранить»: она — красная плитка справа', (
    tester,
  ) async {
    await _pumpOwner(tester, sectionWide);
    // «Сервис»: красная плитка — «Добавить услугу»; «Сохранить» платы за
    // бронь — чёрная кнопка в её части.
    await _open(tester, 'Сервис');
    expect(_tileLabels(tester), ['Добавить услугу']);
    expect(_redTiles(tester), 1);
    expect(find.byKey(const ValueKey('booking_fee_save')), findsOneWidget);
    for (final section in ['Доставка', 'Часы работы']) {
      await _open(tester, section);
      expect(_tileLabels(tester).first, 'Сохранить', reason: section);
      expect(_redTiles(tester), 1, reason: section);
    }
    // «Приём заказов»: выключатели сохраняются сразу, у чисел — чёрные
    // «Сохранить» в своей части; красного нет.
    await _open(tester, 'Приём заказов');
    expect(_redTiles(tester), 0);
    expect(_tileLabels(tester), ['Добавить дату']);
  });
}

/// Снимки разделов в оболочке — посмотреть глазами рядом с макетом
/// `GlassSettings`. Перерисовать:
///   flutter test --tags preview --run-skipped --update-goldens
void _previews() {
  const shots = <(String?, String)>[
    (null, 'printers'),
    ('Сервис', 'service'),
    ('Доставка', 'delivery'),
    ('Часы работы', 'hours'),
    ('Приём заказов', 'ordering'),
    ('Время столов', 'tariffs'),
  ];
  for (final (size, tag) in const [
    (sectionWide, '1366'),
    (sectionNarrow, '1024'),
  ]) {
    for (final (section, name) in shots) {
      testWidgets('снимок: $name, $tag', tags: ['preview'], (tester) async {
        await tester.runAsync(loadPreviewFonts);
        await _pumpOwner(tester, size, soft: true);
        if (section != null) await _open(tester, section);
        expect(tester.takeException(), isNull);
        await snapSection('../preview/glass_settings_${name}_$tag.png');
      });
    }

    testWidgets('снимок: окно принтера, $tag', tags: ['preview'], (
      tester,
    ) async {
      await tester.runAsync(loadPreviewFonts);
      await _pumpOwner(tester, size, soft: true);
      await tester.tap(find.byTooltip('Изменить').last);
      await _wait(tester);
      expect(tester.takeException(), isNull);
      await snapSection('../preview/glass_settings_printer_form_$tag.png');
    });
  }
}
