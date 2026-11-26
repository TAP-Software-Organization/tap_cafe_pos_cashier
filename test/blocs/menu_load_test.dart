import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/blocs/menu/menu_bloc.dart';
import 'package:tap_console/blocs/menu/menu_event.dart';
import 'package:tap_console/models/menu_catalog.dart';
import 'package:tap_console/services/menu_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';

/// An empty catalog, a catalog still on its way and one that failed to load
/// were all the same to the till: no categories, so a spinner. Pointed at a
/// server whose catalog is genuinely empty, the menu appeared to hang for
/// ever.
class _FakeMenuApi extends MenuApiService {
  _FakeMenuApi();

  MenuCatalog? answer;
  Object? failWith;

  @override
  Future<MenuCatalog> getCatalog() async {
    if (failWith != null) throw failWith!;
    return answer ??
        const MenuCatalog(categories: [], combos: [], promotions: []);
  }
}

void main() {
  late _FakeMenuApi api;

  MenuBloc build() =>
      MenuBloc(menuApiService: api, idRegistry: MenuIdRegistry.instance);

  setUp(() => api = _FakeMenuApi());

  test('an empty catalog is an answer, not a wait', () async {
    final bloc = build();

    bloc.add(const MenuLoadCategories());
    final state = await bloc.stream.firstWhere((s) => !s.isLoading);

    expect(state.categories, isEmpty);
    expect(state.isLoading, isFalse);
    expect(state.error, isNull);
    // Which is what tells the screen to say "nothing here" instead of
    // spinning.
    expect(state.hasAnswer, isTrue);
    await bloc.close();
  });

  test('it says it is loading while it is', () async {
    final bloc = build();

    bloc.add(const MenuLoadCategories());
    final loading = await bloc.stream.first;

    expect(loading.isLoading, isTrue);
    await bloc.close();
  });

  test('a failed load is reported, not swallowed', () async {
    // It used to be caught and printed, which left the same empty state as a
    // successful empty load — and the same spinner.
    api.failWith = Exception('Connection refused');
    final bloc = build();

    bloc.add(const MenuLoadCategories());
    final state = await bloc.stream.firstWhere((s) => !s.isLoading);

    expect(state.error, contains('Connection refused'));
    expect(state.hasAnswer, isFalse);
    await bloc.close();
  });

  test('a retry after a failure clears the error', () async {
    api.failWith = Exception('Connection refused');
    final bloc = build();
    bloc.add(const MenuLoadCategories());
    await bloc.stream.firstWhere((s) => s.error != null);

    api.failWith = null;
    bloc.add(const MenuLoadCategories());
    final state = await bloc.stream.firstWhere(
      (s) => !s.isLoading && s.error == null,
    );

    expect(state.error, isNull);
    await bloc.close();
  });
}
