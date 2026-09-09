import 'package:baytown_admin/widgets/ds/ds.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A choice is made in a panel, not in a list that drops out of the field. The
/// panel is what every other decision in this console opens.
Future<void> pump(
  WidgetTester tester, {
  String? selected,
  required ValueChanged<String> onSelected,
}) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: DsPickerField<String>(
        label: 'Стол',
        hint: 'Выберите стол',
        selected: selected,
        options: const [
          DsPickerOption(value: 't1', label: 'Table 1', caption: 'Main Hall'),
          DsPickerOption(value: 't2', label: 'Table 2', caption: 'Main Hall'),
        ],
        onSelected: onSelected,
      ),
    ),
  ),
);

void main() {
  testWidgets('says what it is for until something is chosen', (tester) async {
    await pump(tester, onSelected: (_) {});

    expect(find.text('Выберите стол'), findsOneWidget);
  });

  testWidgets('shows the chosen option, not its id', (tester) async {
    await pump(tester, selected: 't2', onSelected: (_) {});

    expect(find.text('Table 2'), findsOneWidget);
    expect(find.text('Выберите стол'), findsNothing);
  });

  testWidgets('opens a panel with every option and their captions', (
    tester,
  ) async {
    await pump(tester, onSelected: (_) {});

    await tester.tap(find.text('Выберите стол'));
    await tester.pumpAndSettle();

    expect(find.text('Table 1'), findsOneWidget);
    expect(find.text('Table 2'), findsOneWidget);
    expect(find.text('Main Hall'), findsNWidgets(2));
  });

  testWidgets('choosing one answers with its value and closes', (tester) async {
    String? picked;
    await pump(tester, onSelected: (v) => picked = v);

    await tester.tap(find.text('Выберите стол'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Table 1'));
    await tester.pumpAndSettle();

    expect(picked, 't1');
    // The panel is gone: the field is all that is left on screen.
    expect(find.text('Main Hall'), findsNothing);
  });

  testWidgets('leaving the panel changes nothing', (tester) async {
    String? picked;
    await pump(tester, selected: 't1', onSelected: (v) => picked = v);

    await tester.tap(find.text('Table 1'));
    await tester.pumpAndSettle();
    // Tapping the scrim closes it without a choice.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(picked, isNull);
  });
}
