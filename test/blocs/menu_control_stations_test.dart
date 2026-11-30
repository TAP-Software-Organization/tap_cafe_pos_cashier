import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/blocs/menu_control/menu_control_bloc.dart';
import 'package:tap_console/blocs/menu_control/menu_control_event.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/services/menu_control_api_service.dart';
import 'package:tap_console/services/printers_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';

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

  int? lastPrepMinutes;
  bool? lastSetPrepMinutes;

  /// What was sent as the dish's extra stations (card #176); null = left out.
  List<String>? lastExtraStationIds;

  MenuDish _record(
    String? kitchenStationId,
    bool setKitchenStation, {
    List<String>? extraStationIds,
    int? prepMinutes,
    bool setPrepMinutes = false,
  }) {
    writes++;
    lastExtraStationIds = extraStationIds;
    lastStationId = kitchenStationId;
    lastSetStation = setKitchenStation;
    lastPrepMinutes = prepMinutes;
    lastSetPrepMinutes = setPrepMinutes;
    return MenuDish(
      id: 'dish-1',
      branchId: 'branch-1',
      categoryIds: const ['cat-1'],
      name: 'Kebab',
      price: 50,
      kitchenStationId: setKitchenStation ? kitchenStationId : null,
      prepMinutes: setPrepMinutes ? prepMinutes : null,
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
    List<String>? extraStationIds,
    int? prepMinutes,
    bool setPrepMinutes = false,
    String? imageId,
    bool isNew = false,
    bool isComboOnly = false,
    List<String> extraIds = const [],
    List<DishVariant> variants = const [],
    List<Map<String, Object?>> recipe = const [],
  }) async => _record(
    kitchenStationId,
    setKitchenStation,
    extraStationIds: extraStationIds,
    prepMinutes: prepMinutes,
    setPrepMinutes: setPrepMinutes,
  );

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
    List<String>? extraStationIds,
    int? prepMinutes,
    bool setPrepMinutes = false,
    String? imageId,
    bool isNew = false,
    bool isComboOnly = false,
    List<String> extraIds = const [],
    List<DishVariant> variants = const [],
  }) async => _record(
    kitchenStationId,
    setKitchenStation,
    extraStationIds: extraStationIds,
    prepMinutes: prepMinutes,
    setPrepMinutes: setPrepMinutes,
  );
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
    test(
      'stations come down with the menu so the editor can offer them',
      () async {
        final bloc = blocWith(_FakePrintersApi(stations: const [grill, bar]));
        bloc.add(const MenuControlFetchCategories());

        final state = await bloc.stream.firstWhere((s) => !s.isLoading);
        expect(state.stations.map((s) => s.name), ['Grill', 'Bar']);
        await bloc.close();
      },
    );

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

    test('moves a dish between stations', () async {
      bloc.add(
        MenuControlCreateProduct(
          product: product(),
          categoryId: categoryId(),
          kitchenStationId: 'station-bar',
          setKitchenStation: true,
        ),
      );

      await bloc.stream.firstWhere((s) => !s.isCreating);
      expect(menuApi.lastStationId, 'station-bar');
    });

    test('a caller that says nothing about routing leaves it alone', () async {
      bloc.add(
        MenuControlCreateProduct(product: product(), categoryId: categoryId()),
      );

      await bloc.stream.firstWhere((s) => !s.isCreating);
      expect(menuApi.lastSetStation, isFalse);
    });
  });

  /// Lives beside the routing tests because it is the same question — what
  /// the console actually sends about a dish — and both hang on the same
  /// "was this field decided at all" flag.
  group('how long a dish takes', () {
    late MenuControlBloc bloc;

    setUp(() async {
      bloc = blocWith(_FakePrintersApi(stations: const [grill, bar]));
      bloc.add(const MenuControlFetchCategories());
      await bloc.stream.firstWhere((s) => !s.isLoading);
    });

    tearDown(() => bloc.close());

    int categoryId() => bloc.state.categories.first.id;

    Product product() => Product(id: 0, name: 'Kebab', price: 50);

    test('sends the minutes a new dish was given', () async {
      bloc.add(
        MenuControlCreateProduct(
          product: product(),
          categoryId: categoryId(),
          prepMinutes: 15,
          setPrepMinutes: true,
        ),
      );

      await bloc.stream.firstWhere((s) => !s.isCreating);
      expect(menuApi.lastSetPrepMinutes, isTrue);
      expect(menuApi.lastPrepMinutes, 15);
    });

    test(
      'sends null when the box was left empty, so the dish stays untimed',
      () async {
        bloc.add(
          MenuControlCreateProduct(
            product: product(),
            categoryId: categoryId(),
            prepMinutes: null,
            setPrepMinutes: true,
          ),
        );

        await bloc.stream.firstWhere((s) => !s.isCreating);
        expect(menuApi.lastSetPrepMinutes, isTrue);
        expect(menuApi.lastPrepMinutes, isNull);
      },
    );

    test('a caller that says nothing about the time leaves it alone', () async {
      // The category-removal path dispatches an update carrying no form
      // fields; it must not wipe an estimate somebody had set.
      bloc.add(
        MenuControlCreateProduct(product: product(), categoryId: categoryId()),
      );

      await bloc.stream.firstWhere((s) => !s.isCreating);
      expect(menuApi.lastSetPrepMinutes, isFalse);
    });
  });

  /// Одно блюдо — на несколько станций (card #176).
  group('more stations a dish prints at', () {
    late MenuControlBloc bloc;

    setUp(() async {
      bloc = blocWith(_FakePrintersApi(stations: const [grill, bar]));
      bloc.add(const MenuControlFetchCategories());
      await bloc.stream.firstWhere((s) => !s.isLoading);
    });

    tearDown(() => bloc.close());

    int categoryId() => bloc.state.categories.first.id;

    Product product() => Product(id: 0, name: 'Burger', price: 50);

    test('sends the extra stations that were picked', () async {
      bloc.add(
        MenuControlCreateProduct(
          product: product(),
          categoryId: categoryId(),
          kitchenStationId: 'station-grill',
          setKitchenStation: true,
          extraStationIds: const ['station-bar'],
        ),
      );

      await bloc.stream.firstWhere((s) => !s.isCreating);
      expect(menuApi.lastExtraStationIds, ['station-bar']);
    });

    test('leaves the field out when the box never offered it', () async {
      // A box from before #176 refuses a key it does not know.
      bloc.add(
        MenuControlCreateProduct(
          product: product(),
          categoryId: categoryId(),
          kitchenStationId: 'station-grill',
          setKitchenStation: true,
        ),
      );

      await bloc.stream.firstWhere((s) => !s.isCreating);
      expect(menuApi.lastExtraStationIds, isNull);
    });
  });

  group('reading a dish', () {
    Map<String, dynamic> json([Map<String, dynamic> more = const {}]) => {
      'id': 'd1',
      'branchId': 'b1',
      'nameEn': 'Burger',
      'price': '50.00',
      'kitchenStationId': 'station-grill',
      ...more,
    };

    test('a box from before #176 answers no list — the editor offers none', () {
      expect(MenuDish.fromJson(json()).extraStationIds, isNull);
    });

    test('a box that knows the field answers it, empty included', () {
      expect(
        MenuDish.fromJson(json({'extraStationIds': []})).extraStationIds,
        isEmpty,
      );
      expect(
        MenuDish.fromJson(
          json({
            'extraStationIds': ['station-bar'],
          }),
        ).extraStationIds,
        ['station-bar'],
      );
    });
  });
}
