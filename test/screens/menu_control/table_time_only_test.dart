import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/tables_control/tables_control.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/menu_control/halls/table_row.dart';

/// Признак «только время» ставит кассир руками.
///
/// Вывести его из тарифа нельзя: тариф заводят на зал целиком, и караоке-
/// комната, где время продают и едят прямо там, осталась бы без счёта на
/// еду (Расул, 16 дек 2026).
class _Recording extends TablesControlBloc {
  _Recording({
    this.table = const RestaurantTable(id: 't1', hallId: 'h1', name: '1'),
  });

  final RestaurantTable table;
  final List<TablesControlEvent> seen = <TablesControlEvent>[];

  @override
  TablesControlState get state => TablesControlState(
    halls: const [RestaurantHall(id: 'h1', branchId: 'b1', name: 'Зал')],
    tables: [table],
  );

  @override
  void add(TablesControlEvent event) => seen.add(event);

  /// Карточка ждёт, пока блок договорит («сохранилось»), и только потом
  /// отпускает кнопку. Настоящих запросов здесь нет, поэтому отвечаем сразу.
  @override
  Stream<TablesControlState> get stream =>
      Stream<TablesControlState>.value(state);
}

/// Стоит ли на экране карточка нового стола.
bool _creating = true;

Future<_Recording> _pump(WidgetTester tester, {RestaurantTable? table}) async {
  _creating = true;
  final bloc = _Recording(
    table: table ?? const RestaurantTable(id: 't1', hallId: 'h1', name: '1'),
  );

  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  LanguageProvider.instance.setLanguage('ru');

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        BlocProvider<TablesControlBloc>.value(value: bloc),
      ],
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
          // Карточку создания экран убирает сам, как только стол заведён:
          // без этого она осталась бы на месте уже без стола.
          body: table == null
              ? StatefulBuilder(
                  builder: (context, setState) => _creating
                      ? TableRowCard(
                          hallId: 'h1',
                          isCreating: true,
                          onCancelCreate: () =>
                              setState(() => _creating = false),
                        )
                      : const SizedBox.shrink(),
                )
              : TableRowCard(table: table),
        ),
      ),
    ),
  );
  await tester.pump();
  return bloc;
}

void main() {
  testWidgets('новый стол заводят обычным', (tester) async {
    final bloc = await _pump(tester);

    await tester.enterText(find.byType(TextField).first, 'Бильярд 1');
    await tester.tap(find.text('Добавить стол'));
    await tester.pumpAndSettle();

    final event = bloc.seen.single as TablesControlCreateTable;
    expect(event.timeOnly, isFalse);
  });

  testWidgets('отметили «Только время» — стол уходит таким на бокс', (
    tester,
  ) async {
    final bloc = await _pump(tester);

    await tester.enterText(find.byType(TextField).first, 'Бильярд 1');
    await tester.tap(find.byKey(const ValueKey('table-time-only')));
    await tester.pump();
    await tester.tap(find.text('Добавить стол'));
    await tester.pumpAndSettle();

    final event = bloc.seen.single as TablesControlCreateTable;
    expect(event.timeOnly, isTrue);
    expect(event.name, 'Бильярд 1');
  });

  testWidgets('у бильярдного стола признак виден и снимается', (tester) async {
    // Правка существующего: переключатель приходит уже поднятым, иначе
    // кассир, зашедший поменять имя, сохранил бы стол обычным.
    const table = RestaurantTable(
      id: 't1',
      hallId: 'h1',
      name: 'Бильярд 1',
      timeOnly: true,
    );
    final bloc = await _pump(tester, table: table);

    expect(find.text('Только время'), findsOneWidget);

    await tester.tap(find.byTooltip('Изменить'));
    await tester.pump();

    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect((bloc.seen.single as TablesControlUpdateTable).timeOnly, isTrue);

    await tester.tap(find.byTooltip('Изменить'));
    await tester.pump();

    bloc.seen.clear();
    await tester.tap(find.byKey(const ValueKey('table-time-only')));
    await tester.pump();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect((bloc.seen.single as TablesControlUpdateTable).timeOnly, isFalse);
  });
}
