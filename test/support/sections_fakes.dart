import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/single_child_widget.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/services/menu_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';

// Блоки разделов управления на подставных данных. События они не
// исполняют, а записывают: экран под тестом не ходит на бокс, а тест видит,
// что именно экран попросил.

class StubMenuControl extends MenuControlBloc {
  StubMenuControl(MenuControlState seed) {
    emit(seed);
  }

  final List<MenuControlEvent> events = [];

  @override
  void add(MenuControlEvent event) => events.add(event);
}

class StubTables extends TablesControlBloc {
  StubTables(TablesControlState seed) {
    emit(seed);
  }

  final List<TablesControlEvent> events = [];

  @override
  void add(TablesControlEvent event) => events.add(event);
}

class StubStaff extends StaffControlBloc {
  StubStaff(StaffControlState seed) {
    emit(seed);
  }

  final List<StaffControlEvent> events = [];

  @override
  void add(StaffControlEvent event) => events.add(event);
}

class StubCouriers extends CouriersBloc {
  StubCouriers(CouriersState seed) {
    emit(seed);
  }

  final List<CouriersEvent> events = [];

  @override
  void add(CouriersEvent event) => events.add(event);
}

// ------------------------------------------------------------------- меню

Category menuCategory(
  int id,
  String name,
  List<(String, double)> dishes, {
  int? parent,
}) => Category(
  id: id,
  name: name,
  nameRu: name,
  parentCategoryId: parent,
  products: [
    for (final (i, (dish, price)) in dishes.indexed)
      Product(id: id * 100 + i, name: dish, nameRu: dish, price: price),
  ],
);

MenuControlState menuSeed() => MenuControlState(
  categories: [
    menuCategory(1, 'Шашлыки', const [
      ('Шашлык из баранины', 95),
      ('Шашлык из говядины', 85),
      ('Шашлык куриный', 55),
      ('Люля-кебаб', 60),
    ]),
    menuCategory(2, 'Супы', const [('Шурпа', 40), ('Лагман', 45)]),
    menuCategory(3, 'Салаты', const [('Ачичук', 20)]),
  ],
  extras: const [
    Modificator(
      id: 1,
      nameTm: 'Sogan',
      nameRu: 'Лук маринованный',
      nameEn: 'Onion',
      price: 5,
    ),
    Modificator(
      id: 2,
      nameTm: 'Sous',
      nameRu: 'Соус томатный',
      nameEn: 'Sauce',
      price: 8,
    ),
  ],
  combos: const [
    MenuCombo(
      id: 'k1',
      branchId: 'b1',
      name: 'Обед',
      nameRu: 'Обед',
      basePrice: 120,
    ),
  ],
);

// ---------------------------------------------------- сотрудники и залы

const roleAdmin = IamRole(
  id: 'r-admin',
  name: 'BRANCH_ADMIN',
  scope: 'BRANCH',
  permissions: [],
);
const roleCashier = IamRole(
  id: 'r-cashier',
  name: 'CASHIER',
  scope: 'BRANCH',
  permissions: [],
);
const roleWaiter = IamRole(
  id: 'r-waiter',
  name: 'WAITER',
  scope: 'BRANCH',
  permissions: [],
);

StaffMember staffMember(
  String id,
  String name,
  IamRole role, {
  bool active = true,
  bool mustChangePin = false,
}) => StaffMember(
  id: id,
  phone: '+9936500000${id.codeUnitAt(id.length - 1) % 10}',
  username: name,
  isActive: active,
  mustChangePin: mustChangePin,
  roleId: role.id,
  roleName: role.name,
);

StaffControlState staffSeed({bool invite = false}) => StaffControlState(
  roles: const [roleAdmin, roleCashier, roleWaiter],
  isShowingInviteForm: invite,
  staff: [
    staffMember('u1', 'Айна Бердыева', roleCashier),
    staffMember('u2', 'Джерен Аннаева', roleAdmin),
    staffMember('u3', 'Мерген Атаев', roleWaiter),
    staffMember('u4', 'Гулялек Нурыева', roleWaiter, mustChangePin: true),
    staffMember('u5', 'Ыхлас Гельдыев', roleWaiter, active: false),
  ],
);

