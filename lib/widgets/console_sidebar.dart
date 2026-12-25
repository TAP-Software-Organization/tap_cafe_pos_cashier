import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/dashboard_tab.dart';
import '../providers/providers.dart';
import '../utils/colors.dart';
import '../utils/glass_layout.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'zakazet_brand.dart';

/// Icon and copy for one console section.
///
/// The design gives every tab a subtitle as well as a label; the subtitle is
/// what the page header shows, so it lives here next to the icon rather than
/// being looked up separately.
class ConsoleTabInfo {
  const ConsoleTabInfo(this.icon);

  final IconData icon;

  static const Map<DashboardTab, ConsoleTabInfo> _byTab = {
    DashboardTab.summary: ConsoleTabInfo(Icons.home_outlined),
    DashboardTab.reports: ConsoleTabInfo(Icons.bar_chart_outlined),
    DashboardTab.menu: ConsoleTabInfo(Icons.restaurant_outlined),
    DashboardTab.orders: ConsoleTabInfo(Icons.grid_view_outlined),
    DashboardTab.guests: ConsoleTabInfo(Icons.people_outline),
    DashboardTab.settings: ConsoleTabInfo(Icons.storefront_outlined),
    DashboardTab.printers: ConsoleTabInfo(Icons.settings_outlined),
    DashboardTab.stock: ConsoleTabInfo(Icons.inventory_2_outlined),
    DashboardTab.promotions: ConsoleTabInfo(Icons.sell_outlined),
    DashboardTab.debts: ConsoleTabInfo(Icons.assignment_ind_outlined),
    DashboardTab.review: ConsoleTabInfo(Icons.check),
    DashboardTab.accounting: ConsoleTabInfo(
      Icons.account_balance_wallet_outlined,
    ),
  };

  /// Контурный значок раздела — как на макете `GlassDrawer`: дом, график,
  /// книга, столы, люди, коробка, карандаш, ползунки, ярлык, лист, галочка,
  /// кошелёк. Шторка рисует именно его; [iconFor] остаётся значком Material
  /// для мест, где нужен `IconData`.
  static GlassIcons glyphFor(DashboardTab tab) => switch (tab) {
    DashboardTab.summary => GlassIcons.home,
    DashboardTab.reports => GlassIcons.chart,
    DashboardTab.menu => GlassIcons.book,
    DashboardTab.orders => GlassIcons.tables,
    DashboardTab.guests => GlassIcons.users,
    DashboardTab.stock => GlassIcons.box,
    DashboardTab.settings => GlassIcons.edit,
    DashboardTab.printers => GlassIcons.sliders,
    DashboardTab.promotions => GlassIcons.tag,
    DashboardTab.debts => GlassIcons.file,
    DashboardTab.review => GlassIcons.check,
    DashboardTab.accounting => GlassIcons.wallet,
  };

  static IconData iconFor(DashboardTab tab) =>
      _byTab[tab]?.icon ?? Icons.circle_outlined;

  static String labelFor(BuildContext context, DashboardTab tab) {
    final l10n = l10nOf(context);
    switch (tab) {
      case DashboardTab.summary:
        return l10n.summary;
      case DashboardTab.reports:
        return l10n.rpTab;
      case DashboardTab.menu:
        return l10n.menu;
      case DashboardTab.orders:
        return l10n.orders;
      case DashboardTab.guests:
        return l10n.guestsTab;
      case DashboardTab.settings:
        // Люди, залы и столы — не техника: «настройками» по соседству
        // называется именно она.
        return l10n.manageTab;
      case DashboardTab.printers:
        return l10n.systemSettings;
      case DashboardTab.stock:
        return l10n.stockTab;
      case DashboardTab.promotions:
        return l10n.promotions;
      case DashboardTab.debts:
        return l10n.debtsTab;
      case DashboardTab.review:
        return l10n.rvTab;
      case DashboardTab.accounting:
        return l10n.accTab;
    }
  }

