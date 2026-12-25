import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/menu_control/categories/categories_tab.dart';

/// Пункт «в папку» в «Ещё» у выбранной категории.
///
/// Подпись бралась из состояния строки категории, и пока та не собрана,
/// пункт назывался «Категория» — ни о чём. Теперь подпись считается из
/// списка категорий: где категория стоит сейчас.
Category _cat(int id, String name, {int? parent}) => Category(
  id: id,
  name: name,
  nameRu: name,
  nameTm: name,
  parentCategoryId: parent,
  products: const [],
);

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('ru'));
  });

  final all = [
    _cat(1, 'Напитки'),
    _cat(2, 'Чай', parent: 1),
    _cat(3, 'Кофе', parent: 1),
    _cat(4, 'Супы'),
    _cat(9, 'Сирота', parent: 404),
  ];

  test('категория без папки зовёт «Положить в папку»', () {
    expect(categoryFolderLabel(l10n, 'ru', all, all[3]), 'Положить в папку');
    expect(categoryFolderLabel(l10n, 'ru', all, all[3]), l10n.folderPutInto);
  });

  test('категория в папке названа именем папки', () {
    expect(categoryFolderLabel(l10n, 'ru', all, all[1]), 'Напитки');
  });

  test('папка говорит, сколько в ней категорий', () {
    expect(categoryFolderLabel(l10n, 'ru', all, all[0]), l10n.folderHolds(2));
  });

  test('папки уже нет — запасная подпись, а не пусто и не «Категория»', () {
    final label = categoryFolderLabel(l10n, 'ru', all, all[4]);
    expect(label, l10n.folderPutInto);
    expect(label, isNot(l10n.secGlassMenuCategory));
  });
}
