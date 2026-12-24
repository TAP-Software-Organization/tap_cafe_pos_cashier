import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/tables_control/tables_control.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/menu_control/halls/halls_tab.dart';
import 'package:tap_console/screens/menu_control/shared/menu_control_section.dart';

class _Recording extends TablesControlBloc {
  _Recording({this.draft = false});

  final bool draft;
  final List<TablesControlEvent> seen = [];

  @override
  TablesControlState get state => TablesControlState(
    halls: const [
      RestaurantHall(id: 'h1', branchId: 'b', name: 'Зал'),
      RestaurantHall(id: 'h2', branchId: 'b', name: 'VIP'),
    ],
    tables: const [
      RestaurantTable(id: 'a', hallId: 'h1', name: 'Стол 1'),
      RestaurantTable(id: 'b', hallId: 'h1', name: 'Стол 2'),
      RestaurantTable(id: 'c', hallId: 'h1', name: 'Стол 3'),
    ],
    draftHallId: draft ? kNewHallId : null,
    editingHallId: draft ? kNewHallId : null,
  );

  @override
  void add(TablesControlEvent event) => seen.add(event);

  @override
  Stream<TablesControlState> get stream => const Stream.empty();
}

Future<_Recording> _pump(WidgetTester tester, {bool draft = false}) async {
  final bloc = _Recording(draft: draft);
  tester.view.physicalSize = const Size(1600, 1000);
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
          body: HallsTab(
            onSectionSelected: (_) {},
            visibleSections: const [MenuControlSection.halls],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return bloc;
}

Future<void> _drag(WidgetTester tester, String key, double dy) async {
  final finger = await tester.startGesture(
    tester.getCenter(find.byKey(ValueKey(key))),
  );
  await tester.pump(const Duration(milliseconds: 50));
  for (var i = 0; i < 10; i++) {
    await finger.moveBy(Offset(0, dy / 10));
    await tester.pump(const Duration(milliseconds: 30));
  }
  await finger.up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('стол тянут за ручку — уходит порядок столов этого зала', (
    tester,
  ) async {
    final bloc = await _pump(tester);
    await _drag(tester, 'drag-table-a', 400);
    expect(
      bloc.seen.single,
      const TablesControlReorderTables(hallId: 'h1', ids: ['b', 'c', 'a']),
    );
  });

  testWidgets('зал тянут за ручку — уходит порядок залов', (tester) async {
    final bloc = await _pump(tester);
    await _drag(tester, 'drag-hall-h2', -600);
    expect(bloc.seen.single, const TablesControlReorderHalls(['h2', 'h1']));
  });

  testWidgets('черновик нового зала не тянется и места не сбивает', (
    tester,
  ) async {
    final bloc = await _pump(tester, draft: true);
    expect(find.byKey(const ValueKey('drag-hall-$kNewHallId')), findsNothing);
    await _drag(tester, 'drag-hall-h2', -700);
    expect(bloc.seen.single, const TablesControlReorderHalls(['h2', 'h1']));
  });
}
