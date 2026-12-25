import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/system_settings/service_charge_tab.dart';
import 'package:tap_console/screens/system_settings/shared/settings_card.dart';
import 'package:tap_console/screens/system_settings/shared/system_settings_section.dart';
import 'package:tap_console/services/settings_api_service.dart';
import 'package:tap_console/services/tables_api_service.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';

import '../support/sections_preview.dart';

/// «Сервис»: плитка «Добавить услугу» не сбрасывает форму и не вмешивается
/// в сохранение; сохранение услуги на несколько залов пишет во все строки
/// одни и те же значения; «Сохранить» платы за бронь стоит в её части.

class _Settings implements SettingsApiService {
  final created = <Map<String, Object?>>[];
  final fees = <double?>[];

  /// Держит запись услуги, пока тест не отпустит.
  Completer<void>? gate;

  @override
  Future<BranchSettings> fetch() async => const BranchSettings(
    serviceTaxPercent: 0,
    maxOrderDiscountPercent: 100,
    receiptPrinterPort: 9100,
    bookingFee: 5,
  );

  @override
  Future<List<ServiceChargeRow>> fetchServiceCharges() async => const [];

  @override
  Future<void> createServiceCharge({
    required String name,
    required String direction,
    required String chargeType,
    required double amount,
    String? hallId,
    String? tableId,
    bool isAuto = false,
    double staffSharePercent = 0,
    bool onBooking = false,
  }) async {
    await gate?.future;
    created.add({
      'name': name,
      'direction': direction,
      'chargeType': chargeType,
      'amount': amount,
      'hallId': hallId,
      'isAuto': isAuto,
      'onBooking': onBooking,
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #update) {
      fees.add(invocation.namedArguments[#bookingFee] as double?);
      return Future.value(
        const BranchSettings(
          serviceTaxPercent: 0,
          maxOrderDiscountPercent: 100,
          receiptPrinterPort: 9100,
          bookingFee: 7,
        ),
      );
    }
    return super.noSuchMethod(invocation);
  }
}

class _Tables implements TablesApiService {
  @override
  Future<List<RestaurantHall>> fetchHalls() async => const [
    RestaurantHall(id: 'h1', branchId: 'b1', name: 'Основной зал'),
    RestaurantHall(id: 'h2', branchId: 'b1', name: 'Терраса'),
  ];

  @override
  Future<List<RestaurantTable>> fetchTables({String? hallId}) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_Settings> _pump(WidgetTester tester) async {
  final api = _Settings();
  await pumpSection(
    tester,
    size: const Size(1366, 1400),
    tab: DashboardTab.printers,
    body: ServiceChargeTab(
      api: api,
      tablesApi: _Tables(),
      onSectionSelected: (_) {},
      visibleSections: const [SystemSettingsSection.serviceCharge],
    ),
  );
  return api;
}

GlassSectionAction _addTile(WidgetTester tester) =>
    tester.widget<GlassSectionAction>(
      find.widgetWithText(GlassSectionAction, 'Добавить услугу'),
    );

Finder _field(String label) => find.descendant(
  of: find.widgetWithText(SettingsTextField, label),
  matching: find.byType(TextField),
);

void main() {
  testWidgets('красная плитка — «Добавить услугу», одна; «Сохранить» брони — '
      'чёрная кнопка в её части и сохраняет только плату за бронь', (
    tester,
  ) async {
    final api = await _pump(tester);

    final tiles = tester
        .widgetList<GlassSectionAction>(find.byType(GlassSectionAction))
        .toList();
    expect(tiles.map((t) => t.label), ['Добавить услугу']);
    expect(tiles.single.tone, GlassTileTone.primary);

    final save = find.byKey(const ValueKey('booking_fee_save'));
    expect(tester.widget<SettingsButton>(save).primary, isTrue);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(api.fees, [5.0]);
    expect(api.created, isEmpty);
  });

  testWidgets('пока форма открыта, плитка выключена и набранное не '
      'сбрасывает; после «Отмена» снова работает', (tester) async {
    await _pump(tester);
    expect(_addTile(tester).onPressed, isNotNull);

    await tester.tap(find.text('Добавить услугу'));
    await tester.pumpAndSettle();
    await tester.enterText(_field('Название'), 'Кабинка');
    await tester.pump();
    expect(_addTile(tester).onPressed, isNull);

    await tester.tap(find.text('Добавить услугу'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Кабинка'), findsOneWidget);

    await tester.ensureVisible(find.text('Отмена'));
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(_addTile(tester).onPressed, isNotNull);
  });

  testWidgets('услуга на два зала: посреди сохранения плитка выключена, а '
      'правка формы не меняет оставшиеся строки', (tester) async {
    final api = await _pump(tester);
    await tester.tap(find.text('Добавить услугу'));
    await tester.pumpAndSettle();
    await tester.enterText(_field('Название'), 'Кабинка');
    await tester.enterText(_field('Цена'), '10');
    for (final pill in find.text('Весь зал').evaluate().toList()) {
      await tester.ensureVisible(find.byWidget(pill.widget));
      await tester.tap(find.byWidget(pill.widget));
      await tester.pump();
    }

    api.gate = Completer<void>();
    // Последняя «Сохранить» — у формы услуги (первая — у брони).
    await tester.ensureVisible(find.text('Сохранить').last);
    await tester.tap(find.text('Сохранить').last);
    await tester.pump();
    expect(api.created, isEmpty);
    expect(_addTile(tester).onPressed, isNull);

    // Первая строка ещё пишется — в форме переключают «скидка» и «процент».
    await tester.ensureVisible(find.text('Скидка'));
    await tester.tap(find.text('Скидка'));
    await tester.tap(find.text('Процент'));
    await tester.tap(find.text('Добавить услугу'), warnIfMissed: false);
    await tester.pump();

    api.gate!.complete();
    await tester.pumpAndSettle();

    expect(api.created.map((c) => c['hallId']), ['h1', 'h2']);
    for (final row in api.created) {
      expect(row['direction'], 'CHARGE');
      expect(row['chargeType'], 'FIXED');
      expect(row['amount'], 10.0);
      expect(row['name'], 'Кабинка');
    }
    // Сохранилось — форма закрыта, плитка снова работает.
    expect(_addTile(tester).onPressed, isNotNull);
  });
}
