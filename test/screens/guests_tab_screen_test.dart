import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/guest.dart';
import 'package:tap_console/models/guest_hit.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/guests/guests_tab_screen.dart';
import 'package:tap_console/services/customers_api_service.dart';

/// Справочник в памяти: поиск складывает регистр так же, как бокс.
class FakeGuestBook implements CustomersApiService {
  FakeGuestBook(this.guests);

  final List<Guest> guests;
  final List<String> asked = [];
  final List<
    ({String? id, String name, String phone, String address, String birthday})
  >
  saved = [];
  String? failWith;

  @override
  Future<GuestPage> list({
    String query = '',
    int page = 1,
    int pageSize = 50,
  }) async {
    asked.add(query);
    final q = query.trim().toLowerCase();
    final found = q.isEmpty
        ? guests
        : guests
              .where(
                (g) =>
                    g.fullName.toLowerCase().contains(q) ||
                    (g.phone ?? '').contains(q),
              )
              .toList();
    return GuestPage(items: found, total: found.length);
  }

  @override
  Future<void> create({
    required String fullName,
    String? phone,
    String? address,
    String? birthday,
    String? notes,
  }) async {
    if (failWith != null) throw Exception(failWith);
    saved.add((
      id: null,
      name: fullName,
      phone: phone ?? '',
      address: address ?? '',
      birthday: birthday ?? '',
    ));
  }

  @override
  Future<void> update(
    String id, {
    required String fullName,
    String? phone,
    String? address,
    String? birthday,
    String? notes,
  }) async {
    saved.add((
      id: id,
      name: fullName,
      phone: phone ?? '',
      address: address ?? '',
      birthday: birthday ?? '',
    ));
  }

  @override
  Future<List<GuestHit>> lookup(String phone) async => const [];
}

Future<void> pump(WidgetTester tester, FakeGuestBook api) async {
  tester.view.physicalSize = const Size(1400, 1000);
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
        home: Scaffold(body: GuestsTabScreen(api: api)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Поле панели гостя по прежнему порядку: имя, телефон, адрес, день
/// рождения, заметка. На экране телефон и день рождения теперь стоят рядом,
/// поэтому поля ищутся по ключам, а не по месту.
Finder _sheetField(int index) => find.descendant(
  of: find.byKey(
    ValueKey(
      const [
        'guest-name',
        'guest-phone',
        'guest-address',
        'guest-birthday',
        'guest-notes',
      ][index],
    ),
  ),
  matching: find.byType(TextField),
);

const _merjen = Guest(
  id: 'g1',
  fullName: 'Мерджен',
  phone: '+99365112233',
  address: 'Огузхан 7, кв 12',
  birthday: '1994-03-21',
  visitsCount: 4,
  totalSpent: 520,
);
const _aina = Guest(id: 'g2', fullName: 'Айна', phone: '+99365998877');

void main() {
  testWidgets('показывает гостей филиала с визитами и суммой', (tester) async {
    await pump(tester, FakeGuestBook(const [_merjen, _aina]));

    expect(find.text('Мерджен'), findsOneWidget);
    expect(find.textContaining('4 визита'), findsOneWidget);
    expect(find.text('Айна'), findsOneWidget);
    expect(find.textContaining('2 гостя'), findsOneWidget);
  });

  testWidgets('ищет по имени', (tester) async {
    final api = FakeGuestBook(const [_merjen, _aina]);
    await pump(tester, api);

    await tester.enterText(find.byType(TextField).first, 'айна');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(api.asked.last, 'айна');
    expect(find.text('Айна'), findsOneWidget);
    expect(find.text('Мерджен'), findsNothing);
  });

  testWidgets('заводит нового гостя', (tester) async {
    final api = FakeGuestBook(const []);
    await pump(tester, api);

    await tester.tap(find.text('Новый гость'));
    await tester.pumpAndSettle();
    await tester.enterText(_sheetField(0), 'Бягуль');
    await tester.pump();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(api.saved.single.name, 'Бягуль');
    expect(find.text('Новый гость'), findsOneWidget); // панель закрылась
  });

  testWidgets('занятый номер показывает ответ бокса, а не падает', (
    tester,
  ) async {
    final api = FakeGuestBook(const [])
      ..failWith = 'Этот номер уже записан за гостем «Первый»';
    await pump(tester, api);

    await tester.tap(find.text('Новый гость'));
    await tester.pumpAndSettle();
    await tester.enterText(_sheetField(0), 'Второй');
    await tester.pump();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Первый'), findsOneWidget);
  });

  testWidgets('по строке гостя открывается правка', (tester) async {
    final api = FakeGuestBook(const [_merjen]);
    await pump(tester, api);

    await tester.tap(find.text('Мерджен'));
    await tester.pumpAndSettle();
    await tester.enterText(_sheetField(0), 'Мерджен Атаева');
    await tester.pump();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(api.saved.single.id, 'g1');
    expect(api.saved.single.name, 'Мерджен Атаева');
  });

  testWidgets('в строке видно адрес и день рождения', (tester) async {
    await pump(tester, FakeGuestBook(const [_merjen]));

    expect(find.textContaining('Огузхан 7, кв 12'), findsOneWidget);
    expect(find.textContaining('ДР 21.03'), findsOneWidget);
  });

  testWidgets('день рождения правится и уходит боксу датой', (tester) async {
    final api = FakeGuestBook(const [_merjen]);
    await pump(tester, api);

    await tester.tap(find.text('Мерджен'));
    await tester.pumpAndSettle();
    // Поле уже заполнено в том виде, в каком его читают люди.
    expect(find.text('21.03.1994'), findsOneWidget);
    await tester.enterText(_sheetField(3), '05121990');
    await tester.pump();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(api.saved.single.birthday, '1990-12-05');
  });

  testWidgets('половина даты сохранить не даёт', (tester) async {
    final api = FakeGuestBook(const [_merjen]);
    await pump(tester, api);

    await tester.tap(find.text('Мерджен'));
    await tester.pumpAndSettle();
    await tester.enterText(_sheetField(3), '3102');
    await tester.pump();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(api.saved, isEmpty);
    expect(find.text('Такой даты не бывает'), findsOneWidget);
  });

  testWidgets('31 февраля — не дата', (tester) async {
    final api = FakeGuestBook(const [_merjen]);
    await pump(tester, api);

    await tester.tap(find.text('Мерджен'));
    await tester.pumpAndSettle();
    await tester.enterText(_sheetField(3), '31021990');
    await tester.pump();

    expect(find.text('Такой даты не бывает'), findsOneWidget);
  });

  testWidgets('адрес правится руками', (tester) async {
    final api = FakeGuestBook(const [_merjen]);
    await pump(tester, api);

    await tester.tap(find.text('Мерджен'));
    await tester.pumpAndSettle();
    await tester.enterText(_sheetField(2), 'Азади 12, кв 3');
    await tester.pump();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(api.saved.single.address, 'Азади 12, кв 3');
  });
}
