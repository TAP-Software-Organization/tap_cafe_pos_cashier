import 'package:flutter/material.dart';
import '../../services/data_changes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../../blocs/blocs.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import 'categories/categories_tab.dart';
import 'combos/combos_tab.dart';
import 'extras/extras_tab.dart';
import '../../utils/tokens.dart';
import '../menu_tab_screen.dart';
import 'shared/menu_control_section.dart';
import 'shared/menu_control_section_switcher.dart';

/// Вкладка «Меню», выбранная последней, — на весь сеанс кассы: ушёл в
/// «Заказы» и вернулся — раздел открыт там же. Не в настройках устройства:
/// после перезапуска он снова открывается по правилу `_initialSection`.
MenuControlSection? _rememberedSection;

/// Раздел «Меню» шторки: настройки меню (категории с блюдами, добавки,
/// комбо) и «Витрина» — прежняя вкладка «Меню» с выбором блюд в корзину.
///
/// Кто какую вкладку видит, решает `visibleMenuSubsections` — те же условия,
/// что были у прежних экранов.
class MenuControlTabScreen extends StatefulWidget {
  const MenuControlTabScreen({super.key, this.onShowProductDetails});

  /// Подробности блюда с витрины — их открывает дашборд своей шторкой.
  final ValueChanged<Product>? onShowProductDetails;

  /// Для тестов: забыть вкладку, выбранную в прошлом тесте.
  @visibleForTesting
  static void forgetSection() => _rememberedSection = null;

  @override
  State<MenuControlTabScreen> createState() => _MenuControlTabScreenState();
}

class _MenuControlTabScreenState extends State<MenuControlTabScreen> {
  MenuControlSection? _section = _rememberedSection;

  /// На чём раздел открывается впервые. У кого нет `menu.manage`, тот
  /// пришёл сюда за блюдами — как раньше открывалась вкладка «Меню», так
  /// теперь открывается «Витрина»; у остальных — «Категории».
  MenuControlSection _initialSection(
    AuthUser? user,
    List<MenuControlSection> visible,
  ) {
    final canManage = user?.canManageMenu ?? false;
    if (!canManage && visible.contains(MenuControlSection.showcase)) {
      return MenuControlSection.showcase;
    }
    return visible.first;
  }

  List<MenuControlSection> _visibleSections(AuthUser? user) => [
    for (final section in visibleMenuSubsections(user))
      switch (section) {
        MenuSubsection.categories => MenuControlSection.categories,
        MenuSubsection.extras => MenuControlSection.extras,
        MenuSubsection.combos => MenuControlSection.combos,
        MenuSubsection.showcase => MenuControlSection.showcase,
      },
  ];

  /// Фудкост считается по техкартам и закупочным ценам — и то и другое
  /// правят на складе, не уходя из кассы. Пока на это никто не слушал, цифра
  /// рядом с блюдом оставалась вчерашней до перезапуска (Расул, 21 дек 2026).
  late final Listenable _fresh = DataChanges.instance.on(const [
    DataTopic.recipes,
    DataTopic.stock,
    DataTopic.products,
  ]);

  void _reloadFoodCosts() {
    if (!mounted) return;
    final user = context.read<AuthProvider>().user;
    if (_wantsFoodCosts(user)) {
      context.read<MenuControlBloc>().add(const MenuControlFetchFoodCosts());
    }
  }

  /// Фудкост стоит рядом с блюдом в настройках меню, поэтому нужен тому,
  /// кто их видит (`menu.manage` или `menu.set_active`) и кому открыт склад.
  /// Кассиру на витрине он ни к чему — и раньше, на прежней вкладке «Меню»,
  /// его не спрашивали.
  static bool _wantsFoodCosts(AuthUser? user) =>
      ((user?.canManageMenu ?? false) || (user?.canSetActive ?? false)) &&
      (user?.canViewStock ?? false);

  @override
  void dispose() {
    _fresh.removeListener(_reloadFoodCosts);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _fresh.addListener(_reloadFoodCosts);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthProvider>().user;
      if ((user?.canManageMenu ?? false) || (user?.canSetActive ?? false)) {
        context.read<MenuControlBloc>().add(const MenuControlFetchCategories());
        context.read<MenuControlBloc>().add(const MenuControlFetchCombos());
      }
      if (user?.canManageMenu ?? false) {
        context.read<MenuControlBloc>().add(const MenuControlFetchExtras());
      }
      // Фудкост рядом с блюдом (Расул, 17 дек 2026). Спрашиваем только с
      // правами на склад: себестоимость — складская цифра, и администратору
      // меню Расул закрыл её 11 декабря. Без прав бокс ответил бы 403, и
      // спрашивать не о чем.
      if (_wantsFoodCosts(user)) {
        context.read<MenuControlBloc>().add(const MenuControlFetchFoodCosts());
      }
      // Залы и столы тому, кто принимает заказы, уже загрузил дашборд при
      // входе (`_bootstrapSession`); второй такой же запрос не нужен.
      if ((user?.canManageTables ?? false) &&
          !(user?.canCreateOrders ?? false)) {
        context.read<TablesControlBloc>().add(const TablesControlFetchAll());
      }
    });
  }

  void _onSectionSelected(MenuControlSection section) {
    _rememberedSection = section;
    setState(() => _section = section);
    if (section == MenuControlSection.halls) {
      context.read<TablesControlBloc>().add(const TablesControlFetchAll());
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final visible = _visibleSections(user);
    if (visible.isEmpty) {
      return const Center(child: Text('No settings available'));
    }

    final selected = (_section != null && visible.contains(_section))
        ? _section!
        : _initialSection(user, visible);

    if (_section != selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _section = selected);
      });
    }

    switch (selected) {
      case MenuControlSection.categories:
        return CategoriesTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case MenuControlSection.extras:
        return ExtrasTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case MenuControlSection.combos:
        return MenuControlCombosTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case MenuControlSection.halls:
        // Halls and tables moved under Staff — they are about who works where,
        // not about what the kitchen sells. Unreachable from here now.
        return const SizedBox.shrink();
      case MenuControlSection.showcase:
        // Прежняя вкладка «Меню» как была. Переключатель над ней нужен
        // только тому, у кого есть и другие вкладки: кассир с одной
        // витриной видит экран таким же, каким видел.
        final showcase = MenuTabScreen(
          onShowProductDetails: widget.onShowProductDetails,
        );
        if (visible.length < 2) return showcase;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.screenPad,
                0,
                AppLayout.screenPad,
                AppSpace.g3,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: MenuControlSectionSwitcher(
                  selected: MenuControlSection.showcase,
                  onSelected: _onSectionSelected,
                  visibleSections: visible,
                ),
              ),
            ),
            Expanded(child: showcase),
          ],
        );
    }
  }
}
