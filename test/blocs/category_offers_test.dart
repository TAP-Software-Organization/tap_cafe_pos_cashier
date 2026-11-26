import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/blocs/menu/menu_bloc.dart';
import 'package:tap_console/blocs/menu/menu_event.dart';
import 'package:tap_console/models/menu_catalog.dart';
import 'package:tap_console/models/menu_category.dart';
import 'package:tap_console/models/promo_badge.dart';
import 'package:tap_console/services/menu_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';

/// What a whole section is on offer for.
///
/// The catalog has always said so, per category — the guest menu puts it on
/// the tab as a pill. The till threw it away on the way in: the field was
/// not on the model at all, so a cashier looking at the same menu could not
/// tell a section on promotion from any other, and had to go and find the
/// offer on the Promotions page.
class _FakeMenuApi extends MenuApiService {
  _FakeMenuApi(this.answer);

  final MenuCatalog answer;

  @override
  Future<MenuCatalog> getCatalog() async => answer;
}

void main() {
  MenuCategory category(List<Map<String, dynamic>> promotions) =>
      MenuCategory.fromJson({
        'id': 'c1',
        'branchId': 'b1',
        'nameEn': 'Breakfast',
        'nameRu': 'Завтраки',
        'nameTm': 'Ertirlikler',
        'dishes': const [],
        'combos': const [],
        'promotions': promotions,
      });

  Future<List<PromoBadge>> offersOnTheTab(
    List<Map<String, dynamic>> promotions,
  ) async {
    final bloc = MenuBloc(
      menuApiService: _FakeMenuApi(
        MenuCatalog(
          categories: [category(promotions)],
          combos: const [],
          promotions: const [],
        ),
      ),
      idRegistry: MenuIdRegistry.instance,
    );
    bloc.add(const MenuLoadCategories());
    final state = await bloc.stream.firstWhere((s) => !s.isLoading);
    await bloc.close();
    return state.categories.first.sectionOffers;
  }

  test(
    'the catalog says what covers a section, and the till now reads it',
    () async {
      final offers = await offersOnTheTab([
        {'id': 'p1', 'kind': 'PERCENT_OFF', 'percent': 10, 'nameRu': 'Утро'},
      ]);

      expect(offers, hasLength(1));
      expect(offers.first.label('ru'), '−10%');
    },
  );

  test('reads buy-x-get-y the same way the guest menu does', () async {
    final offers = await offersOnTheTab([
      {'id': 'p2', 'kind': 'BUY_X_GET_Y', 'buyQuantity': 2, 'getQuantity': 1},
    ]);

    expect(offers.first.label('ru'), '2 + 1');
  });

  test('a section nobody put on offer carries none', () async {
    expect(await offersOnTheTab(const []), isEmpty);
  });

  test('survives a server that does not send the field at all', () async {
    // An older box, or the uncategorized bucket.
    final bare = MenuCategory.fromJson({
      'id': 'c2',
      'branchId': 'b1',
      'nameEn': 'Soups',
      'dishes': const [],
      'combos': const [],
    });

    expect(bare.promotions, isEmpty);
  });
}