CouriersState couriersSeed({bool adding = false}) => CouriersState(
  isShowingAddForm: adding,
  couriers: const [
    Courier(
      id: 'c1',
      phone: '+99361050607',
      name: 'Довран',
      vehicle: CourierVehicle.bike,
      isActive: true,
      isOnline: true,
      isAvailable: false,
    ),
    Courier(
      id: 'c2',
      phone: '+99362313233',
      name: 'Керим',
      vehicle: CourierVehicle.car,
      isActive: false,
      isOnline: false,
      isAvailable: false,
    ),
  ],
);

TablesControlState hallsSeed() => TablesControlState(
  halls: const [
    RestaurantHall(id: 'h1', branchId: 'b1', name: 'Основной зал'),
    RestaurantHall(id: 'h2', branchId: 'b1', name: 'Терраса'),
  ],
  tables: [
    for (var i = 1; i <= 4; i++)
      RestaurantTable(
        id: 't$i',
        hallId: 'h1',
        name: 'Стол $i',
        maxPeople: i.isEven ? 2 : 4,
        assignedWaiterIds: i == 3 ? const [] : const ['u3'],
      ),
    const RestaurantTable(id: 't9', hallId: 'h2', name: 'Стол 9', maxPeople: 6),
  ],
  waiters: [staffMember('u3', 'Мерген Атаев', roleWaiter)],
);

// ------------------------------------------------------------- витрина

class ShowcaseMenu extends MenuApiService {
  @override
  Future<MenuCatalog> getCatalog() async => const MenuCatalog(
    categories: [
      MenuCategory(
        id: 'c1',
        branchId: 'b1',
        name: 'Напитки',
        sortOrder: 1,
        dishes: [
          MenuDish(
            id: 'd1',
            branchId: 'b1',
            categoryIds: ['c1'],
            name: 'Лимонад',
            price: 22,
          ),
        ],
      ),
    ],
    combos: [],
    promotions: [],
  );
}

/// Блоки раздела «Меню» и то, что тест от них видит.
class MenuSectionRig {
  MenuSectionRig({MenuControlState? seed})
    : control = StubMenuControl(seed ?? menuSeed()),
      tables = StubTables(const TablesControlState()),
      menu = MenuBloc(
        menuApiService: ShowcaseMenu(),
        idRegistry: MenuIdRegistry.instance,
      ),
      cart = CartBloc(quoteDebounce: Duration.zero) {
    menu.add(const MenuLoadCategories());
  }

  final StubMenuControl control;
  final StubTables tables;
  final MenuBloc menu;
  final CartBloc cart;

  List<SingleChildWidget> get providers => [
    BlocProvider<MenuControlBloc>.value(value: control),
    BlocProvider<TablesControlBloc>.value(value: tables),
    BlocProvider<MenuBloc>.value(value: menu),
    BlocProvider<CartBloc>.value(value: cart),
  ];

  Future<void> close() async {
    await control.close();
    await tables.close();
    await menu.close();
    await cart.close();
  }
}

/// Блоки раздела «Управление».
class ManageSectionRig {
  ManageSectionRig({
    StaffControlState? staffState,
    CouriersState? couriersState,
    TablesControlState? tablesState,
  }) : staff = StubStaff(staffState ?? staffSeed()),
       couriers = StubCouriers(couriersState ?? couriersSeed()),
       tables = StubTables(tablesState ?? hallsSeed());

  final StubStaff staff;
  final StubCouriers couriers;
  final StubTables tables;

  List<SingleChildWidget> get providers => [
    BlocProvider<StaffControlBloc>.value(value: staff),
    BlocProvider<CouriersBloc>.value(value: couriers),
    BlocProvider<TablesControlBloc>.value(value: tables),
  ];

  Future<void> close() async {
    await staff.close();
    await couriers.close();
    await tables.close();
  }
}
