import 'package:baytown_admin/widgets/ds/ds.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpHost(
  WidgetTester tester, {
  VoidCallback? onTap,
  Duration duration = const Duration(seconds: 6),
  String? message = 'Капучино · Стол 4',
}) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () => DsAlertBanner.show(
                context,
                title: 'Ожидает решения по отказу',
                message: message,
                tone: DsTone.error,
                onTap: onTap,
                duration: duration,
              ),
              child: const Text('fire'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('the banner drops in over whatever is on screen', (tester) async {
    await _pumpHost(tester);
    await tester.tap(find.text('fire'));
    await tester.pumpAndSettle();

    expect(find.text('Ожидает решения по отказу'), findsOneWidget);
    expect(find.text('Капучино · Стол 4'), findsOneWidget);
    // Still over the page it covered, not instead of it.
    expect(find.text('fire'), findsOneWidget);
  });

  testWidgets('it leaves on its own', (tester) async {
    // The console is a wall-mounted screen; a banner nobody dismisses would
    // sit there over the orders until someone touched it.
    await _pumpHost(tester, duration: const Duration(seconds: 2));
    await tester.tap(find.text('fire'));
    await tester.pumpAndSettle();
    expect(find.text('Ожидает решения по отказу'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Ожидает решения по отказу'), findsNothing);
  });

  testWidgets('tapping it runs the action after it has gone', (tester) async {
    // The banner sits in the root overlay, above dialogs — running the action
    // first would open one underneath it.
    var opened = 0;
    var bannerGoneWhenOpened = false;

    await _pumpHost(
      tester,
      onTap: () {
        opened++;
        bannerGoneWhenOpened = find
            .text('Ожидает решения по отказу')
            .evaluate()
            .isEmpty;
      },
    );
    await tester.tap(find.text('fire'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ожидает решения по отказу'));
    await tester.pumpAndSettle();

    expect(opened, 1);
    expect(bannerGoneWhenOpened, isTrue);
  });

  testWidgets('the close button dismisses it', (tester) async {
    await _pumpHost(tester);
    await tester.tap(find.text('fire'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('Ожидает решения по отказу'), findsNothing);
  });

  testWidgets('a long dish name is cut, not overflowed', (tester) async {
    await _pumpHost(
      tester,
      message:
          'Ýörite taýýarlanan towuk budy bilen bişirilen tüwi we gök '
          'önümler · Стол 12 у окна на веранде',
    );
    await tester.tap(find.text('fire'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('two events stack rather than replacing each other', (
    tester,
  ) async {
    await _pumpHost(tester);
    await tester.tap(find.text('fire'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('fire'));
    await tester.pumpAndSettle();

    expect(find.text('Ожидает решения по отказу'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