  /// Подпись под значком закрытой шторки.
  ///
  /// Под значком текст 12 px и ужиматься не должен, а места там 72 px в
  /// обычной полосе и 66 px в узкой (экран уже 1200). Что не входит,
  /// получает короткую подпись; полное название остаётся в подсказке и в
  /// раскрытой шторке:
  ///
  ///  * «Настройки системы» — всегда «Настройки»;
  ///  * «На проверке» и «Бухгалтерия» — короткие в обеих полосах;
  ///  * «Управление» и «Акции» (англ. Promotions) — короткие только в узкой.
  ///
  /// Что подписи действительно входят на трёх языках, проверяет
  /// `test/widgets/sidebar_rail_labels_test.dart` настоящим шрифтом.
  static String railLabelFor(
    BuildContext context,
    DashboardTab tab, {
    bool narrow = false,
  }) {
    final l10n = l10nOf(context);
    switch (tab) {
      case DashboardTab.printers:
        return l10n.navShortSystem;
      case DashboardTab.review:
        return l10n.secGlassRailReview;
      case DashboardTab.accounting:
        return l10n.secGlassRailAccounting;
      case DashboardTab.settings:
        return narrow ? l10n.secGlassRailManage : labelFor(context, tab);
      case DashboardTab.promotions:
        return narrow ? l10n.secGlassRailPromotions : labelFor(context, tab);
      case DashboardTab.summary:
      case DashboardTab.reports:
      case DashboardTab.menu:
      case DashboardTab.orders:
      case DashboardTab.guests:
      case DashboardTab.stock:
      case DashboardTab.debts:
        return labelFor(context, tab);
    }
  }

  static String subtitleFor(BuildContext context, DashboardTab tab) {
    final l10n = l10nOf(context);
    switch (tab) {
      case DashboardTab.summary:
        return l10n.navSubSummary;
      case DashboardTab.reports:
        return l10n.navSubReports;
      case DashboardTab.menu:
        return l10n.secGlassNavSubMenu;
      case DashboardTab.orders:
        return l10n.navSubOrders;
      case DashboardTab.guests:
        return l10n.navSubGuests;
      case DashboardTab.settings:
        // «Люди, роли, залы и столы» — подпись прежнего раздела
        // «Сотрудники», который и стал «Управлением».
        return l10n.navSubStaff;
      case DashboardTab.printers:
        return l10n.navSubSystem;
      case DashboardTab.stock:
        return l10n.navSubStock;
      case DashboardTab.promotions:
        return l10n.navSubPromotions;
      case DashboardTab.debts:
        return l10n.navSubDebts;
      case DashboardTab.review:
        return l10n.navSubReview;
      case DashboardTab.accounting:
        return l10n.navSubAccounting;
    }
  }
}

/// Шторка разделов кассы.
///
/// Закрыта (так по умолчанию): стеклянная полоса 88 px — значок и подпись
/// под ним, выбранный пункт — белая плашка с красным значком. Кнопкой
/// сверху её раскрывают в широкий список с полными названиями; тогда внизу
/// видно, кто вошёл. Что выбрал кассир, помнит устройство
/// (`GlassPrefs.navExpanded`) — этим занимается экран, а не шторка.
///
/// Состав и порядок разделов задаёт [visibleTabs]; шторка их только рисует.
class ConsoleSidebar extends StatelessWidget {
  const ConsoleSidebar({
    super.key,
    required this.selectedTab,
    required this.visibleTabs,
    required this.onTabSelected,
    required this.expanded,
    required this.onToggleExpanded,
    this.ordersBadge = 0,
    this.onLogout,
  });

  final DashboardTab selectedTab;
  final List<DashboardTab> visibleTabs;
  final ValueChanged<DashboardTab> onTabSelected;

  /// Раскрыта в широкий список. Закрытая оставляет содержимому ещё ~176 px
  /// — их занимает лишняя колонка столов.
  final bool expanded;
  final VoidCallback onToggleExpanded;

  final int ordersBadge;
  final VoidCallback? onLogout;

  /// Зазор между пунктами: 3 px в полосе, 2 px в списке.
  static const double _railGap = 3;
  static const double _listGap = 2;

