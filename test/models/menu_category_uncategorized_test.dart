import 'package:flutter_test/flutter_test.dart';
import 'package:baytown_admin/models/menu_category.dart';

/// The catalog carries one category the server makes up rather than reads:
/// the bucket for dishes belonging to no category. It arrives without an id,
/// and a hard cast on it threw — taking every other category and every dish
/// down with it, because one throw fails the whole parse.
Map<String, dynamic> _category(Map<String, dynamic> overrides) => {
  'id': 'cat-1',
  'branchId': 'branch-1',
  'nameEn': 'Drinks',
  'dishes': <Map<String, dynamic>>[],
  ...overrides,
};

void main() {
  test('a real category keeps its own id', () {
    expect(MenuCategory.fromJson(_category({})).id, 'cat-1');
  });

  test('the bucket with no id gets the one the apps agree on', () {
    final category = MenuCategory.fromJson(
      _category({'id': null, 'nameEn': 'Uncategorized'}),
    );

    expect(category.id, uncategorizedCategoryId);
    expect(category.nameEn, 'Uncategorized');
  });

  test('a missing id key is the same as a null one', () {
    final raw = _category({})..remove('id');
    expect(MenuCategory.fromJson(raw).id, uncategorizedCategoryId);
  });

  test('it keeps the dishes it was carrying', () {
    // The whole point: 282 dishes lived in this bucket, and every one of them
    // vanished with the throw.
    final category = MenuCategory.fromJson(
      _category({
        'id': null,
        'dishes': [
          {
            'id': 'd1',
            'branchId': 'branch-1',
            'nameEn': 'Latte',
            'price': '30',
          },
        ],
      }),
    );

    expect(category.dishes, hasLength(1));
    expect(category.dishes.single.id, 'd1');
  });
}
