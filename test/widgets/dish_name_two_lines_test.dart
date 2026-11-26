import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/utils/menu_grid.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/widgets/menu_product_card.dart';

/// Имя блюда и его состав помещаются в карточку на любой ширине сетки.
///
/// Высота карточки выводилась из её ширины — подвалу доставалась доля 118 из
/// 210. Доля ужимается вместе с колонкой, а кегль нет: имени отведены две
/// жёсткие строки, и на узкой сетке они упирались в низ карточки. Состав
/// уступал место первым, а когда и это кончалось, подвал переполнялся — на
/// сетке в 560 точек ровно это и происходило. У планшета гостя та же
/// арифметика резала вторую строку имени пополам.
///
/// Здесь проверяется то же, что видит кассир: текст в ячейке занимает
/// столько же, сколько занял бы, не мешай ему ничего, — при любой ширине и
/// любом системном размере шрифта.
const _uuid = '11111111-1111-4111-8111-111111111111';
const _name = 'Лингвини с креветками в сливочном соусе 300гр';
const _parts = 'креветки, сливки, пармезан, чеснок, петрушка, лингвини';

Product _dish() {
  MenuIdRegistry.instance.registerDishes([
    MenuDish(
      id: _uuid,
      branchId: 'b1',
      categoryIds: const [],
      name: _name,
      nameRu: _name,
      price: 140,
      ingredientsRu: _parts,
    ),
  ]);
  return Product(
    id: MenuIdRegistry.instance.productIds.idFor(_uuid),
    name: _name,
    nameRu: _name,
    price: 140,
  );
}

void main() {
  /// Высота имени и состава в ячейке такой ширины. [slack] — лишняя высота,
  /// которой у карточки в сетке нет: с ней видно, сколько текст занял бы,
  /// если бы его ничто не обрезало.
  Future<(double name, double parts)> text(
    WidgetTester tester, {
    required double gridWidth,
    required double scale,
    double slack = 0,
  }) async {
    LanguageProvider.instance.setLanguage('ru');
    tester.view.physicalSize = const Size(2400, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final scaler = TextScaler.linear(scale);
    final width = MenuGrid.regular.cellWidth(gridWidth);
    final height = MenuGrid.regular.cardExtent(gridWidth, scaler) + slack;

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
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: scaler),
            child: child!,
          ),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                height: height,
                child: MenuProductCard(product: _dish(), onAdd: () {}),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    return (
      tester.getSize(find.text(_name)).height,
      tester.getSize(find.text(_parts)).height,
    );
  }

  // 560 — та ширина, на которой подвал переполнялся; дальше обычные
  // раскладки кассы, вплоть до широкого экрана на семь колонок.
  for (final grid in [560.0, 700.0, 850.0, 964.0, 1100.0, 1400.0, 1700.0]) {
    for (final scale in [1.0, 1.15, 1.3]) {
      testWidgets('сетка ${grid.toInt()}, шрифт ×$scale', (tester) async {
        final whole = await text(
          tester,
          gridWidth: grid,
          scale: scale,
          slack: 200,
        );
        final inCell = await text(tester, gridWidth: grid, scale: scale);

        expect(
          whole.$1,
          greaterThan(MenuGrid.regular.nameLineHeight),
          reason:
              'имя должно переноситься на вторую строку, иначе проверять '
              'нечего',
        );
        expect(inCell.$1, closeTo(whole.$1, 0.01), reason: 'имя обрезано');
        expect(inCell.$2, closeTo(whole.$2, 0.01), reason: 'состав обрезан');
        // Переполнение подвала — это жёлтые полосы в отладке и молча
        // срезанный текст в сборке для кассы.
        expect(tester.takeException(), isNull);
      });
    }
  }
}
