import 'package:flutter_test/flutter_test.dart';

import 'package:baytown_admin/blocs/menu_control/menu_control_bloc.dart';
import 'package:baytown_admin/blocs/menu_control/menu_control_event.dart';
import 'package:baytown_admin/models/models.dart';
import 'package:baytown_admin/services/menu_control_api_service.dart';
import 'package:baytown_admin/services/printers_api_service.dart';
import 'package:baytown_admin/utils/menu_id_registry.dart';

/// Records what the bloc asked the menu API to write, and answers with
/// whatever the test needs back.
class _FakeMenuApi extends MenuControlApiService {
  _FakeMenuApi();

  List<MenuCategory> categories = const [];
  List<MenuDish> dishes = const [];

  String? lastStationId;
  bool? lastSetStation;
  int writes = 0;

  @override
  Future<List<MenuCategory>> fetchCategories() async => categories;

  @override
  Future<List<MenuDish>> fetchDishes() async => dishes;

  @override
  Future<List<MenuExtra>> fetchExtras() async => const [];

  MenuDish _record(String? kitchenStationId, bool setKitchenStation) {
    writes++;
    lastStationId = kitchenStationId;
    lastSetStation = setKitchenStation;
    return MenuDish(
      id: 'dish-1',
      branchId: 'branch-1',
      categoryIds: const ['cat-1'],
      name: 'Kebab',
      price: 50,
      kitchenStationId: setKitchenStation ? kitchenStationId : null,
    );
  }

  @override
  Future<MenuDish> createDish({
    required String nameEn,
    required String nameRu,
    required String nameTm,
    required double price,
    required List<String> categoryIds,
    String? descriptionEn,
    String? descriptionRu,
    String? descriptionTm,
    String? ingredientsEn,
    String? ingredientsRu,
    String? ingredientsTm,
    String? kitchenStationId,
    bool setKitchenStation = false,
    String? imageId,
    bool isNew = false,
    bool isComboOnly = false,
    List<String> extraIds = const [],
  }) async => _record(kitchenStationId, setKitchenStation);

  @override
  Future<MenuDish> updateDish({
    required String id,
    required String nameEn,
    required String nameRu,
    required String nameTm,
    required double price,
    required List<String> categoryIds,
    required bool isActive,
    String? descriptionEn,
    String? descriptionRu,
    String? descriptionTm,
    String? ingredientsEn,
    String? ingredientsRu,
    String? ingredientsTm,
    String? kitchenStationId,
    bool setKitchenStation = false,
    String? imageId,
    bool isNew = false,
    bool isComboOnly = false,
    List<String> extraIds = const [],
  }) async => _record(kitchenStationId, setKitchenStation);
}

class _FakePrintersApi extends PrintersApiService {
  _FakePrintersApi({this.stations = const [], this.fails = false});

  final List<Printer> stations;
  final bool fails;

  @override
  Future<List<Printer>> fetchAll() async {
    if (fails) throw Exception('no stations for you');
    return stations;
  }
}

void main() {
  late _FakeMenuApi menuApi;
  late MenuIdRegistry ids;

  const grill = Printer(
    id: 'station-grill',
    name: 'Grill',
    printerIp: '192.168.2.111',
  );
  const bar = Printer(id: 'station-bar', name: 'Bar', printerIp: '');

  setUp(() {
    menuApi = _FakeMenuApi()
      ..categories = const [
        MenuCategory(id: 'cat-1', branchId: 'branch-1', name: 'Mains'),
      ];
    ids = MenuIdRegistry.instance;
  });

  MenuControlBloc blocWith(PrintersApiService printers) => MenuControlBloc(
    apiService: menuApi,
    printersApiService: printers,
    idRegistry: ids,
  );

  group('loading', () {
    test('stations come down with the menu so the editor can offer them', () async {
      final bloc = blocWith(_FakePrintersApi(stations: const [grill, bar]));
      bloc.add(const MenuControlFetchCategories());

      final state = await bloc.stream.firstWhere((s) => !s.isLoading);
      expect(state.stations.map((s) => s.name), ['Grill', 'Bar']);
      await bloc.close();
    });

    test('a station read that fails leaves the menu itself working', () async {
      final bloc = blocWith(_FakePrintersApi(fails: true));
      bloc.add(const MenuControlFetchCategories());

      final state = await bloc.stream.firstWhere((s) => !s.isLoading);
      expect(state.stations, isEmpty);
      expect(state.error, isNull);
      expect(state.categories, isNotEmpty);
      await bloc.close();
    });
  });

  group('routing a dish', () {
    late MenuControlBloc bloc;

    setUp(() async {
      bloc = blocWith(_FakePrintersApi(stations: const [grill, bar]));
      bloc.add(const MenuControlFetchCategories());
      await bloc.stream.firstWhere((s) => !s.isLoading);
    });

    tearDown(() => bloc.close());

    int categoryId() => bloc.state.categories.first.id;

    Product product() => Product(id: 0, name: 'Kebab', price: 50);

    test('a new dish is created on the station that was picked', () async {
      bloc.add(
        MenuControlCreateProduct(
          product: product(),
          categoryId: categoryId(),
          kitchenStationId: 'station-grill',
          setKitchenStation: true,
        ),
      );

      await bloc.stream.firstWhere((s) => !s.isCreating);
      expect(menuApi.lastSetStation, isTrue);
      expect(menuApi.lastStationId, 'station-grill');
    });

    test('picking "no station" is written, not skipped', () async {
      // Null has to reach the server: it is how a dish stops printing, and
      // treating it as "unset" would make unrouting impossible.
      bloc.add(
        MenuControlCreateProduct(
          product: product(),
          categoryId: categoryId(),
          kitchenStationId: null,
          setKitchenStation: true,
        ),
      );

      await bloc.stream.firstWhere((s) => !s.isCreating);
      expect(menuApi.lastSetStation, isTrue);
      expect(menuApi.lastStationId, isNull);
    });

    test('a caller that says nothing about routing leaves it alone', () async {
      bloc.add(
        MenuControlCreateProduct(product: product(), categoryId: categoryId()),
      );

      await bloc.stream.firstWhere((s) => !s.isCreating);
      expect(menuApi.lastSetStation, isFalse);
    });
  });
}
