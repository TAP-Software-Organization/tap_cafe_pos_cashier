@Tags(['preview'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/menu_control/menu_control.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/menu_control/dish_edit_screen.dart';
import 'package:tap_console/theme/app_theme.dart';

/// Редактирование блюда — на своём экране, панелями.
///
/// До этого те же поля разворачивались внутри строки категории, и двадцать с
/// лишним категорий висели там стеной серых чипов. Картинка, потому что это
/// как раз то, на что надо смотреть; поведение держит
/// test/screens/menu_control/dish_edit_screen_test.dart.
///
///   Посмотреть:  flutter test --tags preview --run-skipped
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens
Future<void> _loadFonts() async {
  final loader = FontLoader('Nunito');
  for (final path in const [
    'assets/fonts/nunito/Nunito-SemiBold.ttf',
    'assets/fonts/nunito/Nunito-Bold.ttf',
    'assets/fonts/nunito/Nunito-ExtraBold.ttf',
    'assets/fonts/nunito/Nunito-Black.ttf',
  ]) {
    loader.addFont(
      File(path).readAsBytes().then((b) => ByteData.view(b.buffer)),
    );
  }
  await loader.load();

  for (
    var dir = File(Platform.resolvedExecutable).parent;
    dir.path != dir.parent.path;
    dir = dir.parent
  ) {
    final icons = File('${dir.path}/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final glyphs = FontLoader('MaterialIcons');
      glyphs.addFont(icons.readAsBytes().then((b) => ByteData.view(b.buffer)));
      await glyphs.load();
      break;
    }
  }
}

class _Menu extends MenuControlBloc {
  _Menu() {
    emit(
      MenuControlState(
        categories: [
          Category(
            id: 1,
            name: 'Çorbalar',
            nameRu: 'Супы',
            nameTm: 'Çorbalar',
            products: const [],
          ),
          for (var i = 2; i <= 24; i++)
            Category(
              id: i,
              name: 'Category $i',
              nameRu: 'Категория $i',
              products: const [],
            ),
        ],
        stations: const [
          Printer(id: 's1', name: 'Кухня', printerIp: '192.168.1.50'),
          Printer(id: 's2', name: 'Бар', printerIp: '192.168.1.51'),
          Printer(id: 's3', name: 'Мангал', printerIp: '', isActive: false),
        ],
      ),
    );
  }
}

Product _dish() => const Product(
  id: 7,
  name: 'Dograma',
  nameRu: 'Дограма',
  nameTm: 'Dograma',
  nameEn: 'Dograma',
  price: 45,
  modificators: [
    Modificator(
      id: 1,
      nameTm: 'Goşmaça et',
      nameRu: 'Доп. мясо',
      nameEn: 'Extra meat',
      price: 15,
    ),
    Modificator(
      id: 2,
      nameTm: 'Gatyk',
      nameRu: 'Катык',
      nameEn: 'Yoghurt',
      price: 5,
    ),
  ],
  variants: [
    DishVariant(id: 'v1', nameEn: 'Small', nameRu: 'Маленькая', priceDelta: -5),
    DishVariant(
      id: 'v2',
      nameEn: 'Family',
      nameRu: 'Семейная',
      priceDelta: 25,
      sortOrder: 1,
    ),
  ],
);

Future<void> _draw(
  WidgetTester tester, {
  required String language,
  required Size size,
  Product? product,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  // Мягкие тени — только для снимка; `_snap` возвращает переменную.
  debugDisableShadows = false;

  LanguageProvider.instance.setLanguage(language);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        BlocProvider<MenuControlBloc>(create: (_) => _Menu()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: Locale(language),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light,
        home: DishEditScreen(product: product, categoryId: 1),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(_loadFonts);

  // Облик «Стекло» (макет GlassDishEdit): полоса с возвратом «Меню», панели
  // блюда, «Сохранить» / «Отмена» / «Убрать из категории» — плитками справа.
  for (final (size, tag) in const [
    (Size(1366, 768), '1366'),
    (Size(1024, 768), '1024'),
  ]) {
    testWidgets('блюдо: основное, $tag', (tester) async {
      await _draw(tester, language: 'ru', size: size, product: _dish());
      await _snap('glass_dish_edit_$tag.png');
    });

    testWidgets('блюдо: цена и порции, $tag', (tester) async {
      await _draw(tester, language: 'ru', size: size, product: _dish());
      await tester.tap(find.text('Цена и порции'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _snap('glass_dish_edit_price_$tag.png');
    });
  }

  // Новое блюдо: тот же экран без «убрать из категории» и без порций.
  testWidgets('новое блюдо', (tester) async {
    await _draw(tester, language: 'ru', size: const Size(1366, 768));
    await _snap('glass_dish_edit_new_1366.png');
  });
}

Future<void> _snap(String file) async {
  try {
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
  } finally {
    debugDisableShadows = true;
  }
}