  @override
  Widget build(BuildContext context) {
    // Закрытая шторка — 88 px, на узком экране (< 1200) — 72.
    final railWidth = GlassLayout.of(context).railWidth;
    final width = expanded ? AppLayout.sidebarWidth : railWidth;

    // Содержимое раскладывается сразу в конечную ширину, а стекло его
    // обрезает: строки не видят промежуточных ширин, через которые идёт
    // анимация. Иначе значок и счётчик кадр-другой не помещались в
    // сужающуюся шторку, и на каждом раскрытии мелькали полосы переполнения.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.screenPad,
        AppLayout.screenPad,
        0,
        AppLayout.screenPad,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        width: width,
        child: GlassSurface(
          radius: AppRadius.card,
          clip: true,
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: width,
            maxWidth: width,
            child: SizedBox(
              width: width,
              child: expanded ? _list(context) : _rail(context, railWidth),
            ),
          ),
        ),
      ),
    );
  }

  int? _badge(DashboardTab tab) =>
      tab == DashboardTab.orders && ordersBadge > 0 ? ordersBadge : null;

  /// Высота пункта: обычная, а если пункты не помещаются — меньше, но не
  /// ниже 44 px. Владелец видит все двенадцать разделов; на экране 768 px
  /// они входят без прокрутки только по 44.
  static double _itemHeight({
    required double available,
    required int count,
    required double gap,
    required double normal,
  }) {
    if (count <= 0 || !available.isFinite) return normal;
    final fits = (available - gap * (count - 1)) / count;
    return fits.clamp(AppLayout.touchMin, normal);
  }

  // --------------------------------------------------------- закрытая

  Widget _rail(BuildContext context, double railWidth) {
    // Плашка пункта: в полосе 88 px — 76, в узкой 72 px — 68.
    final itemWidth = railWidth - (railWidth >= 88 ? 12 : 4);
    final l10n = l10nOf(context);
    final user = context.watch<AuthProvider>().user;
    final count = visibleTabs.length;

    return LayoutBuilder(
      builder: (context, box) {
        // Обычно: кнопка в зоне 60 px, пункты по 48 с зазором 3, выход 48.
        // Владелец видит все двенадцать разделов, и на невысоком окне они
        // так не входят. Тогда сжимается всё, кроме самих пунктов: они
        // остаются не ниже 44 px, а уходят зазоры и поля. Листаться список
        // начинает, только когда и этого мало.
        var top = AppLayout.headerHeight;
        var bottomGap = AppSpace.g3;
        var logoutHeight = AppLayout.control;
        var gap = _railGap;
        var height = _itemHeight(
          available: box.maxHeight - top - logoutHeight - bottomGap * 2,
          count: count,
          gap: gap,
          normal: AppLayout.control,
        );
        final needed =
            top +
            logoutHeight +
            bottomGap * 2 +
            height * count +
            gap * (count - 1);
        if (box.maxHeight.isFinite && needed > box.maxHeight && count > 1) {
          top = AppLayout.touchMin + 2;
          bottomGap = 4;
          logoutHeight = AppLayout.touchMin;
          height = AppLayout.touchMin;
          final spare =
              box.maxHeight -
              top -
              logoutHeight -
              bottomGap * 2 -
              height * count;
          gap = (spare / (count - 1)).clamp(0.0, _railGap);
        }

        return Column(
          children: [
            SizedBox(
              height: top,
              child: Center(
                child: _ToggleButton(
                  icon: Icons.chevron_right,
                  tooltip: l10n.expandMenu,
                  onPressed: onToggleExpanded,
                  level: GlassLevel.strong,
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: count,
                separatorBuilder: (_, _) => SizedBox(height: gap),
                itemBuilder: (context, i) {
                  final tab = visibleTabs[i];
                  return Center(
                    child: _RailItem(
                      width: itemWidth,
                      height: height,
                      icon: GlassGlyph(ConsoleTabInfo.glyphFor(tab), size: 21),
                      label: ConsoleTabInfo.railLabelFor(
                        context,
                        tab,
                        narrow: railWidth < AppLayout.sidebarRailWidth,
                      ),
                      tooltip: ConsoleTabInfo.labelFor(context, tab),
                      selected: tab == selectedTab,
                      badge: _badge(tab),
                      onTap: () => onTabSelected(tab),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: bottomGap),
            // Кто вошёл — инициалами на кнопке выхода; полное имя — в
            // подсказке и в раскрытой шторке.
            _RailItem(
              width: itemWidth,
              height: logoutHeight,
              icon: _Initials(name: user?.username ?? '—', size: 26),
              label: l10n.logout,
              tooltip: '${user?.username ?? '—'} · ${l10n.logout}',
              selected: false,
              onTap: onLogout ?? () {},
            ),
            SizedBox(height: bottomGap),
          ],
        );
      },
    );
  }

  // --------------------------------------------------------- раскрытая

  Widget _list(BuildContext context) {
    final l10n = l10nOf(context);
    final user = context.watch<AuthProvider>().user;
    final name = user?.username ?? '—';
    // The design puts the branch under the brand name; the session carries the
    // signed-in role, not a branch label, so the role and the phone go under
    // the name of whoever is signed in.
    final about = [
      if (user?.roleName.isNotEmpty ?? false) user!.roleName,
      if (user?.phone.isNotEmpty ?? false) user!.phone,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
            child: Row(
              children: [
                const ZakazetAppIcon(size: 36, radius: AppRadius.chip),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Zakazet',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.sum.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                _ToggleButton(
                  icon: Icons.chevron_left,
                  tooltip: l10n.collapseMenu,
                  onPressed: onToggleExpanded,
                  level: GlassLevel.soft,
                ),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final height = _itemHeight(
                  available: box.maxHeight,
                  count: visibleTabs.length,
                  gap: _listGap,
                  normal: 46,
                );
                return ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: visibleTabs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: _listGap),
                  itemBuilder: (context, i) {
                    final tab = visibleTabs[i];
                    return _ListItem(
                      height: height,
                      glyph: ConsoleTabInfo.glyphFor(tab),
                      label: ConsoleTabInfo.labelFor(context, tab),
                      selected: tab == selectedTab,
                      badge: _badge(tab),
                      onTap: () => onTabSelected(tab),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          const GlassHair(),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 0, 2),
            child: Row(
              children: [
                _Initials(name: name, size: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.body.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                          height: 18 / 15,
                        ),
                      ),
                      if (about.isNotEmpty)
                        Text(
                          about,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppStyle.caption.copyWith(
                            color: AppColors.ink3,
                            height: 16 / 13,
                          ),
                        ),
                    ],
                  ),
                ),
                // На макете GlassDrawer в подвале только имя; выход нужен,
                // поэтому он остаётся — небольшой кнопкой со значком.
                GlassIconButton(
                  icon: Icons.logout,
                  tooltip: l10n.logout,
                  size: AppLayout.touchMin,
                  iconSize: 20,
                  level: GlassLevel.strong,
                  color: AppColors.ink2,
                  blur: false,
                  onPressed: onLogout ?? () {},
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Кнопка «раскрыть / свернуть» вверху шторки: 44×36.
class _ToggleButton extends StatelessWidget {
  const _ToggleButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.level,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final GlassLevel level;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        // Видимая кнопка 44×36, как в макете; зона нажатия — 44×44.
        child: SizedBox(
          width: AppLayout.touchMin,
          height: AppLayout.touchMin,
          child: Center(
            child: GlassSurface(
              level: level,
              radius: AppRadius.chip,
              width: 44,
              height: 36,
              onTap: onPressed,
              child: Center(
                child: GlassGlyph.of(icon, size: 20, color: AppColors.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Пункт закрытой шторки: значок и подпись под ним.
class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.width,
    required this.height,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final double width;
  final double height;
  final Widget icon;
  final String label;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.tintInk : AppColors.ink2;
    final radius = BorderRadius.circular(AppRadius.inner);

    Widget item = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: selected ? AppColors.solid : null,
        borderRadius: radius,
        boxShadow: selected ? AppShadow.railItem : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconTheme.merge(
                data: IconThemeData(color: fg),
                child: icon,
              ),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                // Подпись под значком — единственное место, кроме цветного
                // блока состояния, где текст 12 px. Подписи подобраны так,
                // чтобы входить без ужатия (`ConsoleTabInfo.railLabelFor`);
                // FittedBox — страховка для имени, которого мы не знаем.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppStyle.tag.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final count = badge;
    if (count != null) {
      item = Stack(
        clipBehavior: Clip.none,
        children: [
          item,
          Positioned(
            top: 2,
            right: width >= 76 ? 8 : 4,
            child: GlassCountBadge(
              label: count > 99 ? '99+' : '$count',
              size: 20,
            ),
          ),
        ],
      );
    }

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        selected: selected ? true : null,
        child: item,
      ),
    );
  }
}

/// Пункт раскрытой шторки: значок, полное название, счётчик справа.
class _ListItem extends StatelessWidget {
  const _ListItem({
    required this.height,
    required this.glyph,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final double height;
  final GlassIcons glyph;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.tintInk : AppColors.ink;
    final radius = BorderRadius.circular(AppRadius.inner);
    final count = badge;

    return Semantics(
      button: true,
      selected: selected ? true : null,
      child: Material(
        color: selected ? AppColors.tint : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.g5),
            child: Row(
              children: [
                GlassGlyph(glyph, size: 21, color: fg),
                const SizedBox(width: AppSpace.g5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.body.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                    ),
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 8),
                  GlassCountBadge(label: count > 99 ? '99+' : '$count'),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Кружок с инициалами того, кто вошёл.
class _Initials extends StatelessWidget {
  const _Initials({required this.name, required this.size});

  final String name;
  final double size;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '—';
    return parts.take(2).map((p) => p.characters.first.toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final small = size < 32;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.soft2,
        shape: BoxShape.circle,
      ),
      child: Text(
        _initials,
        maxLines: 1,
        style: (small ? AppStyle.tag : AppStyle.b1Bold).copyWith(
          color: AppColors.ink,
          fontSize: small ? 12 : 16,
          height: 1,
        ),
      ),
    );
  }
}
