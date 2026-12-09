import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/l10n/role_names.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/cash_movements_api_service.dart';
import 'package:tap_console/services/debts_api_service.dart';
import 'package:tap_console/widgets/debt_close_sheet.dart';
import 'package:tap_console/widgets/staff_name.dart';

/// Роль рядом с именем сотрудника (Расул, 9 дек 2026): «везде, где
/// показываем сотрудников — долг, аванс, выбор официанта — показывать роль».

Widget _app(Widget child) {
  LanguageProvider.instance.setLanguage('ru');
  return ChangeNotifierProvider<LanguageProvider>.value(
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
  );
}

class _Api extends DebtsApiService {
  _Api() : super(authService: null);

  final List<String?> queries = [];

  static const _all = [
    Debtor(id: 'u1', name: 'Aýna', roles: ['WAITER']),
    Debtor(id: 'u2', name: 'Batyr', roles: ['CASHIER', 'WAITER']),
    Debtor(id: 'u3', name: 'Merdan'),
  ];

  @override
  Future<({List<Debtor> customers, List<Debtor> staff})> debtors({
    String? query,
  }) async {
    queries.add(query);
    final q = (query ?? '').trim().toLowerCase();
    // The box knows names and role codes, not «официант».
    return (
      customers: const <Debtor>[],
      staff: [
        for (final d in _all)
          if (q.isEmpty || d.name.toLowerCase().contains(q)) d,
      ],
    );
  }
}

void main() {
  group('модели', () {
    test('roles читаются, у старого бокса их нет', () {
      expect(
        Debtor.fromJson({
          'id': 'u1',
          'name': 'Aýna',
          'roles': ['WAITER', '', 7],
        }).roles,
        ['WAITER'],
      );
      expect(Debtor.fromJson({'id': 'u1', 'name': 'Aýna'}).roles, isEmpty);
      expect(
        CashStaff.fromJson({
          'id': 'u1',
          'name': 'Aýna',
          'roles': ['COOK'],
        }).roles,
        ['COOK'],
      );
      expect(rolesFromJson(null), isEmpty);
    });
  });

  testWidgets('«Имя · Роль», несколько ролей через запятую, без роли — имя', (
    tester,
  ) async {
    final got = <String, Object>{};
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) {
            // Translations watch the language, so they are read in build.
            got['two'] = staffLabel(context, 'Batyr', ['CASHIER', 'WAITER']);
            got['dup'] = staffLabel(context, 'Batyr', ['WAITER', 'WAITER']);
            got['own'] = staffRolesLabel(context, ['NIGHT_GUARD']);
            got['офиц'] = staffMatches(
              context,
              'офиц',
              name: 'Aýna',
              roles: ['WAITER'],
            );
            got['кассир'] = staffMatches(
              context,
              'кассир',
              name: 'Aýna',
              roles: ['WAITER'],
            );
            got['phone'] = staffMatches(
              context,
              '6500',
              name: 'Aýna',
              phone: '+99365000',
            );
            return const Column(
              children: [
                StaffNameText(
                  name: 'Aýna',
                  roles: ['WAITER'],
                  style: TextStyle(fontSize: 14),
                ),
                StaffNameText(
                  name: 'Merdan',
                  roles: [],
                  style: TextStyle(fontSize: 14),
                ),
              ],
            );
          },
        ),
      ),
    );
    expect(find.text('Aýna · Официант', findRichText: true), findsOneWidget);
    expect(find.text('Merdan'), findsOneWidget);
    expect(got['two'], 'Batyr · Кассир, Официант');
    expect(got['dup'], 'Batyr · Официант');
    expect(got['own'], 'Night guard');
    expect(got['офиц'], isTrue);
    expect(got['кассир'], isFalse);
    expect(got['phone'], isTrue);
  });

  testWidgets('«В долг»: у сотрудника роль, поиск находит по роли', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = _Api();
    await tester.pumpWidget(
      _app(
        DebtCloseSheet(orderId: 'o1', orderLabel: '#12', amount: 20, api: api),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сотрудники').first);
    await tester.pumpAndSettle();
    expect(find.text('Aýna'), findsOneWidget);
    expect(find.text('Официант'), findsOneWidget);
    expect(find.text('Кассир, Официант'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'офиц');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(api.queries.last, 'офиц');
    expect(find.text('Aýna'), findsOneWidget);
    expect(find.text('Batyr'), findsOneWidget);
    expect(find.text('Merdan'), findsNothing);
  });
}
