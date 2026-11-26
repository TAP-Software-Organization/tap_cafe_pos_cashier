import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/category.dart';
import 'package:tap_console/models/product.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/menu_control/categories/folder_picker_drawer.dart';

/// Putting a category into a folder.
///
/// A folder is a category with categories inside it, so this screen is the
/// whole of «сделать папкой». It offers only the moves the backends accept —
/// one level, and a folder holds no dishes — so the cashier is not shown a
/// choice that comes back as a refusal.
Category cat(int id, String name, {int? parent, int dishes = 0}) => Category(
  id: id,
  name: name,
  nameRu: name,
  parentCategoryId: parent,
  products: List.generate(
    dishes,
    (i) => Product(id: id * 100 + i, name: 'd$i', price: 1),
  ),
);

Future<int?> _pumpAndRead(
  WidgetTester tester, {
  required Category moving,
  required List<Category> all,
  String? tapText,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1400, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  int? picked;
  var called = false;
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
        home: Scaffold(
          body: FolderPickerDrawer(
            category: moving,
            all: all,
            onPick: (id) {
              picked = id;
              called = true;
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (tapText != null) {
    await tester.tap(find.text(tapText));
    await tester.pumpAndSettle();
  }
  return called ? picked : null;
}

void main() {
  testWidgets('offers an empty top-level category as a folder', (tester) async {
    final drinks = cat(1, 'Напитки');
    final coffee = cat(2, 'Кофе', dishes: 3);

    final picked = await _pumpAndRead(
      tester,
      moving: coffee,
      all: [drinks, coffee],
      tapText: 'Напитки',
    );

    expect(picked, 1);
  });

  testWidgets('does not offer a category that holds dishes', (tester) async {
    // A folder holds categories, never dishes — the server refuses it, so
    // offering it here would produce an error the cashier cannot act on.
    final food = cat(1, 'Еда', dishes: 2);
    final coffee = cat(2, 'Кофе');

    await _pumpAndRead(tester, moving: coffee, all: [food, coffee]);

    expect(find.text('Еда'), findsNothing);
    expect(find.text('Положить некуда'), findsOneWidget);
  });

  testWidgets('does not offer a category that is already inside a folder', (
    tester,
  ) async {
    // That would be a second level.
    final drinks = cat(1, 'Напитки');
    final coffee = cat(2, 'Кофе', parent: 1);
    final tea = cat(3, 'Чай');

    await _pumpAndRead(tester, moving: tea, all: [drinks, coffee, tea]);

    expect(find.text('Кофе'), findsNothing);
    expect(find.text('Напитки'), findsOneWidget);
  });

  testWidgets('does not offer the category itself', (tester) async {
    final drinks = cat(1, 'Напитки');
    final tea = cat(2, 'Чай');

    await _pumpAndRead(tester, moving: drinks, all: [drinks, tea]);

    expect(find.text('Напитки'), findsOneWidget); // only the sheet's own title
  });

  testWidgets('says a folder cannot go into a folder', (tester) async {
    final drinks = cat(1, 'Напитки');
    final coffee = cat(2, 'Кофе', parent: 1);
    final food = cat(3, 'Еда');

    await _pumpAndRead(tester, moving: drinks, all: [drinks, coffee, food]);

    expect(find.textContaining('Это уже папка'), findsOneWidget);
    expect(find.text('Еда'), findsNothing);
  });

  testWidgets('offers the way back out only from inside a folder', (
    tester,
  ) async {
    final drinks = cat(1, 'Напитки');
    final coffee = cat(2, 'Кофе', parent: 1);

    final picked = await _pumpAndRead(
      tester,
      moving: coffee,
      all: [drinks, coffee],
      tapText: 'Вынести на верхний уровень',
    );

    expect(picked, isNull);
  });

  testWidgets('does not offer the way out at the top level', (tester) async {
    final tea = cat(1, 'Чай');

    await _pumpAndRead(tester, moving: tea, all: [tea]);

    expect(find.text('Вынести на верхний уровень'), findsNothing);
  });
}
