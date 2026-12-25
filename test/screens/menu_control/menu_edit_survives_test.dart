import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/menu_control/combos/combo_editor.dart';
import 'package:tap_console/screens/menu_control/extras/modificator_row.dart';
import 'package:tap_console/screens/menu_control/menu_control_tab_screen.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';

import '../../support/sections_fakes.dart';
import '../../support/sections_preview.dart';

/// Открытая правка дополнения и комбо не должна теряться: ни при прокрутке
/// (строка, ушедшая за край списка, держится живой), ни при смене отбора
/// слева (сперва вопрос). Новая запись после сохранения видна — отбор
/// сбрасывается на «Все».

const _onion = Modificator(
  id: 1,
  nameTm: 'Sogan',
  nameRu: 'Лук маринованный',
  nameEn: 'Onion',
  price: 5,
);
const _sauce = Modificator(
  id: 2,
  nameTm: 'Sous',
  nameRu: 'Соус томатный',
  nameEn: 'Sauce',
  price: 8,
);

MenuControlState _seed() => menuSeed().copyWith(
  categories: [
    Category(
      id: 1,
      name: 'Шашлыки',
      nameRu: 'Шашлыки',
      products: const [
        Product(
          id: 101,
          name: 'Шашлык',
          nameRu: 'Шашлык',
          price: 95,
          modificators: [_onion],
        ),
      ],
    ),
    Category(
      id: 2,
      name: 'Супы',
      nameRu: 'Супы',
      products: const [
        Product(
          id: 201,
          name: 'Шурпа',
          nameRu: 'Шурпа',
          price: 40,
          modificators: [_sauce],
        ),
      ],
    ),
  ],
  extras: const [_onion, _sauce],
);

Future<void> _pump(WidgetTester tester, String section) async {
  final rig = MenuSectionRig(seed: _seed());
  addTearDown(rig.close);
  await pumpSection(
    tester,
    size: sectionWide,
    tab: DashboardTab.menu,
    providers: rig.providers,
    body: const MenuControlTabScreen(),
  );
  await tester.tap(find.text(section).first);
  await tester.pumpAndSettle();
}

GlassMasterRow _row(WidgetTester tester, String label) => tester
    .widgetList<GlassMasterRow>(find.byType(GlassMasterRow))
    .firstWhere((r) => r.label == label);

Finder _left(String label) => find.descendant(
  of: find.byType(GlassMasterRow),
  matching: find.text(label),
);

void main() {
  group('дополнения', () {
    testWidgets('открытая правка держит строку живой при прокрутке', (
      tester,
    ) async {
      await _pump(tester, 'Дополнения');
      final rows = find.byType(ModificatorRow);
      expect(
        tester.state<ModificatorRowState>(rows.first).wantKeepAlive,
        isFalse,
      );

      await tester.tap(find.text('Изменить').first);
      await tester.pumpAndSettle();

      final state = tester.state<ModificatorRowState>(rows.first);
      expect(state.isEditing, isTrue);
      expect(state.wantKeepAlive, isTrue);
    });

    testWidgets('смена категории слева при открытой правке сперва спрашивает', (
      tester,
    ) async {
      await _pump(tester, 'Дополнения');
      await tester.tap(find.text('Изменить').first);
      await tester.pumpAndSettle();

      await tester.tap(_left('Супы'));
      await tester.pumpAndSettle();
      expect(find.text('Выйти без сохранения?'), findsOneWidget);

      // «Отмена» — отбор прежний, правка на месте.
      await tester.tap(find.text('Отмена').last);
      await tester.pumpAndSettle();
      expect(_row(tester, 'Все дополнения').selected, isTrue);
      expect(
        tester.state<ModificatorRowState>(find.byType(ModificatorRow).first)
            .isEditing,
        isTrue,
      );

      // «Выйти» — отбор сменился.
      await tester.tap(_left('Супы'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Выйти').last);
      await tester.pumpAndSettle();
      expect(_row(tester, 'Супы').selected, isTrue);
      expect(find.text('Лук маринованный'), findsNothing);
    });

    testWidgets('без открытой правки отбор меняется сразу', (tester) async {
      await _pump(tester, 'Дополнения');
      await tester.tap(_left('Супы'));
      await tester.pumpAndSettle();
      expect(find.text('Выйти без сохранения?'), findsNothing);
      expect(_row(tester, 'Супы').selected, isTrue);
    });

    testWidgets('после создания отбор сбрасывается на «Все»', (tester) async {
      await _pump(tester, 'Дополнения');
      await tester.tap(_left('Супы'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(GlassSectionAction).first);
      await tester.pumpAndSettle();

      // Бокс в тесте не отвечает; сохранение новой строки сообщает вкладке
      // тем же колбэком.
      tester
          .widget<ModificatorRow>(find.byKey(const ValueKey('new')))
          .onSaved!();
      await tester.pumpAndSettle();

      expect(_row(tester, 'Все дополнения').selected, isTrue);
      expect(find.text('Лук маринованный'), findsOneWidget);
    });
  });

  group('комбо', () {
    testWidgets('открытая правка держит строку живой при прокрутке', (
      tester,
    ) async {
      await _pump(tester, 'Комбо');
      final editor = find.byType(ComboEditor).first;
      expect(tester.state<ComboEditorState>(editor).wantKeepAlive, isFalse);

      await tester.tap(find.text('Изменить').first);
      await tester.pumpAndSettle();

      expect(tester.state<ComboEditorState>(editor).isEditing, isTrue);
      expect(tester.state<ComboEditorState>(editor).wantKeepAlive, isTrue);
    });

    testWidgets('после создания отбор сбрасывается на «Все»', (tester) async {
      await _pump(tester, 'Комбо');
      await tester.tap(find.byType(GlassSectionAction).first);
      await tester.pumpAndSettle();

      tester
          .widget<ComboEditor>(find.byKey(const ValueKey('new_combo')))
          .onSaved!();
      await tester.pumpAndSettle();

      expect(_row(tester, 'Все комбо').selected, isTrue);
      expect(find.byKey(const ValueKey('new_combo')), findsNothing);
    });
  });
}
